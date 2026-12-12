"""Three MONSOON ghost actors, authored directly with GlbKit.

Y-up metric frame, front of each figure faces -Z (matching g01), feet/floor contact at y=0.
No skeletal animation: silhouettes are sculpted statically for the engine's procedural drift/bob.
Usage: python3 build_ghosts.py [output_dir]
"""
import io
import json
import math
import struct
import sys
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

from glbkit import GlbKit

OUTDIR = Path(sys.argv[1]) if len(sys.argv) > 1 else Path('assets/models/enemies/ghosts')
FRONT = np.array([0.0, 0.0, -1.0])
UP = np.array([0.0, 1.0, 0.0])


# ---------- low-level mesh helpers (write smooth primitives into GlbKit groups) ----------

def add_mesh(k, mat, positions, normals, uvs, indices):
    store = k.groups[k.group][mat]
    base = len(store[0])
    store[0].extend([tuple(map(float, p)) for p in positions])
    store[1].extend([tuple(map(float, n)) for n in normals])
    store[2].extend([tuple(map(float, uv)) for uv in uvs])
    store[3].extend([int(i) + base for i in indices])


def norm(v, fallback=None):
    v = np.array(v, dtype=float)
    l = float(np.linalg.norm(v))
    if l < 1e-9:
        if fallback is not None:
            return np.array(fallback, dtype=float)
        return v
    return v / l


def rot_x(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]], float)


def rot_y(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]], float)


def rot_z(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]], float)


def euler(rx=0.0, ry=0.0, rz=0.0):
    return rot_z(math.radians(rz)) @ rot_y(math.radians(ry)) @ rot_x(math.radians(rx))


def harmonic01(x, y, z, seed):
    return (math.sin(3.0 * x + seed * 0.71) +
            0.65 * math.sin(5.0 * y - seed * 0.37) +
            0.45 * math.sin(7.0 * z + x * 2.0 + seed * 0.19)) / 2.1


def add_ellipsoid(k, center, radii, mat, seg=20, rings=12, noise=0.0, seed=0, rot=None):
    center = np.array(center, float)
    rx, ry, rz = radii
    rot = np.eye(3) if rot is None else np.array(rot, float)
    pos = []
    nrm = []
    uv = []

    def make_vertex(theta, phi):
        sp, cp = math.sin(phi), math.cos(phi)
        ct, st = math.cos(theta), math.sin(theta)
        d = np.array([sp * ct, cp, sp * st], float)
        factor = 1.0
        if noise:
            factor += noise * harmonic01(d[0], d[1], d[2], seed)
        local = np.array([rx * d[0], ry * d[1], rz * d[2]], float) * factor
        nlocal = norm(np.array([d[0] / max(rx, 1e-6), d[1] / max(ry, 1e-6), d[2] / max(rz, 1e-6)], float), d)
        return center + rot @ local, norm(rot @ nlocal, d), (theta / math.tau, phi / math.pi)

    p, n, u = make_vertex(0.0, 0.0)
    pos.append(p); nrm.append(n); uv.append(u)
    p, n, u = make_vertex(0.0, math.pi)
    pos.append(p); nrm.append(n); uv.append(u)
    for j in range(1, rings):
        phi = math.pi * j / rings
        for i in range(seg):
            theta = math.tau * i / seg
            p, n, u = make_vertex(theta, phi)
            pos.append(p); nrm.append(n); uv.append(u)

    def rv(j, i):
        return 2 + (j - 1) * seg + (i % seg)

    idx = []
    for i in range(seg):
        idx.extend([0, rv(1, i + 1), rv(1, i)])
    for j in range(1, rings - 1):
        for i in range(seg):
            a, b = rv(j, i), rv(j, i + 1)
            c, d = rv(j + 1, i), rv(j + 1, i + 1)
            idx.extend([a, b, d, a, d, c])
    last = rings - 1
    for i in range(seg):
        idx.extend([1, rv(last, i), rv(last, i + 1)])
    add_mesh(k, mat, pos, nrm, uv, idx)


def add_lathe(k, center, profile, mat, sides=24, noise=0.0, seed=0, rot=None):
    """Closed surface of revolution. profile bottom-to-top: (local_y, radius_x, radius_z)."""
    center = np.array(center, float)
    rot = np.eye(3) if rot is None else np.array(rot, float)
    pos, nrm, uv = [], [], []
    ring_count = len(profile)
    ymin, ymax = profile[0][0], profile[-1][0]
    for j, (yy, rx, rz) in enumerate(profile):
        v = (yy - ymin) / max(ymax - ymin, 1e-6)
        for i in range(sides):
            t = math.tau * i / sides
            ct, st = math.cos(t), math.sin(t)
            factor = 1.0
            if noise:
                factor += noise * harmonic01(ct, v * 2.0 - 1.0, st, seed)
            local = np.array([rx * ct * factor, yy, rz * st * factor], float)
            radial = norm(rot @ np.array([ct / max(rx, 1e-4), 0.0, st / max(rz, 1e-4)], float), np.array([ct, 0, st]))
            pos.append(center + rot @ local)
            nrm.append(radial)
            uv.append((i / sides, v))

    idx = []
    for j in range(ring_count - 1):
        for i in range(sides):
            ni = (i + 1) % sides
            a, b = j * sides + i, j * sides + ni
            c, d = (j + 1) * sides + i, (j + 1) * sides + ni
            idx.extend([a, c, d, a, d, b])

    # cap bottom (-Y) and top (+Y)
    cb = len(pos)
    pos.append(center + rot @ np.array([0, profile[0][0], 0], float))
    nrm.append(norm(rot @ np.array([0, -1, 0], float), [0, -1, 0]))
    uv.append((0.5, 0.0))
    for i in range(sides):
        idx.extend([cb, i, (i + 1) % sides])
    ct_idx = len(pos)
    topbase = (ring_count - 1) * sides
    pos.append(center + rot @ np.array([0, profile[-1][0], 0], float))
    nrm.append(norm(rot @ np.array([0, 1, 0], float), [0, 1, 0]))
    uv.append((0.5, 1.0))
    for i in range(sides):
        idx.extend([ct_idx, topbase + (i + 1) % sides, topbase + i])
    add_mesh(k, mat, pos, nrm, uv, idx)


def rotate_vec(v, axis, angle):
    axis = norm(axis)
    if np.linalg.norm(axis) < 1e-8:
        return np.array(v, float)
    v = np.array(v, float)
    return v * math.cos(angle) + np.cross(axis, v) * math.sin(angle) + axis * np.dot(axis, v) * (1 - math.cos(angle))


def add_tube(k, points, radii, mat, sides=8, cap_start=True, cap_end=True):
    """Tapered tube along a polyline; radii entries may be scalar or (radius_n, radius_b)."""
    pts = [np.array(p, float) for p in points]
    if isinstance(radii, (int, float)):
        radii = [float(radii)] * len(pts)
    if len(radii) != len(pts):
        raise ValueError('radii length must match points')
    radii = [(float(r), float(r)) if isinstance(r, (int, float)) else (float(r[0]), float(r[1])) for r in radii]

    tangents = []
    for i in range(len(pts)):
        a = pts[max(0, i - 1)]
        b = pts[min(len(pts) - 1, i + 1)]
        tangents.append(norm(b - a, [0, 1, 0]))

    ref = np.array([0.0, 1.0, 0.0])
    if abs(float(np.dot(tangents[0], ref))) > 0.82:
        ref = np.array([1.0, 0.0, 0.0])
    n = norm(np.cross(tangents[0], ref), [1, 0, 0])
    pos, nrm, uv = [], [], []
    dist = 0.0
    for i, p in enumerate(pts):
        if i:
            dist += float(np.linalg.norm(pts[i] - pts[i - 1]))
            t0, t1 = tangents[i - 1], tangents[i]
            axis = np.cross(t0, t1)
            la = float(np.linalg.norm(axis))
            if la > 1e-7:
                angle = math.atan2(la, float(np.clip(np.dot(t0, t1), -1, 1)))
                n = rotate_vec(n, axis / la, angle)
            n = n - tangents[i] * float(np.dot(n, tangents[i]))
            if np.linalg.norm(n) < 1e-7:
                ref2 = np.array([0.0, 1.0, 0.0])
                if abs(float(np.dot(tangents[i], ref2))) > 0.82:
                    ref2 = np.array([1.0, 0.0, 0.0])
                n = np.cross(tangents[i], ref2)
            n = norm(n, [1, 0, 0])
        b = norm(np.cross(tangents[i], n), [0, 0, 1])
        rn, rb = radii[i]
        for s in range(sides):
            th = math.tau * s / sides
            radial = norm(n * math.cos(th) / max(rn, 1e-5) + b * math.sin(th) / max(rb, 1e-5), n)
            offset = n * math.cos(th) * rn + b * math.sin(th) * rb
            pos.append(p + offset)
            nrm.append(radial)
            uv.append((s / sides, dist * 2.4))

    idx = []
    for j in range(len(pts) - 1):
        for s in range(sides):
            ns = (s + 1) % sides
            a, bb = j * sides + s, j * sides + ns
            c, d = (j + 1) * sides + s, (j + 1) * sides + ns
            idx.extend([a, bb, d, a, d, c])

    if cap_start:
        ci = len(pos)
        pos.append(pts[0])
        nrm.append(-tangents[0])
        uv.append((0.5, 0.0))
        for s in range(sides):
            idx.extend([ci, (s + 1) % sides, s])
    if cap_end:
        ci = len(pos)
        pos.append(pts[-1])
        nrm.append(tangents[-1])
        uv.append((0.5, 1.0))
        base = (len(pts) - 1) * sides
        for s in range(sides):
            idx.extend([ci, base + s, base + (s + 1) % sides])
    add_mesh(k, mat, pos, nrm, uv, idx)


def basis_from_forward(forward, up_hint=UP):
    f = norm(forward, [0, 0, -1])
    side = norm(np.cross(up_hint, f), [1, 0, 0])
    up = norm(np.cross(f, side), [0, 1, 0])
    return np.column_stack([side, up, f]), side, up, f


def add_disc(k, center, axis_u, axis_v, normal, mat, segments=24, irregular=0.0, seed=0):
    center = np.array(center, float)
    u = np.array(axis_u, float)
    v = np.array(axis_v, float)
    n = norm(normal, [0, 0, -1])
    if float(np.dot(np.cross(u, v), n)) < 0:
        u, v = v, u
    pos = [center]
    nrm = [n]
    uv = [(0.5, 0.5)]
    lu = max(float(np.linalg.norm(u)), 1e-6)
    lv = max(float(np.linalg.norm(v)), 1e-6)
    for i in range(segments):
        t = math.tau * i / segments
        rr = 1.0
        if irregular:
            rr += irregular * (0.55 * math.sin(3 * t + seed) + 0.30 * math.sin(7 * t + seed * 0.37) + 0.15 * math.sin(11 * t - seed))
        p = center + (u * math.cos(t) + v * math.sin(t)) * rr
        pos.append(p)
        nrm.append(n)
        uv.append((0.5 + math.cos(t) * rr * lu / (2 * lu), 0.5 + math.sin(t) * rr * lv / (2 * lv)))
    idx = []
    for i in range(segments):
        idx.extend([0, 1 + i, 1 + ((i + 1) % segments)])
    add_mesh(k, mat, pos, nrm, uv, idx)


def add_blob_prism(k, center, rx, ry, depth, mat, n=56, noise=0.18, seed=0, skew=0.0):
    """Star-shaped ragged vertical silhouette extruded shallowly in z."""
    center = np.array(center, float)
    boundary = []
    for i in range(n):
        t = math.tau * i / n
        rr = 1.0 + noise * (0.42 * math.sin(3 * t + seed) + 0.28 * math.sin(7 * t + seed * 0.41) + 0.18 * math.sin(13 * t - seed * 0.23) + 0.09 * math.sin(19 * t + seed * 0.77) + 0.05 * math.sin(29 * t - seed * 0.31))
        # narrow waist/head silhouette: slightly pinch horizontal center band and broaden shoulders
        rr *= 1.0 + 0.08 * math.cos(2 * t) + skew * math.sin(t)
        boundary.append((t, max(0.58, rr)))

    pos, nrm, uv = [], [], []
    front_z = center[2] - depth / 2
    back_z = center[2] + depth / 2
    cf = len(pos)
    pos.append((center[0], center[1], front_z)); nrm.append((0, 0, -1)); uv.append((0.5, 0.5))
    cb = len(pos)
    pos.append((center[0], center[1], back_z)); nrm.append((0, 0, 1)); uv.append((0.5, 0.5))
    fi, bi, sfi, sbi = [], [], [], []
    for t, rr in boundary:
        x = center[0] + rx * rr * math.cos(t)
        y = center[1] + ry * rr * math.sin(t)
        ucoord = 0.5 + 0.5 * math.cos(t) * rr
        vcoord = 0.5 + 0.5 * math.sin(t) * rr
        fi.append(len(pos)); pos.append((x, y, front_z)); nrm.append((0, 0, -1)); uv.append((ucoord, vcoord))
        bi.append(len(pos)); pos.append((x, y, back_z)); nrm.append((0, 0, 1)); uv.append((ucoord, vcoord))
    # side walls get their own boundary vertices so rim lighting points outward,
    # rather than borrowing the flat front/back cap normals
    edge_n = []
    for t, rr in boundary:
        edge_n.append(tuple(norm(np.array([math.cos(t) / max(rx, 1e-6), math.sin(t) / max(ry, 1e-6), 0.0]), [1, 0, 0])))
    for (t, rr), en in zip(boundary, edge_n):
        x = center[0] + rx * rr * math.cos(t)
        y = center[1] + ry * rr * math.sin(t)
        ucoord = 0.5 + 0.5 * math.cos(t) * rr
        vcoord = 0.5 + 0.5 * math.sin(t) * rr
        sfi.append(len(pos)); pos.append((x, y, front_z)); nrm.append(en); uv.append((ucoord, vcoord))
        sbi.append(len(pos)); pos.append((x, y, back_z)); nrm.append(en); uv.append((ucoord, vcoord))
    idx = []
    for i in range(n):
        ni = (i + 1) % n
        idx.extend([cf, fi[ni], fi[i]])
        idx.extend([cb, bi[i], bi[ni]])
        a, b = sfi[i], sfi[ni]
        c, d = sbi[i], sbi[ni]
        idx.extend([a, b, d, a, d, c])
    add_mesh(k, mat, pos, nrm, uv, idx)


def ground_kit(k):
    miny = 1e9
    for mats in k.groups.values():
        for p, _, _, _ in mats.values():
            for q in p:
                miny = min(miny, q[1])
    if miny == 1e9 or abs(miny) < 1e-8:
        return
    for mats in k.groups.values():
        for p, _, _, _ in mats.values():
            for i, q in enumerate(p):
                p[i] = (q[0], q[1] - miny, q[2])


# ---------- procedural texture painting ----------

def fbm(size, seed, octaves=5):
    rng = np.random.default_rng(seed)
    out = np.zeros((size, size), float)
    amp_sum = 0.0
    for octave in range(octaves):
        cells = max(2, 2 ** (octave + 2))
        arr = rng.random((cells, cells))
        im = Image.fromarray((arr * 255).astype(np.uint8), 'L').resize((size, size), Image.Resampling.BICUBIC)
        amp = 0.5 ** octave
        out += np.array(im, float) / 255.0 * amp
        amp_sum += amp
    out /= amp_sum
    out -= out.min()
    out /= max(out.max(), 1e-6)
    return out


def jpeg_bytes(img, quality=90):
    raw = io.BytesIO()
    img.convert('RGB').save(raw, 'JPEG', quality=quality, optimize=True)
    return raw.getvalue()


def irregular_polygon(draw, center, radius, sides, fill, rng):
    cx, cy = center
    pts = []
    phase = rng.random() * math.tau
    for i in range(sides):
        t = math.tau * i / sides
        rr = radius * (0.68 + 0.32 * math.sin(phase + i * 1.71) + 0.18 * rng.random())
        pts.append((cx + math.cos(t) * rr, cy + math.sin(t) * rr))
    draw.polygon(pts, fill=fill)


def skin_texture(seed, base, blotches, vein, size=512, blotch_count=28, vein_count=58, pallor=0.0):
    low = fbm(size, seed, 5)
    fine = fbm(size, seed + 17, 6)
    arr = np.zeros((size, size, 3), float)
    for c in range(3):
        arr[:, :, c] = base[c] * (0.70 + 0.42 * low) + (fine - 0.5) * 16
    arr += pallor * (low[:, :, None] - 0.5) * 28
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), 'RGB').convert('RGBA')

    blot = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(blot)
    rng = np.random.default_rng(seed + 100)
    for _ in range(blotch_count):
        color = blotches[int(rng.integers(0, len(blotches)))]
        alpha = int(rng.integers(48, 118))
        irregular_polygon(d, (float(rng.integers(20, size - 20)), float(rng.integers(20, size - 20))),
                          float(rng.integers(12, 52)), int(rng.integers(9, 15)), color + (alpha,), rng)
    blot = blot.filter(ImageFilter.GaussianBlur(2.2))
    img = Image.alpha_composite(img, blot)

    veins = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    vd = ImageDraw.Draw(veins)
    for _ in range(vein_count):
        x = float(rng.random() * size)
        y = float(rng.random() * size)
        ang = float(rng.random() * math.tau)
        width = int(rng.integers(1, 4))
        for step in range(int(rng.integers(16, 58))):
            nx = x + math.cos(ang) * (3.0 + rng.random() * 4.0)
            ny = y + math.sin(ang) * (3.0 + rng.random() * 4.0)
            alpha = int(58 + 70 * (1 - step / 60))
            vd.line((x, y, nx, ny), fill=vein + (alpha,), width=max(1, width - step // 18))
            if rng.random() < 0.12:
                ba = ang + float(rng.normal(0, 0.9))
                bx = x + math.cos(ba) * 13
                by = y + math.sin(ba) * 13
                vd.line((x, y, bx, by), fill=vein + (max(25, alpha - 25),), width=1)
            x, y = nx, ny
            ang += float(rng.normal(0, 0.42))
            if x < -10 or x > size + 10 or y < -10 or y > size + 10:
                break
    veins = veins.filter(ImageFilter.GaussianBlur(0.55))
    img = Image.alpha_composite(img, veins)

    pores = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    pd = ImageDraw.Draw(pores)
    for _ in range(900):
        x = int(rng.integers(0, size)); y = int(rng.integers(0, size))
        r = int(rng.integers(1, 3))
        pd.ellipse((x - r, y - r, x + r, y + r), fill=(12, 18, 15, int(rng.integers(8, 28))))
    img = Image.alpha_composite(img, pores)
    return jpeg_bytes(img.convert('RGB'), 91)


def cloth_texture(seed, base=(24, 32, 34), size=512):
    low = fbm(size, seed, 5)
    fine = fbm(size, seed + 5, 6)
    yy, xx = np.mgrid[0:size, 0:size]
    weave = (np.sin(xx * 1.9) * 0.5 + np.sin(yy * 2.4) * 0.5) * 5
    arr = np.zeros((size, size, 3), float)
    for c in range(3):
        arr[:, :, c] = base[c] * (0.74 + 0.35 * low) + weave + (fine - 0.5) * 13
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), 'RGB').convert('RGBA')
    stain = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(stain)
    rng = np.random.default_rng(seed + 90)
    for _ in range(22):
        col = (8, 18, 17, int(rng.integers(50, 110))) if rng.random() < 0.7 else (43, 68, 42, int(rng.integers(28, 68)))
        irregular_polygon(d, (float(rng.integers(0, size)), float(rng.integers(0, size))), float(rng.integers(22, 78)), 13, col, rng)
    # long downward water streaks
    for _ in range(32):
        x = float(rng.random() * size)
        y = float(rng.random() * size)
        ln = float(rng.integers(45, 180))
        d.line((x, y, x + float(rng.normal(0, 8)), y + ln), fill=(5, 10, 10, int(rng.integers(30, 72))), width=int(rng.integers(2, 7)))
    stain = stain.filter(ImageFilter.GaussianBlur(3.0))
    img = Image.alpha_composite(img, stain)
    return jpeg_bytes(img.convert('RGB'), 90)


def hair_texture(seed, size=256):
    rng = np.random.default_rng(seed)
    low = fbm(size, seed, 4)
    arr = np.zeros((size, size, 3), float)
    for c, b in enumerate((18, 14, 11)):
        arr[:, :, c] = b * (0.62 + 0.65 * low)
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), 'RGB').convert('RGBA')
    d = ImageDraw.Draw(img)
    for _ in range(210):
        x0 = float(rng.random() * size)
        shade = int(rng.integers(4, 72))
        col = (shade, max(2, shade - 8), max(2, shade - 13), int(rng.integers(90, 190)))
        width = 1 if rng.random() < 0.82 else 2
        pts = []
        phase = float(rng.random() * math.tau)
        for y in range(0, size + 8, 8):
            pts.append((x0 + math.sin(y * 0.045 + phase) * (1.5 + rng.random()), y))
        d.line(pts, fill=col, width=width)
    return jpeg_bytes(img.convert('RGB'), 91)


def shadow_texture(seed, size=512):
    low = fbm(size, seed, 6)
    fine = fbm(size, seed + 44, 6)
    arr = np.zeros((size, size, 3), float)
    arr[:, :, 0] = 5 + low * 24 + fine * 5
    arr[:, :, 1] = 4 + low * 18 + fine * 4
    arr[:, :, 2] = 9 + low * 34 + fine * 8
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), 'RGB').convert('RGBA')
    wisps = Image.new('RGBA', (size, size), (0, 0, 0, 0))
    d = ImageDraw.Draw(wisps)
    rng = np.random.default_rng(seed + 9)
    for _ in range(70):
        x = float(rng.random() * size)
        y = float(rng.random() * size)
        length = float(rng.integers(40, 180))
        ang = float(rng.normal(-math.pi / 2, 0.55))
        col = (2, 2, 5, int(rng.integers(55, 130))) if rng.random() < 0.6 else (38, 40, 58, int(rng.integers(20, 58)))
        d.line((x, y, x + math.cos(ang) * length, y + math.sin(ang) * length), fill=col, width=int(rng.integers(3, 13)))
    wisps = wisps.filter(ImageFilter.GaussianBlur(5.0))
    img = Image.alpha_composite(img, wisps)
    return jpeg_bytes(img.convert('RGB'), 90)


def cloudy_eye_texture(seed, size=128):
    yy, xx = np.mgrid[0:size, 0:size]
    cx = cy = (size - 1) / 2
    r = np.sqrt((xx - cx) ** 2 + (yy - cy) ** 2) / (size / 2)
    noise = fbm(size, seed, 4)
    arr = np.zeros((size, size, 3), float)
    arr[:, :, 0] = 158 + 52 * noise - 55 * r
    arr[:, :, 1] = 166 + 48 * noise - 48 * r
    arr[:, :, 2] = 154 + 42 * noise - 38 * r
    img = Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), 'RGB')
    return jpeg_bytes(img, 92)


# ---------- anatomical helpers ----------

def add_joint_knobs(k, points, radii, mat, scale=1.0, seed=0):
    for i, (p, r) in enumerate(zip(points[1:-1], radii[1:-1])):
        add_ellipsoid(k, p, (r * 1.28 * scale, r * 1.08 * scale, r * 1.18 * scale), mat, seg=10, rings=7, noise=0.04, seed=seed + i)


def add_hand(k, wrist, forward, mat, nail_mat, scale=1.0, elongation=1.0, up_hint=UP, curl=0.18, spread=1.0, thumb_sign=1.0, seed=0):
    wrist = np.array(wrist, float)
    basis, side, up, f = basis_from_forward(forward, up_hint)
    palm_center = wrist + f * (0.068 * scale)
    add_ellipsoid(k, palm_center, (0.048 * scale, 0.020 * scale, 0.077 * scale), mat, seg=14, rings=9, noise=0.07, seed=seed, rot=basis)

    finger_lengths = [0.105, 0.132, 0.124, 0.098]
    offsets = [-0.039, -0.014, 0.012, 0.036]
    for fi, (ln, off) in enumerate(zip(finger_lengths, offsets)):
        ln *= scale * elongation
        base = palm_center + f * (0.052 * scale) + side * (off * scale) + up * (0.002 * scale)
        pts = [base]
        direction = norm(f + side * off * 2.5 * spread - up * curl * 0.25, f)
        step = ln / 3.0
        for si in range(3):
            direction = norm(direction + side * off * 0.9 * spread - up * (curl * (0.24 + si * 0.15)), direction)
            pts.append(pts[-1] + direction * step)
        r0 = 0.0095 * scale
        add_tube(k, pts, [r0, r0 * 0.86, r0 * 0.66, r0 * 0.43], mat, sides=6, cap_start=True, cap_end=True)
        nail_len = 0.018 * scale * elongation
        add_tube(k, [pts[-1], pts[-1] + direction * nail_len], [r0 * 0.42, 0.0008 * scale], nail_mat, sides=5, cap_start=False, cap_end=True)

    # thumb emerges from the side of the palm, lower and more strongly opposed
    tbase = palm_center + f * (0.020 * scale) + side * (thumb_sign * 0.045 * scale) - up * (0.006 * scale)
    tdir = norm(f * 0.55 + side * (thumb_sign * 0.78) - up * 0.18, f)
    tl = 0.095 * scale * elongation
    pts = [tbase]
    for si in range(3):
        tdir = norm(tdir - up * curl * 0.25 + side * thumb_sign * 0.08, tdir)
        pts.append(pts[-1] + tdir * (tl / 3.0))
    r0 = 0.0105 * scale
    add_tube(k, pts, [r0, r0 * 0.82, r0 * 0.61, r0 * 0.42], mat, sides=6, cap_start=True, cap_end=True)
    add_tube(k, [pts[-1], pts[-1] + tdir * 0.017 * scale * elongation], [r0 * 0.42, 0.0008 * scale], nail_mat, sides=5, cap_start=False, cap_end=True)


def add_irregular_skin_patch(k, center, width, height, mat, seed, normal=FRONT, angle=0.0, irregular=0.38):
    a = math.radians(angle)
    axis_u = (math.cos(a) * width, math.sin(a) * width, 0.0)
    axis_v = (-math.sin(a) * height, math.cos(a) * height, 0.0)
    add_disc(k, center, axis_u, axis_v, normal, mat, segments=17, irregular=irregular, seed=seed)


# ---------- ghost builders ----------

def preta_materials(k):
    skin = skin_texture(41, (68, 77, 71), [(24, 31, 28), (91, 99, 83), (45, 62, 54), (67, 48, 61)], (18, 24, 31), vein_count=86, blotch_count=34)
    hair = hair_texture(42)
    cloth = cloth_texture(43, (54, 39, 25))
    k.mat('preta ash-grey veined skin', [0.92, 0.98, 0.92], skin, metallic=0.02, roughness=0.57)
    k.mat('preta patchy black hair', [0.8, 0.78, 0.75], hair, roughness=0.72)
    k.mat('preta rotten waist cloth', [0.8, 0.72, 0.58], cloth, roughness=0.9)
    k.mat('preta mouth void', [0.004, 0.002, 0.003], None, roughness=0.28)
    k.mat('preta torn lip flesh', [0.12, 0.018, 0.022], None, roughness=0.5)
    k.mat('preta bone teeth', [0.58, 0.54, 0.39], None, roughness=0.48)
    k.mat('preta eye hollow', [0.002, 0.003, 0.003], None, metallic=0.05, roughness=0.24)
    k.mat('preta corpse-eye glint', [0.34, 0.28, 0.07], None, roughness=0.25, emissive=(0.18, 0.12, 0.015))
    k.mat('preta black nails', [0.018, 0.014, 0.012], None, metallic=0.08, roughness=0.35)


def build_preta(outdir):
    k = GlbKit(seed=902)
    preta_materials(k)
    skin = 'preta ash-grey veined skin'
    hairmat = 'preta patchy black hair'
    mouth = 'preta mouth void'
    lip = 'preta torn lip flesh'
    teeth = 'preta bone teeth'
    eye = 'preta eye hollow'
    glint = 'preta corpse-eye glint'
    nails = 'preta black nails'
    cloth = 'preta rotten waist cloth'

    # bone-thin legs, knees and ankles slightly misaligned
    k.group = 'Starved legs'
    for side in [-1, 1]:
        sx = side * 0.13
        pts = [
            (sx, 1.36, 0.02),
            (sx + side * 0.025, 1.05, -0.01),
            (sx - side * 0.035, 0.76, 0.035),
            (sx + side * 0.025, 0.43, -0.015),
            (sx, 0.13, -0.025),
        ]
        rad = [0.057, 0.047, 0.037, 0.032, 0.039]
        add_tube(k, pts, rad, skin, sides=10)
        add_joint_knobs(k, pts, rad, skin, scale=0.95, seed=30 + side)
        # long narrow foot, sole exactly reaching y=0 before final grounding
        add_ellipsoid(k, (sx, 0.035, -0.135), (0.052, 0.035, 0.17), skin, seg=14, rings=8, noise=0.05, seed=8 + side, rot=euler(ry=side * 5))
        for toe in range(5):
            tx = sx + (toe - 2) * 0.017
            add_tube(k, [(tx, 0.027, -0.285), (tx + (toe - 2) * 0.004, 0.022, -0.335)], [0.008, 0.004], skin, sides=5)

    # narrow pelvis, starvation chest, and the impossible swollen hunger-belly
    k.group = 'Hunger torso'
    add_ellipsoid(k, (0, 1.35, 0.015), (0.19, 0.13, 0.14), skin, seg=18, rings=10, noise=0.05, seed=1)
    add_ellipsoid(k, (0, 1.59, -0.005), (0.38, 0.47, 0.30), skin, seg=28, rings=18, noise=0.055, seed=2)
    add_ellipsoid(k, (0, 1.36, -0.025), (0.32, 0.25, 0.27), skin, seg=24, rings=14, noise=0.07, seed=3)
    add_ellipsoid(k, (0, 2.03, 0.025), (0.225, 0.27, 0.165), skin, seg=22, rings=14, noise=0.05, seed=4)
    for side in [-1, 1]:
        add_ellipsoid(k, (side * 0.19, 2.12, -0.005), (0.085, 0.065, 0.075), skin, seg=12, rings=8, noise=0.05, seed=5 + side)

    # protruding rib arcs on the front of the narrow chest
    for side in [-1, 1]:
        for ri, y in enumerate([1.87, 1.95, 2.03, 2.11]):
            pts = []
            p0 = np.array([0.0, y - 0.015, -0.142])
            p1 = np.array([side * 0.19, y - 0.02, -0.115])
            p2 = np.array([side * 0.215, y + 0.005, 0.055])
            for step in range(7):
                t = step / 6
                p = (1 - t) ** 2 * p0 + 2 * (1 - t) * t * p1 + t ** 2 * p2
                pts.append(p)
            add_tube(k, pts, [0.010, 0.009, 0.008, 0.007, 0.006, 0.005, 0.004], skin, sides=6, cap_start=True, cap_end=True)
    # clavicles and knobbly spine visible through skin
    for side in [-1, 1]:
        add_tube(k, [(0.015 * side, 2.23, -0.105), (side * 0.12, 2.20, -0.09), (side * 0.21, 2.14, -0.015)], [0.011, 0.009, 0.006], skin, sides=6)
    for i, y in enumerate(np.linspace(1.48, 2.18, 9)):
        add_ellipsoid(k, (0.01 * math.sin(i), y, 0.155), (0.025, 0.021, 0.018), skin, seg=8, rings=6, noise=0.05, seed=20 + i)

    # rotten wrap, torn into dangling strips around the waist but not hiding the belly
    k.group = 'Rotten wrap'
    for i in range(14):
        ang = math.tau * i / 14
        x = math.cos(ang) * 0.205
        z = math.sin(ang) * 0.135
        length = 0.17 + 0.08 * (0.5 + 0.5 * math.sin(i * 2.3))
        add_tube(k, [(x, 1.40, z), (x * 1.04, 1.40 - length * 0.55, z * 1.05), (x * 0.96, 1.40 - length, z * 1.02)],
                 [(0.030, 0.008), (0.025, 0.006), (0.006, 0.002)], cloth, sides=5)

    # arms with too many joints: seven articulated points, alternating impossible bends
    k.group = 'Many-jointed arms'
    arm_specs = [
        (-1, [(-0.20, 2.08, 0.00), (-0.37, 1.86, -0.02), (-0.30, 1.61, -0.08), (-0.45, 1.34, -0.01), (-0.35, 1.07, -0.09), (-0.50, 0.82, -0.03), (-0.39, 0.56, -0.11)]),
        (1, [(0.20, 2.08, 0.00), (0.36, 1.88, 0.03), (0.29, 1.63, -0.10), (0.43, 1.39, -0.18), (0.33, 1.15, -0.23), (0.46, 0.94, -0.31), (0.42, 0.74, -0.39)]),
    ]
    for side, pts in arm_specs:
        rad = [0.052, 0.044, 0.037, 0.032, 0.027, 0.023, 0.021]
        add_tube(k, pts, rad, skin, sides=9)
        add_joint_knobs(k, pts, rad, skin, scale=1.18, seed=60 + side)
    add_hand(k, (-0.39, 0.54, -0.12), (-0.05, -0.91, -0.25), skin, nails, scale=0.92, elongation=1.72, up_hint=FRONT, curl=0.10, spread=1.2, thumb_sign=-1, seed=70)
    add_hand(k, (0.42, 0.72, -0.40), (0.02, -0.46, -0.89), skin, nails, scale=0.94, elongation=1.82, up_hint=UP, curl=0.18, spread=1.1, thumb_sign=1, seed=71)

    # elongated neck and tiny needle head
    k.group = 'Needle head'
    add_tube(k, [(0, 2.16, 0.015), (0.012, 2.34, -0.005), (0, 2.51, -0.018)], [0.052, 0.041, 0.034], skin, sides=12)
    head_profile = [
        (-0.24, 0.018, 0.014),
        (-0.20, 0.052, 0.043),
        (-0.12, 0.083, 0.064),
        (-0.02, 0.101, 0.074),
        (0.09, 0.087, 0.064),
        (0.18, 0.043, 0.032),
        (0.24, 0.007, 0.005),
    ]
    add_lathe(k, (0, 2.68, -0.02), head_profile, skin, sides=24, noise=0.035, seed=8)

    # tiny recessed eyes, too far down the needle-face, with pinprick corpse glints
    zface = -0.101
    for side in [-1, 1]:
        add_disc(k, (side * 0.035, 2.755, zface - 0.001), (0.022, 0, 0), (0, 0.014, 0), FRONT, eye, segments=15, irregular=0.10, seed=side)
        add_disc(k, (side * 0.032, 2.752, zface - 0.006), (0.0045, 0, 0), (0, 0.0045, 0), FRONT, glint, segments=10)

    # the mouth is a vertical impossible wound occupying most of the tiny face
    mouth_center = np.array([0, 2.585, -0.105])
    add_disc(k, mouth_center, (0.071, 0, 0), (0, 0.108, 0), FRONT, mouth, segments=31, irregular=0.19, seed=9)
    # the corners tear sideways past the cheeks, making the mouth impossibly wide
    for side in [-1, 1]:
        add_disc(k, (side * 0.071, 2.594, -0.108), (0.034, 0, 0), (0, 0.012, 0), FRONT, mouth, segments=13, irregular=0.34, seed=20 + side)
        add_tube(k, [(side * 0.050, 2.600, -0.111), (side * 0.092, 2.592, -0.108)], [0.0042, 0.0015], lip, sides=5, cap_start=False, cap_end=True)
    lip_pts = []
    for i in range(29):
        t = math.tau * i / 28
        wob = 1 + 0.08 * math.sin(5 * t)
        lip_pts.append(mouth_center + np.array([math.cos(t) * 0.074 * wob, math.sin(t) * 0.111 * wob, -0.004]))
    add_tube(k, lip_pts, [(0.0065, 0.004)] * len(lip_pts), lip, sides=6, cap_start=False, cap_end=False)
    # crooked needle teeth hanging into the black opening
    for row, direction, yy in [(0, -1, 2.656), (1, 1, 2.515)]:
        count = 5 if row == 0 else 4
        for i in range(count):
            x = (i - (count - 1) / 2) * 0.018 + (0.004 if row else 0.0)
            length = 0.024 + 0.010 * ((i * 7 + row) % 3) / 2
            add_tube(k, [(x, yy, -0.113), (x + 0.002 * math.sin(i), yy + direction * length, -0.111)], [0.0042, 0.0007], teeth, sides=5, cap_start=False, cap_end=True)

    # a few patchy wet strands, not a full head of hair
    rng = np.random.default_rng(77)
    for i in range(18):
        side = -1 if i % 2 else 1
        start = np.array([side * float(rng.uniform(0.015, 0.065)), 2.82 + float(rng.uniform(-0.07, 0.06)), -0.015 + float(rng.uniform(-0.025, 0.04))])
        fall = float(rng.uniform(0.16, 0.43))
        pts = [start,
               start + np.array([side * 0.025, -fall * 0.32, 0.015 + float(rng.normal(0, 0.02))]),
               start + np.array([side * 0.045, -fall * 0.72, 0.01 + float(rng.normal(0, 0.035))]),
               start + np.array([side * 0.035, -fall, -0.01 + float(rng.normal(0, 0.035))])]
        add_tube(k, pts, [(0.009, 0.003), (0.007, 0.0025), (0.0045, 0.0018), (0.0012, 0.0007)], hairmat, sides=5, cap_start=False, cap_end=True)

    ground_kit(k)
    out = Path(outdir) / 'g02_preta.glb'
    k.write(str(out), generator='MONSOON g02 preta / glbkit procedural horror')
    return out


def drowned_materials(k):
    skin = skin_texture(101, (166, 183, 158), [(58, 91, 64), (91, 69, 91), (132, 139, 82), (38, 67, 61)], (50, 83, 101), blotch_count=48, vein_count=46, pallor=0.3)
    cloth = cloth_texture(102, (19, 28, 31))
    hair = hair_texture(103)
    eye = cloudy_eye_texture(104)
    k.mat('drowned pale-green decomposition skin', [0.82, 0.93, 0.78], skin, metallic=0.02, roughness=0.48)
    k.mat('waterlogged black clothes', [0.82, 0.92, 0.94], cloth, metallic=0.03, roughness=0.43)
    k.mat('floating black hair', [0.9, 0.86, 0.8], hair, roughness=0.62)
    k.mat('cloudy drowned eyes', [1.0, 1.0, 1.0], eye, roughness=0.24)
    k.mat('drowned mouth void', [0.006, 0.008, 0.007], None, roughness=0.30)
    k.mat('purple drowned lips', [0.09, 0.045, 0.085], None, roughness=0.48)
    k.mat('dark decomposition wound', [0.025, 0.055, 0.038], None, roughness=0.72)
    k.mat('swollen yellow nails', [0.30, 0.29, 0.19], None, roughness=0.44)


def build_drowned_stepsire(outdir):
    k = GlbKit(seed=903)
    drowned_materials(k)
    skin = 'drowned pale-green decomposition skin'
    cloth = 'waterlogged black clothes'
    hairmat = 'floating black hair'
    eye = 'cloudy drowned eyes'
    mouth = 'drowned mouth void'
    lip = 'purple drowned lips'
    wound = 'dark decomposition wound'
    nails = 'swollen yellow nails'

    # trouser-clad swollen legs and heavy waterlogged shoes
    k.group = 'Waterlogged legs'
    for side in [-1, 1]:
        sx = side * 0.17
        thigh = [(sx, 1.14, 0.02), (sx + side * 0.03, 0.82, 0.00), (sx - side * 0.01, 0.48, 0.02)]
        shin = [(sx - side * 0.01, 0.50, 0.02), (sx + side * 0.02, 0.22, -0.01)]
        add_tube(k, thigh, [0.125, 0.112, 0.100], cloth, sides=13)
        add_tube(k, shin, [0.101, 0.087], cloth, sides=13)
        # swollen ankle skin spilling over shoes
        add_ellipsoid(k, (sx + side * 0.015, 0.17, -0.015), (0.095, 0.075, 0.085), skin, seg=14, rings=9, noise=0.10, seed=side)
        add_ellipsoid(k, (sx + side * 0.015, 0.06, -0.12), (0.105, 0.06, 0.22), cloth, seg=16, rings=9, noise=0.04, seed=10 + side, rot=euler(ry=side * 3))

    # swollen shirt barrel: chest and abdomen strain against wet black cloth
    k.group = 'Bloated torso clothing'
    add_ellipsoid(k, (0, 1.42, 0.02), (0.43, 0.52, 0.32), cloth, seg=28, rings=18, noise=0.045, seed=11)
    add_ellipsoid(k, (0, 1.20, -0.015), (0.45, 0.34, 0.34), cloth, seg=26, rings=16, noise=0.06, seed=12)
    add_ellipsoid(k, (0, 1.66, 0.02), (0.38, 0.31, 0.285), cloth, seg=24, rings=15, noise=0.04, seed=13)
    # shirt collar, straining buttons, wet hem
    collar_pts = []
    for i in range(25):
        t = math.tau * i / 24
        collar_pts.append((math.cos(t) * 0.155, 1.86 + math.sin(t) * 0.025, -0.005 + math.sin(t) * 0.095))
    add_tube(k, collar_pts, [(0.022, 0.009)] * len(collar_pts), cloth, sides=7, cap_start=False, cap_end=False)
    for i, y in enumerate(np.linspace(1.27, 1.66, 5)):
        z = -0.305 + (y - 1.45) * 0.025
        add_ellipsoid(k, (0.0, y, z - 0.012), (0.018, 0.018, 0.008), cloth, seg=8, rings=6)
    # torn shirt windows reveal green corpse-skin beneath
    for i, (x, y, w, h, ang) in enumerate([(0.16, 1.42, 0.070, 0.10, 27), (-0.19, 1.54, 0.060, 0.085, -32), (0.02, 1.22, 0.080, 0.070, 9)]):
        z = -0.322 + abs(x) * 0.03
        add_irregular_skin_patch(k, (x, y, z - 0.009), w, h, skin, 130 + i, angle=ang, irregular=0.56)

    # neck and drowning-swollen head/jowls
    k.group = 'Drowned head'
    add_tube(k, [(0, 1.74, 0.02), (0, 1.91, -0.005)], [0.13, 0.145], skin, sides=15)
    add_ellipsoid(k, (0, 2.01, -0.005), (0.20, 0.235, 0.172), skin, seg=26, rings=17, noise=0.065, seed=15)
    add_ellipsoid(k, (-0.095, 1.91, -0.07), (0.09, 0.09, 0.075), skin, seg=15, rings=9, noise=0.09, seed=16)
    add_ellipsoid(k, (0.095, 1.91, -0.07), (0.09, 0.09, 0.075), skin, seg=15, rings=9, noise=0.09, seed=17)
    add_ellipsoid(k, (0, 1.85, -0.075), (0.095, 0.07, 0.075), skin, seg=15, rings=9, noise=0.08, seed=18)
    # nose and bloated brow
    add_ellipsoid(k, (0, 1.995, -0.178), (0.035, 0.058, 0.032), skin, seg=12, rings=8, noise=0.05, seed=19)
    add_ellipsoid(k, (0, 2.085, -0.135), (0.13, 0.045, 0.055), skin, seg=14, rings=8, noise=0.04, seed=20)

    # cloudy eyes, pinpoint pupils, nostrils, and a crooked slack drowning mouth
    for side in [-1, 1]:
        add_disc(k, (side * 0.066, 2.035, -0.181), (0.034, 0, 0), (0, 0.020, 0), FRONT, eye, segments=18, irregular=0.06, seed=side)
        add_disc(k, (side * 0.063, 2.033, -0.187), (0.0038, 0, 0), (0, 0.006, 0), FRONT, mouth, segments=11, irregular=0.10, seed=40 + side)
        add_disc(k, (side * 0.018, 1.965, -0.211), (0.0065, 0, 0), (0, 0.0045, 0), FRONT, mouth, segments=9, irregular=0.16, seed=44 + side)
        # swollen upper/lower eyelid rims
        add_tube(k, [(side * 0.096, 2.052, -0.181), (side * 0.066, 2.061, -0.188), (side * 0.036, 2.052, -0.181)], [0.007, 0.007, 0.006], skin, sides=5, cap_start=False, cap_end=False)
    mouth_center = np.array([0.008, 1.895, -0.185])
    mouth_ang = math.radians(-10)
    mouth_u = np.array([math.cos(mouth_ang) * 0.075, math.sin(mouth_ang) * 0.075, 0.0])
    mouth_v = np.array([-math.sin(mouth_ang) * 0.040, math.cos(mouth_ang) * 0.040, 0.0])
    add_disc(k, mouth_center, mouth_u, mouth_v, FRONT, mouth, segments=22, irregular=0.23, seed=33)
    lip_pts = []
    for i in range(23):
        t = math.tau * i / 22
        lip_pts.append(mouth_center + mouth_u * math.cos(t) + mouth_v * math.sin(t) + np.array([0, 0, -0.004]))
    add_tube(k, lip_pts, [0.0075] * len(lip_pts), lip, sides=6, cap_start=False, cap_end=False)

    # decomposition wounds on exposed skin, raised just above the surface
    for i, (x, y, z, w, h) in enumerate([
        (-0.11, 2.09, -0.159, 0.035, 0.025), (0.12, 1.96, -0.142, 0.040, 0.032),
        (-0.06, 1.82, -0.142, 0.032, 0.025), (0.35, 1.04, -0.07, 0.045, 0.035),
        (-0.39, 1.18, -0.10, 0.050, 0.038)]):
        add_irregular_skin_patch(k, (x, y, z - 0.008), w, h, wound, 150 + i)

    # hair mass and separate locks floating upward as if still submerged
    k.group = 'Floating hair'
    add_ellipsoid(k, (0, 2.155, 0.02), (0.19, 0.11, 0.155), hairmat, seg=22, rings=12, noise=0.08, seed=21)
    rng = np.random.default_rng(222)
    for i in range(30):
        ang = float(rng.uniform(0, math.tau))
        rad = float(rng.uniform(0.04, 0.15))
        start = np.array([math.cos(ang) * rad, 2.16 + float(rng.uniform(-0.025, 0.055)), 0.01 + math.sin(ang) * rad * 0.78])
        outward = norm(np.array([math.cos(ang) * 0.6, 1.15 + float(rng.uniform(-0.1, 0.35)), math.sin(ang) * 0.55]), UP)
        sideways = norm(np.array([-math.sin(ang), 0.0, math.cos(ang)]), [1, 0, 0])
        length = float(rng.uniform(0.22, 0.48))
        drift = np.array([float(rng.normal(0, 0.08)), 0, float(rng.normal(0, 0.08))])
        phase = float(rng.uniform(0, math.tau))
        pts = []
        for step in range(6):
            f = step / 5
            wave = math.sin(f * math.pi * 2.1 + phase) * 0.105 * f
            counterwave = math.cos(f * math.pi * 1.4 + phase * 0.7) * 0.045 * f
            lift = math.sin(f * math.pi) * 0.045
            pts.append(start + outward * length * f + drift * f + sideways * wave + np.array([counterwave, lift, 0]))
        add_tube(k, pts, [(0.018, 0.0055), (0.014, 0.0045), (0.010, 0.0035), (0.0065, 0.0025), (0.0032, 0.0014), (0.0011, 0.0006)], hairmat, sides=5, cap_start=False, cap_end=True)

    # right arm reaches directly out of the front (-Z); sleeve ends in a torn wet cuff
    k.group = 'Reaching arm'
    upper = [(-0.37, 1.63, 0.00), (-0.43, 1.50, -0.22), (-0.40, 1.37, -0.49)]
    fore = [(-0.40, 1.37, -0.49), (-0.34, 1.28, -0.72), (-0.31, 1.24, -0.88)]
    add_tube(k, upper, [0.112, 0.096, 0.083], cloth, sides=12)
    add_tube(k, fore, [0.082, 0.068, 0.058], skin, sides=12)
    add_joint_knobs(k, upper + fore[1:], [0.112, 0.096, 0.083, 0.068, 0.058], skin, scale=0.8, seed=90)
    # ragged sleeve strips at the cuff
    for i in range(7):
        a = math.tau * i / 7
        base = np.array([-0.40 + math.cos(a) * 0.07, 1.37 + math.sin(a) * 0.025, -0.49 + math.sin(a) * 0.04])
        add_tube(k, [base, base + np.array([math.cos(a) * 0.025, -0.07 - 0.02 * (i % 2), -0.035])], [(0.016, 0.006), (0.002, 0.001)], cloth, sides=4)
    add_hand(k, (-0.31, 1.24, -0.89), (-0.03, -0.07, -0.995), skin, nails, scale=1.05, elongation=1.72, up_hint=UP, curl=0.16, spread=1.25, thumb_sign=-1, seed=91)

    # left arm hangs dead-weight and swollen beside the torso
    k.group = 'Hanging arm'
    upper2 = [(0.38, 1.62, 0.02), (0.48, 1.35, -0.01), (0.45, 1.08, -0.04)]
    fore2 = [(0.45, 1.08, -0.04), (0.42, 0.82, -0.07), (0.40, 0.62, -0.10)]
    add_tube(k, upper2, [0.118, 0.104, 0.092], cloth, sides=12)
    add_tube(k, fore2, [0.091, 0.080, 0.069], skin, sides=12)
    add_joint_knobs(k, upper2 + fore2[1:], [0.118, 0.104, 0.092, 0.080, 0.069], skin, scale=0.86, seed=95)
    add_hand(k, (0.40, 0.61, -0.10), (-0.04, -0.91, -0.20), skin, nails, scale=1.08, elongation=1.18, up_hint=FRONT, curl=0.34, spread=0.85, thumb_sign=1, seed=96)

    ground_kit(k)
    out = Path(outdir) / 'g03_drowned_stepsire.glb'
    k.write(str(out), generator='MONSOON g03 drowned stepsire / glbkit procedural horror')
    return out


def shadow_materials(k):
    shadow = shadow_texture(201)
    hand_skin = skin_texture(202, (154, 166, 151), [(55, 78, 65), (80, 62, 82), (120, 125, 88)], (44, 68, 91), size=384, blotch_count=23, vein_count=66, pallor=0.2)
    k.mat('ragged wall-shadow smoke', [0.72, 0.75, 0.95], shadow, roughness=0.96, emissive=(0.006, 0.004, 0.015))
    k.mat('pale reaching corpse hands', [0.93, 0.98, 0.93], hand_skin, roughness=0.57)
    k.mat('shadow faint eye slits', [0.22, 0.28, 0.25], None, roughness=0.4, emissive=(0.025, 0.04, 0.032))
    k.mat('shadow hand black nails', [0.012, 0.010, 0.012], None, metallic=0.06, roughness=0.34)


def build_shadow_many_hands(outdir):
    k = GlbKit(seed=904)
    shadow_materials(k)
    shadow = 'ragged wall-shadow smoke'
    skin = 'pale reaching corpse hands'
    eyes = 'shadow faint eye slits'
    nails = 'shadow hand black nails'

    # flat ragged silhouette mass: star-shaped smoke-dark extrusion, intentionally shallow
    k.group = 'Wall-shadow mass'
    add_blob_prism(k, (0, 1.22, 0.015), 0.49, 1.19, 0.13, shadow, n=64, noise=0.31, seed=4, skew=0.03)
    add_ellipsoid(k, (0, 1.23, 0.02), (0.34, 0.78, 0.075), shadow, seg=24, rings=15, noise=0.10, seed=22)

    # faint wrong-facing eyes suspended inside the darkness
    for side in [-1, 1]:
        add_disc(k, (side * 0.065, 2.02, -0.083), (0.020, 0, 0), (0, 0.056, 0), FRONT, eyes, segments=15, irregular=0.18, seed=side)

    # smoke fringes peel away from the outline in ragged tapered threads
    rng = np.random.default_rng(404)
    for i in range(38):
        mode = i % 5
        if mode == 0:  # left edge
            start = np.array([-0.43 + float(rng.normal(0, 0.035)), float(rng.uniform(0.28, 2.12)), 0.005])
            direction = np.array([-1.0, float(rng.uniform(-0.25, 0.55)), float(rng.normal(0, 0.20))])
        elif mode == 1:  # right edge
            start = np.array([0.43 + float(rng.normal(0, 0.035)), float(rng.uniform(0.28, 2.12)), 0.005])
            direction = np.array([1.0, float(rng.uniform(-0.25, 0.55)), float(rng.normal(0, 0.20))])
        elif mode == 2:  # crown smoke
            start = np.array([float(rng.uniform(-0.24, 0.24)), 2.28 + float(rng.normal(0, 0.05)), 0.005])
            direction = np.array([float(rng.normal(0, 0.7)), 1.0, float(rng.normal(0, 0.20))])
        elif mode == 3:  # floor-level ragged hem
            start = np.array([float(rng.uniform(-0.34, 0.34)), 0.10 + float(rng.uniform(0, 0.18)), 0.005])
            direction = np.array([float(rng.normal(0, 0.9)), -0.8, float(rng.normal(0, 0.25))])
        else:  # forward peeling wisps
            start = np.array([float(rng.uniform(-0.34, 0.34)), float(rng.uniform(0.5, 2.05)), -0.045])
            direction = np.array([float(rng.normal(0, 0.45)), float(rng.normal(0, 0.45)), -1.0])
        direction = norm(direction, [0, 1, 0])
        length = float(rng.uniform(0.12, 0.34))
        curlv = np.array([float(rng.normal(0, 0.15)), float(rng.normal(0, 0.15)), float(rng.normal(0, 0.07))])
        perp = norm(np.cross(direction, [0, 0, 1]), [0, 1, 0])
        phase = float(rng.uniform(0, math.tau))
        pts = []
        for step in range(5):
            f = step / 4
            wave = math.sin(f * math.pi * 1.9 + phase) * 0.085 * f
            pts.append(start + direction * length * f + curlv * f * f + perp * wave)
        base_r = float(rng.uniform(0.024, 0.055))
        add_tube(k, pts, [(base_r, base_r * 0.48), (base_r * 0.76, base_r * 0.34), (base_r * 0.48, base_r * 0.22), (base_r * 0.20, base_r * 0.10), (0.0015, 0.0008)], shadow, sides=5, cap_start=False, cap_end=True)

    # multiple corpse-pale arms emerge at wrong angles. Each has sharp inverse bends.
    arm_specs = [
        # center chest burst, reaching toward the viewer
        dict(points=[(0.02, 1.48, -0.01), (0.04, 1.43, -0.19), (-0.06, 1.57, -0.35), (0.04, 1.39, -0.55)],
             radii=[0.056, 0.048, 0.039, 0.032], hand=(0.04, 1.39, -0.56), forward=(0.02, -0.10, -0.99), up=UP, scale=0.95, elong=1.55, curl=0.08, spread=1.35, thumb=-1),
        # right upper arm reaches forward but folds back at the extra elbow
        dict(points=[(0.34, 1.69, 0.00), (0.55, 1.75, -0.07), (0.47, 1.51, -0.27), (0.61, 1.35, -0.50)],
             radii=[0.052, 0.046, 0.037, 0.030], hand=(0.61, 1.35, -0.51), forward=(0.28, -0.20, -0.94), up=UP, scale=0.90, elong=1.42, curl=0.20, spread=1.1, thumb=1),
        # left upper arm bends upward then impossibly backward/down
        dict(points=[(-0.33, 1.76, 0.00), (-0.56, 1.96, -0.05), (-0.72, 1.76, -0.14), (-0.61, 1.56, -0.31)],
             radii=[0.052, 0.044, 0.036, 0.029], hand=(-0.61, 1.56, -0.32), forward=(0.22, -0.34, -0.91), up=UP, scale=0.84, elong=1.45, curl=0.30, spread=1.15, thumb=-1),
        # crawling lower-left hand, palm angled as if walking on fingers
        dict(points=[(-0.30, 0.78, 0.00), (-0.54, 0.64, -0.12), (-0.70, 0.47, -0.04), (-0.80, 0.35, -0.27)],
             radii=[0.050, 0.043, 0.035, 0.028], hand=(-0.80, 0.35, -0.28), forward=(-0.28, -0.42, -0.86), up=FRONT, scale=0.86, elong=1.28, curl=0.42, spread=1.0, thumb=-1),
        # lower-right arm folds the wrong way before reaching out
        dict(points=[(0.32, 0.94, 0.01), (0.55, 0.77, 0.04), (0.43, 0.57, -0.17), (0.62, 0.43, -0.34)],
             radii=[0.052, 0.044, 0.035, 0.028], hand=(0.62, 0.43, -0.35), forward=(0.38, -0.31, -0.87), up=UP, scale=0.88, elong=1.38, curl=0.24, spread=1.2, thumb=1),
        # a small arm sprouts above the head and reaches back into the room
        dict(points=[(-0.03, 2.16, 0.00), (-0.15, 2.32, -0.04), (0.02, 2.44, -0.13), (0.18, 2.34, -0.29)],
             radii=[0.043, 0.037, 0.030, 0.024], hand=(0.18, 2.34, -0.30), forward=(0.50, -0.26, -0.83), up=UP, scale=0.68, elong=1.28, curl=0.28, spread=1.2, thumb=1),
        # inverted abdomen arm bends down then up, wrist rotated wrong
        dict(points=[(-0.09, 1.24, -0.01), (-0.06, 1.04, -0.17), (-0.19, 1.13, -0.34), (-0.08, 0.96, -0.51)],
             radii=[0.050, 0.042, 0.034, 0.027], hand=(-0.08, 0.96, -0.52), forward=(0.22, -0.33, -0.91), up=UP, scale=0.82, elong=1.47, curl=0.12, spread=1.25, thumb=-1),
    ]

    for ai, spec in enumerate(arm_specs):
        group = 'Reaching wrong hands'
        k.group = group
        pts = spec['points']
        radii = spec['radii']
        # blackened root swallowed by the shadow
        add_ellipsoid(k, pts[0], (radii[0] * 1.65, radii[0] * 1.35, radii[0] * 1.25), shadow, seg=10, rings=7, noise=0.10, seed=300 + ai)
        add_tube(k, pts, radii, skin, sides=9)
        add_joint_knobs(k, pts, radii, skin, scale=1.12, seed=310 + ai)
        add_hand(k, spec['hand'], spec['forward'], skin, nails, scale=spec['scale'], elongation=spec['elong'], up_hint=spec['up'], curl=spec['curl'], spread=spec['spread'], thumb_sign=spec['thumb'], seed=330 + ai)
        # smoke collar peeling around the emergence point
        for si in range(5):
            a = math.tau * si / 5 + ai * 0.31
            root = np.array(pts[0])
            wisp = root + np.array([math.cos(a) * 0.035, math.sin(a) * 0.035, -0.01])
            add_tube(k, [wisp, wisp + np.array([math.cos(a) * 0.06, math.sin(a) * 0.05, -0.10 - 0.02 * si])], [(0.013, 0.005), (0.0015, 0.0008)], shadow, sides=4, cap_start=False, cap_end=True)

    ground_kit(k)
    out = Path(outdir) / 'g04_shadow_many_hands.glb'
    k.write(str(out), generator='MONSOON g04 many-hands wall shadow / glbkit procedural horror')
    return out


# ---------- numerical validation ----------

def inspect_glb(path):
    data = Path(path).read_bytes()
    ln, _ = struct.unpack_from('<I4s', data, 12)
    g = json.loads(data[20:20 + ln])
    mins = [1e9, 1e9, 1e9]
    maxs = [-1e9, -1e9, -1e9]
    tris = 0
    verts = 0
    for mesh in g['meshes']:
        for prim in mesh['primitives']:
            pos = g['accessors'][prim['attributes']['POSITION']]
            idx = g['accessors'][prim['indices']]
            verts += pos['count']
            tris += idx['count'] // 3
            for axis in range(3):
                mins[axis] = min(mins[axis], pos['min'][axis])
                maxs[axis] = max(maxs[axis], pos['max'][axis])
    return {
        'file': str(path),
        'bytes': len(data),
        'nodes': len(g.get('nodes', [])),
        'meshes': len(g.get('meshes', [])),
        'materials': len(g.get('materials', [])),
        'images': len(g.get('images', [])),
        'vertices': verts,
        'triangles': tris,
        'min': mins,
        'max': maxs,
        'size': [maxs[i] - mins[i] for i in range(3)],
    }


def main():
    outdir = Path(OUTDIR)
    outdir.mkdir(parents=True, exist_ok=True)
    outputs = [build_preta(outdir), build_drowned_stepsire(outdir), build_shadow_many_hands(outdir)]
    for path in outputs:
        info = inspect_glb(path)
        print(json.dumps(info, indent=2))


if __name__ == '__main__':
    main()
