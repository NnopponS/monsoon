"""Phase 2B — Unified Stylized Thai Woodblock-Noir 3D ghost cast.
Replaces mismatched realistic scans / crude primitives with 10 cohesive spirit GLBs
and upgrades boat_hauler.glb while preserving its exact 19-bone skeleton.
"""
from __future__ import annotations

import math
from pathlib import Path

from glb_lib import (
    BRASS,
    DEEP,
    INK,
    IVORY,
    MIST,
    OXIDE,
    PAPER,
    REPO_ROOT,
    RUST,
    TEAL,
    TEAL_DK,
    GLBBuilder,
    GLBEditor,
    MeshBuf,
    hex_lin,
    paint_bamboo_weave,
    paint_earth,
    paint_fabric,
    paint_stylized_face,
)
from build_characters import build_standard_atlas, head_metrics

GHOST_DIR = REPO_ROOT / "assets/models/enemies/ghosts"
BOATMAN_OUT = REPO_ROOT / "assets/ch1_boatman/boat_hauler.glb"


def _spirit_skin_mat(gb: GLBBuilder, name: str = "Spirit Skin", col: str = "#93a8ac", emissive=(0.14, 0.22, 0.25), alpha: float = 1.0):
    tex = paint_fabric(128, col, "#6b8085", 301)
    mode = "BLEND" if alpha < 0.99 else "OPAQUE"
    return gb.add_material(name, (1.0, 1.0, 1.0, alpha), tex, roughness=0.72, emissive=emissive, alpha_mode=mode)


def _spirit_cloth_mat(gb: GLBBuilder, name: str, base_hex: str, stripe_hex: str | None = None, alpha: float = 1.0, emissive=(0.0, 0.0, 0.0), seed: int = 302):
    tex = paint_fabric(256, base_hex, stripe_hex, seed)
    mode = "BLEND" if alpha < 0.99 else "OPAQUE"
    return gb.add_material(name, (1.0, 1.0, 1.0, alpha), tex, roughness=0.86, emissive=emissive, alpha_mode=mode)


def _add_stylized_head(gb: GLBBuilder, cy: float, cz: float = 0.0, scale: float = 1.0, face_hex="#9cb0b3", shadow_hex="#596d72", hair_hex="#141e20", alpha: float = 1.0, emissive=(0.14, 0.21, 0.24), long_hair: bool = False):
    f_tex = paint_stylized_face(256, skin_hex=face_hex, shadow_hex=shadow_hex, hair_hex=hair_hex, lip_hex="#5c6c70", brow_w=8, eye_h=16, ghostly=True)
    f_mat = gb.add_material("Ghost Face", (1, 1, 1, alpha), f_tex, roughness=0.70, emissive=emissive, alpha_mode="BLEND" if alpha < 0.99 else "OPAQUE")
    head = MeshBuf()
    # Build sculpted front-facing oval head with clean planar front UV (-Z faces player)
    u_segs, v_segs = 14, 12
    grid = []
    for iv in range(v_segs + 1):
        v = iv / v_segs
        phi = math.pi * v
        row = []
        for iu in range(u_segs + 1):
            u = iu / u_segs
            th = math.tau * u
            rx = 0.095 * scale
            ry = 0.125 * scale
            rz = 0.108 * scale
            x = math.sin(th) * math.sin(phi) * rx
            y = math.cos(phi) * ry + cy
            z = -math.cos(th) * math.sin(phi) * rz + cz
            # Project face UV nicely onto front hemisphere (-Z)
            fu = 0.5 + math.sin(th) * 0.45
            fv = v * 0.95
            row.append(head.vert((x, y, z), (fu, fv)))
        grid.append(row)
    for iv in range(v_segs):
        for iu in range(u_segs):
            a, b = grid[iv][iu], grid[iv][iu + 1]
            c, d = grid[iv + 1][iu + 1], grid[iv + 1][iu]
            if iv > 0:
                head.tri(a, d, b)
            if iv < v_segs - 1:
                head.tri(b, d, c)
    gb.add_part("Head", head, f_mat)

    h_mat = _spirit_cloth_mat(gb, "Wet Hair", hair_hex, "#263638", alpha=alpha, seed=310)
    hair = MeshBuf()
    hair.add_sphere((0.0, cy + 0.03 * scale, cz + 0.025 * scale), (0.108 * scale, 0.112 * scale, 0.116 * scale), 12, 8)
    if long_hair:
        for i in range(-4, 5):
            hx = i * 0.030 * scale
            hz = cz + (0.04 + 0.06 * (1.0 - abs(i) / 4.5)) * scale
            drift = 0.06 * math.sin(i * 1.1) * scale
            pts = [
                (hx * 0.9, cy + 0.08 * scale, hz * 0.7),
                (hx * 1.2 + drift, cy - 0.18 * scale, hz + 0.04 * scale),
                (hx * 1.4 - drift, cy - 0.52 * scale, hz + 0.08 * scale),
                (hx * 1.6 + drift * 1.5, cy - 0.88 * scale, hz + 0.12 * scale),
            ]
            hair.add_tube(pts, [0.026 * scale, 0.034 * scale, 0.026 * scale, 0.008 * scale], sides=5)
        # Side curtains framing pale face
        for sx in (-1, 1):
            pts = [
                (sx * 0.088 * scale, cy + 0.06 * scale, cz - 0.02 * scale),
                (sx * 0.095 * scale, cy - 0.14 * scale, cz - 0.04 * scale),
                (sx * 0.110 * scale, cy - 0.42 * scale, cz - 0.02 * scale),
            ]
            hair.add_tube(pts, [0.028 * scale, 0.032 * scale, 0.012 * scale], sides=5)
    gb.add_part("Hair", hair, h_mat)


def _add_arm(mb: MeshBuf, shoulder: tuple, elbow: tuple, wrist: tuple, r_sh=0.042, r_el=0.032, r_wr=0.022, claw_len=0.055):
    mb.add_tube([shoulder, elbow, wrist], [r_sh, r_el, r_wr], sides=7)
    dx = wrist[0] - elbow[0]
    dy = wrist[1] - elbow[1]
    dz = wrist[2] - elbow[2]
    L = max(1e-4, math.sqrt(dx * dx + dy * dy + dz * dz))
    dir_v = (dx / L, dy / L, dz / L)
    # 4 splayed stylized fingers
    for fi in range(-2, 2):
        spread = (fi + 0.5) * 0.014
        tip = (
            wrist[0] + dir_v[0] * claw_len + spread,
            wrist[1] + dir_v[1] * claw_len - 0.012 * abs(fi + 0.5),
            wrist[2] + dir_v[2] * claw_len - 0.008,
        )
        mb.add_tube([wrist, tip], [r_wr * 0.42, 0.004], sides=4)


def build_g01_phrai_nam() -> None:
    """G01 Phrai Nam — floating drowned woman in wet dark-teal sabai & tattered pha-sin."""
    gb = GLBBuilder()
    skin_m = _spirit_skin_mat(gb, "Phrai Skin", "#95abb0", emissive=(0.18, 0.28, 0.31))
    dress_m = _spirit_cloth_mat(gb, "Wet PhaSin", "#1c3c3e", "#316360", emissive=(0.06, 0.14, 0.16), seed=311)
    sabai_m = _spirit_cloth_mat(gb, "Torn Sabai", "#25494a", "#7ba8b0", emissive=(0.05, 0.11, 0.13), seed=312)

    _add_stylized_head(gb, 1.54, 0.0, 1.0, face_hex="#a0b5b9", shadow_hex="#455f64", hair_hex="#101b1d", long_hair=True)

    # Flowing wet skirt flaring with phantom water drift
    skirt = MeshBuf()
    def skirt_pt(u: float, v: float):
        a = u * math.tau
        rad = 0.13 + v * 0.24 + 0.04 * math.sin(a * 5.0 + v * 3.0) * v
        y = 1.38 - v * 1.24 + 0.06 * math.sin(a * 7.0) * (v ** 2)
        drift_z = (v ** 1.6) * 0.20
        return (math.cos(a) * rad, y, math.sin(a) * rad * 0.85 + drift_z)
    skirt.add_ribbon_grid(24, 14, skirt_pt, double_sided=False)
    gb.add_part("Dress", skirt, dress_m)

    # Draped sabai sash flowing off left shoulder
    sabai = MeshBuf()
    sabai.add_ribbon_grid(8, 12, lambda u, v: (
        -0.14 + u * 0.18 - v * 0.14 + 0.04 * math.sin(v * 6.0),
        1.40 - v * 0.92,
        -0.11 + v * 0.28 + 0.05 * math.sin(u * 3.14),
    ), double_sided=False)
    gb.add_part("Sabai", sabai, sabai_m)

    # Neck & pale reaching arms
    body = MeshBuf()
    body.add_tube([(0, 1.36, 0), (0, 1.44, -0.01)], [0.048, 0.042], sides=8)
    _add_arm(body, (-0.15, 1.34, 0.0), (-0.23, 1.12, -0.08), (-0.20, 0.94, -0.22), 0.042, 0.032, 0.022, 0.065)
    _add_arm(body, (0.15, 1.34, 0.0), (0.24, 1.16, -0.06), (0.22, 1.00, -0.18), 0.042, 0.032, 0.022, 0.065)
    gb.add_part("Limbs", body, skin_m)
    gb.save(GHOST_DIR / "g01_phrai_nam.glb")


def build_g02_preta() -> None:
    """G02 Preta — 2.9m tall emaciated Thai bankside dead."""
    gb = GLBBuilder()
    skin_m = _spirit_skin_mat(gb, "Preta Ash Skin", "#7e8a8a", emissive=(0.06, 0.09, 0.10))
    cloth_m = _spirit_cloth_mat(gb, "Funeral Cloth", "#232a2c", None, seed=320)

    _add_stylized_head(gb, 2.74, -0.05, 0.72, face_hex="#8d9998", shadow_hex="#404a4b", hair_hex="#151819", emissive=(0.05, 0.07, 0.08), long_hair=False)

    body = MeshBuf()
    # Needle-thin curved neck + hollow gaunt torso + bulbous starved belly
    body.add_tube([(0, 2.30, 0.02), (0, 2.48, 0.0), (0, 2.66, -0.04)], [0.044, 0.024, 0.026], sides=7)
    body.add_lathe([(0.05, 1.66), (0.14, 1.76), (0.16, 1.90), (0.09, 2.08), (0.13, 2.26), (0.16, 2.34), (0.06, 2.38)], sides=12)
    # Visible sculpted ribs
    for ri in range(4):
        ry = 2.08 + ri * 0.062
        body.add_lathe([(0.125, ry), (0.142, ry + 0.014), (0.125, ry + 0.028)], sides=12)
    # Extremely long gaunt legs
    for sx in (-1, 1):
        body.add_tube([(sx * 0.09, 1.68, 0.0), (sx * 0.10, 0.88, -0.03), (sx * 0.09, 0.02, 0.0)], [0.044, 0.030, 0.022], sides=7)
        body.add_box((sx * 0.09, 0.02, -0.06), (0.05, 0.03, 0.14))
    # Elongated reaching arms & huge slender hands
    _add_arm(body, (-0.17, 2.30, 0.0), (-0.28, 1.62, -0.08), (-0.25, 0.92, -0.18), 0.036, 0.026, 0.018, 0.12)
    _add_arm(body, (0.17, 2.30, 0.0), (0.28, 1.62, -0.08), (0.24, 0.94, -0.16), 0.036, 0.026, 0.018, 0.12)
    gb.add_part("PretaBody", body, skin_m)

    # Tattered dark waistcloth
    cloth = MeshBuf()
    cloth.add_ribbon_grid(18, 8, lambda u, v: (
        math.cos(u * math.tau) * (0.16 + 0.04 * v),
        1.72 - v * 0.56 + 0.08 * math.sin(u * 19.0) * v,
        math.sin(u * math.tau) * (0.15 + 0.04 * v),
    ), double_sided=False)
    gb.add_part("WaistCloth", cloth, cloth_m)
    gb.save(GHOST_DIR / "g02_preta.glb")


def build_g03_stepsire() -> None:
    """Stylized drowned stepsire (replaces 4MB realistic shirtless scan)."""
    gb = GLBBuilder()
    skin_m = _spirit_skin_mat(gb, "Drowned Skin", "#7d9294", emissive=(0.10, 0.16, 0.18))
    shirt_m = _spirit_cloth_mat(gb, "Soaked Shirt", "#2a3c3d", None, seed=330)
    pants_m = _spirit_cloth_mat(gb, "Mud Trousers", "#202829", None, seed=331)
    rope_m = _spirit_cloth_mat(gb, "Black Hemp Cord", "#4b3929", None, seed=332)
    weed_m = _spirit_cloth_mat(gb, "Wet Reeds", "#2b4234", None, seed=333)

    _add_stylized_head(gb, 1.60, -0.02, 1.02, face_hex="#8ea1a3", shadow_hex="#3f5256", hair_hex="#151b1d", emissive=(0.08, 0.13, 0.15), long_hair=False)

    shirt = MeshBuf()
    shirt.add_lathe([(0.16, 0.94), (0.19, 1.08), (0.21, 1.32), (0.19, 1.46), (0.09, 1.50)], sides=14)
    shirt.add_tube([(-0.19, 1.40, 0.0), (-0.27, 1.24, -0.04)], [0.072, 0.058], sides=7)
    shirt.add_tube([(0.19, 1.40, 0.0), (0.27, 1.24, -0.04)], [0.072, 0.058], sides=7)
    gb.add_part("FishermanShirt", shirt, shirt_m)

    limbs = MeshBuf()
    limbs.add_tube([(0, 1.46, 0), (0, 1.53, -0.01)], [0.058, 0.050], sides=8)
    _add_arm(limbs, (-0.27, 1.24, -0.04), (-0.30, 1.05, -0.10), (-0.26, 0.88, -0.18), 0.052, 0.042, 0.032, 0.065)
    _add_arm(limbs, (0.27, 1.24, -0.04), (0.30, 1.05, -0.10), (0.26, 0.88, -0.18), 0.052, 0.042, 0.032, 0.065)
    gb.add_part("Arms", limbs, skin_m)

    legs = MeshBuf()
    for sx in (-1, 1):
        legs.add_tube([(sx * 0.10, 0.96, 0.0), (sx * 0.11, 0.50, 0.01), (sx * 0.10, 0.02, 0.0)], [0.084, 0.066, 0.052], sides=8)
        legs.add_box((sx * 0.10, 0.03, -0.05), (0.09, 0.06, 0.19))
    gb.add_part("Legs", legs, pants_m)

    rope = MeshBuf()
    rope.add_tube([(-0.18, 1.44, 0.04), (-0.12, 1.42, -0.16), (0.04, 1.18, -0.20), (0.18, 0.98, 0.06), (-0.16, 1.02, 0.18), (-0.18, 1.44, 0.04)], 0.020, sides=6)
    rope.add_tube([(-0.27, 0.90, -0.17), (-0.23, 0.84, -0.20), (-0.25, 0.56, -0.21)], 0.014, sides=5)
    gb.add_part("RitualBindings", rope, rope_m)

    reeds = MeshBuf()
    for k in range(4):
        ox = -0.10 - k * 0.035
        reeds.add_tube([(ox, 1.48, 0.06), (ox - 0.04, 1.32, -0.14), (ox - 0.06, 1.04 - k * 0.05, -0.17)], [0.014, 0.011, 0.004], sides=4)
    gb.add_part("WetReeds", reeds, weed_m)
    gb.save(GHOST_DIR / "g03_drowned_stepsire.glb")


def build_g04_shadow_hands() -> None:
    """G04 Wall-Shadow Many Hands — smooth dark-ink void & 9 bold pale reaching arms."""
    gb = GLBBuilder()
    void_m = _spirit_cloth_mat(gb, "Ink Rift", "#0d1618", None, alpha=0.95, seed=340)
    skin_m = _spirit_skin_mat(gb, "Pale Reaching Hands", "#9eb3b5", emissive=(0.14, 0.20, 0.22))
    nail_m = _spirit_cloth_mat(gb, "Ink Nails", "#152022", None, seed=341)

    rift = MeshBuf()
    # Smooth vertical ink tear silhouette (no crumpled spikes, single-sided!)
    rift.add_sphere((0.0, 1.25, 0.04), (0.68, 1.08, 0.08), 16, 12, noise_amp=0.12, seed=7)
    gb.add_part("WallRift", rift, void_m)

    hands = MeshBuf()
    nails = MeshBuf()
    anchors = [
        (-0.34, 1.88, -0.24), (0.32, 1.82, -0.20), (-0.42, 1.48, -0.32),
        (0.02, 1.54, -0.38), (0.38, 1.42, -0.30), (-0.28, 1.08, -0.34),
        (0.24, 1.02, -0.36), (-0.36, 0.68, -0.25), (0.30, 0.62, -0.26),
    ]
    for i, (ax, ay, reach_z) in enumerate(anchors):
        sx = ax * 0.42
        sy = ay - 0.06
        elbow = (ax * 0.85, ay + 0.04 * math.sin(i * 1.9), reach_z * 0.50)
        wrist = (ax * 1.15, ay + 0.06 * math.cos(i * 2.1), reach_z - 0.22)
        hands.add_tube([(sx, sy, 0.0), elbow, wrist], [0.056, 0.040, 0.030], sides=7)
        for fi in range(-2, 3):
            ox = fi * 0.019
            oy = 0.026 - abs(fi) * 0.008
            kn = (wrist[0] + ox * 0.8, wrist[1] + oy, wrist[2] - 0.07)
            tp = (wrist[0] + ox * 1.2, wrist[1] + oy + 0.018, wrist[2] - 0.14)
            hands.add_tube([wrist, kn], [0.011, 0.008], sides=5)
            nails.add_tube([kn, tp], [0.006, 0.0015], sides=4)
    gb.add_part("ReachingArms", hands, skin_m)
    gb.add_part("InkNails", nails, nail_m)
    gb.save(GHOST_DIR / "g04_shadow_many_hands.glb")


def build_belle_mimic() -> None:
    """Mimic apparition (replaces 2.4MB realistic Belle scan)."""
    gb = GLBBuilder()
    skin_m = _spirit_skin_mat(gb, "Mimic Skin", "#9cb0b3", emissive=(0.13, 0.19, 0.21))
    dress_m = _spirit_cloth_mat(gb, "Vintage Dress", "#28383d", None, seed=350)
    hem_m = _spirit_cloth_mat(gb, "Faded Hem", "#6e3426", None, seed=351)
    pin_m = gb.add_material("Tarnished Hairpin", (*hex_lin(BRASS), 1.0), roughness=0.42, metallic=0.72)

    _add_stylized_head(gb, 1.54, 0.0, 0.98, face_hex="#a7b7b9", shadow_hex="#4d6064", hair_hex="#181e20", long_hair=True)

    dress = MeshBuf()
    dress.add_lathe([(0.23, 0.44), (0.19, 0.68), (0.13, 0.98), (0.15, 1.18), (0.16, 1.38), (0.07, 1.42)], sides=16)
    for sx in (-1, 1):
        dress.add_tube([(sx * 0.16, 1.36, 0.0), (sx * 0.22, 1.24, -0.02)], [0.048, 0.042], sides=6)
    gb.add_part("VintageDress", dress, dress_m)

    hem = MeshBuf()
    hem.add_lathe([(0.242, 0.36), (0.232, 0.44)], sides=16)
    gb.add_part("DressHem", hem, hem_m)

    limbs = MeshBuf()
    limbs.add_tube([(0, 1.40, 0), (0, 1.46, 0)], [0.044, 0.038], sides=7)
    _add_arm(limbs, (-0.22, 1.24, -0.02), (-0.24, 1.02, -0.05), (-0.22, 0.82, -0.08), 0.036, 0.028, 0.020, 0.045)
    _add_arm(limbs, (0.22, 1.24, -0.02), (0.24, 1.02, -0.05), (0.22, 0.82, -0.08), 0.036, 0.028, 0.020, 0.045)
    for sx in (-1, 1):
        limbs.add_tube([(sx * 0.08, 0.42, 0), (sx * 0.08, 0.02, 0)], [0.040, 0.028], sides=6)
    gb.add_part("Limbs", limbs, skin_m)

    pin = MeshBuf()
    pin.add_tube([(-0.08, 1.62, 0.02), (-0.16, 1.70, 0.03)], [0.006, 0.002], sides=5)
    pin.add_sphere((-0.16, 1.70, 0.03), 0.015, 8, 6)
    gb.add_part("BrassHairpin", pin, pin_m)
    gb.save(GHOST_DIR / "belle.glb")


def build_g03_phi_khomot() -> None:
    """G03 Phi Khomot — floating earthen spirit-lantern orb with amber decoy flame."""
    gb = GLBBuilder()
    shell_m = gb.add_material("Earthen Husk", (1, 1, 1, 1), paint_earth(128, "#2c2420", "#141819", 360), roughness=0.92)
    flame_m = gb.add_material("Decoy Flame", (*hex_lin("#f0b859"), 1.0), roughness=0.25, emissive=(1.0, 0.62, 0.16))
    smoke_m = _spirit_cloth_mat(gb, "Smoke Tendril", "#172627", "#316360", alpha=0.58, seed=361)

    core = MeshBuf()
    core.add_sphere((0, 0, 0), (0.11, 0.14, 0.11), 12, 10)
    gb.add_part("AmberFlame", core, flame_m)

    cage = MeshBuf()
    cage.add_lathe([(0.05, -0.22), (0.16, -0.16), (0.18, -0.06), (0.14, -0.02)], sides=10)
    for k in range(5):
        a = k * math.tau / 5.0
        cage.add_tube([
            (math.cos(a) * 0.15, -0.06, math.sin(a) * 0.15),
            (math.cos(a + 0.3) * 0.19, 0.08, math.sin(a + 0.3) * 0.19),
            (math.cos(a) * 0.09, 0.22, math.sin(a) * 0.09),
        ], [0.016, 0.013, 0.008], sides=4)
    gb.add_part("HuskCage", cage, shell_m)

    smoke = MeshBuf()
    for k in range(3):
        a = k * math.tau / 3.0
        smoke.add_tube([
            (math.cos(a) * 0.06, 0.20, math.sin(a) * 0.06),
            (math.cos(a + 1.0) * 0.14, 0.44, math.sin(a + 1.0) * 0.14),
            (math.cos(a + 2.2) * 0.10, 0.72, math.sin(a + 2.2) * 0.10),
        ], [0.036, 0.026, 0.008], sides=5)
    gb.add_part("Smoke", smoke, smoke_m)
    gb.save(GHOST_DIR / "g03_phi_khomot.glb")


def build_g05_krahang() -> None:
    """G05 Krahang — storm-night paddy flyer with twin woven bamboo winnowing baskets."""
    gb = GLBBuilder()
    body_m = _spirit_cloth_mat(gb, "Krahang Shadow", "#182426", "#2a3c3d", seed=370)
    bamb_m = gb.add_material("Winnowing Basket", (1, 1, 1, 1), paint_bamboo_weave(256, "#8c6f43", "#42321e", 371), roughness=0.88)
    sash_m = _spirit_cloth_mat(gb, "Storm Sash", "#6e3426", "#9c4831", seed=372)

    body = MeshBuf()
    body.add_lathe([(0.12, 0.90), (0.16, 1.15), (0.19, 1.42), (0.09, 1.54)], sides=10)
    body.add_sphere((0, 1.68, -0.02), (0.10, 0.13, 0.11), 10, 8)
    for sx in (-1, 1):
        body.add_tube([(sx * 0.19, 1.42, 0.0), (sx * 0.56, 1.54, 0.02)], [0.048, 0.032], sides=6)
        body.add_tube([(sx * 0.09, 0.92, 0.0), (sx * 0.12, 0.45, 0.18), (sx * 0.10, 0.12, 0.34)], [0.065, 0.048, 0.032], sides=6)
    gb.add_part("KrahangBody", body, body_m)

    # Twin woven bamboo kradong wings angled dynamically
    wings = MeshBuf()
    for sx in (-1, 1):
        wings.add_lathe(
            [(0.02, 0.0), (0.28, 0.03), (0.56, 0.05), (0.62, 0.09), (0.58, 0.02)],
            center=(sx * 0.88, 1.52, 0.08),
            sides=16,
            rot_xyz=(0.35, 0.0, sx * -0.45),
        )
    gb.add_part("KradongWings", wings, bamb_m)

    sash = MeshBuf()
    sash.add_ribbon_grid(6, 10, lambda u, v: (
        (u - 0.5) * 0.18,
        0.96 - v * 0.56,
        0.12 + v * 0.45 + 0.06 * math.sin(v * 7.0),
    ), double_sided=True)
    gb.add_part("StormCloth", sash, sash_m)
    gb.save(GHOST_DIR / "g05_krahang.glb")


def build_g07_mae_ya_nang() -> None:
    """G07 Chao Thi / Mae Ya Nang — serene translucent golden-ivory guardian in wai posture."""
    gb = GLBBuilder()
    glow_m = _spirit_cloth_mat(gb, "Guardian Aura", "#e0cba0", "#d79841", alpha=0.64, emissive=(0.45, 0.34, 0.14), seed=380)
    trim_m = gb.add_material("Gold Trim", (*hex_lin(BRASS), 0.78), roughness=0.42, metallic=0.55, emissive=(0.35, 0.25, 0.08), alpha_mode="BLEND")
    skin_m = _spirit_skin_mat(gb, "Serene Skin", "#f0e3c8", emissive=(0.28, 0.23, 0.14), alpha=0.72)

    dress = MeshBuf()
    dress.add_lathe([(0.20, 0.06), (0.18, 0.52), (0.13, 0.96), (0.15, 1.24), (0.14, 1.38), (0.06, 1.44)], sides=16)
    # Graceful sabai diagonal drape
    dress.add_ribbon_grid(6, 8, lambda u, v: (
        -0.14 + u * 0.28, 1.42 - v * 0.62, -0.14 - 0.04 * math.sin(u * 3.14)
    ), double_sided=True)
    gb.add_part("GuardianRobe", dress, glow_m)

    head = MeshBuf()
    head.add_sphere((0, 1.56, 0), (0.092, 0.118, 0.102), 12, 10)
    # Hands pressed in graceful wai before chest
    head.add_tube([(-0.15, 1.34, 0.0), (-0.18, 1.16, -0.10), (-0.02, 1.26, -0.22)], [0.036, 0.028, 0.020], sides=6)
    head.add_tube([(0.15, 1.34, 0.0), (0.18, 1.16, -0.10), (0.02, 1.26, -0.22)], [0.036, 0.028, 0.020], sides=6)
    gb.add_part("SereneForm", head, skin_m)

    crown = MeshBuf()
    crown.add_lathe([(0.098, 1.63), (0.104, 1.68), (0.062, 1.78), (0.012, 1.92)], sides=12)
    crown.add_lathe([(0.20, 0.06), (0.21, 0.10), (0.19, 0.14)], sides=16)
    gb.add_part("GoldCrown", crown, trim_m)
    gb.save(GHOST_DIR / "g07_mae_ya_nang.glb")


def build_g10_unnamed_watcher() -> None:
    """G10 Unnamed Watcher / Name-Waiter — misty elder woodworker dissolving into river mist."""
    gb = GLBBuilder()
    mist_m = _spirit_cloth_mat(gb, "River Mist Body", "#7ba8b0", "#316360", alpha=0.52, emissive=(0.14, 0.24, 0.28), seed=390)
    tunic_m = _spirit_cloth_mat(gb, "Mo Hom Tunic", "#283e42", "#172627", alpha=0.58, emissive=(0.06, 0.12, 0.14), seed=391)
    lamp_m = gb.add_material("Faint Spirit Lantern", (*hex_lin(PAPER), 0.72), roughness=0.35, emissive=(0.52, 0.44, 0.26), alpha_mode="BLEND")

    # Dissolving conical mist base tapering out above ground
    base = MeshBuf()
    base.add_lathe([(0.03, 0.08), (0.16, 0.36), (0.18, 0.88), (0.14, 0.96)], sides=14)
    gb.add_part("DissolvingMist", base, mist_m)

    tunic = MeshBuf()
    tunic.add_lathe([(0.19, 0.92), (0.21, 1.24), (0.18, 1.44), (0.08, 1.49)], sides=14)
    tunic.add_sphere((0, 1.62, 0), (0.10, 0.125, 0.11), 12, 10)
    tunic.add_tube([(-0.18, 1.40, 0), (-0.23, 1.16, -0.06), (-0.20, 0.98, -0.18)], [0.045, 0.036, 0.024], sides=6)
    tunic.add_tube([(0.18, 1.40, 0), (0.21, 1.15, -0.05), (0.18, 0.94, -0.08)], [0.045, 0.036, 0.024], sides=6)
    gb.add_part("ElderTunic", tunic, tunic_m)

    lamp = MeshBuf()
    lamp.add_tube([(-0.20, 0.98, -0.18), (-0.20, 0.84, -0.20)], 0.008, sides=4)
    lamp.add_sphere((-0.20, 0.78, -0.20), (0.055, 0.075, 0.055), 10, 8)
    gb.add_part("WatcherLantern", lamp, lamp_m)
    gb.save(GHOST_DIR / "g10_unnamed_watcher.glb")


def rebuild_boat_hauler() -> None:
    """G09 Diversion Gate Warden (boat_hauler.glb): preserve exact 19-bone rig
    from 2abecc6 while replacing the clunky orange primitive with cohesive Thai gear.
    """
    ed = GLBEditor("assets/ch1_boatman/boat_hauler.glb")
    ed.clear_mesh_by_name("Hand painted bindings")
    # Rain-soaked dark indigo deckhand atlas + shadowed weathered stylized face
    atlas = build_standard_atlas(
        face_kwargs=dict(skin_hex="#9e806b", shadow_hex="#4e3d35", hair_hex="#181c1e", lip_hex="#694842", brow_w=14, eye_h=18, elder=True, stubble=True),
        skin_hex="#9a7b67", hair_hex="#171b1d", shirt_hex="#23333c", shirt_stripe="#172429",
        pants_hex="#1a2429", trim_hex="#736652", shoe_hex="#2a211b", strap_hex="#5c4732", accent_hex=RUST, seed=99,
    )
    ed.replace_image(0, atlas, fmt="PNG")
    cx, y0, y1, cz, _fz = head_metrics(ed)

    # Woven bamboo palm-leaf ngob hat tilted low over eyes (head bone)
    hat_m = ed.add_material("Warden Ngob", tex_img=paint_bamboo_weave(256, "#6f5a3c", "#35291a", 399), roughness=0.88)
    hat = MeshBuf()
    yt = y1 + 0.095
    hat.add_lathe([(0.008, yt), (0.09, yt - 0.032), (0.17, yt - 0.082), (0.28, yt - 0.130), (0.278, yt - 0.142), (0.16, yt - 0.096), (0.08, yt - 0.052), (0.008, yt - 0.018)], center=(cx, 0.0, cz + 0.005), sides=22)
    ed.add_skinned_buf(0, hat, hat_m, "head")

    # Coiled dark-hemp hauling rope draped realistically over chest/shoulder (chest bone)
    rope_m = ed.add_material("Dark Hemp Hawser", tex_img=paint_fabric(128, "#4b3e2e", "#211c16", 401), roughness=0.94)
    rope = MeshBuf()
    for k in range(3):
        ox = -0.15 - k * 0.024
        rope.add_tube([
            (ox, 1.44, -0.05), (ox - 0.05, 1.38, 0.08), (ox - 0.04, 1.15, 0.14),
            (ox + 0.03, 1.06, 0.04), (ox + 0.04, 1.24, -0.14), (ox, 1.44, -0.05),
        ], 0.018, sides=6)
    ed.add_skinned_buf(0, rope, rope_m, "chest")

    # Muted wet oxide-red ritual sash tied cleanly around waist (pelvis bone)
    sash_m = ed.add_material("Wet Oxide Sash", tex_img=paint_fabric(128, RUST, PAPER, 402), roughness=0.88)
    sash = MeshBuf()
    sash.add_lathe([(0.185, 0.94), (0.195, 1.00), (0.182, 1.05)], center=(0.0, 0.0, 0.0), sides=16)
    sash.add_ribbon_grid(4, 6, lambda u, v: (0.15 + u * 0.06, 0.97 - v * 0.34, -0.14 - v * 0.05), double_sided=True)
    ed.add_skinned_buf(0, sash, sash_m, "pelvis")
    ed.save(BOATMAN_OUT)


def rebuild_all() -> None:
    GHOST_DIR.mkdir(parents=True, exist_ok=True)
    build_g01_phrai_nam()
    build_g02_preta()
    build_g03_stepsire()
    build_g04_shadow_hands()
    build_belle_mimic()
    build_g03_phi_khomot()
    build_g05_krahang()
    build_g07_mae_ya_nang()
    build_g10_unnamed_watcher()
    rebuild_boat_hauler()
    print("rebuilt all 10 unified stylized ghost/spirit GLBs")


if __name__ == "__main__":
    rebuild_all()
