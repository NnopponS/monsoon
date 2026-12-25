"""MONSOON Phase 8 Audio Remaster & Foley Synthesis Pipeline.

1. Resamples all > 48 kHz assets/audio/*.ogg files cleanly to 48,000 Hz via ffmpeg soxr.
2. Trims dead leading silence (< 8 ms attack) and junk trailing bursts on one-shot SFX.
3. Applies 0.35 s equal-power loop crossfades to all looping beds & BGM (edge <= 0.01).
4. Normalizes peaks <= -2.0 dBFS with safe cosine fades.
5. Synthesizes 8 cohesive 48 kHz mono foley SFX matching MONSOON's wet-night horror palette.
"""
from __future__ import annotations

import math
import os
import subprocess
import tempfile
from pathlib import Path

import numpy as np
import soundfile as sf
from scipy import signal

REPO_ROOT = Path(__file__).resolve().parent.parent.parent
AUDIO_DIR = REPO_ROOT / "assets/audio"
SR_TARGET = 48000
PEAK_CEIL_DB = -2.0
PEAK_CEIL_LIN = 10.0 ** (PEAK_CEIL_DB / 20.0)

LOOP_BGM = {
    "bgm.ogg", "bgm_calm.ogg", "bgm_calm2.ogg", "bgm_ending.ogg",
    "bgm_main.ogg", "bgm_main2.ogg", "bgm_tense.ogg", "bgm_tense2.ogg",
    "music_chamber.ogg", "music_ending_dawn.ogg", "music_market_night.ogg",
    "music_pump.ogg", "music_school.ogg", "music_talang.ogg", "music_temple.ogg",
}

LOOP_AMB = {
    "rain.ogg", "rain_heavy.ogg", "rain_window.ogg", "wind.ogg",
    "canal_water.ogg", "flood_water.ogg", "market_ambience.ogg",
    "night_insects.ogg", "boat_engine.ogg", "breath_fear.ogg",
    "flare_hiss.ogg", "ghost_whisper.ogg", "heartbeat.ogg",
    "heartbeat_fast.ogg", "radio_static.ogg", "mosquito.ogg",
}

# Target duration caps (seconds) for one-shot SFX (keep single crisp event + natural tail)
ONESHOT_CAPS: dict[str, tuple[float, float]] = {
    # filename: (max_dur_s, fade_out_s)
    "dry_click.ogg": (0.18, 0.03),
    "melee_hit.ogg": (0.42, 0.06),
    "swing_whoosh.ogg": (0.42, 0.06),
    "swing_miss.ogg": (0.40, 0.06),
    "flare_bang.ogg": (1.35, 0.14),
    "paper_rustle.ogg": (0.65, 0.08),
    "step_wood.ogg": (0.24, 0.04),
    "step_mud.ogg": (0.28, 0.04),
    "door_slam.ogg": (0.95, 0.12),
    "gate_metal.ogg": (1.60, 0.18),
    "scare_sting.ogg": (2.60, 0.25),
    "scare_sting2.ogg": (2.60, 0.25),
    "temple_bell.ogg": (5.50, 0.30),
    "whisper_close.ogg": (2.40, 0.20),
    "water_grab.ogg": (1.60, 0.18),
    "wood_creak.ogg": (1.80, 0.18),
    "village_dogs.ogg": (3.80, 0.25),
    "rooster.ogg": (3.20, 0.25),
    "ghost_shriek.ogg": (3.20, 0.25),
    "thunder_close.ogg": (5.50, 0.35),
    "thunder_far.ogg": (6.00, 0.40),
    "footsteps_behind.ogg": (3.50, 0.20),
    "footsteps_mud.ogg": (3.50, 0.20),
    "footsteps_wood.ogg": (3.50, 0.20),
}


def _decode_f32(path: Path, target_sr: int | None = None) -> tuple[np.ndarray, int]:
    info = sf.info(str(path))
    sr = info.samplerate
    out_sr = target_sr if (target_sr is not None and sr > target_sr) else sr
    ch = info.channels
    if sr > (target_sr or sr):
        cmd = [
            "ffmpeg", "-v", "error", "-i", str(path),
            "-af", f"aresample={out_sr}:resampler=soxr:precision=24",
            "-f", "f32le", "-ac", str(ch), "-",
        ]
    else:
        cmd = ["ffmpeg", "-v", "error", "-i", str(path), "-f", "f32le", "-ac", str(ch), "-"]
    proc = subprocess.run(cmd, capture_output=True, check=True)
    arr = np.frombuffer(proc.stdout, dtype=np.float32).copy()
    if ch > 1:
        arr = arr.reshape(-1, ch)
    else:
        arr = arr[:, np.newaxis]
    return np.nan_to_num(arr, nan=0.0, posinf=0.0, neginf=0.0), out_sr


def _encode_ogg_atomic(audio: np.ndarray, sr: int, dest: Path, quality: float) -> None:
    if audio.ndim == 1:
        audio = audio[:, np.newaxis]
    ch = audio.shape[1]
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tf_in:
        wav_path = Path(tf_in.name)
    tmp_ogg = dest.with_suffix(".ogg.tmp")
    try:
        sf.write(str(wav_path), audio.astype(np.float32), sr, subtype="FLOAT")
        subprocess.run(
            [
                "ffmpeg", "-y", "-v", "error", "-i", str(wav_path),
                "-c:a", "libvorbis", "-q:a", str(quality),
                "-ar", str(sr), "-ac", str(ch),
                "-f", "ogg", str(tmp_ogg),
            ],
            check=True,
        )
        os.replace(tmp_ogg, dest)
    finally:
        if wav_path.exists():
            wav_path.unlink()
        if tmp_ogg.exists():
            tmp_ogg.unlink()


def _cosine_fade(audio: np.ndarray, sr: int, fi_ms: float, fo_ms: float) -> np.ndarray:
    y = audio.copy()
    n = y.shape[0]
    fi = min(n // 2, int(fi_ms * 0.001 * sr))
    fo = min(n // 2, int(fo_ms * 0.001 * sr))
    if fi > 1:
        w = (0.5 * (1.0 - np.cos(np.linspace(0.0, math.pi, fi, dtype=np.float32))))[:, np.newaxis]
        y[:fi] *= w
    if fo > 1:
        w = (0.5 * (1.0 + np.cos(np.linspace(0.0, math.pi, fo, dtype=np.float32))))[:, np.newaxis]
        y[-fo:] *= w
    return y


def _normalize_peak(audio: np.ndarray, ceil_lin: float = PEAK_CEIL_LIN) -> np.ndarray:
    pk = float(np.max(np.abs(audio))) if audio.size else 0.0
    if pk <= 1e-6:
        return audio
    if pk > ceil_lin:
        return audio * (ceil_lin / pk)
    # Lift very quiet synthesized SFX up to -2.5 dBFS? Only keep intentional quiet beds untouched on boost.
    return audio


def _equal_power_loop(audio: np.ndarray, sr: int, xfade_s: float = 0.35) -> np.ndarray:
    n = audio.shape[0]
    xf = min(int(xfade_s * sr), n // 4)
    if xf < 16:
        return _cosine_fade(audio, sr, 5.0, 5.0)
    # Fold the last xf samples across the first xf samples using equal-power curves
    head = audio[:xf].copy()
    body = audio[xf : n - xf].copy()
    tail = audio[n - xf :].copy()
    t = np.linspace(0.0, math.pi * 0.5, xf, dtype=np.float32)[:, np.newaxis]
    seam = tail * np.cos(t) + head * np.sin(t)
    out = np.concatenate([seam, body], axis=0)
    # Tiny micro-align across wrap point (first/last 24 samples linear bridge) to guarantee edge < 0.01 even after Vorbis
    m = min(24, out.shape[0] // 8)
    if m > 2:
        mid = 0.5 * (out[0] + out[-1])
        out[:m] = out[:m] * np.linspace(0.0, 1.0, m, dtype=np.float32)[:, np.newaxis] + mid * np.linspace(1.0, 0.0, m, dtype=np.float32)[:, np.newaxis]
        out[-m:] = out[-m:] * np.linspace(1.0, 0.0, m, dtype=np.float32)[:, np.newaxis] + mid * np.linspace(0.0, 1.0, m, dtype=np.float32)[:, np.newaxis]
    return out


def _trim_oneshot(audio: np.ndarray, sr: int, name: str) -> np.ndarray:
    mono = np.max(np.abs(audio), axis=1)
    # Detect first real onset above -42 dBFS (0.0079)
    thresh = 0.008
    if name == "dry_click.ogg":
        # Pick the strongest crisp impulse window to remove trailing repeated clicks
        win = max(1, int(0.015 * sr))
        env = np.convolve(mono * mono, np.ones(win) / win, mode="same")
        peak_i = int(np.argmax(env))
        pre = int(0.010 * sr)
        s = max(0, peak_i - pre)
        e = min(len(mono), s + int(0.18 * sr))
        y = audio[s:e].copy()
        return _cosine_fade(y, sr, 2.0, 30.0)

    nz = np.where(mono > thresh)[0]
    if len(nz) == 0:
        return audio
    # Keep 3 ms pre-roll so transient attack is crisp (< 8 ms lead-in)
    s = max(0, int(nz[0]) - int(0.003 * sr))
    y = audio[s:].copy()
    max_dur, fade_out_s = ONESHOT_CAPS.get(name, (4.0, 0.15))
    cap_n = int(max_dur * sr)
    if y.shape[0] > cap_n:
        y = y[:cap_n].copy()
    # Trim trailing dead silence below -48 dBFS after active content (keep 30 ms tail)
    mono2 = np.max(np.abs(y), axis=1)
    nz2 = np.where(mono2 > 0.004)[0]
    if len(nz2):
        e = min(y.shape[0], int(nz2[-1]) + int(0.030 * sr))
        if e > int(0.06 * sr):
            y = y[:e].copy()
    return _cosine_fade(y, sr, 2.5, max(12.0, fade_out_s * 1000.0))


def remaster_existing() -> None:
    files = sorted(AUDIO_DIR.glob("*.ogg"))
    new_names = {
        "step_water.ogg", "evade_whoosh.ogg", "torch_dazzle.ogg", "pipe_clang.ogg",
        "pickup_item.ogg", "weapon_draw.ogg", "ui_click.ogg", "ward_chime.ogg",
    }
    for f in files:
        if f.name in new_names:
            continue
        is_bgm = f.name in LOOP_BGM
        is_amb = f.name in LOOP_AMB
        audio, sr = _decode_f32(f, target_sr=SR_TARGET)
        if is_bgm or is_amb:
            audio = _equal_power_loop(audio, sr, xfade_s=0.35)
            q = 3.0 if is_bgm else 4.0
        else:
            audio = _trim_oneshot(audio, sr, f.name)
            q = 4.0
        audio = _normalize_peak(audio, PEAK_CEIL_LIN)
        _encode_ogg_atomic(audio, sr, f, quality=q)
        print(f"  remastered {f.name:28s} {sr}Hz {audio.shape[1]}ch {audio.shape[0]/sr:5.2f}s ({'loop' if (is_bgm or is_amb) else 'shot'})")


def _norm_to(sig: np.ndarray, db: float = -2.5) -> np.ndarray:
    pk = float(np.max(np.abs(sig)))
    if pk < 1e-6:
        return sig.astype(np.float32)
    return (sig * (10.0 ** (db / 20.0) / pk)).astype(np.float32)


def _bp(x: np.ndarray, lo: float, hi: float, order: int = 3) -> np.ndarray:
    sos = signal.butter(order, [lo / (SR_TARGET * 0.5), hi / (SR_TARGET * 0.5)], btype="band", output="sos")
    return signal.sosfilt(sos, x).astype(np.float32)


def _lp(x: np.ndarray, hi: float, order: int = 3) -> np.ndarray:
    sos = signal.butter(order, hi / (SR_TARGET * 0.5), btype="low", output="sos")
    return signal.sosfilt(sos, x).astype(np.float32)


def _hp(x: np.ndarray, lo: float, order: int = 3) -> np.ndarray:
    sos = signal.butter(order, lo / (SR_TARGET * 0.5), btype="high", output="sos")
    return signal.sosfilt(sos, x).astype(np.float32)


def generate_new_foley() -> None:
    rng = np.random.default_rng(254708)

    def save(name: str, mono: np.ndarray, db: float = -2.5, fi_ms: float = 3.0, fo_ms: float = 35.0) -> None:
        y = _norm_to(mono, db)[:, np.newaxis]
        y = _cosine_fade(y, SR_TARGET, fi_ms, fo_ms)
        _encode_ogg_atomic(y, SR_TARGET, AUDIO_DIR / name, quality=4.0)
        print(f"  generated  {name:28s} {SR_TARGET}Hz 1ch {len(mono)/SR_TARGET:5.2f}s (foley)")

    # 1. step_water.ogg (0.32s): wet boot splash + resonant ripple bubbles
    n = int(0.32 * SR_TARGET)
    t = np.arange(n, dtype=np.float32) / SR_TARGET
    splash = _bp(rng.standard_normal(n), 450, 5200) * np.exp(-t * 14.0)
    thump = np.sin(2 * np.pi * (120 * np.exp(-t * 18) + 48) * t) * np.exp(-t * 24.0) * 0.55
    bub = np.zeros(n, dtype=np.float32)
    for bt, bf in [(0.04, 620), (0.09, 890), (0.15, 740), (0.21, 1080)]:
        d = t - bt
        m = d > 0
        bub[m] += np.sin(2 * np.pi * (bf + 260 * np.exp(-d[m] * 35)) * d[m]) * np.exp(-d[m] * 36) * 0.28
    save("step_water.ogg", splash * 0.9 + thump + bub, db=-3.0, fi_ms=2.0, fo_ms=55.0)

    # 2. evade_whoosh.ogg (0.30s): tight cloth & air rush dodge whoosh
    n = int(0.30 * SR_TARGET)
    t = np.arange(n, dtype=np.float32) / SR_TARGET
    env = np.sin(np.pi * np.clip(t / 0.30, 0.0, 1.0)) ** 1.6
    nz = rng.standard_normal(n).astype(np.float32)
    w_lo = _bp(nz, 180, 950) * np.linspace(0.6, 1.2, n, dtype=np.float32)
    w_hi = _bp(nz, 950, 3600) * np.sin(np.pi * np.clip(t / 0.30, 0.0, 1.0))
    save("evade_whoosh.ogg", (w_lo * 0.75 + w_hi * 0.55) * env, db=-3.5, fi_ms=4.0, fo_ms=45.0)

    # 3. torch_dazzle.ogg (0.48s): bright tungsten snap + warm rising flare shimmer
    n = int(0.48 * SR_TARGET)
    t = np.arange(n, dtype=np.float32) / SR_TARGET
    snap = _hp(rng.standard_normal(n), 1800) * np.exp(-t * 48.0) * 0.9
    zap = np.sin(2 * np.pi * (1450 * np.exp(-t * 14.0) + 320) * t) * np.exp(-t * 16.0) * 0.55
    shimmer = (
        np.sin(2 * np.pi * 880 * t + 0.3 * np.sin(2 * np.pi * 19 * t)) * 0.25
        + np.sin(2 * np.pi * 1760 * t) * 0.14
    ) * np.exp(-t * 5.2) * (1.0 - np.exp(-t * 90.0))
    save("torch_dazzle.ogg", snap + zap + shimmer, db=-3.0, fi_ms=2.0, fo_ms=80.0)

    # 4. pipe_clang.ogg (0.55s): inharmonic steel water-pipe modes + strike crack
    n = int(0.55 * SR_TARGET)
    t = np.arange(n, dtype=np.float32) / SR_TARGET
    clang = np.zeros(n, dtype=np.float32)
    for freq, amp, dec in [(392, 0.55, 7.5), (714, 0.45, 9.2), (1188, 0.38, 12.0), (1792, 0.28, 15.0), (2640, 0.20, 20.0)]:
        clang += np.sin(2 * np.pi * freq * t) * np.exp(-t * dec) * amp
    strike = _bp(rng.standard_normal(n), 900, 6500) * np.exp(-t * 55.0) * 0.8
    save("pipe_clang.ogg", clang + strike, db=-2.5, fi_ms=1.5, fo_ms=90.0)

    # 5. pickup_item.ogg (0.32s): tactile rustle + soft warm dual wooden-brass note
    n = int(0.32 * SR_TARGET)
    t = np.arange(n, dtype=np.float32) / SR_TARGET
    rustle = _bp(rng.standard_normal(n), 1200, 5200) * np.exp(-t * 28.0) * 0.35
    d1 = np.maximum(0.0, t - 0.01)
    d2 = np.maximum(0.0, t - 0.075)
    c1 = np.sin(2 * np.pi * 587.3 * d1) * np.exp(-d1 * 18.0) * (t >= 0.01) * 0.45
    c2 = np.sin(2 * np.pi * 880.0 * d2) * np.exp(-d2 * 14.0) * (t >= 0.075) * 0.50
    save("pickup_item.ogg", rustle + c1 + c2, db=-4.0, fi_ms=2.0, fo_ms=50.0)

    # 6. weapon_draw.ogg (0.36s): quick grip scrape + solid latch click
    n = int(0.36 * SR_TARGET)
    t = np.arange(n, dtype=np.float32) / SR_TARGET
    scrape = _bp(rng.standard_normal(n), 600, 4200) * (np.maximum(0.0, np.sin(np.pi * np.clip(t / 0.22, 0.0, 1.0))) ** 1.4) * 0.55
    dl = np.maximum(0.0, t - 0.16)
    latch = (
        np.sin(2 * np.pi * 640 * dl) * 0.45 + np.sin(2 * np.pi * 1520 * dl) * 0.28
    ) * np.exp(-dl * 45.0) * (t >= 0.16)
    save("weapon_draw.ogg", scrape + latch, db=-3.5, fi_ms=3.0, fo_ms=55.0)

    # 7. ui_click.ogg (0.09s): gentle muted teak/bamboo tick
    n = int(0.09 * SR_TARGET)
    t = np.arange(n, dtype=np.float32) / SR_TARGET
    tick = (
        np.sin(2 * np.pi * 920 * t) * np.exp(-t * 95.0) * 0.55
        + _bp(rng.standard_normal(n), 1500, 4800) * np.exp(-t * 140.0) * 0.35
    )
    save("ui_click.ogg", tick, db=-6.0, fi_ms=1.0, fo_ms=18.0)

    # 8. ward_chime.ogg (1.65s): sacred Thai brass bowl / temple hand-chime
    n = int(1.65 * SR_TARGET)
    t = np.arange(n, dtype=np.float32) / SR_TARGET
    chime = np.zeros(n, dtype=np.float32)
    for freq, amp, dec in [(528, 0.60, 2.2), (1056.8, 0.32, 3.0), (1446, 0.22, 3.8), (2114, 0.12, 5.0)]:
        beat = 1.0 + 0.08 * np.sin(2 * np.pi * 3.1 * t)
        chime += np.sin(2 * np.pi * freq * t) * beat * np.exp(-t * dec) * amp
    tap = _bp(rng.standard_normal(n), 1800, 5800) * np.exp(-t * 110.0) * 0.22
    save("ward_chime.ogg", chime * (1.0 - np.exp(-t * 180.0)) + tap, db=-3.5, fi_ms=2.0, fo_ms=200.0)


def main() -> None:
    print("[remaster_sfx] Remastering existing assets/audio/*.ogg...")
    remaster_existing()
    print("[remaster_sfx] Generating 8 new 48 kHz mono foley SFX...")
    generate_new_foley()
    print("[remaster_sfx] Done.")


if __name__ == "__main__":
    main()
