"""Broadcast-grade DSP mastering chain for MONSOON Voice Studio.

Stages:
1. Decode & beat-stitch raw Edge-TTS MP3 segment(s) at 48 kHz mono float32
2. Praat vocal-tract formant & expressive pitch-range sculpting (parselmouth)
3. Character tone EQ, gentle warm grit, and dialogue compression (pedalboard)
4. Diegetic channel FX: radio | tape | ghost | inner | whisper | clean
5. Broadcast mastering: 2-pass ITU-R BS.1770 loudnorm (-16.0 / -17.2 LUFS)
   with safe active-RMS + limiter fallback for short clips (< 0.90 s)
6. Atomic encode to 48 kHz mono Ogg Vorbis (-q:a 5)
"""
from __future__ import annotations

import hashlib
import json
import math
import os
import re
import subprocess
import tempfile
from pathlib import Path

import numpy as np
import parselmouth
import soundfile as sf
from pedalboard import (
    Compressor,
    Distortion,
    HighpassFilter,
    HighShelfFilter,
    Limiter,
    LowpassFilter,
    LowShelfFilter,
    PeakFilter,
    Pedalboard,
    Reverb,
)
from scipy import signal

from cast_profiles import VoiceProfile
from emotion_director import Direction

SR = 48000
_JSON_RE = re.compile(r"\{[^{}]*\"input_i\"[^{}]*\}", re.DOTALL)


def _db_to_lin(db: float) -> float:
    return 10.0 ** (db / 20.0)


def _active_rms(x: np.ndarray, sr: int = SR, floor_db: float = -45.0) -> float:
    if len(x) == 0:
        return 0.0
    frame = max(1, int(0.020 * sr))
    n = len(x) // frame
    if n < 1:
        return float(np.sqrt(np.mean(x * x) + 1e-12))
    frames = x[: n * frame].reshape(n, frame)
    rms_f = np.sqrt(np.mean(frames * frames, axis=1) + 1e-12)
    thresh = _db_to_lin(floor_db)
    active = rms_f[rms_f > thresh]
    if len(active) == 0:
        return float(np.sqrt(np.mean(x * x) + 1e-12))
    return float(np.sqrt(np.mean(active * active)))


def _trim_silence(x: np.ndarray, sr: int = SR, thresh_db: float = -48.0, keep_ms: float = 25.0) -> np.ndarray:
    if len(x) == 0:
        return x
    thresh = _db_to_lin(thresh_db)
    idx = np.where(np.abs(x) > thresh)[0]
    if len(idx) == 0:
        return x
    pad = int(keep_ms * 0.001 * sr)
    s = max(0, int(idx[0]) - pad)
    e = min(len(x), int(idx[-1]) + pad + 1)
    return x[s:e].copy()


def _apply_fades(x: np.ndarray, sr: int = SR, fade_in_ms: float = 14.0, fade_out_ms: float = 14.0) -> np.ndarray:
    y = x.copy()
    fi = min(len(y) // 2, int(fade_in_ms * 0.001 * sr))
    fo = min(len(y) // 2, int(fade_out_ms * 0.001 * sr))
    if fi > 1:
        y[:fi] *= (0.5 * (1.0 - np.cos(np.linspace(0.0, math.pi, fi, dtype=np.float32)))).astype(np.float32)
    if fo > 1:
        y[-fo:] *= (0.5 * (1.0 + np.cos(np.linspace(0.0, math.pi, fo, dtype=np.float32)))).astype(np.float32)
    return y


def decode_mp3_to_f32(mp3_path: str | Path, atempo: float = 1.0) -> np.ndarray:
    cmd = ["ffmpeg", "-v", "error", "-i", str(mp3_path)]
    if abs(atempo - 1.0) > 0.01:
        at = max(0.5, min(2.0, float(atempo)))
        cmd += ["-af", f"atempo={at:.3f}"]
    cmd += ["-f", "f32le", "-ac", "1", "-ar", str(SR), "-"]
    proc = subprocess.run(cmd, capture_output=True, check=True)
    if not proc.stdout:
        return np.zeros(0, dtype=np.float32)
    arr = np.frombuffer(proc.stdout, dtype=np.float32).copy()
    return np.nan_to_num(arr, nan=0.0, posinf=0.0, neginf=0.0)


def stitch_segments(mp3_paths: list[Path], pauses_ms: tuple[int, ...], pre_pause_ms: int = 0, atempo: float = 1.0) -> np.ndarray:
    chunks: list[np.ndarray] = []
    if pre_pause_ms > 0:
        chunks.append(np.zeros(int(pre_pause_ms * 0.001 * SR), dtype=np.float32))
    for i, p in enumerate(mp3_paths):
        seg = decode_mp3_to_f32(p, atempo=atempo)
        seg = _trim_silence(seg, SR, thresh_db=-48.0, keep_ms=22.0)
        if len(seg) == 0:
            continue
        seg = _apply_fades(seg, SR, fade_in_ms=10.0, fade_out_ms=12.0)
        chunks.append(seg)
        if i < len(pauses_ms):
            chunks.append(np.zeros(int(pauses_ms[i] * 0.001 * SR), dtype=np.float32))
    if not chunks:
        return np.zeros(0, dtype=np.float32)
    return np.concatenate(chunks)


def _measure_f0(audio: np.ndarray, sr: int = SR) -> tuple[float, float]:
    """Return (median_f0_hz, iqr_f0_hz) across voiced frames."""
    if len(audio) < int(0.18 * sr):
        return 0.0, 0.0
    try:
        snd = parselmouth.Sound(audio.astype(np.float64), sr)
        pitch = snd.to_pitch_ac(time_step=0.01, pitch_floor=65.0, pitch_ceiling=550.0)
        vals = pitch.selected_array["frequency"]
        voiced = vals[vals > 0.0]
        if len(voiced) < 4:
            return 0.0, 0.0
        med = float(np.median(voiced))
        q75, q25 = np.percentile(voiced, [75, 25])
        return med, float(q75 - q25)
    except Exception:
        return 0.0, 0.0


def praat_sculpt(audio: np.ndarray, formant_ratio: float, pitch_mul: float, pitch_range: float) -> np.ndarray:
    if len(audio) < int(0.30 * SR):
        return audio
    if abs(formant_ratio - 1.0) < 0.005 and abs(pitch_mul - 1.0) < 0.005 and abs(pitch_range - 1.0) < 0.02:
        return audio
    try:
        snd = parselmouth.Sound(audio.astype(np.float64), SR)
        pitch = snd.to_pitch_ac(time_step=0.01, pitch_floor=65.0, pitch_ceiling=550.0)
        vals = pitch.selected_array["frequency"]
        voiced = vals[vals > 0.0]
        if len(voiced) < 5:
            return audio
        median = float(np.median(voiced))
        if median <= 50.0 or not math.isfinite(median):
            return audio
        formant_ratio = max(0.92, min(1.15, float(formant_ratio)))
        pitch_range = max(0.88, min(1.18, float(pitch_range)))
        target_f0 = max(65.0, min(420.0, median * pitch_mul))
        changed = parselmouth.praat.call(
            snd, "Change gender", 65.0, 550.0, formant_ratio, float(target_f0), pitch_range, 1.0
        )
        out = changed.values[0].astype(np.float32)
        out = np.nan_to_num(out, nan=0.0, posinf=0.0, neginf=0.0)
        if len(out) < int(0.15 * SR):
            return audio
        # Normalize intermediate peak to -6 dBFS so downstream dynamics behave consistently
        pk = float(np.max(np.abs(out)))
        if pk > 1e-4:
            out *= _db_to_lin(-6.0) / pk
        return out
    except Exception:
        return audio


def _bandpass_noise(n: int, lo_hz: float, hi_hz: float, rng: np.random.Generator) -> np.ndarray:
    white = rng.standard_normal(n).astype(np.float32)
    sos = signal.butter(4, [lo_hz / (SR * 0.5), hi_hz / (SR * 0.5)], btype="band", output="sos")
    filt = signal.sosfilt(sos, white).astype(np.float32)
    rms = float(np.sqrt(np.mean(filt * filt) + 1e-12))
    return filt / max(rms, 1e-6)


def _pink_noise(n: int, rng: np.random.Generator) -> np.ndarray:
    white = rng.standard_normal(n)
    spec = np.fft.rfft(white)
    freqs = np.fft.rfftfreq(n, 1.0 / SR)
    scale = 1.0 / np.maximum(np.sqrt(freqs), 1.0)
    scale[0] = 0.0
    pink = np.fft.irfft(spec * scale, n=n).astype(np.float32)
    rms = float(np.sqrt(np.mean(pink * pink) + 1e-12))
    return pink / max(rms, 1e-6)


def _run_pb(audio: np.ndarray, effects: list) -> np.ndarray:
    board = Pedalboard(effects)
    y = board(audio[np.newaxis, :].astype(np.float32), SR)
    return np.nan_to_num(y[0], nan=0.0, posinf=0.0, neginf=0.0)


def _character_eq(audio: np.ndarray, profile: VoiceProfile, direction: Direction) -> np.ndarray:
    effects = [
        HighpassFilter(cutoff_frequency_hz=75.0),
        LowShelfFilter(cutoff_frequency_hz=200.0, gain_db=profile.low_db),
        PeakFilter(cutoff_frequency_hz=profile.mid_hz, gain_db=profile.mid_db + direction.presence_boost, q=1.2),
        HighShelfFilter(cutoff_frequency_hz=5500.0, gain_db=profile.air_db),
    ]
    total_grit = profile.grit + direction.extra_grit
    if total_grit > 0.1:
        effects.append(Distortion(drive_db=min(6.0, total_grit)))
    effects.append(Compressor(threshold_db=-20.0, ratio=2.4, attack_ms=10.0, release_ms=95.0))
    return _run_pb(audio, effects)


def _resample_stretch(audio: np.ndarray, ratio: float) -> np.ndarray:
    """Gentle pitch/speed resample without external libs for ghost chorus."""
    n = len(audio)
    if n < 8:
        return audio
    idx = np.linspace(0.0, n - 1.0, max(8, int(n / ratio)), dtype=np.float64)
    y = np.interp(idx, np.arange(n, dtype=np.float64), audio).astype(np.float32)
    if len(y) >= n:
        return y[:n]
    out = np.zeros(n, dtype=np.float32)
    out[: len(y)] = y
    return out


def _channel_fx(audio: np.ndarray, channel: str, seed_key: str) -> np.ndarray:
    seed = int(hashlib.blake2b(seed_key.encode("utf-8"), digest_size=4).hexdigest(), 16)
    rng = np.random.default_rng(seed)

    if channel == "radio":
        y = _run_pb(audio, [
            HighpassFilter(cutoff_frequency_hz=360.0),
            LowpassFilter(cutoff_frequency_hz=3100.0),
            PeakFilter(cutoff_frequency_hz=1600.0, gain_db=4.0, q=1.1),
            Distortion(drive_db=6.0),
        ])
        rms = max(_active_rms(y), 1e-4)
        noise = _bandpass_noise(len(y), 450.0, 2900.0, rng) * (rms * _db_to_lin(-34.0))
        y = y + noise
        # Subtle 22 ms soft PTT squelch tail
        tail_n = int(0.022 * SR)
        sq = _bandpass_noise(tail_n, 900.0, 2800.0, rng) * (rms * _db_to_lin(-18.0))
        sq *= np.linspace(1.0, 0.0, tail_n, dtype=np.float32) ** 1.5
        return np.concatenate([y, sq])

    if channel == "tape":
        y = _run_pb(audio, [
            HighpassFilter(cutoff_frequency_hz=180.0),
            LowpassFilter(cutoff_frequency_hz=5600.0),
            Distortion(drive_db=3.2),
        ])
        # Subtle analog cassette wow drift (0.22% @ 1.3 Hz)
        n = len(y)
        t = np.arange(n, dtype=np.float64) / SR
        drift = np.cumsum(1.0 + 0.0022 * np.sin(2.0 * math.pi * 1.3 * t))
        drift = np.clip(drift - drift[0], 0.0, max(0.0, n - 1.0))
        y = np.interp(drift, np.arange(n, dtype=np.float64), y).astype(np.float32)
        rms = max(_active_rms(y), 1e-4)
        hiss = _pink_noise(n, rng) * (rms * _db_to_lin(-38.0))
        return y + hiss

    if channel == "ghost":
        # Eerie reverse-reverb pre-echo with 140 ms lead-in
        lead = int(0.140 * SR)
        padded = np.concatenate([np.zeros(lead, dtype=np.float32), audio])
        rev_in = padded[::-1].copy()
        rev_wet = _run_pb(rev_in, [
            Reverb(room_size=0.72, damping=0.45, wet_level=1.0, dry_level=0.0, width=0.6)
        ])
        pre_echo = rev_wet[::-1].copy() * _db_to_lin(-18.0)
        # Dual slight detuned ghost whispers
        lo = _resample_stretch(padded, 0.992) * _db_to_lin(-14.0)
        hi = _resample_stretch(padded, 1.006) * _db_to_lin(-14.0)
        blend = padded + pre_echo + lo + hi
        return _run_pb(blend, [
            HighpassFilter(cutoff_frequency_hz=150.0),
            PeakFilter(cutoff_frequency_hz=850.0, gain_db=3.0, q=1.4),
            Reverb(room_size=0.76, damping=0.45, wet_level=0.35, dry_level=0.78, width=0.7),
        ])

    if channel == "inner":
        return _run_pb(audio, [
            LowShelfFilter(cutoff_frequency_hz=180.0, gain_db=2.5),
            Reverb(room_size=0.44, damping=0.65, wet_level=0.16, dry_level=0.90, width=0.5),
        ])

    if channel == "whisper":
        return _run_pb(audio, [
            HighShelfFilter(cutoff_frequency_hz=6000.0, gain_db=2.5),
            PeakFilter(cutoff_frequency_hz=1800.0, gain_db=-2.0, q=1.0),
            Compressor(threshold_db=-24.0, ratio=2.8, attack_ms=6.0, release_ms=70.0),
        ])

    # Default clean studio space
    return _run_pb(audio, [
        Reverb(room_size=0.16, damping=0.80, wet_level=0.04, dry_level=0.98, width=0.25),
    ])


def _rms_limit_encode(audio: np.ndarray, target_rms_dbfs: float, out_path: Path) -> None:
    rms = _active_rms(audio, SR, floor_db=-45.0)
    y = audio.copy()
    if rms > 1e-6:
        gain = _db_to_lin(target_rms_dbfs) / rms
        gain = min(gain, _db_to_lin(24.0))
        y *= gain
    y = _run_pb(y, [Limiter(threshold_db=-2.2, release_ms=40.0)])
    # Hard safety ceiling at -2.0 dBFS pre-Vorbis so decoded peak stays <= -1.1 dBFS
    pk = float(np.max(np.abs(y))) if len(y) else 0.0
    ceil = _db_to_lin(-2.0)
    if pk > ceil:
        y *= ceil / pk
    tmp_ogg = out_path.with_suffix(".ogg.tmp")
    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tf:
        wav_path = Path(tf.name)
    try:
        sf.write(str(wav_path), y, SR, subtype="PCM_24")
        subprocess.run(
            [
                "ffmpeg", "-y", "-v", "error", "-i", str(wav_path),
                "-ar", "32000", "-ac", "1", "-c:a", "libvorbis", "-q:a", "2",
                "-f", "ogg", str(tmp_ogg),
            ],
            check=True,
        )
        os.replace(tmp_ogg, out_path)
    finally:
        if wav_path.exists():
            wav_path.unlink()
        if tmp_ogg.exists():
            tmp_ogg.unlink()


def _loudnorm_encode(audio: np.ndarray, target_lufs: float, short_rms_dbfs: float, out_path: Path) -> str:
    dur = len(audio) / float(SR)
    if dur < 0.90:
        _rms_limit_encode(audio, short_rms_dbfs, out_path)
        return "rms_short"

    with tempfile.NamedTemporaryFile(suffix=".wav", delete=False) as tf:
        wav_path = Path(tf.name)
    tmp_ogg = out_path.with_suffix(".ogg.tmp")
    try:
        # Pre-limit sharp radio/plosive transients so linear loudnorm hits target cleanly
        pre = _run_pb(audio, [Limiter(threshold_db=-4.0, release_ms=35.0)])
        sf.write(str(wav_path), pre, SR, subtype="PCM_24")

        p1 = subprocess.run(
            [
                "ffmpeg", "-hide_banner", "-i", str(wav_path),
                "-af", f"loudnorm=I={target_lufs:.1f}:TP=-2.0:LRA=11:print_format=json",
                "-f", "null", "-",
            ],
            capture_output=True, text=True,
        )
        m = _JSON_RE.search(p1.stderr)
        if not m:
            _rms_limit_encode(audio, short_rms_dbfs, out_path)
            return "rms_fallback_nojson"
        stats = json.loads(m.group(0))
        req_keys = ("input_i", "input_tp", "input_lra", "input_thresh", "target_offset")
        vals = {}
        for k in req_keys:
            try:
                v = float(stats[k])
            except Exception:
                _rms_limit_encode(audio, short_rms_dbfs, out_path)
                return "rms_fallback_parse"
            if not math.isfinite(v):
                _rms_limit_encode(audio, short_rms_dbfs, out_path)
                return "rms_fallback_inf"
            vals[k] = v

        # Apply exact 2-pass linear loudnorm + non-normalizing -2.0 dBFS safety limiter
        af = (
            f"loudnorm=I={target_lufs:.1f}:TP=-2.0:LRA=11:linear=true"
            f":measured_I={vals['input_i']:.2f}:measured_TP={vals['input_tp']:.2f}"
            f":measured_LRA={vals['input_lra']:.2f}:measured_thresh={vals['input_thresh']:.2f}"
            f":offset={vals['target_offset']:.2f},"
            f"alimiter=level=disabled:limit=0.7943:attack=3:release=40"
        )
        p2 = subprocess.run(
            [
                "ffmpeg", "-y", "-v", "error", "-i", str(wav_path),
                "-af", af,
                "-ar", "32000", "-ac", "1", "-c:a", "libvorbis", "-q:a", "2",
                "-f", "ogg", str(tmp_ogg),
            ],
            capture_output=True, text=True,
        )
        if p2.returncode != 0 or not tmp_ogg.exists() or tmp_ogg.stat().st_size < 1024:
            _rms_limit_encode(audio, short_rms_dbfs, out_path)
            return "rms_fallback_p2"

        # Verify decoded Vorbis active RMS & peak headroom; fallback if out of bounds
        chk, chk_sr = sf.read(str(tmp_ogg), dtype="float32")
        if chk.ndim > 1:
            chk = chk[:, 0]
        chk_rms_db = 20.0 * math.log10(max(_active_rms(chk, chk_sr), 1e-6))
        chk_pk_db = 20.0 * math.log10(max(float(np.max(np.abs(chk))) if len(chk) else 0.0, 1e-6))
        if chk_rms_db < -23.5 or chk_rms_db > -13.0 or chk_pk_db > -0.85:
            _rms_limit_encode(audio, short_rms_dbfs, out_path)
            return "rms_fallback_bounds"

        os.replace(tmp_ogg, out_path)
        return "loudnorm_2pass"
    finally:
        if wav_path.exists():
            wav_path.unlink()
        if tmp_ogg.exists():
            tmp_ogg.unlink()


def measure_ogg(ogg_path: Path) -> dict:
    cmd = ["ffmpeg", "-hide_banner", "-i", str(ogg_path), "-af", "ebur128=peak=true", "-f", "null", "-"]
    p = subprocess.run(cmd, capture_output=True, text=True)
    lufs = -70.0
    tp = -70.0
    for line in p.stderr.splitlines():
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
    data, sr = sf.read(str(ogg_path), dtype="float32")
    if data.ndim > 1:
        data = data[:, 0]
    dur = len(data) / float(sr) if sr else 0.0
    rms = _active_rms(data, sr)
    rms_db = 20.0 * math.log10(max(rms, 1e-6))
    peak = float(np.max(np.abs(data))) if len(data) else 0.0
    peak_db = 20.0 * math.log10(max(peak, 1e-6))
    f0_med, f0_iqr = _measure_f0(data, sr)
    return {
        "duration": round(dur, 3),
        "rms_dbfs": round(rms_db, 2),
        "peak_dbfs": round(peak_db, 2),
        "lufs": round(lufs, 2),
        "ebur_peak": round(tp, 2),
        "f0_med": round(f0_med, 1),
        "f0_iqr": round(f0_iqr, 1),
    }


def process_clip(
    mp3_paths: list[str],
    out_ogg: str,
    profile: VoiceProfile,
    direction: Direction,
    lang: str,
    line_id: str,
    atempo: float = 1.0,
) -> dict:
    """End-to-end DSP pipeline for one dialogue line."""
    out_path = Path(out_ogg)
    out_path.parent.mkdir(parents=True, exist_ok=True)
    audio = stitch_segments([Path(p) for p in mp3_paths], direction.pauses_ms, direction.pre_pause_ms, atempo=atempo)
    if len(audio) < int(0.08 * SR):
        raise RuntimeError(f"Empty decoded audio for {line_id} ({lang})")

    # Stage 1: Praat vocal-tract formant + pitch-range sculpting
    f_ratio = profile.formant if lang == "th" else profile.en_formant
    p_mul = profile.pitch_mul if lang == "th" else profile.en_pitch_mul
    audio = praat_sculpt(audio, f_ratio, p_mul, direction.pitch_range)

    # Stage 2: Character tone EQ + gentle grit + speech compression
    audio = _character_eq(audio, profile, direction)

    # Stage 3: Diegetic channel FX
    audio = _channel_fx(audio, direction.channel, f"{lang}:{line_id}")

    # Stage 4: Clean trim + fades + 50 ms head/tail padding
    audio = _trim_silence(audio, SR, thresh_db=-48.0, keep_ms=70.0)
    audio = _apply_fades(audio, SR, fade_in_ms=20.0, fade_out_ms=65.0)
    pad = np.zeros(int(0.050 * SR), dtype=np.float32)
    audio = np.concatenate([pad, audio, pad])

    # Safety floor for ultra-short utterances so Godot always gets >= 0.28 s
    min_n = int(0.28 * SR)
    if len(audio) < min_n:
        extra = np.zeros(min_n - len(audio), dtype=np.float32)
        audio = np.concatenate([audio, extra])

    mode = _loudnorm_encode(audio, direction.target_lufs, direction.short_rms_dbfs, out_path)
    if not out_path.exists() or out_path.stat().st_size < 512:
        raise RuntimeError(f"Output OGG missing or tiny for {line_id} ({lang})")
    return {"mode": mode, "out_ogg": str(out_path)}
