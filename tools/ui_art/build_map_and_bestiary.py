#!/usr/bin/env python3
"""Generate authentic 2004 Thai hydrology survey map (1024x1280) and 10 ink-wash ghost bestiary cards (320x200).

Map world coordinate projection (MUST match src/rpg_ui.gd):
  WORLD_X_MIN = -24.0, WORLD_X_MAX = 28.0
  WORLD_Z_MIN = -30.0, WORLD_Z_MAX = 104.0
"""
from pathlib import Path
import subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
SVG_DIR = HERE / "svg_world"
BESTIARY_DIR = ROOT / "assets/ui/bestiary"
UI_DIR = ROOT / "assets/ui"
SVG_DIR.mkdir(parents=True, exist_ok=True)
BESTIARY_DIR.mkdir(parents=True, exist_ok=True)
UI_DIR.mkdir(parents=True, exist_ok=True)

INK = "#172627"
DEEP = "#0f1c1d"
TEAL = "#316360"
TEAL_LT = "#5b8d87"
OXIDE = "#9c4831"
BRASS = "#d79841"
BRASS_LT = "#ebd08e"
PAPER = "#e0cba0"
PAPER_MID = "#d3ba8a"
PAPER_DK = "#b89f6f"
IVORY = "#f5ecd4"
MIST = "#7ba8b0"

FONT_BOLD = str(ROOT / "assets/fonts/Norasi-Bold.ttf")
FONT_TYPE = str(ROOT / "assets/fonts/TlwgTypewriter.ttf")

MAP_W, MAP_H = 1024, 1280
WX0, WX1 = -48.0, 54.0
WZ0, WZ1 = -46.0, 126.0


def wx(x: float) -> float:
    return (x - WX0) / (WX1 - WX0) * MAP_W


def wz(z: float) -> float:
    return (z - WZ0) / (WZ1 - WZ0) * MAP_H


def render_svg(svg: str, out_png: Path, w: int, h: int) -> None:
    sp = SVG_DIR / (out_png.stem + ".svg")
    sp.write_text(svg, encoding="utf-8")
    subprocess.run(["rsvg-convert", "-w", str(w), "-h", str(h), str(sp), "-o", str(out_png)], check=True)


def build_world_map() -> None:
    grid = ""
    for gx in range(-40, 54, 12):
        px = wx(gx)
        grid += f'<line x1="{px:.1f}" y1="0" x2="{px:.1f}" y2="{MAP_H}" stroke="{INK}" stroke-opacity="0.11" stroke-width="1"/>'
    for gz in range(-40, 126, 14):
        pz = wz(gz)
        grid += f'<line x1="0" y1="{pz:.1f}" x2="{MAP_W}" y2="{pz:.1f}" stroke="{INK}" stroke-opacity="0.11" stroke-width="1"/>'

    # Canal winding through Khlong Tan down to Ta Lang
    canal_pts = [
        (-8, -45), (-4, -30), (-1.5, -18), (0.8, -6), (2.2, 6),
        (2.6, 20), (2.2, 34), (2.0, 48), (2.4, 62), (2.5, 76), (2.8, 96), (3.2, 124),
    ]
    cd = f"M {wx(canal_pts[0][0]):.1f} {wz(canal_pts[0][1]):.1f} " + " ".join(
        f"L {wx(x):.1f} {wz(z):.1f}" for x, z in canal_pts[1:]
    )

    # Village road / footpath
    road_pts = [(0, 12), (0, 26), (0, 36), (6, 44), (15, 53)]
    rd = f"M {wx(road_pts[0][0]):.1f} {wz(road_pts[0][1]):.1f} " + " ".join(
        f"L {wx(x):.1f} {wz(z):.1f}" for x, z in road_pts[1:]
    )

    # Stilt houses footprints (core + expanded hills + Ta Lang)
    houses = ""
    house_pts = [
        (-6.8, 16), (-7.0, 23), (-6.7, 30), (-6.6, 35.6), (6.8, 18), (6.6, 25), (6.9, 31),
        (-16, -9), (-17, 1.6), (-14.5, 10.7), (-10.8, -24.4), (0.0, -27.0), (10.3, -24.2), (13.8, -8.6), (13.9, 1.3), (12.6, 10.8),
        (-29.5, 16.5), (-29.5, 29.0), (-39.5, 4.0), (-39.5, 15.5),
        (43.2, 15.0), (43.2, 31.5), (45.5, -6.5),
        (-21.0, -34.0), (25.0, -35.5), (17.5, -35.5),
        (-15.0, 51.0), (36.0, 49.5), (36.0, 57.5),
        (8.5, 70.5), (9.5, 76.8), (8.0, 83.5),
        (-12.5, 72.5), (-12.5, 83.0), (-12.5, 92.5), (27.5, 97.0),
    ]
    for hx, hz in house_pts:
        houses += f'<rect x="{wx(hx-2.1):.1f}" y="{wz(hz-1.8):.1f}" width="{(4.2/(WX1-WX0))*MAP_W:.1f}" height="{(3.6/(WZ1-WZ0))*MAP_H:.1f}" rx="2" fill="#8d6844" fill-opacity="0.62" stroke="{INK}" stroke-width="1.4"/>'

    svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="{MAP_W}" height="{MAP_H}" viewBox="0 0 {MAP_W} {MAP_H}">
  <defs>
    <radialGradient id="parch" cx="0.5" cy="0.46" r="0.72">
      <stop offset="0%" stop-color="{IVORY}"/>
      <stop offset="55%" stop-color="{PAPER}"/>
      <stop offset="100%" stop-color="{PAPER_DK}"/>
    </radialGradient>
  </defs>

  <rect width="{MAP_W}" height="{MAP_H}" fill="url(#parch)"/>
  {grid}

  <!-- Multi-elevation hill terraces & sunken flood basin contours -->
  <g stroke="{OXIDE}" stroke-opacity="0.55" stroke-width="1.8" stroke-dasharray="6 4">
    <!-- West Levee & Orchard (+1.35..1.50) -->
    <rect x="{wx(-34.5):.1f}" y="{wz(6):.1f}" width="{wx(-20)-wx(-34.5):.1f}" height="{wz(38)-wz(6):.1f}" rx="8" fill="#8a7a52" fill-opacity="0.22"/>
    <!-- West Hilltop Overlook (+2.75) -->
    <rect x="{wx(-45.5):.1f}" y="{wz(-6):.1f}" width="{wx(-31.5)-wx(-45.5):.1f}" height="{wz(22)-wz(-6):.1f}" rx="10" fill="#6f5a3e" fill-opacity="0.28"/>
    <!-- East Levee (+1.85) -->
    <rect x="{wx(34):.1f}" y="{wz(4):.1f}" width="{wx(49)-wx(34):.1f}" height="{wz(42)-wz(4):.1f}" rx="8" fill="#8a7a52" fill-opacity="0.22"/>
    <!-- Watchtower Hill (+3.60) -->
    <rect x="{wx(39):.1f}" y="{wz(-12):.1f}" width="{wx(51)-wx(39):.1f}" height="{wz(4)-wz(-12):.1f}" rx="10" fill="{OXIDE}" fill-opacity="0.24"/>
    <!-- North West Hamlet (+0.85) & Broadcast Hill (+2.10) -->
    <rect x="{wx(-28):.1f}" y="{wz(-42):.1f}" width="{wx(-12)-wx(-28):.1f}" height="{wz(-24)-wz(-42):.1f}" rx="8" fill="#6b7e54" fill-opacity="0.22"/>
    <rect x="{wx(14):.1f}" y="{wz(-42):.1f}" width="{wx(32)-wx(14):.1f}" height="{wz(-24)-wz(-42):.1f}" rx="8" fill="#7d6442" fill-opacity="0.26"/>
    <!-- Temple Hill (+2.15) & School Teacher's Hill (+1.85) -->
    <rect x="{wx(-22):.1f}" y="{wz(42):.1f}" width="{wx(-5)-wx(-22):.1f}" height="{wz(58)-wz(42):.1f}" rx="8" fill="#6b7e54" fill-opacity="0.24"/>
    <rect x="{wx(26):.1f}" y="{wz(44):.1f}" width="{wx(44)-wx(26):.1f}" height="{wz(62)-wz(44):.1f}" rx="8" fill="#6b7e54" fill-opacity="0.24"/>
    <!-- Ta Lang West Hamlet (+0.95) & Red Mound Tier-2 Summit (+2.85) -->
    <rect x="{wx(-18):.1f}" y="{wz(67):.1f}" width="{wx(-4)-wx(-18):.1f}" height="{wz(97)-wz(67):.1f}" rx="8" fill="#6b7e54" fill-opacity="0.24"/>
    <rect x="{wx(21):.1f}" y="{wz(90):.1f}" width="{wx(32)-wx(21):.1f}" height="{wz(103)-wz(90):.1f}" rx="10" fill="{OXIDE}" fill-opacity="0.30"/>
  </g>

  <!-- East Sunken Flood Basin (-0.92m, flooded) -->
  <rect x="{wx(16):.1f}" y="{wz(10):.1f}" width="{wx(34)-wx(16):.1f}" height="{wz(36)-wz(10):.1f}" rx="10" fill="{TEAL}" fill-opacity="0.34" stroke="{TEAL}" stroke-width="2.2"/>
  <rect x="{wx(16):.1f}" y="{wz(21):.1f}" width="{wx(34)-wx(16):.1f}" height="{wz(24.5)-wz(21):.1f}" fill="#7a5638" fill-opacity="0.85" stroke="{INK}" stroke-width="1.2"/>

  <!-- Main canal channel -->
  <path d="{cd}" fill="none" stroke="{INK}" stroke-width="46" stroke-linecap="round" stroke-linejoin="round" stroke-opacity="0.28"/>
  <path d="{cd}" fill="none" stroke="{TEAL}" stroke-width="38" stroke-linecap="round" stroke-linejoin="round"/>
  <path d="{cd}" fill="none" stroke="{MIST}" stroke-width="10" stroke-linecap="round" stroke-linejoin="round" stroke-opacity="0.45"/>

  <!-- North Canal Footbridges -->
  <rect x="{wx(-7.0):.1f}" y="{wz(-23.5):.1f}" width="{wx(-4.0)-wx(-7.0):.1f}" height="{wz(-14.5)-wz(-23.5):.1f}" fill="#8c623d" stroke="{INK}" stroke-width="1.8"/>
  <rect x="{wx(5.0):.1f}" y="{wz(-23.5):.1f}" width="{wx(8.0)-wx(5.0):.1f}" height="{wz(-14.5)-wz(-23.5):.1f}" fill="#8c623d" stroke="{INK}" stroke-width="1.8"/>
  <!-- Ta Lang Bridge -->
  <rect x="{wx(0.5):.1f}" y="{wz(73.2):.1f}" width="{wx(6.2)-wx(0.5):.1f}" height="{wz(74.8)-wz(73.2):.1f}" fill="#8c623d" stroke="{INK}" stroke-width="1.6"/>

  <!-- Village footpath & motorbike track -->
  <path d="{rd}" fill="none" stroke="#6f4a2e" stroke-width="12" stroke-linecap="round" stroke-linejoin="round" stroke-opacity="0.5"/>
  <path d="{rd}" fill="none" stroke="{IVORY}" stroke-width="2" stroke-dasharray="6 6" stroke-linecap="round"/>

  <!-- Market precinct -->
  <rect x="{wx(-7.8):.1f}" y="{wz(-9.5):.1f}" width="{wx(7.2)-wx(-7.8):.1f}" height="{wz(11.5)-wz(-9.5):.1f}" rx="4" fill="#c79e65" fill-opacity="0.40" stroke="{INK}" stroke-width="2.0"/>
  <!-- Mali Grocery Shop -->
  <rect x="{wx(-10.5):.1f}" y="{wz(-5.5):.1f}" width="{wx(-5.5)-wx(-10.5):.1f}" height="{wz(-0.5)-wz(-5.5):.1f}" fill="{OXIDE}" fill-opacity="0.65" stroke="{INK}" stroke-width="2.0"/>
  <!-- Pump House 2 -->
  <rect x="{wx(-14.5):.1f}" y="{wz(-8.8):.1f}" width="{wx(-9.2)-wx(-14.5):.1f}" height="{wz(-3.6)-wz(-8.8):.1f}" fill="{INK}" fill-opacity="0.35" stroke="{OXIDE}" stroke-width="2.0"/>
  <!-- Wat Khlong Tan Temple -->
  <rect x="{wx(4.5):.1f}" y="{wz(42.5):.1f}" width="{wx(12.2)-wx(4.5):.1f}" height="{wz(49.2)-wz(42.5):.1f}" fill="{OXIDE}" fill-opacity="0.42" stroke="{INK}" stroke-width="2.0"/>
  <!-- School -->
  <rect x="{wx(12.5):.1f}" y="{wz(50.5):.1f}" width="{wx(20.5)-wx(12.5):.1f}" height="{wz(57.5)-wz(50.5):.1f}" fill="{TEAL}" fill-opacity="0.38" stroke="{INK}" stroke-width="2.0"/>
  <!-- Loudspeaker Tower -->
  <circle cx="{wx(13.2):.1f}" cy="{wz(-20.5):.1f}" r="11" fill="{OXIDE}" stroke="{INK}" stroke-width="2.0"/>
  <!-- Village Spirit Shrine -->
  <polygon points="{wx(0):.1f},{wz(37.8)-10:.1f} {wx(0)+9:.1f},{wz(37.8):.1f} {wx(0):.1f},{wz(37.8)+10:.1f} {wx(0)-9:.1f},{wz(37.8):.1f}" fill="{BRASS}" stroke="{INK}" stroke-width="1.8"/>
  <!-- Ta Lang Old Teak -->
  <circle cx="{wx(10.5):.1f}" cy="{wz(88.5):.1f}" r="12" fill="#2c4a32" fill-opacity="0.72" stroke="{INK}" stroke-width="1.8"/>

  {houses}

  <!-- Compass rose top-right -->
  <g transform="translate(906, 128)">
    <circle r="48" fill="{IVORY}" fill-opacity="0.58" stroke="{INK}" stroke-width="2.4"/>
    <circle r="40" fill="none" stroke="{OXIDE}" stroke-width="1.2"/>
    <polygon points="0,-38 8,0 0,38 -8,0" fill="{INK}"/>
    <polygon points="0,-38 8,0 0,0" fill="{OXIDE}"/>
    <polygon points="-36,0 0,-7 36,0 0,7" fill="{INK}" fill-opacity="0.55"/>
    <text x="0" y="-54" text-anchor="middle" font-family="Norasi, serif" font-weight="700" font-size="20" fill="{OXIDE}">น / N</text>
  </g>

  <!-- Double ruled outer survey border -->
  <rect x="20" y="20" width="{MAP_W-40}" height="{MAP_H-40}" fill="none" stroke="{INK}" stroke-width="4.2"/>
  <rect x="30" y="30" width="{MAP_W-60}" height="{MAP_H-60}" fill="none" stroke="{OXIDE}" stroke-width="1.6"/>

  <!-- Archive stamp bottom-left -->
  <g transform="translate(208, 1170) rotate(-3)">
    <rect x="-156" y="-44" width="312" height="88" fill="{OXIDE}" fill-opacity="0.1" stroke="{OXIDE}" stroke-width="3.2"/>
    <rect x="-148" y="-36" width="296" height="72" fill="none" stroke="{OXIDE}" stroke-width="1.2"/>
  </g>
</svg>'''

    out_png = UI_DIR / "world_map.png"
    render_svg(svg, out_png, MAP_W, MAP_H)

    img = Image.open(out_png).convert("RGBA")
    draw = ImageDraw.Draw(img)
    f_title = ImageFont.truetype(FONT_BOLD, 32)
    f_lbl = ImageFont.truetype(FONT_BOLD, 17)
    f_sub = ImageFont.truetype(FONT_TYPE, 12)

    draw.rectangle([42, 42, 560, 126], fill=(245, 236, 212, 232), outline=(23, 38, 39, 255), width=2)
    draw.text((58, 48), "แผนที่สำรวจคลองตาล · ๒๕๔๗ (ขยาย)", font=f_title, fill=(23, 38, 39, 255))
    draw.text((60, 94), "BAN KHLONG TAN & TA LANG  /  2.5x ELEVATION SURVEY", font=f_sub, fill=(156, 72, 49, 255))

    labels = [
        (-21.5, -26.5, "ชุมชนเหนือตก (+0.9m)", "WEST NORTH HAMLET"),
        (23.0, -39.5, "เนินหอกระจาย (+2.1m)", "BROADCAST HILL"),
        (-38.0, 2.0, "สันเขาตก (+2.8m)", "WEST HILLTOP"),
        (-29.0, 22.0, "สวนตะวันตก (+1.4m)", "ORCHARD RIDGE"),
        (45.0, -10.5, "หอคอย (+3.6m)", "WATCHTOWER"),
        (25.0, 14.5, "แอ่งน้ำท่วม (-0.9m)", "SUNKEN BASIN"),
        (42.0, 24.0, "คันดินออก (+1.9m)", "EAST LEVEE"),
        (0.0, 1.5, "ตลาดคลองตาล", "MARKET"),
        (-13.5, 43.0, "เนินวัด (+2.2m)", "TEMPLE HILL"),
        (8.5, 46.0, "วัดคลองตาล", "TEMPLE"),
        (35.0, 44.5, "เนินครู (+1.9m)", "TEACHER HILL"),
        (-12.0, 79.0, "ตาล่างตก (+1.0m)", "WEST BANK"),
        (10.0, 79.0, "ตาล่าง · เรือนแพ", "TA LANG SHEDS"),
        (26.5, 104.5, "ยอดเนินดินแดง (+2.9m)", "RED MOUND SUMMIT"),
    ]
    for lx, lz, th, en in labels:
        px, py = int(wx(lx)), int(wz(lz))
        bb = draw.textbbox((0, 0), th, font=f_lbl)
        tw = bb[2] - bb[0]
        eb = draw.textbbox((0, 0), en, font=f_sub)
        ew = eb[2] - eb[0]
        bw = max(tw, ew) // 2 + 6
        draw.rectangle([px - bw, py - 3, px + bw, py + 34], fill=(245, 236, 212, 224), outline=(23, 38, 39, 95), width=1)
        draw.text((px - tw // 2, py - 2), th, font=f_lbl, fill=(23, 38, 39, 255))
        draw.text((px - ew // 2, py + 19), en, font=f_sub, fill=(110, 48, 32, 245))

    stamp_layer = Image.new("RGBA", (320, 96), (0, 0, 0, 0))
    sd = ImageDraw.Draw(stamp_layer)
    t1 = "ฝ่ายสำรวจ · ตุลาคม ๒๕๔๗"
    b1 = sd.textbbox((0, 0), t1, font=f_lbl)
    sd.text(((320 - (b1[2] - b1[0])) // 2, 16), t1, font=f_lbl, fill=(156, 72, 49, 240))
    t2 = "ELEV -0.9m .. +3.6m · FLOOD ZONES"
    b2 = sd.textbbox((0, 0), t2, font=f_sub)
    sd.text(((320 - (b2[2] - b2[0])) // 2, 50), t2, font=f_sub, fill=(156, 72, 49, 225))
    stamp_rot = stamp_layer.rotate(3, resample=Image.BICUBIC, expand=True)
    img.alpha_composite(stamp_rot, (208 - stamp_rot.width // 2, 1170 - stamp_rot.height // 2))

    arr = np.array(img, dtype=np.float32)
    rng = np.random.default_rng(2004)
    arr[:, :, :3] = np.clip(arr[:, :, :3] + rng.normal(0.0, 5.5, (MAP_H, MAP_W, 1)), 0, 255)
    Image.fromarray(arr.astype(np.uint8), "RGBA").save(out_png, "PNG")
    print(f"Built {out_png}")


# 10 Canon Ghost Ink-Wash Field Sketches (Thai woodblock-noir horror craft)
GHOSTS = {
    "g01": ("G01 · พรายน้ำผู้รอเรือ", f'''
      <path d="M0 0 H320 V146 H0 Z" fill="{DEEP}" fill-opacity="0.14"/>
      <g stroke="{INK}" stroke-opacity="0.18" stroke-width="1.2">
        <line x1="28" y1="0" x2="14" y2="146"/><line x1="92" y1="0" x2="80" y2="146"/>
        <line x1="234" y1="0" x2="220" y2="146"/><line x1="286" y1="0" x2="274" y2="146"/>
      </g>
      <circle cx="160" cy="78" r="56" fill="{MIST}" fill-opacity="0.34"/>
      <!-- Water ripples -->
      <path d="M0 148 Q64 134 128 148 T256 144 T320 150 L320 200 L0 200 Z" fill="{TEAL}"/>
      <path d="M0 164 Q80 154 160 166 T320 160 L320 200 L0 200 Z" fill="{INK}" fill-opacity="0.45"/>
      <!-- Flowing drowned silk/hair & ragged sleeves -->
      <path d="M138 56 C106 72 86 108 66 156 L92 152 C104 120 122 98 136 90 Z" fill="{INK}"/>
      <path d="M180 54 C214 70 232 108 250 156 L222 150 C210 118 194 98 180 90 Z" fill="{INK}"/>
      <path d="M136 74 L126 154 L196 154 L184 74 C174 62 146 62 136 74 Z" fill="{TEAL}" stroke="{INK}" stroke-width="2.5"/>
      <path d="M142 74 L136 154 M156 80 L152 154 M172 78 L178 154 M182 82 L188 154" stroke="{INK}" stroke-width="2.5"/>
      <!-- Long wet hair crowning pale face -->
      <path d="M138 66 C136 36 184 36 182 66 L190 122 L176 92 L172 64 C166 56 154 56 148 64 L144 96 L130 124 Z" fill="{INK}"/>
      <ellipse cx="160" cy="64" rx="12" ry="15" fill="{MIST}" stroke="{INK}" stroke-width="2"/>
      <ellipse cx="155" cy="63" rx="2.6" ry="3.8" fill="{DEEP}"/>
      <ellipse cx="165" cy="63" rx="2.6" ry="3.8" fill="{DEEP}"/>
      <circle cx="155" cy="62" r="0.9" fill="{IVORY}"/>
      <circle cx="165" cy="62" r="0.9" fill="{IVORY}"/>
      <path d="M110 154 Q160 144 212 154 M88 172 Q160 162 232 172" fill="none" stroke="{IVORY}" stroke-opacity="0.58" stroke-width="2"/>'''),
    "g02": ("G02 · ผีตายโหงริมคัน", f'''
      <path d="M0 150 Q110 132 220 148 T320 142 L320 200 L0 200 Z" fill="{INK}" fill-opacity="0.34"/>
      <path d="M16 144 L22 44 M38 146 L48 56 M280 144 L274 36 M302 146 L296 52" stroke="{INK}" stroke-opacity="0.45" stroke-width="7"/>
      <path d="M148 164 L144 112 L152 82 L168 82 L176 112 L172 164" fill="{INK}"/>
      <path d="M150 86 L124 128 L128 148 M170 86 L196 124 L190 148" fill="none" stroke="{INK}" stroke-width="7" stroke-linecap="round" stroke-linejoin="round"/>
      <!-- Emaciated ribcage & torn waist cloth -->
      <path d="M140 122 L180 122 L186 158 L168 146 L160 162 L148 148 L136 158 Z" fill="{TEAL}" stroke="{INK}" stroke-width="2"/>
      <path d="M146 96 H174 M148 104 H172 M148 112 H172" stroke="{PAPER}" stroke-opacity="0.65" stroke-width="1.6"/>
      <path d="M138 78 L184 96" stroke="{OXIDE}" stroke-width="3.2" stroke-dasharray="5 3"/>
      <path d="M148 64 C146 42 174 42 172 64 C172 78 166 84 160 84 C154 84 148 78 148 64 Z" fill="{INK}"/>
      <circle cx="155" cy="64" r="2.2" fill="{OXIDE}"/>
      <circle cx="165" cy="64" r="2.2" fill="{OXIDE}"/>
      <path d="M154 74 Q160 71 166 74" stroke="{OXIDE}" stroke-width="1.8" fill="none"/>'''),
    "g03": ("G03 · ผีโขมด", f'''
      <path d="M0 132 Q90 118 175 138 T320 126 L320 200 L0 200 Z" fill="{DEEP}" fill-opacity="0.62"/>
      <path d="M0 156 Q80 148 160 158 T320 152" fill="none" stroke="{MIST}" stroke-opacity="0.35" stroke-width="2"/>
      <!-- Paddy stalks silhouettes -->
      <path d="M36 178 Q42 128 62 110 M52 178 Q50 136 74 122 M276 178 Q266 132 246 112 M260 178 Q254 142 238 128" fill="none" stroke="{INK}" stroke-width="3" stroke-linecap="round"/>
      <circle cx="164" cy="92" r="58" fill="{BRASS}" fill-opacity="0.18"/>
      <circle cx="164" cy="92" r="34" fill="{BRASS}" fill-opacity="0.34"/>
      <path d="M164 46 C182 70 190 96 164 124 C138 96 146 70 164 46 Z" fill="{BRASS}"/>
      <path d="M164 62 C174 78 178 96 164 114 C150 96 154 78 164 62 Z" fill="{IVORY}"/>
      <ellipse cx="164" cy="146" rx="48" ry="8" fill="{BRASS}" fill-opacity="0.22"/>
      <circle cx="96" cy="112" r="10" fill="{TEAL}" fill-opacity="0.55"/>
      <circle cx="242" cy="116" r="12" fill="{OXIDE}" fill-opacity="0.45"/>'''),
    "g04": ("G04 · กระสือ / เงามือ", f'''
      <path d="M0 0 H320 V194 H0 Z" fill="{DEEP}" fill-opacity="0.18"/>
      <!-- Wall planks -->
      <g stroke="{INK}" stroke-opacity="0.25" stroke-width="1.6">
        <line x1="60" y1="6" x2="60" y2="194"/><line x1="120" y1="6" x2="120" y2="194"/>
        <line x1="180" y1="6" x2="180" y2="194"/><line x1="240" y1="6" x2="240" y2="194"/>
      </g>
      <!-- Wall shadow aura & reaching hands -->
      <path d="M120 188 C108 110 128 32 162 28 C196 32 214 110 198 188 Z" fill="{INK}" fill-opacity="0.72"/>
      <path d="M128 112 L74 88 M74 88 L60 76 M74 88 L56 88 M74 88 L62 102" fill="none" stroke="{INK}" stroke-width="5" stroke-linecap="round"/>
      <path d="M192 106 L246 80 M246 80 L258 68 M246 80 L264 82 M246 80 L254 96" fill="none" stroke="{INK}" stroke-width="5" stroke-linecap="round"/>
      <!-- Head & hanging viscera silhouette (stylized ink-wash, tasteful folklore horror) -->
      <circle cx="160" cy="72" r="36" fill="{OXIDE}" fill-opacity="0.24"/>
      <path d="M140 68 C140 42 180 42 180 68 C184 92 172 102 160 102 C148 102 136 92 140 68 Z" fill="{PAPER}" stroke="{INK}" stroke-width="2.6"/>
      <path d="M136 68 C134 38 186 38 184 68 L188 108 L174 82 C166 56 154 56 146 82 L132 108 Z" fill="{INK}"/>
      <circle cx="152" cy="72" r="2.8" fill="{OXIDE}"/><circle cx="168" cy="72" r="2.8" fill="{OXIDE}"/>
      <path d="M148 102 C142 132 156 148 144 182 M160 104 C168 136 150 156 162 186 M172 102 C182 132 172 152 184 178"
            fill="none" stroke="{OXIDE}" stroke-width="4" stroke-linecap="round"/>'''),
    "g05": ("G05 · กระหัง", f'''
      <path d="M0 154 Q100 138 200 156 T320 146 L320 200 L0 200 Z" fill="{TEAL}" fill-opacity="0.45"/>
      <!-- Moon behind storm clouds -->
      <circle cx="160" cy="84" r="52" fill="{IVORY}" fill-opacity="0.42"/>
      <!-- Woven winnowing-basket wings (กระด้ง) -->
      <path d="M156 84 C118 42 62 46 34 86 C64 114 112 114 152 98 Z" fill="{INK}" stroke="{BRASS}" stroke-width="2"/>
      <path d="M164 84 C202 42 258 46 286 86 C256 114 208 114 168 98 Z" fill="{INK}" stroke="{BRASS}" stroke-width="2"/>
      <path d="M62 78 L128 88 M72 94 L132 96 M258 78 L192 88 M248 94 L188 96" stroke="{BRASS}" stroke-opacity="0.45" stroke-width="1.5"/>
      <!-- Silhouette torso + pestle -->
      <path d="M150 76 C150 62 170 62 170 76 L172 138 L148 138 Z" fill="{INK}"/>
      <path d="M150 138 L138 176 M170 138 L182 176" stroke="{OXIDE}" stroke-width="4.5" stroke-linecap="round"/>
      <path d="M24 128 Q160 112 296 130" fill="none" stroke="{MIST}" stroke-width="2" stroke-dasharray="12 6"/>'''),
    "g06": ("G06 · ผีอำ", f'''
      <path d="M0 0 H320 V200 H0 Z" fill="{DEEP}" fill-opacity="0.22"/>
      <!-- Bamboo bedframe & sleeping mat -->
      <rect x="34" y="138" width="252" height="32" rx="3" fill="{TEAL}" stroke="{INK}" stroke-width="2.6"/>
      <rect x="44" y="170" width="12" height="22" fill="{INK}"/><rect x="264" y="170" width="12" height="22" fill="{INK}"/>
      <ellipse cx="86" cy="130" rx="22" ry="11" fill="{PAPER}" stroke="{INK}" stroke-width="2.2"/>
      <path d="M62 136 C126 116 206 116 268 138" fill="none" stroke="{PAPER_DK}" stroke-width="12" stroke-linecap="round"/>
      <!-- Heavy ink-shadow figure crouching on sleeper's chest -->
      <path d="M116 124 C104 72 128 32 166 32 C204 32 228 72 214 124 Z" fill="{INK}"/>
      <path d="M132 124 L118 144 M200 124 L214 144" stroke="{INK}" stroke-width="8" stroke-linecap="round"/>
      <ellipse cx="150" cy="76" rx="7" ry="4" fill="{MIST}"/>
      <ellipse cx="182" cy="76" rx="7" ry="4" fill="{MIST}"/>
      <path d="M40 50 H102 M224 44 H284 M36 86 H88" stroke="{OXIDE}" stroke-opacity="0.45" stroke-width="2" stroke-dasharray="6 5"/>'''),
    "g07": ("G07 · เจ้าที่ / แม่ย่านาง", f'''
      <circle cx="160" cy="94" r="68" fill="{BRASS}" fill-opacity="0.22"/>
      <!-- Traditional Thai Spirit House (ศาลเพียงตา) -->
      <polygon points="90,78 160,26 230,78" fill="{OXIDE}" stroke="{INK}" stroke-width="2.6" stroke-linejoin="round"/>
      <path d="M90 78 L80 62 L98 72 M230 78 L240 62 L222 72" fill="{BRASS}" stroke="{INK}" stroke-width="1.8"/>
      <polygon points="160,12 165,30 155,30" fill="{BRASS}" stroke="{INK}" stroke-width="1.5"/>
      <polygon points="118,78 160,48 202,78" fill="{BRASS}" stroke="{INK}" stroke-width="2"/>
      <rect x="120" y="78" width="80" height="44" fill="{IVORY}" stroke="{INK}" stroke-width="2.4"/>
      <rect x="148" y="88" width="24" height="34" fill="{INK}"/>
      <circle cx="160" cy="100" r="5" fill="{BRASS}"/>
      <rect x="108" y="122" width="104" height="10" fill="{OXIDE}" stroke="{INK}" stroke-width="2"/>
      <rect x="150" y="132" width="20" height="58" fill="{PAPER}" stroke="{INK}" stroke-width="2.4"/>
      <path d="M128 122 C124 98 130 82 126 60" fill="none" stroke="{IVORY}" stroke-opacity="0.72" stroke-width="2"/>
      <path d="M192 122 C196 98 190 80 194 58" fill="none" stroke="{IVORY}" stroke-opacity="0.72" stroke-width="2"/>'''),
    "g08": ("G08 · ผีผูกของ", f'''
      <path d="M0 154 H320 V200 H0 Z" fill="{INK}" fill-opacity="0.32"/>
      <rect x="154" y="28" width="12" height="156" fill="{INK}"/>
      <!-- Bound hunched figure tied with sacred white cord -->
      <path d="M126 174 C122 118 136 86 160 86 C184 86 198 118 194 174 Z" fill="{TEAL}" stroke="{INK}" stroke-width="2.6"/>
      <ellipse cx="160" cy="70" rx="16" ry="19" fill="{INK}"/>
      <path d="M116 112 Q160 128 204 108 M114 134 Q160 116 206 138 M120 154 Q160 168 200 150" fill="none" stroke="{IVORY}" stroke-width="3.6" stroke-dasharray="6 3"/>
      <path d="M148 92 L176 172" stroke="{OXIDE}" stroke-width="3"/>
      <!-- Hanging wet evidence tag -->
      <rect x="188" y="132" width="38" height="24" rx="2" fill="{IVORY}" stroke="{OXIDE}" stroke-width="2.2" transform="rotate(8 207 144)"/>
      <line x1="194" y1="142" x2="220" y2="146" stroke="{INK}" stroke-width="1.8"/>'''),
    "g09": ("G09 · ผู้เฝ้าบานเบี่ยง (บอส)", f'''
      <!-- Heavy sluice frame & winch -->
      <rect x="64" y="22" width="192" height="164" fill="{DEEP}" fill-opacity="0.22" stroke="{INK}" stroke-width="5"/>
      <line x1="108" y1="22" x2="108" y2="186" stroke="{INK}" stroke-width="3.5"/>
      <line x1="212" y1="22" x2="212" y2="186" stroke="{INK}" stroke-width="3.5"/>
      <!-- Glowing oxide sluice wheel -->
      <circle cx="160" cy="102" r="46" fill="{OXIDE}" fill-opacity="0.24" stroke="{OXIDE}" stroke-width="4.5"/>
      <path d="M160 50 V154 M108 102 H212 M124 66 L196 138 M196 66 L124 138" stroke="{BRASS}" stroke-width="3"/>
      <!-- Boatman ngob hat & dragging rope emerging from frame -->
      <polygon points="108,82 160,44 212,82" fill="{INK}" stroke="{BRASS}" stroke-width="2"/>
      <path d="M40 162 Q160 112 282 168" fill="none" stroke="{PAPER}" stroke-width="6"/>
      <path d="M40 162 Q160 112 282 168" fill="none" stroke="{OXIDE}" stroke-width="2.5" stroke-dasharray="8 6"/>'''),
    "g10": ("G10 · ผู้ไร้ชื่อในท้องน้ำ", f'''
      <rect width="320" height="200" fill="{DEEP}" fill-opacity="0.34"/>
      <circle cx="160" cy="96" r="68" fill="{TEAL}" fill-opacity="0.48"/>
      <circle cx="160" cy="96" r="48" fill="none" stroke="{BRASS}" stroke-width="2" stroke-dasharray="8 5"/>
      <!-- Dark rising canal wave & nameless colossal silhouette -->
      <path d="M0 116 Q80 78 160 114 T320 96 L320 200 L0 200 Z" fill="{DEEP}"/>
      <path d="M114 146 C112 58 208 58 206 146 Z" fill="{INK}" stroke="{MIST}" stroke-width="2.5"/>
      <path d="M132 94 H152 M168 94 H188" stroke="{IVORY}" stroke-width="3.2" stroke-linecap="round"/>
      <!-- Floating paper lanterns drifting upstream -->
      <g>
        <rect x="64" y="138" width="16" height="14" rx="2" fill="{BRASS}" stroke="{INK}" stroke-width="1.5"/>
        <circle cx="72" cy="144" r="14" fill="{BRASS}" fill-opacity="0.25"/>
        <rect x="234" y="130" width="18" height="16" rx="2" fill="{BRASS_LT}" stroke="{INK}" stroke-width="1.5"/>
        <circle cx="243" cy="138" r="16" fill="{BRASS}" fill-opacity="0.28"/>
      </g>
      <path d="M22 170 Q160 144 298 170 M64 186 Q160 166 256 186" fill="none" stroke="{MIST}" stroke-width="2.2" stroke-opacity="0.65"/>'''),
}


def build_bestiary() -> None:
    font = ImageFont.truetype(FONT_BOLD, 17)
    for gid, (title, art) in GHOSTS.items():
        svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="320" height="200" viewBox="0 0 320 200">
  <rect width="320" height="200" fill="{PAPER}"/>
  <rect x="6" y="6" width="308" height="188" fill="{PAPER_MID}" stroke="{INK}" stroke-width="2.4"/>
  <g opacity="0.2" stroke="{INK}" stroke-width="1">
    <line x1="6" y1="40" x2="314" y2="40"/><line x1="6" y1="80" x2="314" y2="80"/>
    <line x1="6" y1="120" x2="314" y2="120"/><line x1="6" y1="160" x2="314" y2="160"/>
  </g>
  {art}
  <rect x="6" y="6" width="308" height="188" fill="none" stroke="{INK}" stroke-width="2.4"/>
  <rect x="10" y="10" width="300" height="180" fill="none" stroke="{OXIDE}" stroke-width="1" stroke-opacity="0.6"/>
</svg>'''
        out_png = BESTIARY_DIR / f"{gid}.png"
        render_svg(svg, out_png, 320, 200)
        im = Image.open(out_png).convert("RGBA")
        arr = np.array(im, dtype=np.float32)
        rng = np.random.default_rng(abs(hash(gid)) % 100000)
        arr[:, :, :3] = np.clip(arr[:, :, :3] + rng.normal(0.0, 6.0, (200, 320, 1)), 0, 255)
        Image.fromarray(arr.astype(np.uint8), "RGBA").save(out_png, "PNG")

    # Contact sheet
    cols = 2
    keys = list(GHOSTS.keys())
    sheet = Image.new("RGB", (cols * 336 + 16, 5 * 238 + 16), (23, 38, 39))
    draw = ImageDraw.Draw(sheet)
    for i, gid in enumerate(keys):
        cx = 8 + (i % cols) * 336
        cy = 8 + (i // cols) * 238
        im = Image.open(BESTIARY_DIR / f"{gid}.png").convert("RGBA")
        sheet.paste(im, (cx + 8, cy + 4), im)
        draw.text((cx + 12, cy + 208), GHOSTS[gid][0], font=font, fill=(224, 203, 160))
    cs = HERE / "bestiary_sheet.png"
    sheet.save(cs)
    print(f"Built {len(keys)} bestiary cards and {cs}")


def main() -> None:
    build_world_map()
    build_bestiary()


if __name__ == "__main__":
    main()
