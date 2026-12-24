#!/usr/bin/env python3
"""MONSOON Phase 1A — Deterministic 2004 Thai Flood Noir UI Asset Builder.

Generates:
  - assets/ch1_menu/monsoon-logo.png (1600x520 transparent editorial masthead)
  - tools/ui_art/svg/monsoon-logo.svg (source SVG)
  - assets/ch1_menu/selected-paper.svg (crisp ruled rice-paper ledger strip)
  - assets/ui/icons/*.svg (25 crisp 48x48 ink-and-brass icons)
  - Portraits via build_portraits.py
  - World map & 10 Ghost Bestiary sketches via build_map_and_bestiary.py

Zero AI rasters. Cohesive palette matching art/tools/preview.png & mali_house.
"""
from pathlib import Path
import subprocess
import numpy as np
from PIL import Image, ImageDraw, ImageFont, ImageFilter

ROOT = Path(__file__).resolve().parents[2]
HERE = Path(__file__).resolve().parent
SVG_DIR = HERE / "svg"
ICON_DIR = ROOT / "assets/ui/icons"
SVG_DIR.mkdir(parents=True, exist_ok=True)
ICON_DIR.mkdir(parents=True, exist_ok=True)

# Unified 2004 Thai Flood Noir palette
INK = "#172627"
DEEP = "#0e1819"
TEAL = "#316360"
TEAL_LT = "#4e807b"
OXIDE = "#9c4831"
OXIDE_DK = "#6e3020"
BRASS = "#d79841"
BRASS_LT = "#ebd08e"
PAPER = "#e0cba0"
IVORY = "#f5ecd4"
PAPER_DK = "#bda678"
MIST = "#7ba8b0"

FONT_NORASI_BOLD = str(ROOT / "assets/fonts/Norasi-Bold.ttf")
FONT_TYPEWRITER = str(ROOT / "assets/fonts/TlwgTypewriter.ttf")


def render_svg_png(svg_text: str, out_png: Path, width: int, height: int) -> None:
    svg_path = SVG_DIR / (out_png.stem + ".svg")
    svg_path.write_text(svg_text, encoding="utf-8")
    subprocess.run(
        ["rsvg-convert", "-w", str(width), "-h", str(height), str(svg_path), "-o", str(out_png)],
        check=True,
    )


def add_paper_grain(img: Image.Image, strength: float = 9.0, seed: int = 2547) -> Image.Image:
    """Apply subtle tactile rice-paper grain strictly inside non-transparent pixels."""
    arr = np.array(img.convert("RGBA"), dtype=np.float32)
    rng = np.random.default_rng(seed)
    h, w, _ = arr.shape
    noise = rng.normal(0.0, strength, (h, w))
    # Slight horizontal woodblock fiber streak
    streak = rng.normal(0.0, strength * 0.45, (h, 1))
    delta = (noise + streak)[:, :, None]
    alpha_mask = (arr[:, :, 3:4] / 255.0)
    arr[:, :, :3] = np.clip(arr[:, :, :3] + delta * alpha_mask, 0, 255)
    return Image.fromarray(arr.astype(np.uint8), "RGBA")


def build_logo() -> None:
    """Build crisp 1600x520 editorial woodblock/ledger MONSOON masthead."""
    w, h = 1600, 520
    svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="{w}" height="{h}" viewBox="0 0 {w} {h}">
  <defs>
    <linearGradient id="ivoryGrad" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#faf3e0"/>
      <stop offset="68%" stop-color="{IVORY}"/>
      <stop offset="100%" stop-color="{PAPER}"/>
    </linearGradient>
    <linearGradient id="brassBar" x1="0" y1="0" x2="1" y2="0">
      <stop offset="0%" stop-color="{BRASS}" stop-opacity="0"/>
      <stop offset="12%" stop-color="{BRASS}" stop-opacity="0.95"/>
      <stop offset="50%" stop-color="{BRASS_LT}" stop-opacity="1"/>
      <stop offset="88%" stop-color="{BRASS}" stop-opacity="0.95"/>
      <stop offset="100%" stop-color="{BRASS}" stop-opacity="0"/>
    </linearGradient>
    <linearGradient id="waterBand" x1="0" y1="0" x2="1" y2="0">
      <stop offset="0%" stop-color="{TEAL}" stop-opacity="0"/>
      <stop offset="18%" stop-color="{TEAL}" stop-opacity="0.72"/>
      <stop offset="50%" stop-color="{TEAL_LT}" stop-opacity="0.85"/>
      <stop offset="82%" stop-color="{TEAL}" stop-opacity="0.72"/>
      <stop offset="100%" stop-color="{TEAL}" stop-opacity="0"/>
    </linearGradient>
    <filter id="inkDrop" x="-5%" y="-5%" width="110%" height="120%">
      <feDropShadow dx="0" dy="8" stdDeviation="3.5" flood-color="{DEEP}" flood-opacity="0.88"/>
    </filter>
  </defs>

  <!-- Subtle architectural backdrop plaque — dark teal woodblock rule behind wordmark -->
  <path d="M 105 92 L 1495 92 L 1495 96 L 105 96 Z" fill="{BRASS}" fill-opacity="0.38"/>
  <path d="M 165 104 L 1435 104" stroke="{MIST}" stroke-width="1.2" stroke-opacity="0.32" stroke-dasharray="6 8"/>

  <!-- Left & right broadcast mast / bamboo-stilt side registration ticks -->
  <g stroke="{BRASS}" stroke-opacity="0.65" stroke-width="2">
    <line x1="115" y1="74" x2="115" y2="112"/>
    <line x1="104" y1="94" x2="126" y2="94"/>
    <line x1="1485" y1="74" x2="1485" y2="112"/>
    <line x1="1474" y1="94" x2="1496" y2="94"/>
  </g>

  <!-- Faint monsoon diagonal rain strokes behind title (restrained, disciplined) -->
  <g stroke="{MIST}" stroke-opacity="0.16" stroke-width="1.6" stroke-linecap="round">
    <line x1="210" y1="54" x2="178" y2="275"/>
    <line x1="350" y1="40" x2="322" y2="245"/>
    <line x1="560" y1="50" x2="536" y2="215"/>
    <line x1="740" y1="36" x2="718" y2="200"/>
    <line x1="930" y1="48" x2="906" y2="225"/>
    <line x1="1120" y1="38" x2="1094" y2="240"/>
    <line x1="1290" y1="56" x2="1262" y2="258"/>
    <line x1="1420" y1="48" x2="1394" y2="242"/>
  </g>

  <!-- Architectural woodblock cut-out wordmark: MONSOON (layered shadow + crisp ivory) -->
  <g filter="url(#inkDrop)">
    <g transform="translate(800, 260)" text-anchor="middle">
      <text font-family="Norasi, serif" font-weight="700" font-size="184" letter-spacing="22"
            fill="{INK}" stroke="{INK}" stroke-width="14" stroke-linejoin="round">MONSOON</text>
      <text font-family="Norasi, serif" font-weight="700" font-size="184" letter-spacing="22"
            fill="url(#ivoryGrad)" stroke="{INK}" stroke-width="3.5" stroke-linejoin="round">MONSOON</text>
    </g>
  </g>

  <!-- Analog cassette reel ornament carved subtly at the waterline center -->
  <g transform="translate(800, 316)">
    <rect x="-560" y="-12" width="1120" height="24" fill="url(#waterBand)"/>
    <line x1="-610" y1="-12" x2="610" y2="-12" stroke="url(#brassBar)" stroke-width="2.5"/>
    <line x1="-540" y1="12" x2="540" y2="12" stroke="{BRASS}" stroke-width="1.4" stroke-opacity="0.65"/>
    <!-- Left floodgauge ticks -->
    <g stroke="{IVORY}" stroke-opacity="0.52" stroke-width="1.8">
      <line x1="-470" y1="-12" x2="-470" y2="-2"/>
      <line x1="-430" y1="-12" x2="-430" y2="-6"/>
      <line x1="-390" y1="-12" x2="-390" y2="-2"/>
      <line x1="-350" y1="-12" x2="-350" y2="-6"/>
      <line x1="-310" y1="-12" x2="-310" y2="-2"/>
      <line x1="310" y1="-12" x2="310" y2="-2"/>
      <line x1="350" y1="-12" x2="350" y2="-6"/>
      <line x1="390" y1="-12" x2="390" y2="-2"/>
      <line x1="430" y1="-12" x2="430" y2="-6"/>
      <line x1="470" y1="-12" x2="470" y2="-2"/>
    </g>
    <!-- Twin brass tape reel emblem integrated inside dark emblem plate -->
    <rect x="-86" y="-21" width="172" height="42" rx="6" fill="{INK}" stroke="{BRASS}" stroke-width="2.2"/>
    <g transform="translate(-44, 0)">
      <circle r="13" fill="{DEEP}" stroke="{BRASS}" stroke-width="2.2"/>
      <circle r="5" fill="{PAPER}"/>
      <line x1="0" y1="-11" x2="0" y2="-5" stroke="{BRASS}" stroke-width="2"/>
      <line x1="-9.5" y1="5.5" x2="-4.3" y2="2.5" stroke="{BRASS}" stroke-width="2"/>
      <line x1="9.5" y1="5.5" x2="4.3" y2="2.5" stroke="{BRASS}" stroke-width="2"/>
    </g>
    <g transform="translate(44, 0)">
      <circle r="13" fill="{DEEP}" stroke="{BRASS}" stroke-width="2.2"/>
      <circle r="5" fill="{PAPER}"/>
      <line x1="0" y1="-11" x2="0" y2="-5" stroke="{BRASS}" stroke-width="2"/>
      <line x1="-9.5" y1="5.5" x2="-4.3" y2="2.5" stroke="{BRASS}" stroke-width="2"/>
      <line x1="9.5" y1="5.5" x2="4.3" y2="2.5" stroke="{BRASS}" stroke-width="2"/>
    </g>
    <!-- Magnetic tape line connecting reels -->
    <line x1="-31" y1="10" x2="31" y2="10" stroke="{OXIDE}" stroke-width="2.6"/>
    <!-- Center playhead diamond -->
    <polygon points="0,-6 6,0 0,6 -6,0" fill="{OXIDE}" stroke="{PAPER}" stroke-width="1"/>
  </g>

  <!-- Crisp Thai rubber-stamp archive seal on upper right -->
  <g transform="translate(1418, 178) rotate(-7)">
    <rect x="-56" y="-42" width="112" height="84" rx="4" fill="{OXIDE}" fill-opacity="0.16" stroke="{OXIDE}" stroke-width="4.2"/>
    <rect x="-48" y="-34" width="96" height="68" rx="2" fill="none" stroke="{OXIDE}" stroke-width="1.6"/>
    <text x="0" y="-4" text-anchor="middle" font-family="TlwgTypewriter, monospace" font-size="16" font-weight="700" fill="{OXIDE}" letter-spacing="2">OCT</text>
    <text x="0" y="22" text-anchor="middle" font-family="Norasi, serif" font-size="28" font-weight="700" fill="{OXIDE}">๒๕๔๗</text>
  </g>

  <!-- Bottom hairline ledger accent -->
  <path d="M 285 456 L 1315 456" stroke="{BRASS}" stroke-opacity="0.45" stroke-width="1.5"/>
  <polygon points="800,451 806,456 800,461 794,456" fill="{OXIDE}"/>
</svg>'''

    out_png = ROOT / "assets/ch1_menu/monsoon-logo.png"
    render_svg_png(svg, out_png, w, h)

    # Render exact Thai subtitle with Pillow + bundled Norasi-Bold so shaping/tone marks are 100% authentic
    img = Image.open(out_png).convert("RGBA")
    overlay = Image.new("RGBA", img.size, (0, 0, 0, 0))
    draw = ImageDraw.Draw(overlay)
    sub_font = ImageFont.truetype(FONT_NORASI_BOLD, 56)
    kicker_font = ImageFont.truetype(FONT_TYPEWRITER, 22)

    sub_text = "มรสุม  ·  เสียงจากอีกฝั่ง"
    bbox = draw.textbbox((0, 0), sub_text, font=sub_font)
    tw = bbox[2] - bbox[0]
    tx = (w - tw) // 2
    ty = 368
    # Ink shadow pass
    draw.text((tx + 2, ty + 4), sub_text, font=sub_font, fill=(14, 24, 25, 225))
    draw.text((tx, ty), sub_text, font=sub_font, fill=(245, 236, 212, 255))

    kicker = "BAN KHLONG TAN  /  FILE 01  /  CENTRAL THAILAND"
    kb = draw.textbbox((0, 0), kicker, font=kicker_font)
    kw = kb[2] - kb[0]
    draw.text(((w - kw) // 2 + 1, 56 + 2), kicker, font=kicker_font, fill=(14, 24, 25, 210))
    draw.text(((w - kw) // 2, 56), kicker, font=kicker_font, fill=(215, 152, 65, 240))

    combined = Image.alpha_composite(img, overlay)
    combined = add_paper_grain(combined, strength=6.5, seed=2547)
    combined.save(out_png, "PNG")
    print(f"Built {out_png} ({combined.size[0]}x{combined.size[1]})")


def build_selected_paper() -> None:
    """Replace jagged SVG selection highlight with clean ruled rice-paper ledger slip."""
    svg = f'''<svg xmlns="http://www.w3.org/2000/svg" width="420" height="54" viewBox="0 0 420 54">
  <defs>
    <linearGradient id="slip" x1="0" y1="0" x2="1" y2="0">
      <stop offset="0%" stop-color="{IVORY}" stop-opacity="0.98"/>
      <stop offset="68%" stop-color="{PAPER}" stop-opacity="0.95"/>
      <stop offset="88%" stop-color="{PAPER_DK}" stop-opacity="0.72"/>
      <stop offset="100%" stop-color="{PAPER_DK}" stop-opacity="0"/>
    </linearGradient>
    <linearGradient id="edgeShade" x1="0" y1="0" x2="0" y2="1">
      <stop offset="0%" stop-color="#ffffff" stop-opacity="0.16"/>
      <stop offset="100%" stop-color="{INK}" stop-opacity="0.10"/>
    </linearGradient>
  </defs>
  <!-- Crisp ruled ledger strip with subtle angled tear on right -->
  <path d="M 0 3 L 410 3 L 416 9 L 408 18 L 418 28 L 409 39 L 415 47 L 406 51 L 0 51 Z" fill="url(#slip)"/>
  <path d="M 0 3 L 410 3 L 416 9 L 408 18 L 418 28 L 409 39 L 415 47 L 406 51 L 0 51 Z" fill="url(#edgeShade)"/>
  <!-- Oxide red vertical ledger margin bar -->
  <rect x="0" y="3" width="6" height="48" fill="{OXIDE}"/>
  <line x1="11" y1="3" x2="11" y2="51" stroke="{OXIDE}" stroke-opacity="0.42" stroke-width="1"/>
  <!-- Fine ledger horizontal guide lines -->
  <line x1="14" y1="11" x2="365" y2="11" stroke="{TEAL}" stroke-opacity="0.16" stroke-width="0.9"/>
  <line x1="14" y1="43" x2="365" y2="43" stroke="{TEAL}" stroke-opacity="0.22" stroke-width="1"/>
  <line x1="14" y1="47" x2="345" y2="47" stroke="{OXIDE}" stroke-opacity="0.18" stroke-width="0.8"/>
</svg>'''
    out = ROOT / "assets/ch1_menu/selected-paper.svg"
    out.write_text(svg, encoding="utf-8")
    print(f"Built {out}")


ICONS = {
    # 4 Signature Canon Tools
    "tool_tape": f'''
      <rect x="5" y="11" width="38" height="26" rx="3" fill="{INK}" stroke="{BRASS}" stroke-width="2.4"/>
      <rect x="9" y="15" width="30" height="8" rx="1" fill="{PAPER}" stroke="{INK}" stroke-width="1"/>
      <line x1="13" y1="19" x2="29" y2="19" stroke="{OXIDE}" stroke-width="1.6"/>
      <circle cx="16" cy="29" r="5" fill="{DEEP}" stroke="{BRASS_LT}" stroke-width="1.8"/>
      <circle cx="32" cy="29" r="5" fill="{DEEP}" stroke="{BRASS_LT}" stroke-width="1.8"/>
      <circle cx="16" cy="29" r="1.8" fill="{IVORY}"/>
      <circle cx="32" cy="29" r="1.8" fill="{IVORY}"/>
      <line x1="21" y1="29" x2="27" y2="29" stroke="{OXIDE}" stroke-width="2"/>''',
    "tool_bell": f'''
      <path d="M24 7 C20 7 19 10 19 12 L29 12 C29 10 28 7 24 7 Z" fill="{BRASS}" stroke="{INK}" stroke-width="1.8"/>
      <path d="M19 12 C13 15 11 26 8 34 L40 34 C37 26 35 15 29 12 Z" fill="{BRASS}" stroke="{INK}" stroke-width="2.2" stroke-linejoin="round"/>
      <path d="M15 34 C15 38 19 41 24 41 C29 41 33 38 33 34" fill="{BRASS_LT}" stroke="{INK}" stroke-width="2"/>
      <line x1="16" y1="19" x2="13" y2="30" stroke="{IVORY}" stroke-width="1.6" stroke-opacity="0.7" stroke-linecap="round"/>
      <circle cx="24" cy="39" r="3" fill="{OXIDE}"/>''',
    "tool_lantern": f'''
      <path d="M18 10 C18 6 30 6 30 10" fill="none" stroke="{BRASS}" stroke-width="2.2"/>
      <rect x="15" y="10" width="18" height="4" rx="1" fill="{INK}" stroke="{BRASS}" stroke-width="1.6"/>
      <path d="M14 14 L34 14 L31 35 L17 35 Z" fill="{TEAL}" stroke="{INK}" stroke-width="2.2"/>
      <polygon points="24,18 28,25 24,31 20,25" fill="{BRASS_LT}"/>
      <ellipse cx="24" cy="27" rx="3" ry="4" fill="{IVORY}"/>
      <line x1="17" y1="14" x2="19" y2="35" stroke="{INK}" stroke-width="1.6"/>
      <line x1="31" y1="14" x2="29" y2="35" stroke="{INK}" stroke-width="1.6"/>
      <rect x="14" y="35" width="20" height="6" rx="1.5" fill="{OXIDE}" stroke="{INK}" stroke-width="2"/>''',
    "tool_thread": f'''
      <circle cx="24" cy="24" r="15" fill="none" stroke="{IVORY}" stroke-width="2.6" stroke-dasharray="5 2.5"/>
      <circle cx="24" cy="24" r="9.5" fill="none" stroke="{BRASS}" stroke-width="2.2"/>
      <polygon points="24,8 27,20 39,24 27,28 24,40 21,28 9,24 21,20" fill="{OXIDE}" stroke="{INK}" stroke-width="1.6" stroke-linejoin="round"/>
      <circle cx="24" cy="24" r="3" fill="{BRASS_LT}"/>''',
    # 6 Dossier Tabs
    "tab_map": f'''
      <path d="M6 12 L18 8 L30 13 L42 9 L42 36 L30 40 L18 35 L6 39 Z" fill="{PAPER}" stroke="{INK}" stroke-width="2.2" stroke-linejoin="round"/>
      <line x1="18" y1="8" x2="18" y2="35" stroke="{INK}" stroke-width="1.6"/>
      <line x1="30" y1="13" x2="30" y2="40" stroke="{INK}" stroke-width="1.6"/>
      <path d="M24 14 C21 20 26 24 23 32" fill="none" stroke="{TEAL}" stroke-width="3.2" stroke-linecap="round"/>
      <circle cx="35" cy="22" r="3" fill="{OXIDE}"/>''',
    "tab_quests": f'''
      <rect x="10" y="6" width="28" height="36" rx="2" fill="{PAPER}" stroke="{INK}" stroke-width="2.2"/>
      <rect x="10" y="6" width="6" height="36" fill="{OXIDE}"/>
      <line x1="20" y1="15" x2="33" y2="15" stroke="{INK}" stroke-width="2.2"/>
      <line x1="20" y1="23" x2="33" y2="23" stroke="{TEAL}" stroke-width="2"/>
      <line x1="20" y1="31" x2="29" y2="31" stroke="{INK}" stroke-width="2"/>
      <polygon points="34,30 37,33 34,36 31,33" fill="{BRASS}"/>''',
    "tab_inventory": f'''
      <path d="M12 16 L36 16 L39 40 L9 40 Z" fill="{BRASS}" stroke="{INK}" stroke-width="2.2" stroke-linejoin="round"/>
      <path d="M17 16 C17 9 31 9 31 16" fill="none" stroke="{INK}" stroke-width="2.6"/>
      <rect x="19" y="23" width="10" height="8" rx="1" fill="{PAPER}" stroke="{INK}" stroke-width="1.8"/>
      <line x1="12" y1="26" x2="19" y2="26" stroke="{INK}" stroke-width="1.6"/>
      <line x1="29" y1="26" x2="36" y2="26" stroke="{INK}" stroke-width="1.6"/>''',
    "tab_party": f'''
      <circle cx="24" cy="15" r="7" fill="{PAPER}" stroke="{INK}" stroke-width="2.2"/>
      <path d="M11 39 C11 29 17 25 24 25 C31 25 37 29 37 39 Z" fill="{TEAL}" stroke="{INK}" stroke-width="2.2"/>
      <circle cx="11" cy="20" r="4.5" fill="{PAPER_DK}" stroke="{INK}" stroke-width="1.8"/>
      <circle cx="37" cy="20" r="4.5" fill="{PAPER_DK}" stroke="{INK}" stroke-width="1.8"/>''',
    "tab_evidence": f'''
      <rect x="7" y="9" width="34" height="30" rx="2" fill="{PAPER}" stroke="{INK}" stroke-width="2.2"/>
      <circle cx="16" cy="18" r="3" fill="{OXIDE}"/>
      <circle cx="32" cy="17" r="3" fill="{OXIDE}"/>
      <circle cx="24" cy="31" r="3" fill="{BRASS}"/>
      <line x1="16" y1="18" x2="32" y2="17" stroke="{OXIDE}" stroke-width="1.6"/>
      <line x1="16" y1="18" x2="24" y2="31" stroke="{OXIDE}" stroke-width="1.6"/>
      <line x1="32" y1="17" x2="24" y2="31" stroke="{TEAL}" stroke-width="1.6" stroke-dasharray="3 2"/>''',
    "tab_bestiary": f'''
      <path d="M12 38 C12 22 14 9 24 9 C34 9 36 22 36 38 L31 34 L27 39 L24 34 L20 39 L17 34 Z" fill="{MIST}" stroke="{INK}" stroke-width="2.2" stroke-linejoin="round"/>
      <ellipse cx="20" cy="21" rx="2.4" ry="3.2" fill="{INK}"/>
      <ellipse cx="28" cy="21" rx="2.4" ry="3.2" fill="{INK}"/>
      <path d="M21 29 Q24 26 27 29" fill="none" stroke="{INK}" stroke-width="2"/>''',
    # 8 Party Command Wheel Icons
    "order_follow": f'''
      <path d="M10 34 L24 12 L38 34 L24 26 Z" fill="{BRASS}" stroke="{INK}" stroke-width="2.2" stroke-linejoin="round"/>''',
    "order_hold": f'''
      <rect x="13" y="10" width="8" height="28" rx="1.5" fill="{PAPER}" stroke="{INK}" stroke-width="2.2"/>
      <rect x="27" y="10" width="8" height="28" rx="1.5" fill="{PAPER}" stroke="{INK}" stroke-width="2.2"/>''',
    "order_heal": f'''
      <circle cx="24" cy="24" r="16" fill="{TEAL}" stroke="{INK}" stroke-width="2.2"/>
      <path d="M20 13 H28 V20 H35 V28 H28 V35 H20 V28 H13 V20 H20 Z" fill="{IVORY}" stroke="{INK}" stroke-width="1.5"/>''',
    "order_investigate": f'''
      <circle cx="21" cy="21" r="11" fill="{PAPER}" fill-opacity="0.25" stroke="{BRASS_LT}" stroke-width="2.8"/>
      <line x1="29" y1="29" x2="40" y2="40" stroke="{BRASS}" stroke-width="4.2" stroke-linecap="round"/>
      <circle cx="18" cy="18" r="3" fill="{IVORY}" fill-opacity="0.7"/>''',
    "order_defend": f'''
      <path d="M24 7 L38 13 V24 C38 33 32 38 24 42 C16 38 10 33 10 24 V13 Z" fill="{TEAL}" stroke="{BRASS}" stroke-width="2.4" stroke-linejoin="round"/>
      <path d="M24 12 L24 37" stroke="{BRASS_LT}" stroke-width="1.8"/>''',
    "order_attack": f'''
      <path d="M11 37 L35 13" stroke="{OXIDE}" stroke-width="4" stroke-linecap="round"/>
      <path d="M26 11 L37 11 L37 22 Z" fill="{BRASS}" stroke="{INK}" stroke-width="1.8"/>
      <path d="M11 37 L18 30 M11 37 L16 40" stroke="{IVORY}" stroke-width="2.2" stroke-linecap="round"/>''',
    "order_retreat": f'''
      <path d="M36 24 H13" stroke="{IVORY}" stroke-width="3.2" stroke-linecap="round"/>
      <path d="M21 15 L12 24 L21 33" fill="none" stroke="{OXIDE}" stroke-width="3.2" stroke-linecap="round" stroke-linejoin="round"/>''',
    "order_conserve": f'''
      <path d="M17 11 H31 L27 24 L31 37 H17 L21 24 Z" fill="{PAPER}" stroke="{INK}" stroke-width="2.2" stroke-linejoin="round"/>
      <line x1="15" y1="11" x2="33" y2="11" stroke="{BRASS}" stroke-width="3"/>
      <line x1="15" y1="37" x2="33" y2="37" stroke="{BRASS}" stroke-width="3"/>''',
    # Map & Weather Icons
    "map_pin_player": f'''
      <polygon points="24,6 37,39 24,31 11,39" fill="{BRASS_LT}" stroke="{INK}" stroke-width="2.5" stroke-linejoin="round"/>''',
    "map_pin_quest": f'''
      <polygon points="24,6 39,24 24,42 9,24" fill="{OXIDE}" stroke="{IVORY}" stroke-width="2.2"/>
      <circle cx="24" cy="24" r="4.5" fill="{BRASS_LT}"/>''',
    "map_pin_boat": f'''
      <path d="M6 27 Q24 38 42 27 L38 22 H10 Z" fill="{BRASS}" stroke="{INK}" stroke-width="2.2"/>
      <path d="M24 22 V9 L35 19 Z" fill="{PAPER}" stroke="{INK}" stroke-width="1.8"/>
      <path d="M8 38 Q16 34 24 38 T40 38" fill="none" stroke="{MIST}" stroke-width="2.2"/>''',
    "map_pin_moto": f'''
      <circle cx="13" cy="31" r="6" fill="none" stroke="{IVORY}" stroke-width="2.5"/>
      <circle cx="35" cy="31" r="6" fill="none" stroke="{IVORY}" stroke-width="2.5"/>
      <path d="M13 31 L21 20 H30 L35 31 M28 20 L31 13 H36" fill="none" stroke="{BRASS}" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"/>''',
    "map_pin_shrine": f'''
      <polygon points="10,20 24,8 38,20" fill="{OXIDE}" stroke="{INK}" stroke-width="2"/>
      <rect x="14" y="20" width="20" height="10" fill="{BRASS}" stroke="{INK}" stroke-width="2"/>
      <rect x="21" y="30" width="6" height="12" fill="{PAPER}" stroke="{INK}" stroke-width="2"/>''',
    "weather_rain": f'''
      <path d="M13 24 C9 24 7 21 8 18 C9 15 12 14 14 14 C16 9 23 8 27 12 C32 10 38 13 38 19 C38 22 36 24 33 24 Z" fill="{MIST}" stroke="{INK}" stroke-width="2"/>
      <line x1="16" y1="29" x2="13" y2="39" stroke="{PAPER}" stroke-width="2.2" stroke-linecap="round"/>
      <line x1="25" y1="29" x2="22" y2="39" stroke="{PAPER}" stroke-width="2.2" stroke-linecap="round"/>
      <line x1="34" y1="29" x2="31" y2="39" stroke="{PAPER}" stroke-width="2.2" stroke-linecap="round"/>''',
    "weather_storm": f'''
      <path d="M12 22 C8 22 6 19 7 16 C8 13 11 12 13 12 C16 7 23 6 27 10 C32 8 38 11 38 17 C38 20 36 22 33 22 Z" fill="{TEAL}" stroke="{INK}" stroke-width="2"/>
      <polygon points="25,22 18,33 24,33 21,43 32,29 26,29" fill="{BRASS_LT}" stroke="{INK}" stroke-width="1.6" stroke-linejoin="round"/>''',
    "weather_mist": f'''
      <path d="M8 16 Q18 12 28 16 T40 16" fill="none" stroke="{MIST}" stroke-width="2.8" stroke-linecap="round"/>
      <path d="M6 25 Q18 21 30 25 T42 25" fill="none" stroke="{IVORY}" stroke-width="2.8" stroke-linecap="round"/>
      <path d="M10 34 Q20 30 30 34 T40 34" fill="none" stroke="{TEAL_LT}" stroke-width="2.8" stroke-linecap="round"/>''',
}


def build_icons() -> None:
    for name, body in ICONS.items():
        svg = f'<svg xmlns="http://www.w3.org/2000/svg" width="48" height="48" viewBox="0 0 48 48">{body}\n</svg>\n'
        (ICON_DIR / f"{name}.svg").write_text(svg, encoding="utf-8")
    print(f"Built {len(ICONS)} SVG icons in {ICON_DIR}")


def main() -> None:
    build_logo()
    build_selected_paper()
    build_icons()
    import build_portraits
    build_portraits.main()
    import build_map_and_bestiary
    build_map_and_bestiary.main()
    print("All Phase 1A UI assets built cleanly.")


if __name__ == "__main__":
    main()
