"""District buildings for the semi-open expansion: rural school, temple hall + chedi,
pump station + loudspeaker tower. Same glbkit pipeline / texture family as Mali store.
Usage: python3 build_districts.py"""
import math, io, sys
from pathlib import Path
from PIL import Image, ImageEnhance, ImageFilter
from glbkit import GlbKit

MAT = Path('/home/ubuntu/tools/monsoon/assets/models/districts')
OUTD = Path('/home/ubuntu/monsoon_assets')

board = Image.open(MAT / 'landing_booth_wharf_ironwood.jpg').convert('RGB')
board = ImageEnhance.Color(board).enhance(0.5)
board = Image.blend(board, board.filter(ImageFilter.GaussianBlur(8)), 0.3)
raw = io.BytesIO(); board.save(raw, 'JPEG', quality=88)
WOOD = raw.getvalue()


def noise_tex(base, amp=28, streak=0.35, size=256, seed=7):
    import random
    rnd = random.Random(seed)
    img = Image.new('RGB', (size, size))
    px = img.load()
    for y in range(size):
        for x in range(size):
            v = base + rnd.randint(-amp, amp)
            px[x, y] = (max(0, min(255, v)),) * 3
    img = img.filter(ImageFilter.GaussianBlur(1.4))
    # vertical weathering streaks
    ov = Image.new('L', (size, size), 0)
    op = ov.load()
    for x in range(size):
        if rnd.random() < streak:
            x0 = x
            ln = rnd.randint(20, size // 2)
            y0 = rnd.randint(0, size - ln)
            wdt = rnd.randint(1, 3)
            for dx in range(wdt):
                for yy in range(y0, y0 + ln):
                    op[(x0 + dx) % size, yy] = min(255, op[(x0 + dx) % size, yy] + rnd.randint(30, 70))
    dark = ImageEnhance.Brightness(img).enhance(0.72)
    img = Image.composite(dark, img, ov.point(lambda v: min(255, v * 2)))
    img = img.filter(ImageFilter.GaussianBlur(0.8))
    buf = io.BytesIO(); img.save(buf, 'JPEG', quality=85)
    return buf.getvalue()


GRIME = noise_tex(150, amp=26, seed=11)
RUSTTEX = noise_tex(120, amp=40, streak=0.55, seed=23)
STEELTEX = noise_tex(165, amp=14, streak=0.2, seed=31)
ZINC = (MAT / 'market_walk_awning_zinc.jpg').read_bytes() if (MAT / 'market_walk_awning_zinc.jpg').exists() else None


def base_kit(seed):
    k = GlbKit(seed=seed)
    k.mat('teak', [0.82, 0.76, 0.70], WOOD)
    k.mat('pale', [0.95, 0.88, 0.76], WOOD)
    k.mat('darkwood', [0.42, 0.38, 0.34], WOOD)
    k.mat('zinc', [0.79, 0.82, 0.82], ZINC, metallic=0.28, roughness=0.5)
    k.mat('whitewash', [0.9, 0.88, 0.82], GRIME, roughness=0.75)
    k.mat('cement', [0.42, 0.4, 0.36], GRIME, roughness=0.9)
    k.mat('goldtrim', [0.95, 0.8, 0.35], STEELTEX, metallic=0.6, roughness=0.4)
    k.mat('roofred', [0.6, 0.22, 0.12], GRIME, roughness=0.65)
    k.mat('steel', [0.45, 0.47, 0.5], STEELTEX, metallic=0.7, roughness=0.45)
    k.mat('rust', [0.62, 0.34, 0.2], RUSTTEX, roughness=0.85)
    k.mat('cloth_red', [0.62, 0.15, 0.12], GRIME, roughness=0.9)
    k.mat('greenboard', [0.2, 0.32, 0.24], GRIME, roughness=0.85)
    return k


def build_school():
    k = base_kit(300)
    W, D, FH, WH = 9.0, 5.0, 0.9, 2.9
    # low stilts: concrete posts in two rows
    k.group = 'Stilts'
    for ix in range(6):
        for sz in [-1, 1]:
            x = -W / 2 + 0.4 + ix * (W - 0.8) / 5
            k.box(x, FH / 2, sz * (D / 2 - 0.4), 0.2, FH, 0.2, 'cement')
    # floor
    k.box(0, FH + 0.06, 0, W / 2 + 0.15, 0.12, D / 2 + 0.15, 'teak')
    # walls: horizontal boards; long front with 5 window openings and center door
    k.group = 'Walls'
    rows = 10
    bh = WH / rows
    # back wall solid
    for i in range(rows):
        k.box(0, FH + bh * (i + 0.5), -D / 2, W / 2, bh - 0.012, 0.06, 'teak' if i % 3 else 'pale')
    # side walls solid
    for sx in [-1, 1]:
        for i in range(rows):
            k.box(sx * W / 2, FH + bh * (i + 0.5), 0, 0.06, bh - 0.012, D / 2, 'teak' if i % 3 else 'pale')
    # front wall with windows at rows 3..6 (x positions) and center double door
    win_xs = [-3.4, -1.8, 1.8, 3.4]
    door_w = 0.75
    for i in range(rows):
        cy = FH + bh * (i + 0.5)
        if i < 7:
            # build segments between openings
            xs = sorted([-W / 2] + [w - 0.45 for w in win_xs if 3 <= i < 7] + [w + 0.45 for w in win_xs if 3 <= i < 7] + ([-door_w, door_w] if i < 6 else []) + [W / 2])
            for a, b in zip(xs[::2], xs[1::2]):
                if b - a > 0.04:
                    k.box((a + b) / 2, cy, D / 2, b - a - 0.015, bh - 0.012, 0.06, 'teak' if i % 3 else 'pale')
        else:
            k.box(0, cy, D / 2, W / 2, bh - 0.012, 0.06, 'teak')
    # window shutters: propped open outward
    for wx in win_xs:
        for off in [-0.28, 0.28]:
            k.box(wx + off, FH + bh * 5, D / 2 + 0.28, 0.24, bh * 3.6, 0.03, 'pale', rx=-22)
    # double door ajar
    k.box(-door_w / 2 - 0.05, FH + 0.95, D / 2 + 0.1, 0.68, 1.85, 0.04, 'darkwood', ry=18)
    k.box(door_w / 2 + 0.1, FH + 0.95, D / 2 + 0.04, 0.68, 1.85, 0.04, 'darkwood', ry=-8)
    # roof: big gable zinc, generous overhangs
    k.group = 'Roof'
    half = D / 2 + 0.8
    rise = 1.6
    rlen = math.hypot(half, rise)
    ang = math.degrees(math.atan2(rise, half))
    zmid = FH + WH + rise / 2
    for sgn in [-1, 1]:
        k.box(0, zmid, sgn * half / 2, W / 2 + 0.8, 0.05, rlen / 2, 'zinc', rx=sgn * ang)
    k.box(0, FH + WH + rise + 0.03, 0, W / 2 + 0.8, 0.07, 0.16, 'darkwood')
    for sx in [-1, 1]:
        for r in range(5):
            f = r / 5
            width = (D / 2) * (1 - f) * 0.9
            if width < 0.1:
                break
            k.box(sx * W / 2, FH + WH + f * rise + rise / 10, 0, 0.05, rise / 5 - 0.02, width, 'teak' if r % 2 else 'pale')
    # wide center stairs
    k.group = 'Stairs'
    for i in range(4):
        f = (i + 1) / 4
        k.box(0, FH * f - 0.03, D / 2 + 0.9 - i * 0.28, 1.6, 0.06, 0.30, 'cement')
    # flagpole with cloth
    k.group = 'Flag'
    fp = 3.2
    k.box(-W / 2 - 1.2, fp / 2, D / 2 + 1.5, 0.05, fp, 0.05, 'steel')
    k.box(-W / 2 - 1.2 + 0.33, fp - 0.35, D / 2 + 1.5, 0.35, 0.22, 0.015, 'cloth_red')
    # signboard over door
    k.box(0, FH + WH - 0.25, D / 2 + 0.08, 1.4, 0.34, 0.04, 'greenboard')
    k.write(str(OUTD / 'school.glb'), generator='MONSOON school / glbkit')


def build_temple():
    k = base_kit(301)
    # small viharn: white walls, two-tier orange roof, on low platform
    W, D, BH = 4.2, 6.0, 3.4
    k.group = 'Platform'
    k.box(0, 0.15, 0, W + 1.6, 0.3, D + 1.6, 'cement')
    k.box(0, 0.36, 0, W + 1.0, 0.14, D + 1.0, 'whitewash')
    k.group = 'Walls'
    for sx in [-1, 1]:
        k.box(sx * W / 2, 0.43 + BH / 2, 0, 0.14, BH, D, 'whitewash')
    k.box(0, 0.43 + BH / 2, -D / 2, W, BH, 0.14, 'whitewash')
    # front wall with tall narrow door + two window slits
    k.box(-W / 4 - 0.32, 0.43 + BH / 2, D / 2, W / 2 - 0.6, BH, 0.14, 'whitewash')
    k.box(W / 4 + 0.32, 0.43 + BH / 2, D / 2, W / 2 - 0.6, BH, 0.14, 'whitewash')
    k.box(0, 0.43 + BH - 0.3, D / 2, 1.24, 0.6, 0.14, 'whitewash')
    # door frame gold
    for sx in [-1, 1]:
        k.box(sx * 0.66, 0.43 + 1.15, D / 2 + 0.02, 0.07, 2.3, 0.05, 'goldtrim')
    # tall windows with gold frames on sides
    for sx in [-1, 1]:
        for wz in [-1.4, 0.2, 1.8]:
            k.box(sx * (W / 2 + 0.01), 0.43 + 1.7, wz, 0.04, 1.3, 0.5, 'darkwood')
            k.box(sx * (W / 2 + 0.03), 0.43 + 1.7, wz, 0.02, 1.42, 0.62, 'goldtrim')
    # two-tier roof
    k.group = 'Roof'
    def tier(y, hw, hd, rise):
        rlen = math.hypot(hd, rise)
        ang = math.degrees(math.atan2(rise, hd))
        for sgn in [-1, 1]:
            k.box(0, y + rise / 2, sgn * hd / 2, hw * 2, 0.04, rlen, 'roofred', rx=sgn * ang)
        for sx in [-1, 1]:
            for r in range(3):
                f = r / 3
                width = hd * (1 - f) * 0.9
                if width < 0.05:
                    break
                k.box(sx * hw * 0.96, y + f * rise + rise / 6, 0, 0.03, rise / 3 - 0.015, width, 'whitewash')
    tier(0.43 + BH, W / 2 + 0.7, D / 2 + 0.7, 1.1)
    tier(0.43 + BH + 1.05, W / 4 + 0.3, D / 4 + 0.4, 0.95)
    # chofa spires at corners
    for sx in [-1, 1]:
        for sz in [-1, 1]:
            k.box(sx * (W / 2 + 0.55), 0.43 + BH + 0.35, sz * (D / 2 + 0.55), 0.03, 0.5, 0.03, 'goldtrim', rz=sx * 15, rx=sz * 12)
    k.vessel(0, 0.43 + BH + 1.05 + 0.95 + 0.02, 0, [(0.0, 0.05), (0.14, 0.03), (0.3, 0.008)], 'goldtrim', n=8)
    # chedi beside the hall: bell-shaped stupa on tiered base
    k.group = 'Chedi'
    cx = 4.2
    k.box(cx, 0.2, -1.0, 0.9, 0.4, 0.9, 'whitewash')
    k.box(cx, 0.5, -1.0, 0.7, 0.22, 0.7, 'whitewash')
    k.vessel(cx, 0.6, -1.0, [(0.0, 0.42), (0.3, 0.5), (0.9, 0.42), (1.4, 0.18), (1.6, 0.1), (2.0, 0.03)], 'whitewash', n=12)
    k.vessel(cx, 2.55, -1.0, [(0.0, 0.02), (0.25, 0.01)], 'goldtrim', n=8)
    k.write(str(OUTD / 'temple.glb'), generator='MONSOON temple / glbkit')


def build_pump():
    k = base_kit(302)
    # small brick pump house + big pipe to water + valve wheel
    W, D, H = 2.6, 2.2, 2.2
    k.group = 'PumpHouse'
    k.box(0, 0.1, 0, W + 0.6, 0.2, D + 0.6, 'cement')
    for sx in [-1, 1]:
        k.box(sx * W / 2, 0.2 + H / 2, 0, 0.12, H, D, 'rust')
    k.box(0, 0.2 + H / 2, -D / 2, W, H, 0.12, 'rust')
    # front mostly open with lintel
    k.box(-W / 4 - 0.3, 0.2 + H / 2, D / 2, W / 2 - 0.56, H, 0.12, 'rust')
    k.box(W / 4 + 0.3, 0.2 + H / 2, D / 2, W / 2 - 0.56, H, 0.12, 'rust')
    k.box(0, 0.2 + H - 0.2, D / 2, 0.55, 0.4, 0.12, 'rust')
    # flat zinc roof with slight pitch
    k.box(0, 0.2 + H + 0.12, 0, W + 0.7, 0.04, D + 0.7, 'zinc', rx=4)
    # pump machine inside: blocky body + flywheel
    k.group = 'Machine'
    k.box(0, 0.55, -0.2, 0.5, 0.5, 0.4, 'steel')
    k.box(0, 0.95, -0.2, 0.3, 0.3, 0.3, 'rust')
    wheel_r = 0.34
    for a in range(8):
        ang = a * math.tau / 8
        k.box(0.0, 0.75 + math.sin(ang) * wheel_r / 2, 0.15 + math.cos(ang) * wheel_r / 2, 0.03, 0.03, wheel_r / 2, 'steel', rx=math.degrees(ang))
    k.vessel(0, 0.75 - 0.02, 0.15, [(0.0, 0.05), (0.04, 0.05)], 'rust', n=8)
    # big pipe out the back running down
    k.group = 'Pipe'
    k.box(0, 0.5, -D / 2 - 0.6, 0.22, 0.22, 0.65, 'rust')
    k.box(0, 0.25, -D / 2 - 1.15, 0.22, 0.5, 0.22, 'rust')
    # valve wheel on the pipe
    for a in range(6):
        ang = a * math.tau / 6
        k.box(math.sin(ang) * 0.05, 0.78, -D / 2 - 0.35 + math.cos(ang) * 0.05, 0.02, 0.02, 0.11, 'steel', rx=math.degrees(ang), ry=math.degrees(ang))
    k.write(str(OUTD / 'pump_house.glb'), generator='MONSOON pump house / glbkit')

    # loudspeaker tower: lattice steel mast + horn speakers
    k2 = base_kit(303)
    H = 7.0
    k2.group = 'Mast'
    for sx in [-1, 1]:
        for sz in [-1, 1]:
            k2.box(sx * 0.3, H / 2, sz * 0.3, 0.05, H, 0.05, 'steel')
    for i in range(6):
        y = 0.6 + i * 1.05
        for rot in [0, 90]:
            k2.box(0, y, 0, 0.44, 0.035, 0.035, 'steel', ry=rot)
        # diagonal braces
        k2.box(0, y + 0.5, 0.3, 0.44, 0.03, 0.03, 'steel', rz=38)
        k2.box(0.3, y + 0.5, 0, 0.03, 0.03, 0.44, 'steel', rx=38)
    # platform + horn speakers at top pointing 4 directions
    k2.group = 'Horns'
    k2.box(0, H + 0.05, 0, 0.5, 0.06, 0.5, 'steel')
    for i in range(4):
        ang = i * 90
        hx = math.sin(math.radians(ang)) * 0.35
        hz = math.cos(math.radians(ang)) * 0.35
        k2.vessel(hx, H + 0.1, hz, [(0.0, 0.06), (0.25, 0.10), (0.42, 0.22)], 'steel', n=10)
    # amplifier box + cable droop
    k2.box(0, H - 0.9, 0.36, 0.22, 0.3, 0.12, 'rust')
    k2.write(str(OUTD / 'loudspeaker_tower.glb'), generator='MONSOON loudspeaker tower / glbkit')


build_school()
build_temple()
build_pump()
