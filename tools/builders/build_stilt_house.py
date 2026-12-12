"""Thai stilt house (weuan tai thun sung) via glbkit — same pipeline/look as Mali store.
Y-up metric, x across facade, +z into house. Usage: python3 build_stilt_house.py out.glb [variant]"""
import sys, math, io
from pathlib import Path
from PIL import Image, ImageEnhance, ImageFilter
from glbkit import GlbKit

out = sys.argv[1] if len(sys.argv) > 1 else '/home/ubuntu/monsoon_assets/stilt_house.glb'
variant = int(sys.argv[2]) if len(sys.argv) > 2 else 0

MAT = Path('/home/ubuntu/tools/monsoon/assets/models/districts')
TEXD = Path('/home/ubuntu/monsoon_assets/textures')

k = GlbKit(seed=2547 + variant)

# textures: reuse real district scans for unified look; wood slightly desaturated like mali
board = Image.open(MAT / 'landing_booth_wharf_ironwood.jpg').convert('RGB')
board = ImageEnhance.Color(board).enhance(0.54)
board = Image.blend(board, board.filter(ImageFilter.GaussianBlur(9)), 0.32)
board = ImageEnhance.Contrast(board).enhance(0.79)
raw = io.BytesIO(); board.save(raw, 'JPEG', quality=90)
wood_bytes = raw.getvalue()
zinc_bytes = (MAT / 'market_walk_awning_zinc.jpg').read_bytes() if (MAT / 'market_walk_awning_zinc.jpg').exists() else None
thatch_bytes = (TEXD / 'thatch.png').read_bytes() if (TEXD / 'thatch.png').exists() else None

k.mat('teak', [0.82, 0.76, 0.70], wood_bytes)
k.mat('pale', [0.98, 0.89, 0.78], wood_bytes)
k.mat('darkwood', [0.40, 0.37, 0.34], wood_bytes)
k.mat('wornwood', [0.72, 0.70, 0.66], wood_bytes)
k.mat('zinc', [0.79, 0.82, 0.82], zinc_bytes, metallic=0.28, roughness=0.48)
k.mat('thatch', [0.65, 0.55, 0.38], thatch_bytes)
k.mat('cement', [0.35, 0.32, 0.27], None)
k.mat('clay', [0.55, 0.26, 0.16], None, roughness=0.7)
k.mat('shadow', [0.10, 0.09, 0.08], None)

roofmat = 'zinc' if variant % 3 != 2 else 'thatch'

W, D = 4.6, 3.8
FH = 1.85   # stilt floor height
WH = 2.35   # wall height
RISE = 1.30 # roof rise
OVH = 0.55  # eave overhang

# ---- stilts: 3x3 grid minus center, cement footings
k.group = 'Stilts'
for ix in range(3):
    for iz in range(3):
        if ix == 1 and iz == 1:
            continue
        x = -W / 2 + 0.35 + ix * (W - 0.7) / 2
        z = -D / 2 + 0.35 + iz * (D - 0.7) / 2
        k.box(x, FH / 2, z, 0.16, FH, 0.16, 'darkwood')
        k.box(x, 0.09, z, 0.26, 0.18, 0.26, 'cement')
# cross braces on both long sides
for zz in [-D / 2 + 0.35, D / 2 - 0.35]:
    k.box(0, FH * 0.45, zz, W - 0.6, 0.09, 0.07, 'darkwood', rz=4)
# floor joists
for i in range(7):
    x = -W / 2 + (i + 0.5) * W / 7
    k.box(x, FH - 0.10, 0, 0.09, 0.16, D + 0.2, 'darkwood')

# ---- floor deck: individual planks with tiny gaps (the detail that sells it)
k.group = 'Floor'
pw = 0.20
nplanks = int((W + 0.5) / pw)
for i in range(nplanks):
    x = -(W + 0.5) / 2 + (i + 0.5) * (W + 0.5) / nplanks
    k.box(x, FH + 0.035, 0.35, (W + 0.5) / nplanks - 0.008, 0.07, D + 1.3, 'wornwood' if i % 4 else 'teak')

# ---- walls: horizontal weatherboard rows, slight color alternation, butt joints
k.group = 'Walls'
rows = 11
bh = WH / rows
def weatherboard_wall(cx, cz, length, horizontal=True, xside=None):
    for i in range(rows):
        cy = FH + bh * (i + 0.5)
        m = 'teak' if i % 4 else 'pale'
        if xside is not None:  # side wall running along z
            k.box(xside, cy, cz, 0.06, bh - 0.012, length, m)
        else:  # front/back wall running along x
            k.box(cx, cy, cz, length, bh - 0.012, 0.06, m)

# back wall full width
weatherboard_wall(0, -D / 2, W / 2 - 0.02)
# side walls full depth
weatherboard_wall(0, 0, D / 2 - 0.02, xside=-W / 2)
weatherboard_wall(0, 0, D / 2 - 0.02, xside=W / 2)
# front wall with door gap (door at x +0.9, width 0.85) and window (x -1.1, width 0.9, rows 4..7)
door_x0, door_x1 = 0.45, 1.32
win_x0, win_x1 = -1.55, -0.62
for i in range(rows):
    cy = FH + bh * (i + 0.5)
    m = 'teak' if i % 4 else 'pale'
    if i < 8:  # door reaches row 8 (~1.7m)
        # left segment up to door, right of door
        segs = [(-W / 2, win_x0 if 4 <= i < 7 else door_x0), (door_x1, W / 2)]
        if 4 <= i < 7:
            segs = [(-W / 2, win_x0), (win_x1, door_x0), (door_x1, W / 2)]
        for a, b in segs:
            if b - a > 0.05:
                k.box((a + b) / 2, cy, D / 2, b - a - 0.01, bh - 0.012, 0.06, m)
    else:
        k.box(0, cy, D / 2, W / 2 - 0.02, bh - 0.012, 0.06, m)
# door frame + ajar door panel
k.box(door_x0 - 0.03, FH + 0.85, D / 2, 0.08, 1.75, 0.09, 'darkwood')
k.box(door_x1 + 0.03, FH + 0.85, D / 2, 0.08, 1.75, 0.09, 'darkwood')
door = 'pale'
# door slightly ajar: rotated panel
dx = (door_x0 + door_x1) / 2
k.box(dx - 0.2, FH + 0.85, D / 2 + 0.12, 0.78, 1.68, 0.045, door, ry=24)
# window shutters propped open on front window
k.box((win_x0 + win_x1) / 2 - 0.55, FH + bh * 5.5, D / 2 + 0.30, 0.5, bh * 2.8, 0.04, 'wornwood', rx=-28)
k.box((win_x0 + win_x1) / 2 + 0.55, FH + bh * 5.5, D / 2 + 0.30, 0.5, bh * 2.8, 0.04, 'wornwood', rx=-28)
# corner posts
for sx in [-1, 1]:
    for sz in [-1, 1]:
        k.box(sx * W / 2, FH + WH / 2, sz * D / 2, 0.13, WH, 0.13, 'darkwood')

# ---- roof: two sloped slabs, ribbed zinc or thatch, generous overhang
k.group = 'Roof'
rlen = math.hypot(D / 2 + OVH, RISE)
ang = math.degrees(math.atan2(RISE, D / 2 + OVH))
zmid = FH + WH + RISE / 2
# slab as rotated box: hinge at ridge, slope down toward front/back
half = (D / 2 + OVH)
for sgn in [-1, 1]:
    cy = zmid + 0.0
    cz = sgn * half / 2
    k.box(0, cy, cz, W + 2 * OVH, 0.05, rlen + 0.12, roofmat, rx=sgn * ang)
# ridge cap
k.box(0, FH + WH + RISE + 0.02, 0, W + 2 * OVH, 0.07, 0.16, 'darkwood')
# gable infill: vertical boards triangle-ish (stepped rows)
for sx in [-1, 1]:
    for r in range(5):
        f = r / 5
        width = (D / 2) * (1 - f) * 0.92
        if width < 0.1:
            break
        k.box(sx * W / 2, FH + WH + f * RISE + RISE / 10, 0, 0.05, RISE / 5 - 0.02, width, 'teak' if r % 2 else 'pale')

# ---- stairs to porch (front +z): individual overlapping steps, full-length stringers, handrail
k.group = 'Stairs'
steps = 8
run = 0.27
rise = FH / steps
top_z = D / 2 + 0.35  # top step nose meets the porch edge
for i in range(steps):
    # i=0 is the lowest step, furthest from the house
    y = rise * (i + 1) - 0.035
    z = top_z + (steps - 1 - i) * run + run / 2
    k.box(0.9, y, z, 0.98, 0.07, run + 0.06, 'wornwood' if i % 2 else 'teak')
total_run = (steps - 1) * run + run
ang2 = math.degrees(math.atan2(FH, total_run))
slen = math.hypot(FH, total_run) + 0.15
mid_z = top_z + total_run / 2
for x in [0.44, 1.36]:
    # stringer: one continuous diagonal beam ground-to-porch, rotated about x
    k.box(x, FH / 2 - 0.06, mid_z, 0.08, 0.16, slen, 'darkwood', rx=-ang2)
    # handrail posts at bottom, middle, top of the run
    for f in [0.08, 0.5, 0.92]:
        pz = top_z + total_run * (1 - f)
        py = FH * f
        k.box(x, py + 0.42, pz, 0.055, 0.84, 0.055, 'teak')
    # handrail following the slope, parallel above the stringer
    k.box(x, FH / 2 + 0.78, mid_z, 0.06, 0.09, slen * 0.96, 'teak', rx=-ang2)
# porch railing across the front edge, both sides of the stair opening
for sx in [-1, 1]:
    px = sx * (W / 2 + 0.2)
    k.box(px, FH + 0.52, D / 2 + 0.62, 0.05, 0.06, 1.15, 'teak')
    for pz2 in [D / 2 + 0.12, D / 2 + 0.62, D / 2 + 1.12]:
        k.box(px, FH + 0.26, pz2, 0.045, 0.52, 0.045, 'teak')

# ---- under-deck clutter: water jars + firewood stack
k.group = 'UnderDeck'
k.vessel(-1.2, 0.0, -0.7, [(0.0, 0.20), (0.12, 0.27), (0.45, 0.26), (0.55, 0.16), (0.58, 0.17)], 'clay')
k.vessel(-0.7, 0.0, -1.0, [(0.0, 0.16), (0.10, 0.21), (0.35, 0.20), (0.43, 0.13), (0.45, 0.14)], 'clay')
for i in range(6):
    k.box(1.1 + (i % 2) * 0.14 - 0.07, 0.10 + (i // 2) * 0.15, -0.9, 0.11, 0.11, 0.75, 'darkwood', ry=(i * 7) % 11 - 5)
# woven basket
k.vessel(1.3, 0.0, 0.4, [(0.0, 0.17), (0.28, 0.22), (0.30, 0.22)], 'pale')

k.write(out, generator='MONSOON stilt house / glbkit')
