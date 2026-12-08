"""Offline MONSOON effects from two public CC0 previews and one project recording.

Usage: python tools/render_encounter_foley.py materials output
Materials: 104002.preview.mp3, 154949.preview.mp3, metal.recording.mp3.
Source links and CC0 per recording: docs/ENCOUNTER_AUDIO.md. Does not contact API.
"""
from pathlib import Path
import subprocess
import sys
import wave

import numpy as np
from scipy.signal import butter, sosfilt, resample_poly

RATE = 44100
SRC, OUT = (Path(s) for s in sys.argv[1:3])
OUT.mkdir(parents=True, exist_ok=True)


def load(name):
    pcm = subprocess.check_output([
        "ffmpeg", "-v", "error", "-i", str(SRC / name), "-ac", "1",
        "-ar", str(RATE), "-f", "f32le", "pipe:1",
    ])
    return np.frombuffer(pcm, dtype="<f4").astype(np.float64)


def shape(data, cut_lo, cut_hi, attack, tail):
    band = butter(2, [cut_lo, cut_hi], fs=RATE, btype="bandpass", output="sos")
    out = sosfilt(band, data)
    n_in, n_out = int(attack * RATE), int(tail * RATE)
    out[:n_in] *= np.linspace(0, 1, n_in)
    out[-n_out:] *= np.linspace(1, 0, n_out) ** 1.6
    return out / max(.00001, np.max(np.abs(out)))


def segment(sound, start, end):
    return sound[round(start * RATE):round(end * RATE)]


def blend(name, peak, *layers):
    size = max(len(part)+round(delay*RATE) for delay, _, part in layers)
    pcm = np.zeros(size)
    for offset, gain, part in layers:
        at = round(offset * RATE)
        pcm[at:at+len(part)] += gain*part
    pcm *= peak / max(.00001, np.max(np.abs(pcm)))
    with wave.open(str(OUT / (name + ".wav")), "wb") as wav:
        wav.setparams((1, 2, RATE, len(pcm), "NONE", "not compressed"))
        wav.writeframes((pcm * 32767).astype("<i2").tobytes())
    print(name, round(len(pcm)/RATE, 3), round(20*np.log10(peak), 2))


wood = load("104002.preview.mp3")
metal = load("metal.recording.mp3")
radio = load("154949.preview.mp3")
# Select active source transients without relying on offsets that differ between
# encoder versions: one dry tap, one braced double knock, one low ring.
wood_on = max(0.03, np.argmax(np.abs(wood))/RATE-.025)
metal_on = max(0.0, np.argmax(np.abs(segment(metal,.08,1.3)))/RATE+.08-.024)
finger = shape(segment(wood, wood_on, wood_on+.155), 170, 3000, .006, .063)
bite = shape(segment(metal, metal_on, metal_on+.27), 170, 4000, .005, .095)
can_ring = shape(resample_poly(segment(metal,metal_on,metal_on+.230),6,5),
                 190,2800,.016,.14)
snap = shape(segment(radio,3.04,3.133), 545,2600,.008,.056)
trail = shape(resample_poly(finger,7,4), 160,1320,.025,.12)
# Restrained signal/electromechanical sounds, not firearms or loud score stings.
blend("signal_cast",.63,(0,.65,finger),(.039,.32,snap),(.067,.15,can_ring))
blend("signal_hit",.56,(0,.45,finger),(.021,.73,bite),(.112,.21,can_ring))
blend("threat_scrape",.43,(0,.59,trail),(.147,.27,can_ring),(.353,.43,trail),(.49,.20,can_ring))
