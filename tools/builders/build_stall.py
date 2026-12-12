"""Market stall — wooden vendor booth with sloped zinc awning, plank counter, crates.
Usage: python3 build_stall.py out.glb [variant]"""
import sys, math, io
from pathlib import Path
from PIL import Image, ImageEnhance, ImageFilter
from glbkit import GlbKit

out = sys.argv[1] if len(sys.argv) > 1 else '/home/ubuntu/monsoon_assets/stall.glb'
variant = int(sys.argv[2]) if len(sys.argv) > 2 else 0
MAT = Path('/home/ubuntu/tools/monsoon/assets/models/districts')

k = GlbKit(seed=100 + variant)
board = Image.open(MAT / 'landing_booth_wharf_ironwood.jpg').convert('RGB')
board = ImageEnhance.Color(board).enhance(0.5)
board = Image.blend(board, board.filter(ImageFilter.GaussianBlur(7)), 0.3)
raw = io.BytesIO(); board.save(raw, 'JPEG', quality=88)
wood_bytes = raw.getvalue()
zinc_bytes = (MAT / 'market_walk_awning_zinc.jpg').read_bytes()

k.mat('teak', [0.82, 0.76, 0.70], wood_bytes)
k.mat('pale', [0.95, 0.88, 0.76], wood_bytes)
k.mat('darkwood', [0.42, 0.38, 0.34], wood_bytes)
k.mat('zinc', [0.79, 0.82, 0.82], zinc_bytes, metallic=0.28, roughness=0.5)
k.mat('canvas', [0.72, 0.62, 0.45], None, roughness=0.9)
k.mat('clay', [0.55, 0.26, 0.16], None, roughness=0.7)
k.mat('produce', [0.45, 0.55, 0.25], None, roughness=0.75)
k.mat('produce2', [0.75, 0.45, 0.2], None, roughness=0.75)

W, D = 2.2, 1.6   # stall width/depth
CH = 0.95         # counter height

# 4 corner posts
k.group = 'Frame'
for sx in [-1, 1]:
    for sz in [-1, 1]:
        h = 2.15 if sz < 0 else 1.85  # back taller for awning slope
        k.box(sx * (W / 2 - 0.05), h / 2, sz * (D / 2 - 0.05), 0.09, h, 0.09, 'darkwood')

# counter top: individual planks front-to-back
k.group = 'Counter'
np = 9
for i in range(np):
    x = -W / 2 + (i + 0.5) * W / np
    k.box(x, CH, 0, W / np - 0.012, 0.05, D * 0.92, 'teak' if i % 3 else 'pale')
# counter front cladding: horizontal boards
for r in range(4):
    k.box(0, CH - 0.15 - r * 0.19, D / 2 - 0.03, W / 2 - 0.06, 0.17, 0.04, 'teak' if r % 2 else 'pale')
# side cladding
for sx in [-1, 1]:
    for r in range(3):
        k.box(sx * (W / 2 - 0.04), CH - 0.2 - r * 0.22, 0, 0.04, 0.2, D * 0.42, 'teak')

# awning: sloped zinc sheet high at back, low at front, plus end trims
k.group = 'Awning'
ah_back, ah_front = 2.15, 1.85
rise = ah_back - ah_front
run = D + 0.5
rlen = math.hypot(run, rise)
ang = math.degrees(math.atan2(rise, run))
ymid = (ah_back + ah_front) / 2 + 0.28
# slope down toward front (+z is front); overhang front and sides
k.box(0, ymid, 0.1, W / 2 + 0.35, 0.03, rlen / 2, 'zinc', rx=ang)
# canvas valance strip hanging off the front edge
k.box(0, ah_front + 0.18, D / 2 + 0.28, W / 2 + 0.3, 0.22, 0.02, 'canvas', rx=8)

# goods on the counter: crates with produce piles, jars, a scale pan
k.group = 'Goods'
if variant % 2 == 0:
    for cx, kind in [(-0.55, 'produce'), (0.15, 'produce2')]:
        k.box(cx, CH + 0.10, 0.15, 0.35, 0.14, 0.3, 'darkwood')
        # produce mound approximated by flattened vessel
        k.vessel(cx, CH + 0.16, 0.15, [(0.0, 0.13), (0.09, 0.15), (0.16, 0.05)], kind, n=9)
    k.vessel(0.72, CH + 0.03, 0.1, [(0.0, 0.11), (0.16, 0.13), (0.24, 0.08)], 'clay')
else:
    # folded fabrics / dried goods stacks
    for i in range(4):
        k.box(-0.5 + i * 0.06, CH + 0.05 + i * 0.045, 0.1, 0.3 - i * 0.02, 0.045, 0.25, 'canvas' if i % 2 else 'produce2')
    k.vessel(0.5, CH + 0.03, 0.12, [(0.0, 0.1), (0.14, 0.12), (0.2, 0.07)], 'clay')
    k.vessel(0.78, CH + 0.03, 0.05, [(0.0, 0.08), (0.11, 0.1), (0.16, 0.06)], 'clay')
# hanging scale hook + small pan at front post
k.box(-W / 2 + 0.05, 1.62, D / 2 - 0.05, 0.02, 0.5, 0.02, 'darkwood')
k.box(-W / 2 + 0.05, 1.38, D / 2 - 0.02, 0.09, 0.015, 0.09, 'zinc')
# crate stack beside the stall
k.box(W / 2 + 0.25, 0.16, 0.2, 0.24, 0.32, 0.3, 'darkwood')
k.box(W / 2 + 0.22, 0.45, 0.22, 0.2, 0.24, 0.26, 'teak')

k.write(out, generator='MONSOON market stall / glbkit')
