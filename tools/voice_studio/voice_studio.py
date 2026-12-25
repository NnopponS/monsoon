"""MONSOON Open-Source Voice Studio CLI.

Synthesizes, directs, sculpts (Praat), applies diegetic FX (Pedalboard),
and masters (2-pass ITU-R BS.1770 loudnorm -> 48 kHz mono Ogg Vorbis)
every line in data/dialogue_scenes.json for Thai and English.
"""
from __future__ import annotations

import argparse
import asyncio
import concurrent.futures
import hashlib
import json
import os
import random
import sys
import time
import urllib.parse
import urllib.request
from pathlib import Path

import edge_tts

# Ensure local imports work regardless of CWD
STUDIO_DIR = Path(__file__).resolve().parent
if str(STUDIO_DIR) not in sys.path:
    sys.path.insert(0, str(STUDIO_DIR))

from cast_profiles import VoiceProfile, get_profile  # noqa: E402
from emotion_director import Direction, direct_line  # noqa: E402
from studio_dsp import measure_ogg, process_clip  # noqa: E402

REPO_ROOT = STUDIO_DIR.parent.parent
SCENES_JSON = REPO_ROOT / "data/dialogue_scenes.json"
ROUTING_JSON = REPO_ROOT / "data/vo_routing.json"
MANIFEST_JSON = STUDIO_DIR / "vo_manifest.json"
CACHE_DIR = Path("/tmp/monsoon_vo_cache")
PILOT_DIR = Path("/tmp/monsoon_vo_pilot")

PILOT_IDS = [
    "SCN-P00-001",  # Ton clean
    "SCN-P00-002",  # Fon tape
    "SCN-P00-004",  # Ton short "กล้า?" / "Kla?"
    "SCN-P01-001",  # Khim urgent '!'
    "SCN-P02-001",  # Mali elder
    "SCN-P02-009",  # Previously -58.8 LUFS
    "SCN-P05-001",  # Sek radio
    "SCN-PM01-001", # Rit gruff
    "SCN-M03-001",  # Male ghost
    "SCN-R06-001",  # Female ghost
    "SCN-A303-002", # Previously -70 LUFS
    "SCN-A404-001", # Det angry
    "SQ-kites-001", # Ot child
    "C2A1-06-005",  # Aom (กระซิบ) / (whispering)
    "C4A3-04-001",  # Ton (เขียน) missing EN
    "C4A3-05-005",  # Ton (ในใจ) missing TH+EN
]


def load_all_lines() -> list[dict]:
    sc = json.loads(SCENES_JSON.read_text(encoding="utf-8"))
    out: list[dict] = []
    for sid, lines in sc.items():
        for ln in lines:
            rec = dict(ln)
            rec["scene_id"] = sid
            out.append(rec)
    return out


def _seg_cache_path(lang: str, line_id: str, seg_idx: int, voice: str, rate_s: str, pitch_s: str, text: str) -> Path:
    sig = hashlib.blake2b(f"{voice}|{rate_s}|{pitch_s}|{text}".encode("utf-8"), digest_size=6).hexdigest()
    d = CACHE_DIR / lang
    d.mkdir(parents=True, exist_ok=True)
    return d / f"{line_id}_{seg_idx}_{sig}.mp3"



def _split_tts_chunks(text: str, limit: int = 190) -> list[str]:
    text = text.strip()
    if len(text) <= limit:
        return [text]
    chunks: list[str] = []
    rest = text
    while len(rest) > limit:
        cut = rest.rfind(" ", 0, limit)
        if cut < limit // 3:
            cut = rest.rfind(",", 0, limit)
        if cut < limit // 3:
            cut = limit
        chunks.append(rest[:cut].strip())
        rest = rest[cut:].strip()
    if rest:
        chunks.append(rest)
    return chunks


def _fetch_google_th_mp3(text: str, out_tmp: Path) -> None:
    parts: list[bytes] = []
    for chunk in _split_tts_chunks(text, 190):
        q = urllib.parse.urlencode({"ie": "UTF-8", "q": chunk, "tl": "th", "client": "tw-ob"})
        url = f"https://translate.google.com/translate_tts?{q}"
        req = urllib.request.Request(url, headers={"User-Agent": "Mozilla/5.0"})
        with urllib.request.urlopen(req, timeout=15) as r:
            parts.append(r.read())
    out_tmp.write_bytes(b"".join(parts))


async def _synth_one_segment(
    sem: asyncio.Semaphore,
    text: str,
    voice: str,
    rate_s: str,
    pitch_s: str,
    out_mp3: Path,
    retries: int = 8,
) -> Path:
    if out_mp3.exists() and out_mp3.stat().st_size > 256:
        return out_mp3
    tmp = out_mp3.with_suffix(".mp3.tmp")
    last_err: Exception | None = None
    for attempt in range(retries):
        async with sem:
            try:
                if voice == "google-th-female":
                    await asyncio.sleep(0.06)
                    await asyncio.to_thread(_fetch_google_th_mp3, text, tmp)
                else:
                    comm = edge_tts.Communicate(text=text, voice=voice, rate=rate_s, pitch=pitch_s, receive_timeout=20)
                    await comm.save(str(tmp))
                if tmp.exists() and tmp.stat().st_size > 256:
                    os.replace(tmp, out_mp3)
                    return out_mp3
                raise RuntimeError(f"Empty MP3 saved for {out_mp3.name}")
            except Exception as e:
                last_err = e
                if tmp.exists():
                    tmp.unlink()
        await asyncio.sleep(min(10.0, 0.5 * (1.7 ** attempt)) * random.uniform(0.85, 1.15))
    raise RuntimeError(f"Edge-TTS failed after {retries} attempts for {out_mp3.name}: {last_err}")


def _dsp_worker(task: tuple[list[str], str, VoiceProfile, Direction, str, str, bool, float]) -> dict:
    mp3_paths, out_ogg, profile, direction, lang, line_id, want_measure, atempo = task
    res = process_clip(mp3_paths, out_ogg, profile, direction, lang, line_id, atempo=atempo)
    res["line_id"] = line_id
    res["lang"] = lang
    res["speaker"] = profile.speaker_th
    res["channel"] = direction.channel
    res["emotion"] = direction.emotion
    res["spoken"] = direction.spoken_text
    if want_measure:
        res["metrics"] = measure_ogg(Path(out_ogg))
    return res


def _build_routing_map(lines: list[dict]) -> dict[str, str]:
    routing: dict[str, str] = {}
    for ln in lines:
        d_th = direct_line(ln["id"], ln["scene_id"], ln["speaker"], ln.get("voice_context"), ln.get("th", ""), "th")
        if d_th.channel != "clean":
            routing[ln["id"]] = d_th.channel
    return dict(sorted(routing.items()))


async def run_batch(
    lines: list[dict],
    langs: list[str],
    out_root: Path,
    concurrency: int,
    workers: int,
    want_measure: bool,
    resume: bool = False,
) -> list[dict]:
    t0 = time.monotonic()
    sem = asyncio.Semaphore(concurrency)
    dsp_mtime = (STUDIO_DIR / "studio_dsp.py").stat().st_mtime

    jobs: list[dict] = []
    skipped = 0
    for lang in langs:
        for ln in lines:
            lid = ln["id"]
            out_ogg = out_root / lang / f"{lid}.ogg"
            if resume and out_ogg.exists() and out_ogg.stat().st_size > 1024 and out_ogg.stat().st_mtime > dsp_mtime:
                skipped += 1
                continue
            text = (ln.get(lang) or ln.get("th") or "").strip()
            profile = get_profile(ln["speaker"])
            direction = direct_line(lid, ln["scene_id"], ln["speaker"], ln.get("voice_context"), text, lang)
            voice = profile.th_voice if lang == "th" else profile.en_voice
            rate_val = max(-35, min(35, profile.rate + direction.rate_delta))
            pitch_val = max(-20, min(20, direction.pitch_delta_hz))
            rate_s = f"{rate_val:+d}%"
            pitch_s = f"{pitch_val:+d}Hz"
            seg_paths: list[Path] = []
            for idx, seg in enumerate(direction.segments):
                seg_paths.append(_seg_cache_path(lang, lid, idx, voice, rate_s, pitch_s, seg))
            jobs.append({
                "lang": lang,
                "lid": lid,
                "profile": profile,
                "direction": direction,
                "voice": voice,
                "rate_s": rate_s,
                "atempo": max(0.85, min(1.28, 1.08 + rate_val / 100.0)) if voice == "google-th-female" else 1.0,
                "pitch_s": pitch_s,
                "seg_paths": seg_paths,
                "out_ogg": out_ogg,
            })

    total = len(jobs)
    print(f"[VoiceStudio] Preparing {total} clips (skipped={skipped}, lines={len(lines)}, langs={langs}) | concurrency={concurrency} workers={workers}", flush=True)
    if total == 0:
        return []

    # Stream TTS downloads into a bounded batch so DSP runs right alongside downloads
    results: list[dict] = []
    failed: list[tuple[str, str, str]] = []
    batch_size = 64

    with concurrent.futures.ProcessPoolExecutor(max_workers=workers) as pool:
        for b0 in range(0, total, batch_size):
            batch = jobs[b0 : b0 + batch_size]

            async def _fetch_job(job: dict) -> tuple[dict, list[Path] | Exception]:
                try:
                    paths = await asyncio.gather(*[
                        _synth_one_segment(sem, seg, job["voice"], job["rate_s"], job["pitch_s"], sp)
                        for seg, sp in zip(job["direction"].segments, job["seg_paths"])
                    ])
                    return job, list(paths)
                except Exception as exc:
                    return job, exc

            fetched = await asyncio.gather(*[_fetch_job(j) for j in batch])
            dsp_futs = []
            for job, out in fetched:
                if isinstance(out, Exception):
                    failed.append((job["lang"], job["lid"], str(out)))
                    print(f"  [TTS FAIL] {job['lang']}/{job['lid']}: {out}", flush=True)
                    continue
                task = (
                    [str(p) for p in out],
                    str(job["out_ogg"]),
                    job["profile"],
                    job["direction"],
                    job["lang"],
                    job["lid"],
                    want_measure,
                    float(job.get("atempo", 1.0)),
                )
                dsp_futs.append((job, pool.submit(_dsp_worker, task)))

            for job, fut in dsp_futs:
                try:
                    results.append(fut.result())
                except Exception as exc:
                    failed.append((job["lang"], job["lid"], f"DSP: {exc}"))
                    print(f"  [DSP FAIL] {job['lang']}/{job['lid']}: {exc}", flush=True)

            done_n = min(total, b0 + batch_size)
            elapsed = time.monotonic() - t0
            rate_cps = done_n / max(elapsed, 0.1)
            print(f"[VoiceStudio] {done_n}/{total} ({rate_cps:.2f} clips/s, ok={len(results)}, fail={len(failed)}, elapsed={elapsed:.1f}s)", flush=True)

    if failed:
        print(f"[VoiceStudio] Completed with {len(failed)} failures:", flush=True)
        for lg, lid, err in failed[:20]:
            print(f"  FAIL {lg}/{lid}: {err}", flush=True)
        if len(failed) > 0:
            raise SystemExit(1)

    return results


def _write_routing_and_manifest(all_lines: list[dict]) -> None:
    routing = _build_routing_map(all_lines)
    ROUTING_JSON.write_text(json.dumps(routing, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")

    chan_counts: dict[str, int] = {}
    emo_counts: dict[str, int] = {}
    for lang in ("th", "en"):
        for ln in all_lines:
            text = (ln.get(lang) or ln.get("th") or "").strip()
            d = direct_line(ln["id"], ln["scene_id"], ln["speaker"], ln.get("voice_context"), text, lang)
            chan_counts[d.channel] = chan_counts.get(d.channel, 0) + 1
            emo_counts[d.emotion] = emo_counts.get(d.emotion, 0) + 1

    th_n = sum(1 for _ in (REPO_ROOT / "vo/th").glob("*.ogg"))
    en_n = sum(1 for _ in (REPO_ROOT / "vo/en").glob("*.ogg"))
    manifest = {
        "version": 1,
        "engine": "edge-tts+praat+pedalboard+loudnorm",
        "th_voices": ["th-TH-NiwatNeural", "google-th-female"],
        "target_lufs": -16.0,
        "intimate_lufs": -17.2,
        "sample_rate": 48000,
        "channels": 1,
        "codec": "libvorbis -q:a 5",
        "total_lines": len(all_lines),
        "vo_th_count": th_n,
        "vo_en_count": en_n,
        "routed_non_clean_lines": len(routing),
        "channel_counts": dict(sorted(chan_counts.items())),
        "emotion_counts": dict(sorted(emo_counts.items())),
    }
    MANIFEST_JSON.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"[VoiceStudio] Wrote {ROUTING_JSON} ({len(routing)} routed lines) and {MANIFEST_JSON} (th={th_n}, en={en_n})", flush=True)


def main() -> None:
    parser = argparse.ArgumentParser(description="MONSOON Open-Source Voice Studio")
    group = parser.add_mutually_exclusive_group(required=True)
    group.add_argument("--pilot", action="store_true", help="Synthesize 16 representative lines (TH+EN) into /tmp/monsoon_vo_pilot")
    group.add_argument("--all", action="store_true", help="Synthesize full 1,182 TH + 1,182 EN corpus into vo/")
    group.add_argument("--ids", nargs="+", help="Synthesize specific line IDs into vo/")
    group.add_argument("--finalize", action="store_true", help="Write data/vo_routing.json and vo_manifest.json")
    parser.add_argument("--lang", choices=["th", "en", "both"], default="both")
    parser.add_argument("--concurrency", type=int, default=8)
    parser.add_argument("--workers", type=int, default=4)
    parser.add_argument("--resume", action="store_true", help="Skip OGGs already built after studio_dsp.py mtime")
    parser.add_argument("--start", type=int, default=0)
    parser.add_argument("--end", type=int, default=0)
    args = parser.parse_args()

    all_lines = load_all_lines()
    by_id = {ln["id"]: ln for ln in all_lines}
    langs = ["th", "en"] if args.lang == "both" else [args.lang]

    if args.finalize:
        _write_routing_and_manifest(all_lines)
        return

    if args.pilot:
        target_lines = [by_id[lid] for lid in PILOT_IDS if lid in by_id]
        missing = [lid for lid in PILOT_IDS if lid not in by_id]
        if missing:
            print(f"[WARN] Pilot IDs not found: {missing}")
        if PILOT_DIR.exists():
            for p in PILOT_DIR.rglob("*.ogg"):
                p.unlink()
        results = asyncio.run(run_batch(target_lines, langs, PILOT_DIR, args.concurrency, args.workers, want_measure=True))
        print("\n=== PILOT TELEMETRY ===")
        print(f"{'LANG':4s} {'ID':14s} {'SPK':12s} {'CHAN':7s} {'EMO':14s} {'MODE':13s} {'DUR':>5s} {'LUFS':>6s} {'RMS':>6s} {'PK':>6s} {'F0':>5s} {'IQR':>5s} | SPOKEN")
        for r in results:
            m = r["metrics"]
            print(
                f"{r['lang']:4s} {r['line_id']:14s} {r['speaker']:12s} {r['channel']:7s} "
                f"{r['emotion']:14s} {r['mode']:13s} {m['duration']:5.2f} {m['lufs']:6.1f} "
                f"{m['rms_dbfs']:6.1f} {m['peak_dbfs']:6.1f} {m['f0_med']:5.0f} {m['f0_iqr']:5.0f} | {r['spoken'][:48]}"
            )
        return

    if args.ids:
        target_lines = [by_id[lid] for lid in args.ids if lid in by_id]
        missing = [lid for lid in args.ids if lid not in by_id]
        if missing:
            print(f"[ERROR] Unknown IDs: {missing}")
            raise SystemExit(2)
        asyncio.run(run_batch(target_lines, langs, REPO_ROOT / "vo", args.concurrency, args.workers, want_measure=True))
        return

    # --all production run (supports --start/--end slicing and --resume)
    slice_end = args.end if args.end > 0 else len(all_lines)
    target_lines = all_lines[args.start:slice_end]
    asyncio.run(run_batch(target_lines, langs, REPO_ROOT / "vo", args.concurrency, args.workers, want_measure=False, resume=args.resume))
    if args.lang == "both" and args.start == 0 and slice_end >= len(all_lines):
        _write_routing_and_manifest(all_lines)


if __name__ == "__main__":
    main()
