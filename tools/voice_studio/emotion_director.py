"""Deterministic emotion director & diegetic channel classifier for MONSOON VO.

Responsibilities:
- Strip leading parenthetical stage directions such as (ในใจ), (กระซิบ), (อ่าน), (inner), (whispering)
- Classify diegetic channel: radio | tape | ghost | inner | whisper | clean
- Pick one of 8 acting archetypes (rate delta, pitch delta, Praat pitch range, beat pauses)
- Split dramatic lines on '...' or '—' into up to 3 breathing beats
"""
from __future__ import annotations

import re
from dataclasses import dataclass

STAGE_DIR_RE = re.compile(r"^\s*\(([^)]+)\)\s*")
SILENCE_TAGS = ("เงียบไปครู่หนึ่ง", "a silence", "silence")
INNER_TAGS = ("ในใจ", "เสียงในใจ", "inner", "inner voice")
WHISPER_TAGS = ("กระซิบ", "เบาๆ", "whispering", "whisper", "softly")
READING_TAGS = ("อ่าน", "เขียน", "reading", "writing")

GHOST_SPEAKERS = {"เสียงผี", "เสียงผีชาย", "เสียงผีผู้หญิง"}
GHOST_CTX_KEYS = ("bound mimic", "bound echo", "authentic spirit fragment", "จากทุกมุม", "เทปปลอม")
RADIO_CTX_KEYS = ("วิทยุ", "ช่องจริง", "สายแยก")
TAPE_CTX_KEYS = ("เทป", "recording", "ปี 2546", "ก่อนหาย")
TAPE_LINE_IDS = {"SCN-P00-002", "SCN-P00-003", "SCN-P00-005"}
INNER_CTX_KEYS = ("ความทรงจำสั้น ๆ", "ปัจจุบัน", "เงียบหลังเจอ")

URGENT_TH = ("!", "เร็ว", "ระวัง", "อย่า", "วิ่ง", "ช่วยด้วย", "หยุด", "ตาย", "หนี", "รีบ", "ลอย", "หลบ")
URGENT_EN = ("!", "hurry", "watch out", "run", "help", "stop", "don't", "move", "now", "wait")
ANGRY_TH = ("แม่ง", "มึง", "ขู่", "โกหก", "ชดใช้", "ไอ้", "ใครมัน", "เอาหลักฐานมาจากไหน")
ANGRY_EN = ("liar", "bastard", "damn", "hell", "who opened", "where did you get", "pay for")
GRIEF_TH = ("ขอโทษ", "คิดถึง", "พ่อ", "แม่", "จบแล้ว", "ไม่ลืม", "บ้าน", "ร้องไห้", "หลุม", "คนตาย", "น้ำตา")
GRIEF_EN = ("sorry", "miss", "father", "mother", "dad", "mom", "done", "forget", "home", "grave", "dead", "tears")


@dataclass(frozen=True)
class Direction:
    spoken_text: str
    segments: tuple[str, ...]
    pauses_ms: tuple[int, ...]  # len == len(segments) - 1
    pre_pause_ms: int
    channel: str                # radio | tape | ghost | inner | whisper | clean
    emotion: str                # one of 8 archetypes
    rate_delta: int             # % added to character base rate
    pitch_delta_hz: int         # Hz added to Edge-TTS pitch offset
    pitch_range: float          # Praat expressive pitch-range multiplier
    presence_boost: float       # Extra mid presence dB
    extra_grit: float           # Extra distortion drive dB
    target_lufs: float          # -16.0 or -17.2 (whisper/inner)
    short_rms_dbfs: float       # Fallback active-RMS target for clips < 0.90s
    raw_stage_tag: str | None


ARCHETYPES = {
    "ghost_haunt":    dict(rate_delta=-18, pitch_delta_hz=-4, pitch_range=0.80, pause_ms=380, presence_boost=0.0, extra_grit=0.0),
    "terror_urgent":  dict(rate_delta=10,  pitch_delta_hz=5,  pitch_range=1.38, pause_ms=140, presence_boost=2.0, extra_grit=0.5),
    "whisper_hushed": dict(rate_delta=-11, pitch_delta_hz=-2, pitch_range=0.86, pause_ms=300, presence_boost=0.5, extra_grit=0.0),
    "inner_memory":   dict(rate_delta=-9,  pitch_delta_hz=-3, pitch_range=1.15, pause_ms=340, presence_boost=0.0, extra_grit=0.0),
    "grief_tender":   dict(rate_delta=-10, pitch_delta_hz=-2, pitch_range=1.24, pause_ms=360, presence_boost=0.0, extra_grit=0.0),
    "angry_confront": dict(rate_delta=5,   pitch_delta_hz=-3, pitch_range=1.30, pause_ms=160, presence_boost=1.5, extra_grit=2.0),
    "question_doubt": dict(rate_delta=-2,  pitch_delta_hz=2,  pitch_range=1.26, pause_ms=220, presence_boost=0.5, extra_grit=0.0),
    "tense_noir":     dict(rate_delta=-3,  pitch_delta_hz=0,  pitch_range=1.16, pause_ms=240, presence_boost=0.0, extra_grit=0.0),
}


def _strip_outer_quotes(text: str) -> str:
    t = text.strip()
    if len(t) >= 2 and ((t[0] == "'" and t[-1] == "'") or (t[0] == '"' and t[-1] == '"')):
        inner = t[1:-1].strip()
        if inner:
            return inner
    return t


def _clean_text(text: str) -> tuple[str, str | None]:
    raw_tag: str | None = None
    t = text.strip()
    m = STAGE_DIR_RE.match(t)
    if m:
        raw_tag = m.group(1).strip().lower()
        t = t[m.end():].strip()
    # Strip leading ellipsis after stage tag like "(a silence) ...My father"
    t = re.sub(r"^\.\.\.\s*", "", t)
    if raw_tag and any(k in raw_tag for k in READING_TAGS):
        t = _strip_outer_quotes(t)
    # Normalise curly quotes/whitespace for clean TTS prosody
    t = re.sub(r"\s+", " ", t).strip()
    if not t:
        t = text.strip()
    return t, raw_tag


def classify_channel(line_id: str, speaker: str, voice_context: str | None, stage_tag: str | None) -> str:
    ctx = (voice_context or "").lower()
    sp = speaker.strip()
    if (
        sp in GHOST_SPEAKERS
        or line_id.startswith("GHOST-")
        or any(k in ctx for k in GHOST_CTX_KEYS)
    ):
        return "ghost"
    if any(k in ctx for k in RADIO_CTX_KEYS) or line_id.startswith("RADIO-"):
        return "radio"
    if any(k in ctx for k in TAPE_CTX_KEYS) or line_id in TAPE_LINE_IDS:
        return "tape"
    if (stage_tag and any(k in stage_tag for k in INNER_TAGS)) or ctx in INNER_CTX_KEYS:
        return "inner"
    if (stage_tag and any(k in stage_tag for k in WHISPER_TAGS)) or ctx == "เบา":
        return "whisper"
    return "clean"


def _pick_emotion(
    line_id: str,
    scene_id: str,
    speaker: str,
    channel: str,
    text: str,
    stage_tag: str | None,
    lang: str,
) -> str:
    tl = text.lower()
    if channel == "ghost":
        return "ghost_haunt"
    if channel == "whisper":
        return "whisper_hushed"
    if channel == "inner" or (stage_tag and any(k in stage_tag for k in SILENCE_TAGS)):
        return "inner_memory"
    if "!" in text:
        if any(k in tl for k in (ANGRY_TH if lang == "th" else ANGRY_EN)):
            return "angry_confront"
        return "terror_urgent"
    if any(k in tl for k in (ANGRY_TH if lang == "th" else ANGRY_EN)) and speaker in {"เสี่ยเดช", "เสก", "ลุงฤทธิ์", "ขิม", "ชาวบ้านหญิง", "ผู้ใหญ่จวบ"}:
        return "angry_confront"
    if any(k in tl for k in (URGENT_TH if lang == "th" else URGENT_EN)) and scene_id.startswith(("SCN-PM", "SCN-A3", "SCN-A4", "C2A3-0", "SYS-WATER")):
        return "terror_urgent"
    if scene_id.startswith(("END-E5", "C4A3", "SCN-FB", "C2A3-15")) or any(k in tl for k in (GRIEF_TH if lang == "th" else GRIEF_EN)):
        if "?" not in text or len(text) > 35:
            return "grief_tender"
    if "?" in text:
        return "question_doubt"
    return "tense_noir"


def _split_beats(text: str, base_pause_ms: int) -> tuple[tuple[str, ...], tuple[int, ...]]:
    """Split on '...' or '—' when chunks have >=5 non-space chars; cap at 3 segments."""
    if len(text.replace(" ", "")) < 14:
        return (text,), ()
    parts = re.split(r"(\.\.\.|…|—)", text)
    if len(parts) <= 1:
        return (text,), ()

    segs: list[str] = []
    seps: list[str] = []
    cur = ""
    pending_sep = ""
    for tok in parts:
        if tok in ("...", "…", "—"):
            pending_sep = tok
            continue
        piece = tok.strip(" ,;:")
        if not piece:
            continue
        if not cur:
            cur = piece
        else:
            if len(piece.replace(" ", "")) >= 5 and len(cur.replace(" ", "")) >= 5:
                segs.append(cur)
                seps.append(pending_sep or "...")
                cur = piece
            else:
                cur = f"{cur}, {piece}"
        pending_sep = ""
    if cur:
        segs.append(cur)

    # Cap at 3 segments so speech never feels choppy
    while len(segs) > 3:
        tail = segs.pop()
        seps.pop()
        segs[-1] = f"{segs[-1]} {tail}"

    if len(segs) <= 1:
        return (text,), ()

    pauses: list[int] = []
    for sep in seps:
        if sep in ("...", "…"):
            pauses.append(int(max(300, min(420, base_pause_ms + 110))))
        else:
            pauses.append(int(max(180, min(260, base_pause_ms))))
    return tuple(segs), tuple(pauses)


def direct_line(
    line_id: str,
    scene_id: str,
    speaker: str,
    voice_context: str | None,
    text: str,
    lang: str,
) -> Direction:
    spoken, stage_tag = _clean_text(text)
    channel = classify_channel(line_id, speaker, voice_context, stage_tag)
    emotion = _pick_emotion(line_id, scene_id, speaker, channel, spoken, stage_tag, lang)
    arch = ARCHETYPES[emotion]
    pre_pause = 520 if (stage_tag and any(k in stage_tag for k in SILENCE_TAGS)) else 0
    segs, pauses = _split_beats(spoken, arch["pause_ms"])
    # Whispers and inner thoughts sit slightly gentler (-17.2 LUFS) yet stay crisp
    is_intimate = channel in ("whisper", "inner")
    target_lufs = -17.2 if is_intimate else -16.0
    short_rms = -20.7 if is_intimate else -19.5
    return Direction(
        spoken_text=spoken,
        segments=segs,
        pauses_ms=pauses,
        pre_pause_ms=pre_pause,
        channel=channel,
        emotion=emotion,
        rate_delta=int(arch["rate_delta"]),
        pitch_delta_hz=int(arch["pitch_delta_hz"]),
        pitch_range=float(arch["pitch_range"]),
        presence_boost=float(arch["presence_boost"]),
        extra_grit=float(arch["extra_grit"]),
        target_lufs=target_lufs,
        short_rms_dbfs=short_rms,
        raw_stage_tag=stage_tag,
    )
