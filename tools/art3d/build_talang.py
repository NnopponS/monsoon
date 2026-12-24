"""Phase 2D — Bespoke hand-painted stylized 3D GLB assets for Ta Lang district.
Outputs 10 cohesive GLBs into assets/models/talang/.
"""
from __future__ import annotations

import math
from pathlib import Path

from glb_lib import (
    BRASS,
    INK,
    IVORY,
    OXIDE,
    PAPER,
    REPO_ROOT,
    RUST,
    TEAK_DK,
    TEAK_LT,
    TEAK_MD,
    TEAL,
    ZINC_DK,
    ZINC_LT,
    GLBBuilder,
    MeshBuf,
    hex_lin,
    paint_bamboo_weave,
    paint_corrugated_zinc,
    paint_earth,
    paint_fabric,
    paint_foliage,
    paint_wood_planks,
)

OUT_DIR = REPO_ROOT / "assets/models/talang"


def _wood_mat(gb: GLBBuilder, name: str, base: str, grain: str, wl: float = 0.0, seed: int = 1, vertical: bool = False):
    return gb.add_material(name, (1, 1, 1, 1), paint_wood_planks(512, base, grain, 9, wl, seed=seed, vertical=vertical), roughness=0.88)


def _zinc_mat(gb: GLBBuilder, name: str, base: str, rust: str, amt: float = 0.36, seed: int = 2):
    return gb.add_material(name, (1, 1, 1, 1), paint_corrugated_zinc(512, base, rust, 18, amt, seed=seed), roughness=0.72, metallic=0.25)


def build_pier() -> None:
    """Creosoted pilings, uneven plank deck, cross-bracing, mooring bollard + coiled rope, tire fender."""
    gb = GLBBuilder()
    piling_m = _wood_mat(gb, "Creosoted Pilings", "#2d2018", "#17110d", wl=0.62, seed=601, vertical=True)
    plank_m = _wood_mat(gb, "Wet Pier Planks", "#563b29", "#2a1b12", wl=0.18, seed=602)
    rope_m = gb.add_material("Wet Hemp Rope", (1, 1, 1, 1), paint_fabric(128, "#7e6744", "#3d301e", 603), roughness=0.92)
    tire_m = gb.add_material("Rubber Fender", (*hex_lin("#1c2021"), 1.0), roughness=0.88)

    posts = MeshBuf()
    for px in (-1.4, -0.5, 0.4, 1.3):
        for pz in (-1.2, 1.2):
            posts.add_tube([(px, -0.95, pz), (px, 0.14, pz)], [0.085, 0.072], sides=8)
        # Underwater cross-brace
        posts.add_tube([(px, -0.35, -1.2), (px, 0.02, 1.2)], 0.036, sides=6)
    # Side stringers
    for pz in (-1.15, 1.15):
        posts.add_box((0.0, 0.08, pz), (4.35, 0.10, 0.10))
    # Mooring bollard matching local (1.3, 0, -1.1) -> world (4.9, 0, 74.9)
    posts.add_tube([(1.3, 0.0, -1.1), (1.3, 0.85, -1.1)], [0.085, 0.076], sides=8)
    posts.add_box((1.3, 0.68, -1.1), (0.34, 0.055, 0.055))
    gb.add_part("PierFrame", posts, piling_m)

    deck = MeshBuf()
    for i in range(9):
        px = -1.96 + i * 0.49
        ry = 0.018 * math.sin(i * 1.9)
        py = 0.165 + 0.008 * math.cos(i * 2.7)
        deck.add_box((px, py, 0.0), (0.45, 0.048, 2.76), rot_xyz=(0.0, ry, 0.0))
    gb.add_part("PierPlanks", deck, plank_m)

    rope = MeshBuf()
    for k in range(3):
        ry = 0.22 + k * 0.038
        rope.add_lathe([(0.09, ry), (0.145, ry + 0.018), (0.09, ry + 0.036)], center=(1.3, 0.0, -1.1), sides=12)
    gb.add_part("MooringCoil", rope, rope_m)

    tire = MeshBuf()
    tire.add_lathe([(0.14, -0.09), (0.26, -0.06), (0.26, 0.06), (0.14, 0.09)], center=(-2.12, -0.08, 0.45), sides=14, rot_xyz=(0.0, 0.0, math.pi * 0.5))
    gb.add_part("TireFender", tire, tire_m)
    gb.save(OUT_DIR / "talang_pier.glb")


def _build_shed(filename: str, w: float, d: float, wall_mode: str, roof_base: str, roof_rust: str, seed: int) -> None:
    """Distinct flood-weathered downstream boat-shed (origin at mud floor y=0, deck y=0.82)."""
    gb = GLBBuilder()
    post_m = _wood_mat(gb, "Shed Stilts", "#2e1f16", "#16100b", wl=0.60, seed=seed + 1, vertical=True)
    floor_m = _wood_mat(gb, "Shed Deck", "#5c3e2b", "#2f1f14", seed=seed + 2)
    wall_m = gb.add_material("Shed Walls", (1, 1, 1, 1), paint_bamboo_weave(512, "#8f7348", "#48361f", seed + 3) if wall_mode == "bamboo" else paint_wood_planks(512, wall_mode, "#2b1d14", 8, 0.30, seed=seed + 3, vertical=True), roughness=0.90)
    roof_m = _zinc_mat(gb, "Shed Zinc", roof_base, roof_rust, amt=0.42, seed=seed + 4)
    patch_m = _zinc_mat(gb, "Rust Patch", OXIDE, RUST, amt=0.55, seed=seed + 5)

    frame = MeshBuf()
    for sx in (-w / 2 + 0.25, 0.0, w / 2 - 0.25):
        for sz in (-d / 2 + 0.25, d / 2 - 0.25):
            if sx == 0.0 and sz == d / 2 - 0.25:
                continue
            frame.add_tube([(sx, -0.15, sz), (sx, 0.84, sz)], [0.082, 0.072], sides=7)
    # Corner wall posts up to eaves
    for sx in (-w / 2 + 0.08, w / 2 - 0.08):
        for sz in (-d / 2 + 0.08, d / 2 - 0.08):
            frame.add_box((sx, 1.85, sz), (0.11, 2.12, 0.11))
    # Cross-brace under stilts
    frame.add_box((0, 0.42, -d / 2 + 0.25), (w - 0.4, 0.07, 0.06))
    # Propped side storm shutter awning
    frame.add_tube([(-w / 2 - 0.55, 1.55, 0.3), (-w / 2 - 0.08, 2.15, 0.3)], 0.025, sides=5)
    frame.add_tube([(-w / 2 - 0.55, 1.55, -0.3), (-w / 2 - 0.08, 2.15, -0.3)], 0.025, sides=5)
    gb.add_part("TimberFrame", frame, post_m)

    deck = MeshBuf()
    deck.add_box((0, 0.82, 0), (w + 0.18, 0.09, d + 0.42))
    # Entry step boards at front (+Z)
    deck.add_box((0, 0.54, d / 2 + 0.35), (1.05, 0.06, 0.28))
    deck.add_box((0, 0.26, d / 2 + 0.62), (1.05, 0.06, 0.28))
    gb.add_part("ShedFloor", deck, floor_m)

    walls = MeshBuf()
    walls.add_box((0, 1.85, -d / 2), (w, 2.04, 0.08))
    walls.add_box((-w / 2, 1.85, 0), (0.08, 2.04, d))
    walls.add_box((w / 2, 1.85, 0), (0.08, 2.04, d))
    # Front wall split around doorway opening
    walls.add_box((-w / 4 - 0.22, 1.85, d / 2), (w / 2 - 0.44, 2.04, 0.08))
    walls.add_box((w / 4 + 0.30, 1.85, d / 2), (w / 2 - 0.60, 2.04, 0.08))
    walls.add_box((0.04, 2.66, d / 2), (1.12, 0.42, 0.08))
    # Propped side shutter panel
    walls.add_box((-w / 2 - 0.32, 1.86, 0.0), (0.05, 0.88, 0.82), rot_xyz=(0.0, 0.0, -0.78))
    gb.add_part("ShedWalls", walls, wall_m)

    roof = MeshBuf()
    roof.add_corrugated_sheet((0, 2.90, 0), w + 0.86, d + 1.00, waves=14, amp=0.030, rot_xyz=(0.06, 0.0, 0.03))
    gb.add_part("ShedRoof", roof, roof_m)

    patches = MeshBuf()
    patches.add_corrugated_sheet((w * 0.22, 2.95, -0.18), 1.05, 0.95, waves=6, amp=0.025, rot_xyz=(0.06, 0.05, 0.03))
    patches.add_box((-w * 0.26, 1.48, -d / 2 - 0.05), (0.62, 0.68, 0.025), rot_xyz=(0, 0, 0.05))
    gb.add_part("MetalPatches", patches, patch_m)
    gb.save(OUT_DIR / filename)


def build_sala() -> None:
    """Thai riverside timber sala pavilion with curved tiered gable roof, bench, and brass lantern."""
    gb = GLBBuilder()
    post_m = _wood_mat(gb, "Sala Posts", "#3d271a", "#1f140d", wl=0.35, seed=621, vertical=True)
    deck_m = _wood_mat(gb, "Sala Deck", "#6a452d", "#372317", seed=622)
    roof_m = _zinc_mat(gb, "Sala Roof", OXIDE, RUST, amt=0.25, seed=623)
    trim_m = gb.add_material("Gable Brass Trim", (*hex_lin(BRASS), 1.0), roughness=0.45, metallic=0.65)
    lamp_m = gb.add_material("Hurricane Glass", (*hex_lin("#f2be66"), 1.0), roughness=0.20, emissive=(1.0, 0.68, 0.28))

    frame = MeshBuf()
    for sx in (-1.42, 1.42):
        for sz in (-1.02, 1.02):
            frame.add_tube([(sx, 0.0, sz), (sx, 2.38, sz)], [0.095, 0.082], sides=8)
            # Decorative knee braces under eaves
            frame.add_box((sx * 0.85, 2.15, sz), (0.48, 0.07, 0.07), rot_xyz=(0, 0, 0.55 if sx < 0 else -0.55))
    # Backrest bench along -Z
    frame.add_box((0.0, 0.66, -0.88), (2.72, 0.07, 0.42))
    frame.add_box((0.0, 1.02, -1.04), (2.72, 0.26, 0.06), rot_xyz=(-0.12, 0, 0))
    # Side guardrails
    for sx in (-1.42, 1.42):
        frame.add_box((sx, 0.82, 0.0), (0.07, 0.06, 2.02))
    gb.add_part("SalaFrame", frame, post_m)

    deck = MeshBuf()
    for i in range(6):
        deck.add_box((0.0, 0.25, -0.98 + i * 0.39), (3.24, 0.09, 0.35))
    gb.add_part("SalaDeck", deck, deck_m)

    roof = MeshBuf()
    # Two-slope pitched gable roof
    roof.add_corrugated_sheet((0.0, 2.86, -0.82), 4.05, 1.92, waves=18, amp=0.03, rot_xyz=(-0.48, 0.0, 0.0))
    roof.add_corrugated_sheet((0.0, 2.86, 0.82), 4.05, 1.92, waves=18, amp=0.03, rot_xyz=(0.48, 0.0, 0.0))
    # Upper ventilator tier
    roof.add_corrugated_sheet((0.0, 3.38, -0.35), 2.85, 0.90, waves=12, amp=0.02, rot_xyz=(-0.48, 0.0, 0.0))
    roof.add_corrugated_sheet((0.0, 3.38, 0.35), 2.85, 0.90, waves=12, amp=0.02, rot_xyz=(0.48, 0.0, 0.0))
    gb.add_part("SalaRoof", roof, roof_m)

    trim = MeshBuf()
    # Ridge cap & subtle chofa-inspired upturned tips
    trim.add_box((0.0, 3.58, 0.0), (2.92, 0.09, 0.12))
    for sx in (-1.48, 1.48):
        trim.add_tube([(sx, 3.58, 0.0), (sx + (0.18 if sx > 0 else -0.18), 3.82, 0.0)], [0.045, 0.012], sides=6)
    gb.add_part("SalaTrim", trim, trim_m)

    lamp = MeshBuf()
    lamp.add_tube([(0.9, 0.29, 0.4), (0.9, 0.38, 0.4)], [0.065, 0.055], sides=8)
    lamp.add_sphere((0.9, 0.48, 0.4), (0.055, 0.09, 0.055), 10, 8)
    gb.add_part("HurricaneLamp", lamp, lamp_m)
    gb.save(OUT_DIR / "talang_sala.glb")


def build_teak() -> None:
    """Sacred ancient Takhian tree with fluted trunk, buttress roots, pha sam si cloth & offerings."""
    gb = GLBBuilder()
    bark_m = gb.add_material("Takhian Bark", (1, 1, 1, 1), paint_wood_planks(512, "#35251a", "#17110c", 14, 0.32, moss_hex="#263827", seed=631, vertical=True), roughness=0.94)
    leaf_m = gb.add_material("Takhian Canopy", (1, 1, 1, 1), paint_foliage(512, "#1c3127", "#3a5743", seed=632), roughness=0.90)
    cloth_red = gb.add_material("Sacred Cloth Red", (1, 1, 1, 1), paint_fabric(128, OXIDE, BRASS, 633), roughness=0.84)
    cloth_gold = gb.add_material("Sacred Cloth Gold", (1, 1, 1, 1), paint_fabric(128, BRASS, IVORY, 634), roughness=0.80)
    cloth_teal = gb.add_material("Sacred Cloth Teal", (1, 1, 1, 1), paint_fabric(128, TEAL, PAPER, 635), roughness=0.84)
    tray_m = _wood_mat(gb, "Offering Tray", "#6e4d30", "#3a2517", seed=636)

    trunk = MeshBuf()
    trunk.add_tube([(0, -0.1, 0), (0.06, 1.1, 0.04), (-0.08, 2.5, -0.05), (0.02, 3.65, 0.02)], [0.64, 0.50, 0.44, 0.34], sides=12, twist=0.14)
    # 6 sweeping buttress roots gripping mud bank
    for i in range(6):
        a = i * math.tau / 6.0 + 0.15
        trunk.add_tube([
            (math.cos(a) * 0.32, 1.35, math.sin(a) * 0.32),
            (math.cos(a) * 0.68, 0.48, math.sin(a) * 0.68),
            (math.cos(a) * 1.18, 0.0, math.sin(a) * 1.18),
        ], [0.18, 0.24, 0.07], sides=6)
    # Gnarled spreading limbs
    branches = [
        [(0.0, 3.1, 0.0), (1.1, 4.0, 0.7), (2.2, 4.4, 1.1)],
        [(0.0, 3.2, 0.0), (-1.2, 4.1, 0.5), (-2.3, 4.6, 0.9)],
        [(0.0, 3.0, 0.0), (0.3, 3.9, -1.2), (0.6, 4.5, -2.1)],
        [(0.0, 3.3, 0.0), (-0.9, 4.3, -0.9), (-1.7, 4.9, -1.6)],
        [(0.0, 3.4, 0.0), (1.2, 4.5, -0.7), (1.9, 5.1, -1.2)],
    ]
    for br in branches:
        trunk.add_tube(br, [0.24, 0.15, 0.07], sides=7)
    gb.add_part("TeakTrunk", trunk, bark_m)

    # Layered organic painted foliage canopy masses
    leaves = MeshBuf()
    clusters = [
        (0.0, 5.4, 0.0, (2.3, 1.05, 2.2), 1),
        (1.8, 4.7, 1.0, (1.6, 0.85, 1.5), 2),
        (-1.9, 4.9, 0.7, (1.7, 0.90, 1.6), 3),
        (0.5, 4.8, -1.8, (1.6, 0.85, 1.5), 4),
        (-1.4, 5.1, -1.4, (1.5, 0.80, 1.5), 5),
        (1.7, 5.2, -1.0, (1.4, 0.78, 1.4), 6),
        (0.1, 6.2, 0.2, (1.5, 0.72, 1.4), 7),
    ]
    for cx, cy, cz, rad, sd in clusters:
        leaves.add_sphere((cx, cy, cz), rad, 14, 9, noise_amp=0.16, seed=sd)
    gb.add_part("TeakCanopy", leaves, leaf_m)

    # Sacred pha sam si (3-color silk cloth ribbons wrapped around trunk + trailing tails)
    for mat, y_off, ang in [(cloth_red, 1.32, 0.4), (cloth_gold, 1.52, -0.3), (cloth_teal, 1.72, 1.2)]:
        rib = MeshBuf()
        rib.add_lathe([(0.51, y_off - 0.09), (0.525, y_off), (0.505, y_off + 0.09)], sides=14)
        rib.add_ribbon_grid(4, 7, lambda u, v, a=ang, y=y_off: (
            math.cos(a) * (0.53 + v * 0.14) + (u - 0.5) * 0.12 * math.sin(a),
            y - v * 0.78,
            math.sin(a) * (0.53 + v * 0.14) - (u - 0.5) * 0.12 * math.cos(a),
        ), double_sided=True)
        gb.add_part(f"SacredRibbon_{int(y_off*100)}", rib, mat)

    # Offering tray & incense pot at foot
    off = MeshBuf()
    off.add_box((0.8, 0.07, 0.55), (0.34, 0.10, 0.26))
    off.add_lathe([(0.06, 0.12), (0.08, 0.20), (0.07, 0.24)], center=(0.8, 0.0, 0.55), sides=10)
    gb.add_part("OfferingAltar", off, tray_m)
    gb.save(OUT_DIR / "talang_teak.glb")


def build_bridge() -> None:
    """Narrow lashed-bamboo and weathered-plank canal footbridge."""
    gb = GLBBuilder()
    post_m = _wood_mat(gb, "Bridge Pilings", "#2e1f16", "#16100b", wl=0.55, seed=641, vertical=True)
    plank_m = _wood_mat(gb, "Bridge Planks", "#5e3f2b", "#2d1d13", seed=642)
    rope_m = gb.add_material("Lashing", (1, 1, 1, 1), paint_fabric(64, "#7a6140", "#3a2d1b", 643), roughness=0.9)

    frame = MeshBuf()
    for px in (-2.5, -0.8, 0.9, 2.5):
        frame.add_tube([(px, -0.7, 0.32), (px, 1.05, 0.32)], [0.06, 0.05], sides=7)
        frame.add_tube([(px, -0.7, -0.25), (px, 0.10, -0.25)], [0.055, 0.05], sides=6)
    # Stringers & double handrail along +Z
    frame.add_box((0.0, 0.06, -0.18), (5.5, 0.08, 0.08))
    frame.add_box((0.0, 0.06, 0.18), (5.5, 0.08, 0.08))
    frame.add_tube([(-2.6, 0.88, 0.32), (2.6, 0.88, 0.32)], 0.036, sides=6)
    frame.add_tube([(-2.6, 0.50, 0.32), (2.6, 0.50, 0.32)], 0.026, sides=6)
    gb.add_part("BridgeFrame", frame, post_m)

    planks = MeshBuf()
    for i in range(11):
        px = -2.35 + i * 0.47
        planks.add_box((px, 0.12 + 0.014 * math.sin(i * 1.4), 0.0), (0.43, 0.05, 0.62), rot_xyz=(0, 0.025 * math.sin(i * 2.5), 0))
    gb.add_part("BridgeDeck", planks, plank_m)

    lash = MeshBuf()
    for px in (-2.5, -0.8, 0.9, 2.5):
        lash.add_lathe([(0.06, 0.82), (0.068, 0.88), (0.06, 0.94)], center=(px, 0, 0.32), sides=8)
    gb.add_part("BridgeLashings", lash, rope_m)
    gb.save(OUT_DIR / "talang_bridge.glb")


def build_grave(filename: str, named: bool) -> None:
    """Sculpted red-earth/mud grave mound with chamfered timber cross (+ fresh wood name board)."""
    gb = GLBBuilder()
    soil_m = gb.add_material("Grave Soil", (1, 1, 1, 1), paint_earth(256, "#4d2b1d", "#241610", 651), roughness=0.95)
    wood_m = _wood_mat(gb, "Grave Timber", "#362419", "#1a110b", seed=652, vertical=True)
    name_m = _wood_mat(gb, "Carved Name Board", "#a88352", "#694f2d", seed=653)

    mound = MeshBuf()
    mound.add_sphere((0, 0.0, 0), (0.56, 0.24, 0.78), 14, 8, noise_amp=0.10, seed=7 if named else 3)
    gb.add_part("GraveMound", mound, soil_m)

    post = MeshBuf()
    tilt = 0.0 if named else 0.07
    post.add_box((0, 0.42, -0.62), (0.085, 0.92, 0.07), rot_xyz=(-0.04, 0, tilt))
    post.add_box((0, 0.62, -0.62), (0.52, 0.08, 0.065), rot_xyz=(-0.04, 0, tilt))
    gb.add_part("MarkerPost", post, wood_m)

    if named:
        board = MeshBuf()
        board.add_box((0, 0.36, -0.57), (0.64, 0.24, 0.045))
        gb.add_part("NameBoard", board, name_m)
    gb.save(OUT_DIR / filename)


def build_mound_shelter() -> None:
    """Caretaker's timber & patched zinc work shelter on the Red Mound."""
    gb = GLBBuilder()
    post_m = _wood_mat(gb, "Shelter Posts", "#3d281b", "#1e130c", seed=661, vertical=True)
    roof_m = _zinc_mat(gb, "Shelter Roof", "#586664", OXIDE, amt=0.38, seed=662)
    bench_m = _wood_mat(gb, "Workbench", "#6e4b32", "#3a2517", seed=663)

    frame = MeshBuf()
    for sx in (-1.2, 1.2):
        for sz in (-1.0, 1.0):
            frame.add_box((sx, 0.85, sz), (0.12, 1.78, 0.12))
    frame.add_box((0, 1.68, -1.0), (2.56, 0.10, 0.10))
    frame.add_box((0, 1.68, 1.0), (2.56, 0.10, 0.10))
    gb.add_part("ShelterFrame", frame, post_m)

    roof = MeshBuf()
    roof.add_corrugated_sheet((0, 1.82, 0), 3.35, 2.85, waves=14, amp=0.028, rot_xyz=(0.11, 0, 0))
    gb.add_part("ShelterRoof", roof, roof_m)

    bench = MeshBuf()
    bench.add_box((0.0, 0.72, -0.68), (1.75, 0.06, 0.54))
    for sx in (-0.78, 0.78):
        bench.add_box((sx, 0.36, -0.68), (0.08, 0.72, 0.44))
    gb.add_part("Workbench", bench, bench_m)
    gb.save(OUT_DIR / "talang_mound_shelter.glb")


def rebuild_all() -> None:
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    build_pier()
    _build_shed("talang_shed_a.glb", 3.6, 3.0, "bamboo", "#5d6f6d", OXIDE, 610)
    _build_shed("talang_shed_b.glb", 3.2, 2.8, "#5e3e29", "#4f5e5c", RUST, 620)
    _build_shed("talang_shed_c.glb", 3.8, 3.2, "#40524f", "#6a645a", OXIDE, 630)
    build_sala()
    build_teak()
    build_bridge()
    build_grave("talang_grave.glb", False)
    build_grave("talang_grave_named.glb", True)
    build_mound_shelter()
    print("rebuilt all 10 bespoke Ta Lang GLBs")


if __name__ == "__main__":
    rebuild_all()
