"""Thai spirit house (san phra phum) — ornate miniature temple on a pedestal pole.
Usage: python3 build_shrine.py out.glb"""
import sys, math, io
from pathlib import Path
from PIL import Image, ImageEnhance, ImageFilter
from glbkit import GlbKit

out = sys.argv[1] if len(sys.argv) > 1 else '/home/ubuntu/monsoon_assets/shrine.glb'
MAT = Path('/home/ubuntu/tools/monsoon/assets/models/districts')

k = GlbKit(seed=88)

board = Image.open(MAT / 'landing_booth_wharf_ironwood.jpg').convert('RGB')
board = ImageEnhance.Color(board).enhance(0.6)
raw = io.BytesIO(); board.save(raw, 'JPEG', quality=88)
wood_bytes = raw.getvalue()

k.mat('goldwood', [0.95, 0.78, 0.42], wood_bytes, roughness=0.5)
k.mat('redwood', [0.62, 0.24, 0.16], wood_bytes)
k.mat('whitewash', [0.92, 0.90, 0.84], None, roughness=0.7)
k.mat('goldtrim', [0.98, 0.82, 0.35], None, metallic=0.65, roughness=0.35)
k.mat('zinc', [0.79, 0.82, 0.82], (MAT / 'market_walk_awning_zinc.jpg').read_bytes(), metallic=0.28, roughness=0.48)

# pedestal pole + flared base
k.group = 'Pedestal'
k.box(0, 0.12, 0, 0.30, 0.24, 0.30, 'whitewash')
k.box(0, 0.32, 0, 0.22, 0.18, 0.22, 'whitewash')
k.box(0, 0.85, 0, 0.13, 0.95, 0.13, 'whitewash')
# platform the little house sits on
k.box(0, 1.38, 0, 0.52, 0.06, 0.52, 'redwood')
k.box(0, 1.43, 0, 0.46, 0.05, 0.46, 'goldtrim')
# tiny railing around platform
for sx in [-1, 1]:
    k.box(sx * 0.44, 1.52, 0, 0.025, 0.14, 0.44, 'goldtrim')
    k.box(0, 1.52, sx * 0.44, 0.44, 0.14, 0.025, 'goldtrim')

# miniature house body
k.group = 'ShrineHouse'
bw = 0.34
k.box(0, 1.66, 0, bw, 0.36, bw, 'redwood')
# doorway (dark inset) facing +z... spirit houses face forward; door frame gold
k.box(0, 1.64, bw / 2 + 0.005, 0.10, 0.24, 0.015, 'shadow' if 'shadow' in k.props else 'redwood')
k.mat('shadow', [0.05, 0.04, 0.04], None)
k.box(0, 1.64, bw / 2 + 0.004, 0.10, 0.24, 0.012, 'shadow')
for sx in [-1, 1]:
    k.box(sx * 0.065, 1.64, bw / 2 + 0.01, 0.025, 0.26, 0.02, 'goldtrim')
k.box(0, 1.78, bw / 2 + 0.01, 0.10, 0.025, 0.02, 'goldtrim')

# tiered roof: two sloped tiers with upturned eaves (cho fa feel)
k.group = 'Roof'
def roof_tier(y, half_w, half_d, rise, mat):
    rlen = math.hypot(half_d, rise)
    ang = math.degrees(math.atan2(rise, half_d))
    for sgn in [-1, 1]:
        k.box(0, y + rise / 2, sgn * half_d / 2, half_w, 0.025, rlen / 2, mat, rx=sgn * ang)
    # gable ends
    for sx in [-1, 1]:
        for r in range(3):
            f = r / 3
            width = half_d * (1 - f) * 0.9
            if width < 0.02:
                break
            k.box(sx * half_w * 0.96, y + f * rise + rise / 6, 0, 0.02, rise / 3 - 0.01, width, 'goldwood')

roof_tier(1.84, bw + 0.10, bw / 2 + 0.10, 0.20, 'zinc')
roof_tier(2.02, bw * 0.62, bw * 0.34, 0.16, 'zinc')
# ridge + chofa finials curling up at corners
k.box(0, 2.20, 0, bw * 0.62, 0.03, 0.05, 'goldtrim')
for sx in [-1, 1]:
    for sz in [-1, 1]:
        k.box(sx * (bw + 0.08), 1.90, sz * (bw / 2 + 0.08), 0.02, 0.12, 0.02, 'goldtrim', rz=sx * 18, rx=sz * 14)
# center spire
k.box(0, 2.28, 0, 0.03, 0.14, 0.03, 'goldtrim')
k.vessel(0, 2.34, 0, [(0.0, 0.02), (0.05, 0.012), (0.09, 0.004)], 'goldtrim', n=8)

# tiny offering figurines on platform corners
k.group = 'Offerings'
for i, (fx, fz) in enumerate([(0.30, 0.30), (-0.30, 0.30), (0.32, -0.28)]):
    k.vessel(fx, 1.46, fz, [(0.0, 0.028), (0.05, 0.022), (0.09, 0.018), (0.11, 0.02)], 'whitewash', n=8)
# incense pot
k.vessel(0.0, 1.46, 0.34, [(0.0, 0.03), (0.04, 0.035), (0.05, 0.028)], 'goldtrim', n=8)

k.write(out, generator='MONSOON spirit house / glbkit')
