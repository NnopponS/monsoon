#!/usr/bin/env python3
"""Generate 19 unified Stylized Thai Flood Noir 2004 bust portraits (256x256 RGBA).

Every portrait shares the same ink-and-paper painting discipline:
  - Deep ink-teal contours (#172627)
  - Warm lantern key rim-light (#d79841) from left
  - Cool canal-teal shadow fill (#316360) on right
  - Distinct gender, age, facial geometry, hair silhouette, and period 2004 attire
"""
from pathlib import Path
import subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
SVG_DIR = HERE / "svg_portraits"
OUT_DIR = ROOT / "assets/ui/portraits"
SVG_DIR.mkdir(parents=True, exist_ok=True)
OUT_DIR.mkdir(parents=True, exist_ok=True)

INK = "#172627"
DEEP = "#0f1c1d"
TEAL = "#316360"
OXIDE = "#9c4831"
BRASS = "#d79841"
PAPER = "#e0cba0"
IVORY = "#f5ecd4"
MIST = "#7ba8b0"

FONT_TYPE = str(ROOT / "assets/fonts/TlwgTypewriter.ttf")

# Specification per character ID:
# bg, shirt, collar, accent, skin, hair, face_w, jaw_y, age_lines, gender, hair_style, extra
CHARS = {
    "ton": dict(
        bg="#1e3635", shirt="#3d6a65", collar="#284744", accent="#9c4831",
        skin="#c9956e", skin_sh="#986747", hair="#1a1d1f", hair_hi="#3b4346",
        fw=42, jaw=156, brow_y=106, age=0, gender="m", hstyle="tousled", extra="recorder_strap",
        label="TON · ต้น",
    ),
    "khim": dict(
        bg="#26323d", shirt="#d2c3a4", collar="#9c4831", accent="#d79841",
        skin="#d5a884", skin_sh="#a57656", hair="#1d181a", hair_hi="#44383b",
        fw=37, jaw=150, brow_y=105, age=0, gender="f", hstyle="ponytail", extra="bell_lanyard",
        label="KHIM · ขิม",
    ),
    "aom": dict(
        bg="#232c24", shirt="#6d3e42", collar="#3d2528", accent="#d79841",
        skin="#c8946d", skin_sh="#966547", hair="#18161a", hair_hi="#3f363c",
        fw=36, jaw=149, brow_y=105, age=0, gender="f", hstyle="shoulder", extra="lantern_glow",
        label="AOM · อ้อม",
    ),
    "ek": dict(
        bg="#2c332d", shirt="#a68a5c", collar="#5c4930", accent="#316360",
        skin="#bc855d", skin_sh="#88583c", hair="#1c1917", hair_hi="#403a35",
        fw=45, jaw=158, brow_y=104, age=0, gender="m", hstyle="cropped", extra="copper_coil",
        label="EK · เอก",
    ),
    "mali": dict(
        bg="#2d2621", shirt="#a66250", collar="#7a4337", accent="#3a6e68",
        skin="#b68362", skin_sh="#83573d", hair="#4d4945", hair_hi="#9d968d",
        fw=41, jaw=154, brow_y=104, age=2, gender="f", hstyle="bun", extra="glasses_apron",
        label="MALI · ป้ามะลิ",
    ),
    "kla": dict(
        bg="#182a30", shirt="#46585c", collar="#2c383b", accent="#d79841",
        skin="#cda07a", skin_sh="#9a6e4e", hair="#181c20", hair_hi="#3a454d",
        fw=38, jaw=152, brow_y=107, age=0, gender="m", hstyle="wet_part", extra="rain_collar",
        label="KLA · กล้า",
    ),
    "fon": dict(
        bg="#293138", shirt="#526a73", collar="#e0cba0", accent="#9c4831",
        skin="#d6a988", skin_sh="#a37658", hair="#1b181b", hair_hi="#433840",
        fw=37, jaw=152, brow_y=106, age=0, gender="f", hstyle="bob", extra="headset",
        label="FON · ฝน",
    ),
    "rit": dict(
        bg="#242c2f", shirt="#4d6272", collar="#31414d", accent="#c9954c",
        skin="#a97553", skin_sh="#7a4f34", hair="#565452", hair_hi="#8f8c88",
        fw=44, jaw=158, brow_y=103, age=2, gender="m", hstyle="short_gray", extra="moustache",
        label="RIT · ลุงฤทธิ์",
    ),
    "yaem": dict(
        bg="#2c2d26", shirt="#ded0b2", collar="#8d6b43", accent="#316360",
        skin="#be8d6b", skin_sh="#8e6246", hair="#363230", hair_hi="#6e6863",
        fw=39, jaw=152, brow_y=104, age=2, gender="f", hstyle="teacher_bun", extra="brooch",
        label="YAEM · ครูแย้ม",
    ),
    "sek": dict(
        bg="#212227", shirt="#444b50", collar="#262b2f", accent="#9c4831",
        skin="#b6815b", skin_sh="#825539", hair="#18191b", hair_hi="#383d42",
        fw=44, jaw=160, brow_y=102, age=1, gender="m", hstyle="slick", extra="radio_ant",
        label="SEK · เสก",
    ),
    "nop": dict(
        bg="#1e2426", shirt="#2e3b3a", collar="#1a2423", accent="#e0cba0",
        skin="#bd8e6c", skin_sh="#8a6045", hair="#171719", hair_hi="#3a3d42",
        fw=38, jaw=157, brow_y=105, age=1, gender="m", hstyle="swept", extra="sacred_cord",
        label="NOP · นพ",
    ),
    "pheng": dict(
        bg="#231c1c", shirt="#2b3342", collar="#1a1f29", accent="#d79841",
        skin="#9e6d4e", skin_sh="#6e4730", hair="#cbc4b7", hair_hi="#efe9dc",
        fw=42, jaw=157, brow_y=101, age=3, gender="m", hstyle="elder_white", extra="beads",
        label="PHENG · พ่อครูเพ็ง",
    ),
    "chuen": dict(
        bg="#2c261f", shirt="#6d523e", collar="#e0cba0", accent="#9c4831",
        skin="#b17e5c", skin_sh="#7d543a", hair="#9d968a", hair_hi="#dcd5c8",
        fw=40, jaw=152, brow_y=105, age=3, gender="f", hstyle="bun", extra="sabai",
        label="CHUEN · แม่ชื่น",
    ),
    "chuap": dict(
        bg="#272822", shirt="#6a604c", collar="#443d30", accent="#d79841",
        skin="#b27d58", skin_sh="#7d5236", hair="#3e3a36", hair_hi="#77716a",
        fw=47, jaw=158, brow_y=103, age=2, gender="m", hstyle="cropped", extra="epaulet",
        label="CHUAP · ผู้ใหญ่จวบ",
    ),
    "det": dict(
        bg="#241c1d", shirt="#e2d7be", collar="#316360", accent="#9c4831",
        skin="#c08e6b", skin_sh="#8b5e42", hair="#23201e", hair_hi="#564e48",
        fw=46, jaw=159, brow_y=102, age=1, gender="m", hstyle="slick", extra="gold_chain",
        label="DET · เสี่ยเดช",
    ),
    "somphon": dict(
        bg="#202a29", shirt="#4f6d69", collar="#314744", accent="#d79841",
        skin="#b7835e", skin_sh="#85583c", hair="#2b2927", hair_hi="#635e5a",
        fw=43, jaw=157, brow_y=104, age=2, gender="m", hstyle="short_gray", extra="tape_badge",
        label="SOMPHON · สมพร",
    ),
    "boatman": dict(
        bg="#142224", shirt="#2c3e42", collar="#1a272a", accent="#9c4831",
        skin="#8a6045", skin_sh="#553726", hair="#131618", hair_hi="#2c3336",
        fw=43, jaw=156, brow_y=105, age=1, gender="m", hstyle="ngob_hat", extra="rope_shoulder",
        label="BOATMAN · คนลากเรือ",
    ),
    "ghost": dict(
        bg="#0f1f22", shirt="#264b4b", collar="#173030", accent="#7ba8b0",
        skin="#9fb8ba", skin_sh="#587a7e", hair="#0e1618", hair_hi="#34565c",
        fw=34, jaw=154, brow_y=104, age=0, gender="f", hstyle="drowned_long", extra="water_mist",
        label="G01 · พรายน้ำ",
    ),
    "villager": dict(
        bg="#212d2b", shirt="#52655d", collar="#34423c", accent="#c9a56e",
        skin="#bc8964", skin_sh="#8a5e41", hair="#1f1c1b", hair_hi="#4a433f",
        fw=41, jaw=155, brow_y=105, age=1, gender="m", hstyle="cropped", extra="",
        label="VILLAGER · ชาวบ้าน",
    ),
}


def hair_back(c: dict) -> str:
    st, h, hi = c["hstyle"], c["hair"], c["hair_hi"]
    if st == "ponytail":
        return f'<path d="M148 92 C178 96 184 148 172 192 C164 176 164 140 144 128 Z" fill="{h}" stroke="{INK}" stroke-width="3"/>'
    if st == "shoulder":
        return f'<path d="M84 94 C78 135 80 176 92 192 L164 192 C176 176 178 135 172 94 Z" fill="{h}" stroke="{INK}" stroke-width="3"/>'
    if st == "bob":
        return f'<path d="M84 92 C78 128 82 158 96 166 L160 166 C174 158 178 128 172 92 Z" fill="{h}" stroke="{INK}" stroke-width="3"/>'
    if st in ("bun", "teacher_bun"):
        by = 62 if st == "teacher_bun" else 74
        return f'<circle cx="128" cy="{by}" r="23" fill="{h}" stroke="{INK}" stroke-width="3"/><path d="M112 {by-8} Q128 {by-18} 144 {by-8}" fill="none" stroke="{hi}" stroke-width="2.5"/>'
    if st == "drowned_long":
        return f'''<path d="M80 78 C66 130 62 200 72 248 L184 248 C194 200 186 130 176 78 Z" fill="{h}" stroke="{INK}" stroke-width="3"/>
        <path d="M74 120 Q82 180 68 232 M182 115 Q172 175 186 226" fill="none" stroke="{hi}" stroke-width="2.2"/>'''
    return ""


def hair_front(c: dict) -> str:
    st, h, hi = c["hstyle"], c["hair"], c["hair_hi"]
    fw = c["fw"]
    if st == "tousled":
        return f'''<path d="M{128-fw-4} 102 C{128-fw-6} 58 100 44 128 46 C158 44 {128+fw+8} 60 {128+fw+3} 102
        C164 88 150 82 140 84 C132 74 120 74 114 86 C103 82 94 90 {128-fw-4} 102 Z" fill="{h}" stroke="{INK}" stroke-width="3" stroke-linejoin="round"/>
        <path d="M102 64 Q124 54 146 66" fill="none" stroke="{hi}" stroke-width="3" stroke-linecap="round"/>
        <path d="M116 74 L108 92 M136 72 L144 88" fill="none" stroke="{hi}" stroke-width="2"/>'''
    if st == "cropped" or st == "short_gray":
        return f'''<path d="M{128-fw-2} 100 C{128-fw-3} 56 106 46 128 48 C154 46 {128+fw+4} 58 {128+fw+2} 100
        C156 80 140 74 128 76 C112 74 96 80 {128-fw-2} 100 Z" fill="{h}" stroke="{INK}" stroke-width="3"/>
        <path d="M102 64 Q128 54 154 66" fill="none" stroke="{hi}" stroke-width="3.2" stroke-linecap="round"/>'''
    if st == "slick":
        return f'''<path d="M{128-fw-3} 102 C{128-fw-4} 56 102 44 130 46 C160 44 {128+fw+5} 58 {128+fw+3} 102
        C160 78 144 68 118 74 C104 78 96 88 {128-fw-3} 102 Z" fill="{h}" stroke="{INK}" stroke-width="3"/>
        <path d="M104 60 Q128 52 152 62 M100 72 Q128 63 156 72" fill="none" stroke="{hi}" stroke-width="2.4"/>'''
    if st == "wet_part":
        return f'''<path d="M{128-fw-3} 104 C{128-fw-6} 58 104 45 128 47 C156 46 {128+fw+6} 60 {128+fw+3} 104
        L162 84 C150 76 138 78 130 92 L120 78 C108 78 98 86 {128-fw-3} 104 Z" fill="{h}" stroke="{INK}" stroke-width="3"/>
        <path d="M104 64 Q118 58 128 70" fill="none" stroke="{hi}" stroke-width="2.6"/>'''
    if st == "swept":
        return f'''<path d="M{128-fw-3} 104 C82 54 108 42 132 45 C158 46 172 62 {128+fw+3} 104
        C156 80 142 78 128 84 C112 72 98 82 {128-fw-3} 104 Z" fill="{h}" stroke="{INK}" stroke-width="3"/>
        <path d="M108 62 Q132 54 152 68" fill="none" stroke="{hi}" stroke-width="2.5"/>'''
    if st == "elder_white":
        return f'''<path d="M{128-fw-2} 98 C86 58 106 48 128 48 C152 48 170 60 {128+fw+2} 98
        C156 78 140 72 128 74 C112 72 98 78 {128-fw-2} 98 Z" fill="{h}" stroke="{INK}" stroke-width="3"/>
        <path d="M100 66 Q128 56 156 68 M104 75 Q128 66 152 76" fill="none" stroke="{hi}" stroke-width="2.6"/>'''
    if st in ("ponytail", "shoulder", "bob", "bun", "teacher_bun"):
        part_x = 114 if st in ("shoulder", "bob") else 128
        return f'''<path d="M{128-fw-5} 108 C{128-fw-8} 58 102 44 128 45 C156 44 {128+fw+8} 58 {128+fw+5} 108
        C162 84 148 74 {part_x} 76 C112 72 96 86 {128-fw-5} 108 Z" fill="{h}" stroke="{INK}" stroke-width="3"/>
        <path d="M98 68 Q122 52 154 68" fill="none" stroke="{hi}" stroke-width="2.8" stroke-linecap="round"/>'''
    if st == "ngob_hat":
        # Authentic Thai conical woven palm-leaf hat (งอบ) casting shadow across eyes
        return f'''<ellipse cx="128" cy="96" rx="94" ry="22" fill="#8d6a42" stroke="{INK}" stroke-width="3.2"/>
        <path d="M36 94 L128 24 L220 94 Q128 112 36 94 Z" fill="#a87e4b" stroke="{INK}" stroke-width="3.2" stroke-linejoin="round"/>
        <path d="M128 24 L82 97 M128 24 L110 100 M128 24 L144 100 M128 24 L172 97" stroke="{INK}" stroke-width="1.6" stroke-opacity="0.5"/>
        <path d="M58 76 Q128 88 198 76 M82 58 Q128 66 174 58" fill="none" stroke="{OXIDE}" stroke-width="2.2" stroke-opacity="0.72"/>
        <path d="M40 94 Q128 108 216 94" fill="none" stroke="{BRASS}" stroke-width="2"/>'''
    if st == "drowned_long":
        return f'''<path d="M84 96 C82 52 104 42 128 44 C154 42 174 54 172 96 L168 188 L156 154 L152 94
        C142 78 134 86 128 108 C122 86 112 78 104 94 L100 156 L88 186 Z" fill="{h}" stroke="{INK}" stroke-width="2.6"/>
        <path d="M96 64 Q112 108 92 172 M160 66 Q146 112 166 172" fill="none" stroke="{hi}" stroke-width="2.2"/>'''
    return ""


def extra_layer(c: dict) -> str:
    ex = c["extra"]
    if ex == "recorder_strap":
        return f'<path d="M86 196 L118 256 L132 256 L98 192 Z" fill="{OXIDE}" stroke="{INK}" stroke-width="2.5"/><rect x="92" y="206" width="12" height="6" transform="rotate(62 98 209)" fill="{BRASS}" stroke="{INK}" stroke-width="1.4"/>'
    if ex == "bell_lanyard":
        return f'<path d="M108 182 Q128 228 148 182" fill="none" stroke="{OXIDE}" stroke-width="3.2"/><circle cx="128" cy="216" r="8" fill="{BRASS}" stroke="{INK}" stroke-width="2"/><circle cx="128" cy="219" r="2.2" fill="{INK}"/>'
    if ex == "lantern_glow":
        return f'<circle cx="64" cy="212" r="58" fill="{BRASS}" fill-opacity="0.18"/><rect x="52" y="198" width="22" height="32" rx="3" fill="{TEAL}" stroke="{INK}" stroke-width="2.2"/><ellipse cx="63" cy="214" rx="5.5" ry="8.5" fill="{IVORY}" fill-opacity="0.9"/><path d="M56 198 C56 191 70 191 70 198" fill="none" stroke="{BRASS}" stroke-width="2"/>'
    if ex == "copper_coil":
        return f'<path d="M150 184 L172 256" stroke="{BRASS}" stroke-width="5" stroke-linecap="round"/><path d="M144 196 L156 192" stroke="{INK}" stroke-width="2"/><rect x="145" y="208" width="18" height="20" rx="2" fill="{TEAL}" stroke="{INK}" stroke-width="2"/>'
    if ex == "glasses_apron":
        return f'''<g fill="none" stroke="{INK}" stroke-width="2.2"><rect x="97" y="108" width="24" height="16" rx="4" fill="{IVORY}" fill-opacity="0.14"/><rect x="135" y="108" width="24" height="16" rx="4" fill="{IVORY}" fill-opacity="0.14"/><line x1="121" y1="115" x2="135" y2="115"/></g>
        <path d="M90 194 L98 256 L158 256 L166 194 L152 196 L146 216 L110 216 L104 196 Z" fill="{TEAL}" stroke="{INK}" stroke-width="2.6"/>
        <rect x="116" y="226" width="24" height="18" rx="1.5" fill="{OXIDE}" stroke="{INK}" stroke-width="2"/><line x1="128" y1="218" x2="128" y2="232" stroke="{BRASS}" stroke-width="2.5"/>'''
    if ex == "headset":
        return f'<path d="M90 162 Q128 214 166 162" fill="none" stroke="{INK}" stroke-width="4.5"/><ellipse cx="101" cy="182" rx="9" ry="12" fill="{OXIDE}" stroke="{INK}" stroke-width="2.2"/><ellipse cx="155" cy="182" rx="9" ry="12" fill="{OXIDE}" stroke="{INK}" stroke-width="2.2"/>'
    if ex == "moustache":
        return f'<path d="M110 137 Q128 130 146 137 Q140 143 128 139 Q116 143 110 137 Z" fill="{c["hair"]}" stroke="{INK}" stroke-width="1.5"/>'
    if ex == "brooch":
        return f'<circle cx="128" cy="200" r="6" fill="{BRASS}" stroke="{INK}" stroke-width="1.8"/><circle cx="128" cy="200" r="2.2" fill="{OXIDE}"/>'
    if ex == "radio_ant":
        return f'<line x1="196" y1="98" x2="188" y2="196" stroke="{BRASS}" stroke-width="2.6"/><rect x="172" y="196" width="32" height="58" rx="3" fill="{INK}" stroke="{BRASS}" stroke-width="2"/><circle cx="188" cy="212" r="4" fill="{OXIDE}"/><line x1="178" y1="226" x2="198" y2="226" stroke="{PAPER}" stroke-opacity="0.5" stroke-width="2"/>'
    if ex == "sacred_cord":
        return f'<path d="M98 184 Q128 206 158 184" fill="none" stroke="{IVORY}" stroke-width="3.2" stroke-dasharray="5 3"/><line x1="128" y1="195" x2="128" y2="216" stroke="{IVORY}" stroke-width="2.5"/>'
    if ex == "beads":
        dots = "".join(f'<circle cx="{98+i*7.5:.1f}" cy="{188+np.sin(i*0.38)*20:.1f}" r="3.4" fill="{BRASS}" stroke="{INK}" stroke-width="1.2"/>' for i in range(9))
        return dots
    if ex == "sabai":
        return f'<path d="M62 256 L108 178 L156 256 Z" fill="{PAPER}" fill-opacity="0.88" stroke="{INK}" stroke-width="2.5"/><path d="M74 256 L112 192" stroke="{OXIDE}" stroke-width="2.5"/>'
    if ex == "epaulet":
        return f'<rect x="64" y="198" width="26" height="8" rx="1" fill="{BRASS}" stroke="{INK}" stroke-width="1.8"/><rect x="166" y="198" width="26" height="8" rx="1" fill="{BRASS}" stroke="{INK}" stroke-width="1.8"/>'
    if ex == "gold_chain":
        return f'<path d="M106 182 Q128 216 150 182" fill="none" stroke="{BRASS}" stroke-width="3.6"/>'
    if ex == "tape_badge":
        return f'<rect x="142" y="218" width="22" height="14" rx="1" fill="{PAPER}" stroke="{INK}" stroke-width="1.6"/><line x1="145" y1="225" x2="161" y2="225" stroke="{OXIDE}" stroke-width="1.6"/>'
    if ex == "rope_shoulder":
        return f'<path d="M66 256 Q104 176 152 256" fill="none" stroke="#a68152" stroke-width="18"/><path d="M66 256 Q104 176 152 256" fill="none" stroke="{INK}" stroke-width="2.5" stroke-dasharray="6 7"/>'
    if ex == "water_mist":
        return f'<path d="M24 226 Q88 210 144 228 T242 222" fill="none" stroke="{MIST}" stroke-width="6" stroke-opacity="0.45"/><path d="M16 244 Q98 228 164 244 T244 238" fill="none" stroke="{TEAL}" stroke-width="8" stroke-opacity="0.5"/>'
    if ex == "rain_collar":
        return f'<path d="M84 186 Q128 202 172 186 L186 214 Q128 228 70 214 Z" fill="#35464a" stroke="{INK}" stroke-width="2.6"/>'
    return ""


def make_portrait(cid: str, c: dict) -> None:
    fw, jaw, by = c["fw"], c["jaw"], c["brow_y"]
    skin, sk_sh = c["skin"], c["skin_sh"]
    is_ghost = cid == "ghost"
    is_boat = cid == "boatman"

    # Expressive age lines
    age_svg = ""
    if c["age"] >= 1:
        age_svg += f'<path d="M111 131 Q104 140 107 148 M145 131 Q152 140 149 148" fill="none" stroke="{sk_sh}" stroke-width="1.6" stroke-opacity="0.7"/>'
    if c["age"] >= 2:
        age_svg += f'<path d="M108 92 Q128 89 148 92 M96 116 L91 118 M160 116 L165 118" fill="none" stroke="{sk_sh}" stroke-width="1.6" stroke-opacity="0.7"/>'
    if c["age"] >= 3:
        age_svg += f'<path d="M112 85 Q128 82 144 85 M106 150 Q128 156 150 150" fill="none" stroke="{sk_sh}" stroke-width="1.6" stroke-opacity="0.75"/>'

    # Eyes — shadowed for boatman, hollow spectral for G01
    if is_boat:
        eyes = f'''<ellipse cx="109" cy="116" rx="10" ry="5" fill="{INK}" fill-opacity="0.9"/>
        <ellipse cx="147" cy="116" rx="10" ry="5" fill="{INK}" fill-opacity="0.9"/>
        <circle cx="109" cy="117" r="1.5" fill="{BRASS}" fill-opacity="0.5"/>
        <circle cx="147" cy="117" r="1.5" fill="{BRASS}" fill-opacity="0.5"/>'''
    elif is_ghost:
        eyes = f'''<ellipse cx="111" cy="116" rx="7" ry="9" fill="{DEEP}"/>
        <ellipse cx="145" cy="116" rx="7" ry="9" fill="{DEEP}"/>
        <circle cx="111" cy="115" r="2.2" fill="{IVORY}" fill-opacity="0.75"/>
        <circle cx="145" cy="115" r="2.2" fill="{IVORY}" fill-opacity="0.75"/>'''
    else:
        lid = "#2a1f1e" if c["gender"] == "f" else INK
        lash = f'<path d="M101 113 L97 110 M155 113 L159 110" stroke="{lid}" stroke-width="1.8" stroke-linecap="round"/>' if c["gender"] == "f" else ""
        eyes = f'''<ellipse cx="110" cy="116" rx="7.5" ry="4.2" fill="{IVORY}" stroke="{INK}" stroke-width="2"/>
        <ellipse cx="146" cy="116" rx="7.5" ry="4.2" fill="{IVORY}" stroke="{INK}" stroke-width="2"/>
        <circle cx="111" cy="116" r="2.9" fill="{INK}"/>
        <circle cx="147" cy="116" r="2.9" fill="{INK}"/>
        <circle cx="112" cy="115" r="0.9" fill="{IVORY}"/>
        <circle cx="148" cy="115" r="0.9" fill="{IVORY}"/>
        <path d="M101 114 Q110 109 119 114 M137 114 Q146 109 155 114" fill="none" stroke="{lid}" stroke-width="2.4" stroke-linecap="round"/>{lash}'''

    brow_tilt = -2 if cid in ("aom", "sek", "ek", "nop") else (1 if cid in ("khim", "mali", "chuen", "fon") else 0)
    bw_stroke = "2.5" if c["gender"] == "f" else "3.6"
    brows = f'''<path d="M98 {by-brow_tilt} Q110 {by-5} 121 {by+brow_tilt}" fill="none" stroke="{c['hair']}" stroke-width="{bw_stroke}" stroke-linecap="round"/>
    <path d="M135 {by+brow_tilt} Q146 {by-5} 158 {by-brow_tilt}" fill="none" stroke="{c['hair']}" stroke-width="{bw_stroke}" stroke-linecap="round"/>'''

    mouth_col = "#964d47" if c["gender"] == "f" else "#7d4f41"
    if is_ghost:
        mouth = f'<path d="M120 142 Q128 139 136 142 Q128 148 120 142 Z" fill="{DEEP}"/>'
    elif cid in ("mali", "chuen", "yaem"):
        mouth = f'<path d="M116 141 Q128 144 140 141" fill="none" stroke="{mouth_col}" stroke-width="2.6" stroke-linecap="round"/>'
    elif cid in ("sek", "det", "chuap"):
        mouth = f'<path d="M115 143 Q128 140 141 143" fill="none" stroke="{mouth_col}" stroke-width="2.8" stroke-linecap="round"/>'
    else:
        mouth = f'<path d="M117 142 Q128 143.5 139 142" fill="none" stroke="{mouth_col}" stroke-width="2.6" stroke-linecap="round"/>'

    shoulders_w = 88 if c["gender"] == "m" else 74
    svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="256" height="256" viewBox="0 0 256 256">
  <defs>
    <radialGradient id="bgGlow" cx="0.22" cy="0.28" r="0.9">
      <stop offset="0%" stop-color="{BRASS}" stop-opacity="0.28"/>
      <stop offset="48%" stop-color="{c['bg']}"/>
      <stop offset="100%" stop-color="{DEEP}"/>
    </radialGradient>
    <clipPath id="frameClip">
      <rect x="6" y="6" width="244" height="244" rx="4"/>
    </clipPath>
  </defs>

  <g clip-path="url(#frameClip)">
    <rect x="0" y="0" width="256" height="256" fill="url(#bgGlow)"/>
    <!-- Woodblock horizontal ink background hatch -->
    <g stroke="{INK}" stroke-opacity="0.22" stroke-width="1.2">
      <line x1="0" y1="36" x2="256" y2="36"/><line x1="0" y1="68" x2="256" y2="68"/>
      <line x1="0" y1="100" x2="256" y2="100"/><line x1="0" y1="132" x2="256" y2="132"/>
      <line x1="0" y1="164" x2="256" y2="164"/><line x1="0" y1="196" x2="256" y2="196"/>
    </g>
    <!-- Soft lantern rim arc -->
    <circle cx="52" cy="112" r="92" fill="{BRASS}" fill-opacity="0.08"/>

    {hair_back(c)}

    <!-- Shoulders & 2004 period shirt -->
    <path d="M{128-shoulders_w} 256 C{128-shoulders_w-4} 206 {128-shoulders_w+12} 178 102 172 L154 172 C{128+shoulders_w-12} 178 {128+shoulders_w+4} 206 {128+shoulders_w} 256 Z"
          fill="{c['shirt']}" stroke="{INK}" stroke-width="3.2" stroke-linejoin="round"/>
    <!-- Shadow plane right side of torso -->
    <path d="M132 172 L154 172 C{128+shoulders_w-12} 178 {128+shoulders_w+4} 206 {128+shoulders_w} 256 L132 256 Z" fill="{INK}" fill-opacity="0.24"/>
    <!-- Shirt collar -->
    <path d="M100 170 L128 202 L156 170 L144 164 L128 184 L112 164 Z" fill="{c['collar']}" stroke="{INK}" stroke-width="2.4" stroke-linejoin="round"/>

    <!-- Neck (natural length, tapered slightly) -->
    <path d="M111 146 L112 176 Q128 186 144 176 L145 146 Z" fill="{skin}" stroke="{INK}" stroke-width="2.6"/>
    <!-- Soft chin cast shadow onto neck -->
    <path d="M112 150 Q128 168 144 150 L144 164 Q128 175 112 164 Z" fill="{sk_sh}" fill-opacity="0.78"/>

    <!-- Ears -->
    <ellipse cx="{128-fw}" cy="118" rx="6.5" ry="11" fill="{skin}" stroke="{INK}" stroke-width="2.6"/>
    <ellipse cx="{128+fw}" cy="118" rx="6.5" ry="11" fill="{sk_sh}" stroke="{INK}" stroke-width="2.6"/>

    <!-- Stylized planar head silhouette -->
    <path d="M{128-fw} 96 C{128-fw} 64 106 54 128 54 C150 54 {128+fw} 64 {128+fw} 96
             C{128+fw} 126 {128+fw-9} {jaw-6} 128 {jaw}
             C{128-fw+9} {jaw-6} {128-fw} 126 {128-fw} 96 Z"
          fill="{skin}" stroke="{INK}" stroke-width="3.0" stroke-linejoin="round"/>
    <!-- Right-side cool noir half-shadow plane -->
    <path d="M128 54 C150 54 {128+fw} 64 {128+fw} 96 C{128+fw} 126 {128+fw-9} {jaw-6} 128 {jaw} L128 144 Q134 128 130 112 L134 96 Z"
          fill="{TEAL if is_ghost else INK}" fill-opacity="0.20"/>
    <!-- Warm cheekbone blush / plane accent -->
    <ellipse cx="{128-fw+14}" cy="128" rx="7" ry="3.5" fill="{OXIDE if not is_ghost else MIST}" fill-opacity="0.16"/>
    <!-- Left lantern rim highlight -->
    <path d="M{128-fw+3} 94 C{128-fw+3} 74 {128-fw+12} 66 108 62" fill="none" stroke="{BRASS if not is_ghost else IVORY}" stroke-width="2.8" stroke-opacity="0.65" stroke-linecap="round"/>

    <!-- Nose bridge & base plane -->
    <path d="M127 108 L124 128 L131 130" fill="none" stroke="{sk_sh}" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"/>
    {age_svg}
    {eyes}
    {brows}
    {mouth}
    {hair_front(c)}
    {extra_layer(c)}
  </g>

  <!-- Crisp outer ledger portrait frame -->
  <rect x="6" y="6" width="244" height="244" rx="4" fill="none" stroke="{BRASS}" stroke-width="2.4"/>
  <rect x="11" y="11" width="234" height="234" rx="2" fill="none" stroke="{PAPER}" stroke-opacity="0.32" stroke-width="1"/>
  <!-- Corner brass registration ticks -->
  <path d="M6 22 V6 H22 M234 6 H250 V22 M250 234 V250 H234 M22 250 H6 V234" fill="none" stroke="{OXIDE if cid in ('ghost','boatman','sek','det') else BRASS}" stroke-width="4"/>
</svg>'''

    svg_path = SVG_DIR / f"{cid}.svg"
    png_path = OUT_DIR / f"{cid}.png"
    svg_path.write_text(svg, encoding="utf-8")
    subprocess.run(["rsvg-convert", "-w", "256", "-h", "256", str(svg_path), "-o", str(png_path)], check=True)

    # Subtle paper grain
    img = Image.open(png_path).convert("RGBA")
    arr = np.array(img, dtype=np.float32)
    rng = np.random.default_rng(abs(hash(cid)) % 100000)
    arr[:, :, :3] = np.clip(arr[:, :, :3] + rng.normal(0.0, 4.5, (256, 256, 1)), 0, 255)
    Image.fromarray(arr.astype(np.uint8), "RGBA").save(png_path, "PNG")


def build_contact_sheet() -> None:
    cols = 5
    keys = list(CHARS.keys())
    rows = (len(keys) + cols - 1) // cols
    cell_w, cell_h = 264, 290
    sheet = Image.new("RGB", (cols * cell_w + 16, rows * cell_h + 16), (23, 38, 39))
    draw = ImageDraw.Draw(sheet)
    font = ImageFont.truetype(FONT_TYPE, 15)
    for i, cid in enumerate(keys):
        cx = 8 + (i % cols) * cell_w
        cy = 8 + (i // cols) * cell_h
        im = Image.open(OUT_DIR / f"{cid}.png").convert("RGBA")
        sheet.paste(im, (cx + 4, cy + 4), im)
        draw.text((cx + 8, cy + 264), CHARS[cid]["label"], font=font, fill=(224, 203, 160))
    out = HERE / "portraits_sheet.png"
    sheet.save(out)
    print(f"Built {len(keys)} portraits and contact sheet {out}")


def main() -> None:
    for cid, spec in CHARS.items():
        make_portrait(cid, spec)
    build_contact_sheet()


if __name__ == "__main__":
    main()
