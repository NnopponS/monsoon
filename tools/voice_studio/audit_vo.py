"""Full acoustic & coverage audit for MONSOON Voice Studio output."""
from __future__ import annotations

import concurrent.futures
import json
import math
import statistics
import subprocess
import sys
from pathlib import Path

import numpy as np
import parselmouth
import soundfile as sf

STUDIO_DIR = Path(__file__).resolve().parent
REPO_ROOT = STUDIO_DIR.parent.parent
SCENES_JSON = REPO_ROOT / "data/dialogue_scenes.json"
ROUTING_JSON = REPO_ROOT / "data/vo_routing.json"


def load_lines() -> list[dict]:
    sc = json.loads(SCENES_JSON.read_text(encoding="utf-8"))
    out = []
    for sid, lns in sc.items():
        for ln in lns:
            r = dict(ln)
            r["scene_id"] = sid
            out.append(r)
    return out


def _active_rms_db(x: np.ndarray, sr: int) -> float:
    frame = max(1, int(0.020 * sr))
    n = len(x) // frame
    if n < 1:
        rms = float(np.sqrt(np.mean(x * x) + 1e-12))
    else:
        frames = x[: n * frame].reshape(n, frame)
        rms_f = np.sqrt(np.mean(frames * frames, axis=1) + 1e-12)
        active = rms_f[rms_f > 0.0056]  # -45 dBFS
        rms = float(np.sqrt(np.mean(active * active))) if len(active) else float(np.sqrt(np.mean(x * x) + 1e-12))
    return 20.0 * math.log10(max(rms, 1e-6))


def _fast_check(args: tuple[str, str, str]) -> dict:
    lang, lid, speaker = args
    p = REPO_ROOT / "vo" / lang / f"{lid}.ogg"
    if not p.exists():
        return {"lang": lang, "id": lid, "speaker": speaker, "missing": True}
    try:
        info = sf.info(str(p))
        data, sr = sf.read(str(p), dtype="float32")
        if data.ndim > 1:
            data = data[:, 0]
        dur = len(data) / float(sr) if sr else 0.0
        rms_db = _active_rms_db(data, sr)
        pk = float(np.max(np.abs(data))) if len(data) else 0.0
        pk_db = 20.0 * math.log10(max(pk, 1e-6))
        return {
            "lang": lang,
            "id": lid,
            "speaker": speaker,
            "missing": False,
            "sr": info.samplerate,
            "ch": info.channels,
            "fmt": info.format,
            "sub": info.subtype,
            "dur": dur,
            "rms_db": rms_db,
            "pk_db": pk_db,
        }
    except Exception as e:
        return {"lang": lang, "id": lid, "speaker": speaker, "missing": False, "error": str(e)}


def _ebur128(p: Path) -> tuple[float, float]:
    out = subprocess.run(
        ["ffmpeg", "-hide_banner", "-i", str(p), "-af", "ebur128=peak=true", "-f", "null", "-"],
        capture_output=True, text=True,
    ).stderr
    lufs = -70.0
    tp = -70.0
    for line in out.splitlines():
        s = line.strip()
        if s.startswith("I:") and "LUFS" in s:
            try:
                lufs = float(s.split()[1])
            except Exception:
                pass
        elif s.startswith("Peak:") and "dBFS" in s:
            try:
                tp = float(s.split()[1])
            except Exception:
                pass
    return lufs, tp


def _median_f0(p: Path) -> float:
    try:
        data, sr = sf.read(str(p), dtype="float32")
        if data.ndim > 1:
            data = data[:, 0]
        if len(data) < int(0.25 * sr):
            return 0.0
        snd = parselmouth.Sound(data.astype(np.float64), sr)
        pitch = snd.to_pitch_ac(time_step=0.015, pitch_floor=65.0, pitch_ceiling=550.0)
        vals = pitch.selected_array["frequency"]
        v = vals[vals > 0]
        return float(np.median(v)) if len(v) >= 4 else 0.0
    except Exception:
        return 0.0


def main() -> None:
    lines = load_lines()
    expected = len(lines)
    failures: list[str] = []

    if not ROUTING_JSON.exists():
        failures.append("Missing data/vo_routing.json")
    else:
        routing = json.loads(ROUTING_JSON.read_text(encoding="utf-8"))
        print(f"vo_routing.json: {len(routing)} non-clean routed lines")

    for lang in ("th", "en"):
        tasks = [(lang, ln["id"], ln["speaker"]) for ln in lines]
        with concurrent.futures.ThreadPoolExecutor(max_workers=4) as ex:
            res = list(ex.map(_fast_check, tasks))

        missing = [r["id"] for r in res if r.get("missing")]
        errors = [(r["id"], r.get("error")) for r in res if r.get("error")]
        bad_fmt = [(r["id"], r.get("sr"), r.get("ch"), r.get("fmt")) for r in res if not r.get("missing") and not r.get("error") and (r["sr"] not in (32000, 48000) or r["ch"] != 1 or r["fmt"] != "OGG")]
        valid = [r for r in res if not r.get("missing") and not r.get("error")]
        silent = [(r["id"], round(r["dur"], 2), round(r["rms_db"], 1)) for r in valid if r["rms_db"] <= -25.0 or r["dur"] < 0.28]
        clipped = [(r["id"], round(r["pk_db"], 2)) for r in valid if r["pk_db"] > -0.8]

        rms_vals = sorted(r["rms_db"] for r in valid)
        p5 = rms_vals[int(len(rms_vals) * 0.05)] if rms_vals else -90.0
        p50 = statistics.median(rms_vals) if rms_vals else -90.0
        p95 = rms_vals[int(len(rms_vals) * 0.95)] if rms_vals else -90.0
        spread_p5_p95 = p95 - p5
        spread_all = (rms_vals[-1] - rms_vals[0]) if rms_vals else 99.0

        print(f"\n=== vo/{lang}: {len(valid)}/{expected} ===")
        print(f"  missing={len(missing)} errors={len(errors)} bad_fmt={len(bad_fmt)} silent={len(silent)} clipped={len(clipped)}")
        print(f"  active-RMS: min={rms_vals[0]:.1f} p5={p5:.1f} med={p50:.1f} p95={p95:.1f} max={rms_vals[-1]:.1f} (p5-p95={spread_p5_p95:.2f} dB, total={spread_all:.2f} dB)")
        if missing:
            failures.append(f"vo/{lang}: missing {len(missing)} ({missing[:5]})")
        if errors:
            failures.append(f"vo/{lang}: decode errors {errors[:5]}")
        if bad_fmt:
            failures.append(f"vo/{lang}: bad format {bad_fmt[:5]}")
        if silent:
            failures.append(f"vo/{lang}: silent/short {silent[:8]}")
        if clipped:
            failures.append(f"vo/{lang}: clipped {clipped[:8]}")
        if spread_p5_p95 > 4.5:
            failures.append(f"vo/{lang}: active-RMS p5-p95 spread {spread_p5_p95:.2f} > 4.5 dB")
        if spread_all > 8.5:
            print(f"  [WARN] total spread {spread_all:.2f} dB; quietest={[(r['id'], round(r['dur'],2), round(r['rms_db'],1)) for r in sorted(valid, key=lambda r: r['rms_db'])[:5]]}")
            print(f"  [WARN] loudest={[(r['id'], round(r['dur'],2), round(r['rms_db'],1)) for r in sorted(valid, key=lambda r: -r['rms_db'])[:5]]}")
            if spread_all > 10.0:
                failures.append(f"vo/{lang}: total active-RMS spread {spread_all:.2f} > 10.0 dB")

        # Stratified ITU-R BS.1770 ebur128 check on 60 clips (>= 1.0 s) per language
        long_clips = [r["id"] for r in valid if r["dur"] >= 1.0]
        step = max(1, len(long_clips) // 60)
        sample_ids = long_clips[::step][:60]
        lufs_list = []
        eb_fail = []
        with concurrent.futures.ThreadPoolExecutor(max_workers=4) as ex:
            eb_res = list(ex.map(lambda lid: (lid, _ebur128(REPO_ROOT / "vo" / lang / f"{lid}.ogg")), sample_ids))
        for lid, (lv, tp) in eb_res:
            lufs_list.append(lv)
            if lv < -24.0 or lv > -12.0:
                eb_fail.append((lid, lv, tp))
        lufs_list.sort()
        print(f"  ebur128 ({len(lufs_list)} stratified clips): min={lufs_list[0]:.1f} med={statistics.median(lufs_list):.1f} max={lufs_list[-1]:.1f} LUFS, out_of_range={len(eb_fail)}")
        if abs(statistics.median(lufs_list) - (-16.0)) > 1.0:
            failures.append(f"vo/{lang}: ebur128 median {statistics.median(lufs_list):.1f} too far from -16.0 LUFS")
        if eb_fail:
            failures.append(f"vo/{lang}: ebur128 outliers {eb_fail[:5]}")

        # Character F0 acoustic separation report (TH & EN)
        if lang == "th":
            cast_watch = ["ต้น", "อ้อม", "ขิม", "เอก", "ฝน", "กล้า", "ป้ามะลิ", "ลุงฤทธิ์", "พ่อครูเพ็ง", "เด็กชายโอ๊ต", "เสียงผีชาย"]
            print("\n  Character acoustic separation (TH median F0, up to 12 clips each):")
            for sp in cast_watch:
                s_ids = [ln["id"] for ln in lines if ln["speaker"] == sp][:12]
                f0s = [f for f in (_median_f0(REPO_ROOT / "vo" / lang / f"{i}.ogg") for i in s_ids) if f > 50.0]
                if f0s:
                    print(f"    {sp:14s}: n={len(f0s):2d} median_F0={statistics.median(f0s):5.1f} Hz")

    print("\n=== AUDIT SUMMARY ===")
    if failures:
        print(f"FAILED ({len(failures)}):")
        for f in failures:
            print("  -", f)
        sys.exit(1)
    print("ALL VO AUDIT GATES PASSED (0 failures).")


if __name__ == "__main__":
    main()
