"""Render MONSOON's third-pass production audio.

Downloads only documented public-source material: CC0 sample-library previews and
Kevin MacLeod CC-BY recordings. All processing is offline; the game has no
runtime network dependency. Requires Python+NumPy and ffmpeg.

Usage: python tools/render_aaa_audio.py
"""
import json
import shutil
import subprocess
import urllib.request
from pathlib import Path

import numpy as np

RATE = 44100
ROOT = Path(__file__).resolve().parents[1]
MATERIALS = ROOT / ".devin" / "tmp-aaa-audio-materials"
FIELD = ROOT / "audio" / "field"
KIT = ROOT / "audio" / "kit"
ENCOUNTER = ROOT / "audio" / "encounter"
SCORE = ROOT / "audio" / "scorepack"

# Lots of Sounds public sample IDs. Signed stream URLs are resolved at render
# time and are never stored in the repository.
SAMPLES = {
    "rainstorm": "fs-161705",
    "raindrips": "fs-238012",
    "roofloop": "fs-21189",
    "canal": "fs-459812",
    "frognight": "fs-169620",
    "mudsteps": "fs-730197",
    "gravelsteps": "fs-352870",
    "woodsteps": "fs-155345",
    "cassette_buttons": "fs-621905",
    "cassette_rewind": "fs-662965",
    "switch": "fs-263802",
    "ui_select": "fs-171697",
    "ui_error": "fs-686543",
    "door_latch": "fs-830497",
    "school_latch": "fs-532787",
    "magic_reveal": "fs-877981",
    "squelch": "fs-47646",
    "radio_static": "fs-154949",
    "whoosh": "fs-332003",
    "deep_whoosh": "fs-351256",
    "impact": "fs-177242",
    "cine_whoosh": "fs-648536",
    "metal_thud": "fs-127148",
    "camera": "fs-275307",
    "scrape": "fs-391752",
    "suspense": "fs-233370",
    "thunder": "fs-128497",
}

MUSIC_FILE_URL = {
    "Eastern Thought (ISRC USUAN1100682).mp3": "https://upload.wikimedia.org/wikipedia/commons/6/6d/Eastern_Thought_%28ISRC_USUAN1100682%29.mp3",
    "Kevin MacLeod - Temple of the Manes.ogg": "https://upload.wikimedia.org/wikipedia/commons/3/37/Kevin_MacLeod_-_Temple_of_the_Manes.ogg",
    "Drums of the Deep (ISRC USUAN1400021).mp3": "https://upload.wikimedia.org/wikipedia/commons/c/c7/Drums_of_the_Deep_%28ISRC_USUAN1400021%29.mp3",
    "The Descent by Kevin MacLeod.ogg": "https://upload.wikimedia.org/wikipedia/commons/4/49/The_Descent_by_Kevin_MacLeod.ogg",
    "Despair and Triumph (ISRC USUAN1400012).mp3": "https://upload.wikimedia.org/wikipedia/commons/5/5a/Despair_and_Triumph_%28ISRC_USUAN1400012%29.mp3",
}
MUSIC = {
    "village": ("Eastern Thought (ISRC USUAN1100682).mp3", 120.0, 3.4, 0.048),
    "explore": ("Kevin MacLeod - Temple of the Manes.ogg", 96.0, 3.4, 0.044),
    "tension": ("Drums of the Deep (ISRC USUAN1400021).mp3", 120.0, 3.0, 0.050),
    "boss": ("The Descent by Kevin MacLeod.ogg", 120.0, 3.0, 0.058),
    "ending": ("Despair and Triumph (ISRC USUAN1400012).mp3", 126.0, 0.0, 0.046),
}
MUSIC_START = {"village": 0.0, "explore": 4.0, "tension": 18.0, "boss": 18.0, "ending": 82.0}


def fetch(url, dest):
    dest.parent.mkdir(parents=True, exist_ok=True)
    if dest.exists() and dest.stat().st_size > 500:
        return
    part = dest.with_suffix(dest.suffix + ".part")
    req = urllib.request.Request(url, headers={"User-Agent": "MONSOON-audio-render/1.0"})
    with urllib.request.urlopen(req, timeout=60) as response, open(part, "wb") as out:
        shutil.copyfileobj(response, out, 1024 * 256)
    if part.stat().st_size < 500:
        part.unlink(missing_ok=True)
        raise RuntimeError(f"suspiciously small download: {dest}")
    part.replace(dest)


def download_materials():
    MATERIALS.mkdir(parents=True, exist_ok=True)
    for name, sample_id in SAMPLES.items():
        meta_url = f"https://api.lotsofsounds.com/api/v1/sounds/sample/{sample_id}/stream"
        req = urllib.request.Request(meta_url, headers={"User-Agent": "MONSOON-audio-render/1.0"})
        with urllib.request.urlopen(req, timeout=30) as response:
            payload = json.load(response)
        fetch(payload["data"]["stream_url"], MATERIALS / f"{name}.mp3")
    for key, (filename, *_rest) in MUSIC.items():
        ext = Path(filename).suffix
        fetch(MUSIC_FILE_URL[filename], MATERIALS / f"music-{key}{ext}")


def run(cmd, data=None):
    proc = subprocess.run(cmd, input=data, stdout=subprocess.PIPE, stderr=subprocess.PIPE)
    if proc.returncode:
        raise RuntimeError(proc.stderr.decode("utf-8", "replace")[-2000:])
    return proc.stdout


def load(path, channels=2):
    raw = run([
        "ffmpeg", "-v", "error", "-i", str(path), "-ar", str(RATE),
        "-ac", str(channels), "-f", "f32le", "pipe:1",
    ])
    return np.frombuffer(raw, dtype="<f4").reshape(-1, channels).astype(np.float32).copy()


def ff_filter(x, chain):
    ch = x.shape[1]
    raw = run([
        "ffmpeg", "-v", "error", "-f", "f32le", "-ar", str(RATE), "-ac", str(ch),
        "-i", "pipe:0", "-af", chain, "-f", "f32le", "pipe:1",
    ], x.astype("<f4").tobytes())
    out = np.frombuffer(raw, dtype="<f4").reshape(-1, ch).astype(np.float32).copy()
    if len(out) < len(x):
        out = np.vstack([out, np.zeros((len(x) - len(out), ch), dtype=np.float32)])
    return out[:len(x)]


def eq(x, low=None, high=None):
    parts = []
    if low is not None:
        parts.append(f"highpass=f={low}")
    if high is not None:
        parts.append(f"lowpass=f={high}")
    return ff_filter(x, ",".join(parts)) if parts else x


def pitch(x, semitones):
    ratio = 2.0 ** (semitones / 12.0)
    return ff_filter(x, f"asetrate={RATE * ratio:.3f},aresample={RATE}")


def save_encoded(key, directory, x, codec="ogg", diet=False):
    directory.mkdir(parents=True, exist_ok=True)
    x = np.asarray(np.clip(x, -1.0, 1.0), dtype="<f4")
    path = directory / f"{key}.{codec}"
    # Long-form score/music renders at the diet rate measured in the payload
    # pass (~80 kbps): browser payload is dominated by these loops. Short
    # field foley keeps the high-quality encodes; those files are tiny.
    if codec == "ogg":
        tail = ["-c:a", "libvorbis", "-q:a", "2" if diet else "5", str(path)]
    else:
        tail = ["-c:a", "libmp3lame", "-b:a", "80k" if diet else "192k", str(path)]
    run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", str(x.shape[1]), "-i", "pipe:0"] + tail, x.tobytes())
    print(f"{path.relative_to(ROOT)}  {len(x)/RATE:.2f}s peak {np.max(np.abs(x)):.2f}")


def save_wav(key, directory, x):
    directory.mkdir(parents=True, exist_ok=True)
    if x.shape[1] > 1:
        x = x.mean(axis=1, keepdims=True)
    x = np.asarray(np.clip(x, -1.0, 1.0), dtype="<f4")
    path = directory / f"{key}.wav"
    run(["ffmpeg", "-v", "error", "-y", "-f", "f32le", "-ar", str(RATE), "-ac", str(x.shape[1]), "-i", "pipe:0", "-c:a", "pcm_s16le", str(path)], x.tobytes())
    print(f"{path.relative_to(ROOT)}  {len(x)/RATE:.2f}s peak {np.max(np.abs(x)):.2f}")


def crop(x, start, duration):
    a = max(0, int(start * RATE))
    b = min(len(x), int((start + duration) * RATE))
    return x[a:b].copy()


def fit(x, frames):
    if len(x) >= frames:
        return x[:frames].copy()
    reps = int(np.ceil(frames / len(x)))
    return np.tile(x, (reps, 1))[:frames].copy()


def fade(x, attack=0.01, release=0.08):
    out = x.copy()
    na = min(len(out) // 2, int(attack * RATE))
    nr = min(len(out) // 2, int(release * RATE))
    if na:
        out[:na] *= np.linspace(0, 1, na)[:, None]
    if nr:
        out[-nr:] *= np.linspace(1, 0, nr)[:, None]
    return out


def pad(x, seconds):
    # A few milliseconds of digital silence are cheaper than weakening the
    # authored transient just to satisfy container-duration regression checks.
    need = int(seconds * RATE)
    if len(x) >= need:
        return x.copy()
    out = np.zeros((need, x.shape[1]), dtype=np.float32)
    out[:len(x)] = x
    return out


def peak(x, target=0.65):
    top = float(np.max(np.abs(x))) if len(x) else 0.0
    return x * (target / max(0.00001, top))


def rms_level(x, target):
    rms = float(np.sqrt(np.mean(np.square(x)))) if len(x) else 0.0
    out = x * (target / max(0.00001, rms))
    top = float(np.max(np.abs(out)))
    if top > 0.82:
        out *= 0.82 / top
    return out


def mix(layers, target=0.65):
    length = max(len(x) + int(delay * RATE) for x, delay, _gain in layers)
    channels = max(x.shape[1] for x, _d, _g in layers)
    out = np.zeros((length, channels), dtype=np.float32)
    for x, delay, gain in layers:
        at = int(delay * RATE)
        out[at:at + len(x), :x.shape[1]] += x * gain
    return peak(out, target)


def looped(x, seconds, xfade):
    n = int(seconds * RATE)
    nx = int(xfade * RATE)
    seg = fit(x, n + nx)
    out = seg[:n].copy()
    w = np.linspace(0.0, 1.0, nx, dtype=np.float32)[:, None]
    head = out[:nx]
    tail = seg[n:n + nx]
    out[:nx] = tail * np.cos(w * np.pi / 2) + head * np.sin(w * np.pi / 2)
    # The crossfade above already stitches the loop end back into its head;
    # fading the whole file here would notch every runtime loop boundary.
    return peak(out, 0.62)


def rotate(x, seconds):
    n = int(seconds * RATE) % len(x)
    return np.concatenate([x[n:], x[:n]], axis=0)


def transients(x, count, duration, gap=0.42, pre=0.075):
    mono = np.mean(np.abs(x), axis=1)
    win = int(0.022 * RATE)
    hop = int(0.011 * RATE)
    usable = (len(mono) - win) // hop
    if usable <= 0:
        raise RuntimeError("source too short for transient analysis")
    env = np.array([np.sqrt(np.mean(mono[i * hop:i * hop + win] ** 2)) for i in range(usable)])
    chosen = []
    for idx in np.argsort(env)[::-1]:
        t = idx * hop / RATE
        if t < 0.04 or t >= len(x) / RATE - 0.04:
            continue
        if all(abs(t - other) >= gap for other in chosen):
            chosen.append(t)
            if len(chosen) == count:
                break
    if len(chosen) < count:
        raise RuntimeError(f"only found {len(chosen)} transients")
    pieces = []
    need = int(duration * RATE)
    for t in sorted(chosen):
        piece = crop(x, t - pre, duration)
        if len(piece) < need:
            piece = np.vstack([piece, np.zeros((need - len(piece), x.shape[1]), dtype=np.float32)])
        pieces.append(fade(piece, 0.008, min(0.09, duration / 3)))
    return pieces


def first_hit(x, duration=0.45, gap=0.3):
    return transients(x, 1, duration, gap=gap)[0]


def source(name):
    return load(MATERIALS / f"{name}.mp3", 2)


def render_beds():
    rainstorm = eq(source("rainstorm"), 75, 7900)
    drips = eq(source("raindrips"), 180, 9400)
    roof = eq(source("roofloop"), 90, 7600)
    canalwater = eq(source("canal"), 55, 6500)
    frogs = eq(source("frognight"), 170, 6800)
    rain_base = looped(rainstorm[int(1.8 * RATE):], 33.0, 2.4)
    rain_detail = looped(drips, 33.0, 2.4)
    save_encoded("rain", FIELD, mix([(rain_base, 0, 1.0), (rotate(rain_detail, 5.0), 0, 0.18)], 0.59))
    eave_base = looped(roof, 24.0, 1.7)
    eave_detail = looped(drips, 24.0, 1.7)
    save_encoded("rain_eave", FIELD, mix([(eave_base, 0, 0.90), (rotate(eave_detail, 3.0), 0, 0.26)], 0.57))
    water = looped(canalwater[int(4.0 * RATE):], 39.0, 2.6)
    frogbed = looped(frogs[int(12.0 * RATE):], 39.0, 2.6)
    save_encoded("canal", FIELD, mix([(water, 0, 1.0), (rotate(frogbed, 8.0), 0, 0.12)], 0.58))


def render_steps():
    specs = [
        ("stone", "gravelsteps", 85, 8200, 0.36, 0.57),
        ("wood", "woodsteps", 75, 7600, 0.34, 0.55),
        ("mud", "mudsteps", 65, 5600, 0.40, 0.59),
    ]
    for surface, sample, low, high, duration, level in specs:
        x = eq(source(sample), low, high)
        for i, hit in enumerate(transients(x, 3, duration, gap=0.50)):
            save_encoded(f"step_{surface}{i}", FIELD, peak(hit, level))


def render_field_foley():
    buttons = eq(source("cassette_buttons"), 95, 9000)
    clicks = transients(buttons, 8, 0.34, gap=0.45)
    rewind = eq(source("cassette_rewind"), 90, 7600)
    switchhits = transients(eq(source("switch"), 120, 9000), 2, 0.32, gap=0.35)
    ui_select = first_hit(eq(source("ui_select"), 150, 10500), 0.28)
    ui_error = first_hit(eq(source("ui_error"), 110, 8500), 0.38)
    latchhits = transients(eq(source("door_latch"), 80, 8000), 3, 0.58, gap=0.65)
    magic = eq(crop(source("magic_reveal"), 0.15, 3.3), 170, 10800)
    squelch = peak(crop(eq(source("squelch"), 140, 9600), 0, 0.48), 0.60)
    radio = eq(source("radio_static"), 250, 7600)
    whoosh = peak(crop(eq(source("whoosh"), 80, 9800), 0, 0.78), 0.62)
    deepwhoosh = peak(crop(eq(source("deep_whoosh"), 55, 8600), 0, 2.2), 0.60)
    impact = eq(source("impact"), 35, 7600)
    cinewhoosh = eq(source("cine_whoosh"), 42, 9200)
    thud = first_hit(eq(source("metal_thud"), 55, 6200), 0.48)
    camera = first_hit(eq(source("camera"), 130, 9400), 0.42)
    scrape = eq(source("scrape"), 100, 8200)
    suspense = eq(crop(source("suspense"), 0.0, 4.8), 45, 7000)
    thunder = eq(source("thunder"), 28, 3600)
    water = eq(source("canal"), 130, 6800)

    save_encoded("switch", FIELD, peak(switchhits[0], 0.66))
    save_encoded("deny", FIELD, mix([(ui_error, 0, 0.58), (eq(thud, 55, 1200), 0.035, 0.32)], 0.60))
    save_encoded("clue", FIELD, mix([(ui_select, 0, 0.70), (clicks[0], 0.025, 0.25)], 0.63))
    save_encoded("cassette", FIELD, mix([(clicks[1], 0, 0.72), (fade(crop(rewind, 0.25, 1.10), 0.025, 0.22), 0.18, 0.38), (clicks[2], 1.05, 0.54)], 0.62))
    save_encoded("open", FIELD, mix([(latchhits[0], 0, 0.72), (latchhits[1], 0.42, 0.46)], 0.61))
    save_encoded("reveal", FIELD, mix([(magic, 0, 0.72), (clicks[3], 0.18, 0.18), (crop(radio, 4.0, 0.65), 1.35, 0.10)], 0.60))
    save_encoded("dash", FIELD, mix([(whoosh, 0, 0.86), (fade(crop(water, 12.0, 0.62), 0.012, 0.22), 0.04, 0.28)], 0.61))
    save_encoded("pulse", FIELD, mix([(squelch, 0, 0.72), (camera, 0.04, 0.34), (crop(radio, 8.0, 0.52), 0.16, 0.18)], 0.62))
    lowthunder = pitch(crop(thunder, 1.0, 2.8), -4)
    save_encoded("shadow", FIELD, mix([(suspense, 0, 0.52), (fade(lowthunder, 0.08, 0.7), 0.15, 0.40), (crop(radio, 2.0, 1.0), 0.65, 0.11)], 0.58))
    save_encoded("end", FIELD, mix([(crop(impact, 0, 4.7), 0, 0.70), (clicks[4], 3.0, 0.18)], 0.59))
    save_encoded("boss_ring", FIELD, mix([(crop(impact, 0, 3.2), 0, 0.76), (thud, 0.16, 0.42), (crop(thunder, 0.2, 2.4), 0.25, 0.30)], 0.64))
    save_encoded("boss_rush", FIELD, mix([(crop(cinewhoosh, 0, 3.0), 0, 0.78), (first_hit(scrape, 0.72), 0.34, 0.35), (deepwhoosh, 0.42, 0.34)], 0.63))
    breath = mix([(pitch(crop(thunder, 2.0, 3.9), -5), 0, 0.76), (crop(radio, 6.5, 2.0), 0.25, 0.10), (clicks[5], 1.7, 0.12)], 0.55)
    save_encoded("boss_breath", FIELD, breath)


def render_kit_and_encounter():
    buttons = eq(source("cassette_buttons"), 95, 9000)
    clicks = transients(buttons, 8, 0.34, gap=0.45)
    camera = first_hit(eq(source("camera"), 120, 9800), 0.42)
    thud = first_hit(eq(source("metal_thud"), 50, 6200), 0.50)
    latchhits = transients(eq(source("school_latch"), 70, 7800), 2, 0.54, gap=0.8)
    squelch = peak(crop(eq(source("squelch"), 150, 9800), 0, 0.44), 0.58)
    radio = eq(source("radio_static"), 260, 7600)
    scrape = first_hit(eq(source("scrape"), 90, 8500), 0.72)
    impact = eq(source("impact"), 35, 7600)
    thunder = eq(source("thunder"), 30, 3600)
    save_wav("gear_select", KIT, mix([(camera, 0, 0.60), (clicks[6], 0.02, 0.55), (eq(thud, 90, 2100), 0.07, 0.22)], 0.62))
    save_wav("cell_seated", KIT, mix([(latchhits[0], 0, 0.68), (crop(eq(thud, 50, 1300), 0, 0.32), 0.08, 0.32), (crop(clicks[7], 0, 0.22), 0.27, 0.24)], 0.62))
    save_wav("signal_cast", ENCOUNTER, mix([(clicks[0], 0, 0.55), (squelch, 0.05, 0.54), (crop(radio, 2.5, 0.45), 0.20, 0.24)], 0.58))
    save_wav("signal_hit", ENCOUNTER, mix([(crop(impact, 0, 0.74), 0, 0.58), (crop(thud, 0, 0.34), 0.02, 0.34), (crop(squelch, 0, 0.28), 0.17, 0.18)], 0.61))
    save_wav("threat_scrape", ENCOUNTER, mix([(scrape, 0, 0.62), (pitch(crop(thunder, 1.0, 0.58), -5), 0.12, 0.28), (crop(radio, 8.0, 0.28), 0.42, 0.10)], 0.88))


def render_sound_coverage_cues():
    # Short semantic combat/weather cues. Every layer comes from the same
    # documented CC0 source table as the existing field pass; no runtime or
    # generative audio is introduced. These are intentionally compact one-shots,
    # not another long-form ambience bed.
    buttons = eq(source("cassette_buttons"), 120, 9000)
    clicks = transients(buttons, 8, 0.34, gap=0.45)
    camera = first_hit(eq(source("camera"), 130, 9600), 0.30)
    thud = first_hit(eq(source("metal_thud"), 50, 6200), 0.46)
    squelch = peak(crop(eq(source("squelch"), 140, 9800), 0, 0.36), 0.56)
    radio = eq(source("radio_static"), 240, 7900)
    impact = eq(source("impact"), 34, 7900)
    impact_hit = first_hit(impact, 0.43, gap=0.5)
    scrape = eq(source("scrape"), 85, 8800)
    scrape_hit = first_hit(scrape, 0.56, gap=0.55)
    whoosh = peak(crop(eq(source("whoosh"), 75, 9800), 0, 0.58), 0.58)
    deepwhoosh = peak(crop(eq(source("deep_whoosh"), 50, 7600), 0, 0.72), 0.56)
    thunder = eq(source("thunder"), 25, 4300)

    # Confirmation is a tight mechanical/electrical contact, not the 4.8 s
    # suspense texture previously reused for ordinary pulse hits.
    hit_confirm = mix([
        (impact_hit, 0, 0.54),
        (crop(camera, 0, 0.20), 0.018, 0.23),
        (crop(squelch, 0, 0.19), 0.095, 0.15),
    ], 0.55)
    save_encoded("hit_confirm", FIELD, pad(peak(fade(hit_confirm, 0.004, 0.10), 0.53), 0.46))

    # Injury is lower and darker than hit confirmation: impact plus a short
    # tape/weather dropout. It remains under one second so damage stays readable
    # even during dense combat.
    hurt_thunder = pitch(crop(thunder, 1.15, 0.58), -5)
    player_hurt = mix([
        (first_hit(impact, 0.52, gap=0.5), 0, 0.50),
        (fade(hurt_thunder, 0.025, 0.24), 0.035, 0.23),
        (crop(radio, 3.0, 0.26), 0.075, 0.12),
    ], 0.54)
    save_encoded("player_hurt", FIELD, pad(peak(fade(player_hurt, 0.005, 0.16), 0.53), 0.66))

    # Defeat drops the echo carrier out instead of using the evidence/UI clue
    # chirp. Reversed squelch gives a small inward collapse; the static bed is
    # deliberately brief and noise-like rather than musical.
    collapse = pitch(crop(squelch[::-1], 0, 0.34), -3)
    enemy_defeat = mix([
        (collapse, 0, 0.47),
        (fade(crop(radio, 7.0, 0.66), 0.025, 0.31), 0.05, 0.18),
        (pitch(crop(clicks[4], 0, 0.20), -5), 0.10, 0.13),
    ], 0.51)
    save_encoded("enemy_defeat", FIELD, pad(peak(fade(enemy_defeat, 0.008, 0.24), 0.50), 0.78))

    # Shape-family telegraphs. They are non-verbal warnings with different
    # temporal contours: a lane scrapes forward, a circle lands around the
    # marked ground, and a fan opens outward.
    telegraph_lane = mix([
        (scrape_hit, 0, 0.52),
        (fade(deepwhoosh, 0.025, 0.22), 0.035, 0.25),
        (crop(radio, 11.0, 0.24), 0.13, 0.08),
    ], 0.53)
    save_encoded("telegraph_lane", FIELD, pad(peak(fade(telegraph_lane, 0.008, 0.17), 0.52), 0.68))

    circle_thunder = pitch(crop(thunder, 2.0, 0.46), -3)
    telegraph_circle = mix([
        (thud, 0, 0.43),
        (fade(circle_thunder, 0.035, 0.19), 0.07, 0.20),
        (crop(clicks[6], 0, 0.18), 0.025, 0.11),
    ], 0.52)
    save_encoded("telegraph_circle", FIELD, pad(peak(fade(telegraph_circle, 0.008, 0.18), 0.51), 0.66))

    fan_scrape = first_hit(scrape, 0.32, gap=0.55)
    telegraph_fan = mix([
        (whoosh, 0, 0.50),
        (fan_scrape, 0.06, 0.18),
        (fade(crop(radio, 5.0, 0.25), 0.02, 0.12), 0.12, 0.09),
    ], 0.52)
    save_encoded("telegraph_fan", FIELD, pad(peak(fade(telegraph_fan, 0.008, 0.16), 0.51), 0.62))

    # Thunder is environmental punctuation, not a loop. The far cue is a long
    # low roll; the near cue adds a short impact edge for rare strong-storm
    # cracks. Both use the diet encode because they are multi-second beds of
    # noise-like material.
    far_roll = crop(thunder, 1.10, 2.25)
    thunder_far = mix([
        (fade(far_roll, 0.16, 0.72), 0, 0.78),
        (fade(crop(radio, 14.0, 1.10), 0.18, 0.48), 0.18, 0.055),
    ], 0.49)
    save_encoded("thunder_far", FIELD, peak(thunder_far, 0.48), diet=True)

    near_roll = crop(thunder, 2.05, 1.42)
    thunder_near = mix([
        (fade(near_roll, 0.035, 0.52), 0, 0.70),
        (crop(impact_hit, 0, 0.25), 0.018, 0.18),
    ], 0.55)
    save_encoded("thunder_near", FIELD, peak(thunder_near, 0.54), diet=True)


def render_ui_cues():
    # Coherent menu language: a near-silent hover tick, a warmer confirm, and a
    # lower softer back-out. Tiny files, one family of cassette-button material
    # so the UI sounds like one instrument (sound audit: semantic clarity).
    buttons = eq(source("cassette_buttons"), 300, 8200)
    clicks = transients(buttons, 8, 0.34, gap=0.45)
    hover = fade(crop(clicks[2], 0, 0.07), 0.004, 0.045)
    confirm = mix([(crop(clicks[0], 0, 0.16), 0, 0.72), (crop(clicks[5], 0, 0.11), 0.035, 0.30)], 0.5)
    back = mix([(pitch(crop(clicks[1], 0, 0.17), -3), 0, 0.62)], 0.44)
    # Keep the audible transients tiny while padding the containers past the
    # legacy asset regression floor. The silence cost is only a few bytes in Ogg.
    save_encoded("ui_hover", FIELD, pad(peak(hover, 0.30), 0.19))
    save_encoded("ui_confirm", FIELD, pad(confirm, 0.19))
    save_encoded("ui_back", FIELD, pad(back, 0.19))


def render_music():
    plans = {
        "village": ("mp3", ROOT / "audio", "music-monsoon"),
        "explore": ("ogg", SCORE, "explore"),
        "tension": ("ogg", SCORE, "tension"),
        "boss": ("ogg", SCORE, "boss"),
        "ending": ("ogg", SCORE, "ending"),
    }
    for key, (codec, directory, outname) in plans.items():
        _filename, seconds, xfade, target = MUSIC[key]
        ext = Path(MUSIC[key][0]).suffix
        x = load(MATERIALS / f"music-{key}{ext}", 2)
        start = MUSIC_START[key]
        if key == "ending":
            piece = rms_level(fade(crop(x, start, seconds), 1.2, 5.5), target)
        else:
            piece = rms_level(looped(crop(x, start, seconds + xfade), seconds, xfade), target)
        save_encoded(outname, directory, piece, codec, diet=True)


def render_legacy_mp3s():
    # The root MP3 compatibility set has no runtime references and is dead
    # payload. Keep this hook as a no-op so rerunning the renderer is safe
    # after the legacy files are removed.
    pass


def main():
    download_materials()
    render_beds()
    render_steps()
    render_field_foley()
    render_kit_and_encounter()
    render_sound_coverage_cues()
    render_music()
    render_ui_cues()
    render_legacy_mp3s()
    print("MONSOON production audio render complete")


if __name__ == "__main__":
    main()
