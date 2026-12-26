"""Phase 9 — Build 4 new distinct Thai flood-village house GLBs:
  - house_shophouse.glb     (5.2 x 4.2, vporch=1.35)
  - house_concrete_mix.glb  (5.0 x 4.2, vporch=1.25)
  - house_boathouse.glb     (5.4 x 4.4, vporch=1.45)
  - house_ruin.glb          (4.6 x 3.9, vporch=1.10)

All 4 obey khlong_tan.gd _shelter() conventions:
  * Front faces -Z
  * Doorway gap centered at door_x = 0.9 (clear opening x = 0.25..1.55)
  * Main floor slab top at vfh = 1.7
  * Cement plinths rest at y = 0.0, timber stilt tips reach y = -0.15
  * Exterior stair descends toward -Z from porch lip to ground (y = 0.0)
"""
from __future__ import annotations

import math
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from glb_lib import (
    BRASS,
    GLBBuilder,
    MeshBuf,
    OXIDE,
    PAPER,
    REPO_ROOT,
    RUST,
    TEAL,
    TEAL_DK,
    hex_lin,
    paint_bamboo_weave,
    paint_corrugated_zinc,
    paint_earth,
    paint_foliage,
    paint_wood_planks,
)

PROPS_DIR = REPO_ROOT / "assets/models/props"
VFH = 1.7
DOOR_X = 0.9
DOOR_HALF = 0.65


def _add_plinth_stilt(
    frame: MeshBuf,
    cement: MeshBuf,
    x: float,
    z: float,
    top_y: float = VFH - 0.02,
    r: float = 0.088,
    stilt_tip: float = -0.15,
) -> None:
    cement.add_box((x, 0.14, z), (0.28, 0.28, 0.28))
    frame.add_tube([(x, stilt_tip, z), (x, top_y, z)], [r * 1.08, r * 0.94], sides=7)


def _add_front_stairs(
    stairs: MeshBuf,
    rails: MeshBuf,
    vw: float,
    vd: float,
    vporch: float,
    concrete: bool = False,
) -> None:
    hd = vd * 0.5
    z_top = -(hd + vporch)
    run = VFH / 0.62
    n_steps = 8
    sx = DOOR_X
    sw = 1.24
    for i in range(n_steps):
        t = (i + 0.5) / n_steps
        sy = VFH * (1.0 - t)
        sz = z_top - run * t
        if concrete:
            stairs.add_box((sx, sy * 0.5, sz), (sw, sy, run / n_steps + 0.04))
        else:
            stairs.add_box((sx, sy, sz), (sw, 0.06, 0.28))
    # Stringers & handrails
    z_bot = z_top - run
    for side in (-sw * 0.5 - 0.04, sw * 0.5 + 0.04):
        rails.add_tube([(sx + side, VFH - 0.05, z_top), (sx + side, 0.02, z_bot)], 0.045, sides=6)
        rails.add_tube([(sx + side, VFH + 0.80, z_top), (sx + side, 0.82, z_bot)], 0.030, sides=6)
        rails.add_tube([(sx + side, 0.02, z_bot), (sx + side, 0.86, z_bot)], 0.038, sides=6)


def _add_porch_lantern(brass: MeshBuf, glow: MeshBuf, x: float, y: float, z: float) -> None:
    brass.add_tube([(x, y + 0.34, z), (x, y + 0.08, z)], 0.014, sides=4)
    brass.add_lathe(
        [(0.06, y - 0.12), (0.11, y - 0.05), (0.09, y + 0.06), (0.04, y + 0.10)],
        center=(x, 0.0, z),
        sides=8,
    )
    glow.add_sphere((x, y - 0.01, z), (0.065, 0.08, 0.065), 8, 6)


def _add_shell_walls(
    walls: MeshBuf,
    vw: float,
    vd: float,
    vwh: float,
    gable_h: float = 1.25,
    skip_back_upper: bool = False,
) -> None:
    hw, hd = vw * 0.5, vd * 0.5
    cy = VFH + vwh * 0.5
    # Back (+Z), Left (-X), Right (+X)
    if not skip_back_upper:
        walls.add_box((0.0, cy, hd), (vw, vwh, 0.09))
    else:
        walls.add_box((0.0, VFH + vwh * 0.35, hd), (vw, vwh * 0.70, 0.09))
    walls.add_box((-hw, cy, 0.0), (0.09, vwh, vd))
    walls.add_box((hw, cy, 0.0), (0.09, vwh, vd))
    # Front (-Z) split around DOOR_X
    fx0, fx1 = -hw, DOOR_X - DOOR_HALF
    fx2, fx3 = DOOR_X + DOOR_HALF, hw
    if fx1 - fx0 > 0.08:
        walls.add_box(((fx0 + fx1) * 0.5, cy, -hd), (fx1 - fx0, vwh, 0.09))
    if fx3 - fx2 > 0.08:
        walls.add_box(((fx2 + fx3) * 0.5, cy, -hd), (fx3 - fx2, vwh, 0.09))
    # Lintel above door
    walls.add_box((DOOR_X, VFH + vwh - 0.12, -hd), (DOOR_HALF * 2.0 + 0.08, 0.24, 0.10))
    # Simple front/back gable triangles built as stepped slats for crisp silhouette
    if gable_h > 0.1:
        top_y = VFH + vwh
        for gz in (-hd, hd):
            for step in range(4):
                t = (step + 0.5) / 4.0
                gw = vw * (1.0 - t * 0.88)
                walls.add_box((0.0, top_y + gable_h * t, gz), (gw, gable_h * 0.28, 0.08))


def _add_gable_roof(roof: MeshBuf, vw: float, vd: float, vwh: float, vporch: float, peak_h: float = 1.45, overhang: float = 0.65) -> None:
    half_span = vw * 0.5 + overhang
    slope_len = math.hypot(half_span, peak_h)
    angle = math.atan2(peak_h, half_span)
    roof_len = vd + vporch + overhang * 1.4
    zc = -vporch * 0.45
    yc = VFH + vwh + peak_h * 0.48
    roof.add_corrugated_sheet(
        (-half_span * 0.5, yc, zc),
        slope_len,
        roof_len,
        waves=10,
        amp=0.025,
        rot_xyz=(0.0, 0.0, angle),
    )
    roof.add_corrugated_sheet(
        (half_span * 0.5, yc, zc),
        slope_len,
        roof_len,
        waves=10,
        amp=0.025,
        rot_xyz=(0.0, 0.0, -angle),
    )
    # Ridge cap
    roof.add_box((0.0, VFH + vwh + peak_h + 0.03, zc), (0.22, 0.10, roof_len + 0.08))


def _count_tris(gb: GLBBuilder) -> int:
    total = 0
    for m in gb.d["meshes"]:
        for pr in m["primitives"]:
            total += gb.d["accessors"][pr["indices"]]["count"] // 3
    return total


def build_shophouse() -> None:
    """Old Thai canal wooden shophouse: teal lower shutter facade, weathered teak upper slats, broad oxide awning."""
    vw, vd, vwh, vporch = 5.2, 4.2, 2.25, 1.35
    hw, hd = vw * 0.5, vd * 0.5
    gb = GLBBuilder()
    teal_m = gb.add_material("teak", tex_img=paint_wood_planks(512, "#2f6b64", "#1b3f3b", 12, 0.18, seed=701), roughness=0.82)
    upper_m = gb.add_material("pale", tex_img=paint_wood_planks(512, "#9c7246", "#583d22", 14, 0.22, seed=702), roughness=0.86)
    dark_m = gb.add_material("darkwood", tex_img=paint_wood_planks(256, "#4d3320", "#291a10", 8, 0.24, seed=703), roughness=0.88)
    zinc_m = gb.add_material("zinc_roof", tex_img=paint_corrugated_zinc(512, "#7e8e8a", OXIDE, 20, 0.30, seed=704), roughness=0.72, metallic=0.28)
    awning_m = gb.add_material("zinc_rust", tex_img=paint_corrugated_zinc(256, "#a84a36", RUST, 14, 0.26, seed=705), roughness=0.74, metallic=0.22)
    cem_m = gb.add_material("cement", tex_img=paint_earth(256, "#5e625c", "#3a3d39", 706), roughness=0.92)
    ivory_m = gb.add_material("Signboard", tex_img=paint_wood_planks(256, PAPER, "#8c7a5b", 4, 0.08, seed=707), roughness=0.84)
    brass_m = gb.add_material("Brass", (*hex_lin(BRASS), 1.0), roughness=0.38, metallic=0.65)
    glow_m = gb.add_material("LanternGlow", (*hex_lin("#ffd17a"), 1.0), roughness=0.2, emissive=(1.0, 0.68, 0.26))

    frame, cem, deck, walls, upper, roof, awning, sign, brass, glow = (MeshBuf() for _ in range(10))
    for sx in (-hw + 0.22, 0.0, hw - 0.22):
        for sz in (-hd - vporch + 0.22, -hd + 0.22, hd - 0.22):
            _add_plinth_stilt(frame, cem, sx, sz)
    # Corner and porch posts up to eaves
    for sx in (-hw + 0.08, hw - 0.08):
        frame.add_box((sx, VFH + vwh * 0.5, -hd - vporch + 0.14), (0.11, vwh, 0.11))
    # Floor + porch
    deck.add_box((0.0, VFH - 0.04, -vporch * 0.5), (vw + 0.24, 0.10, vd + vporch + 0.22))
    _add_front_stairs(deck, frame, vw, vd, vporch, concrete=False)
    # Lower painted teal walls & upper timber band / louvers
    _add_shell_walls(walls, vw, vd, vwh, gable_h=1.15)
    # Half-rolled corrugated shutter bay on left porch facade
    awning.add_box((-1.25, VFH + 1.48, -hd - 0.09), (1.75, 0.92, 0.06))
    awning.add_corrugated_sheet((0.0, VFH + 2.02, -hd - vporch - 0.20), vw + 0.6, 1.35, waves=14, amp=0.025, rot_xyz=(0.30, 0.0, 0.0))
    # Horizontal timber shop cornice & signboard
    upper.add_box((0.0, VFH + vwh + 0.02, -hd - vporch + 0.04), (vw + 0.36, 0.16, 0.12))
    upper.add_box((-1.25, VFH + 0.96, -hd - 0.30), (1.72, 0.06, 0.42))  # market display counter shelf
    for lx in (-2.0, -0.5):
        frame.add_box((lx, VFH + 0.48, -hd - 0.30), (0.07, 0.96, 0.07))
    # Louvered side windows & porch rail
    for side_x in (-hw - 0.06, hw + 0.06):
        upper.add_box((side_x, VFH + 1.25, 0.0), (0.06, 0.95, 1.25))
    frame.add_box((-1.25, VFH + 0.85, -hd - vporch + 0.14), (2.4, 0.06, 0.06))
    frame.add_box((2.05, VFH + 0.85, -hd - vporch + 0.14), (0.85, 0.06, 0.06))
    # Signboard above doorway
    sign.add_box((-0.15, VFH + 2.30, -hd - vporch - 0.06), (2.45, 0.42, 0.06))
    # Flat-ish stepped Thai shophouse gable roof
    _add_gable_roof(roof, vw, vd, vwh, vporch, peak_h=1.22, overhang=0.62)
    _add_porch_lantern(brass, glow, 1.85, VFH + 1.86, -hd - vporch + 0.25)

    for nm, mb, mi in [
        ("ShophouseFrame", frame, dark_m),
        ("ShophousePlinths", cem, cem_m),
        ("ShophouseDeck", deck, upper_m),
        ("ShophouseWalls", walls, teal_m),
        ("ShophouseTrim", upper, upper_m),
        ("ShophouseRoof", roof, zinc_m),
        ("ShophouseAwning", awning, awning_m),
        ("ShophouseSign", sign, ivory_m),
        ("ShophouseLantern", brass, brass_m),
        ("ShophouseGlow", glow, glow_m),
    ]:
        gb.add_part(nm, mb, mi)
    out = PROPS_DIR / "house_shophouse.glb"
    gb.save(out)
    print(f"built {out.name}: tris={_count_tris(gb)} size={out.stat().st_size // 1024}KB")


def build_concrete_mix() -> None:
    """Thai flood-adapted half-concrete, half-timber house with stucco lower piers, concrete steps, blue shutters."""
    vw, vd, vwh, vporch = 5.0, 4.2, 2.15, 1.25
    hw, hd = vw * 0.5, vd * 0.5
    gb = GLBBuilder()
    stucco_m = gb.add_material("cement", tex_img=paint_earth(512, "#878b83", "#565a53", 711), roughness=0.90)
    wood_m = gb.add_material("teak", tex_img=paint_wood_planks(512, "#7e5536", "#472e1c", 10, 0.20, seed=712), roughness=0.84)
    shut_m = gb.add_material("pale", tex_img=paint_wood_planks(256, "#3b7682", "#20434a", 6, 0.14, seed=713), roughness=0.78)
    zinc_m = gb.add_material("zinc_roof", tex_img=paint_corrugated_zinc(512, "#6c878a", RUST, 20, 0.22, seed=714), roughness=0.70, metallic=0.30)
    pipe_m = gb.add_material("DrainPipe", (*hex_lin("#4a595c"), 1.0), roughness=0.55, metallic=0.50)
    brass_m = gb.add_material("Brass", (*hex_lin(BRASS), 1.0), roughness=0.38, metallic=0.65)
    glow_m = gb.add_material("LanternGlow", (*hex_lin("#ffd68c"), 1.0), roughness=0.2, emissive=(1.0, 0.72, 0.30))

    stucco, wood, shut, roof, pipes, brass, glow = (MeshBuf() for _ in range(7))
    # Heavy flood-proof concrete lower piers & low knee wall wrapping rear undercroft
    for sx in (-hw + 0.24, 0.0, hw - 0.24):
        for sz in (-hd - vporch + 0.24, -hd + 0.24, hd - 0.24):
            stucco.add_box((sx, VFH * 0.5 - 0.075, sz), (0.34, VFH + 0.15, 0.34))
    # Concrete undercroft parapet on rear/sides
    stucco.add_box((0.0, 0.50, hd - 0.12), (vw - 0.3, 1.05, 0.18))
    stucco.add_box((-hw + 0.12, 0.50, 0.0), (0.18, 1.05, vd - 0.3))
    stucco.add_box((hw - 0.12, 0.50, 0.0), (0.18, 1.05, vd - 0.3))
    # Concrete floor slab + stepped concrete stairs
    stucco.add_box((0.0, VFH - 0.08, -vporch * 0.5), (vw + 0.22, 0.18, vd + vporch + 0.22))
    _add_front_stairs(stucco, pipes, vw, vd, vporch, concrete=True)
    # Upper mixed stucco wall & timber gable
    _add_shell_walls(wood, vw, vd, vwh, gable_h=1.20)
    # Concrete waist-high band around exterior walls
    stucco.add_box((0.0, VFH + 0.42, hd + 0.05), (vw + 0.08, 0.84, 0.08))
    stucco.add_box((-hw - 0.05, VFH + 0.42, 0.0), (0.08, 0.84, vd + 0.08))
    stucco.add_box((hw + 0.05, VFH + 0.42, 0.0), (0.08, 0.84, vd + 0.08))
    # Propped blue shutters on front left & side windows
    shut.add_box((-1.35, VFH + 1.28, -hd - 0.18), (1.05, 0.78, 0.05), rot_xyz=(-0.45, 0.0, 0.0))
    shut.add_box((hw + 0.16, VFH + 1.28, -0.35), (0.05, 0.78, 0.95), rot_xyz=(0.0, 0.0, 0.42))
    # Porch balustrade + steel drainage pipes + rooftop water tank barrel
    for bx in (-2.1, -1.65, -1.2, -0.75, -0.3):
        stucco.add_box((bx, VFH + 0.46, -hd - vporch + 0.12), (0.10, 0.88, 0.10))
    stucco.add_box((-1.2, VFH + 0.92, -hd - vporch + 0.12), (2.25, 0.10, 0.18))
    pipes.add_tube([(hw + 0.14, 0.0, hd + 0.08), (hw + 0.14, VFH + vwh + 0.08, hd + 0.08)], 0.045, sides=6)
    pipes.add_tube([(-hw - 0.14, 0.0, -hd + 0.10), (-hw - 0.14, VFH + vwh + 0.08, -hd + 0.10)], 0.045, sides=6)
    # Blue plastic-ish water drum on porch corner
    shut.add_lathe([(0.24, VFH), (0.28, VFH + 0.15), (0.28, VFH + 0.72), (0.25, VFH + 0.78)], center=(-1.95, 0.0, -hd - 0.65), sides=10)
    _add_gable_roof(roof, vw, vd, vwh, vporch, peak_h=1.42, overhang=0.68)
    _add_porch_lantern(brass, glow, 1.85, VFH + 1.85, -hd - vporch + 0.22)

    for nm, mb, mi in [
        ("ConcreteStucco", stucco, stucco_m),
        ("ConcreteUpperWood", wood, wood_m),
        ("ConcreteShutters", shut, shut_m),
        ("ConcreteRoof", roof, zinc_m),
        ("ConcretePipes", pipes, pipe_m),
        ("ConcreteLantern", brass, brass_m),
        ("ConcreteGlow", glow, glow_m),
    ]:
        gb.add_part(nm, mb, mi)
    out = PROPS_DIR / "house_concrete_mix.glb"
    gb.save(out)
    print(f"built {out.name}: tris={_count_tris(gb)} size={out.stat().st_size // 1024}KB")


def build_boathouse() -> None:
    """Low-slung Thai canal boathouse / net-mending shed on heavy pilings with wide overhang & hanging net frame."""
    vw, vd, vwh, vporch = 5.4, 4.4, 1.98, 1.45
    hw, hd = vw * 0.5, vd * 0.5
    gb = GLBBuilder()
    dark_m = gb.add_material("darkwood", tex_img=paint_wood_planks(512, "#4a3626", "#251a11", 10, 0.34, seed=721), roughness=0.88)
    plank_m = gb.add_material("teak", tex_img=paint_wood_planks(512, "#6f5339", "#3c2b1c", 12, 0.26, seed=722), roughness=0.86)
    bamb_m = gb.add_material("BambooNet", tex_img=paint_bamboo_weave(256, "#8c7650", "#453723", 723), roughness=0.90)
    zinc_m = gb.add_material("zinc_roof", tex_img=paint_corrugated_zinc(512, "#5f706d", RUST, 22, 0.36, seed=724), roughness=0.76, metallic=0.25)
    cem_m = gb.add_material("cement", tex_img=paint_earth(256, "#4f5650", "#2f3430", 725), roughness=0.92)
    rope_m = gb.add_material("Rope", (*hex_lin("#8a7452"), 1.0), roughness=0.95)
    brass_m = gb.add_material("Brass", (*hex_lin(BRASS), 1.0), roughness=0.38, metallic=0.65)
    glow_m = gb.add_material("LanternGlow", (*hex_lin("#ffbe64"), 1.0), roughness=0.2, emissive=(1.0, 0.58, 0.20))

    pilings, plank, bamb, roof, cem, rope, brass, glow = (MeshBuf() for _ in range(8))
    for sx in (-hw + 0.20, -hw * 0.33, hw * 0.33, hw - 0.20):
        for sz in (-hd - vporch + 0.20, -hd + 0.20, 0.0, hd - 0.20):
            _add_plinth_stilt(pilings, cem, sx, sz, r=0.105)
    # Cross bracing beneath boat dock
    pilings.add_tube([(-hw + 0.2, 0.35, -hd - vporch + 0.2), (hw - 0.2, 1.35, -hd - vporch + 0.2)], 0.055, sides=6)
    pilings.add_tube([(hw - 0.2, 0.35, hd - 0.2), (-hw + 0.2, 1.35, hd - 0.2)], 0.055, sides=6)
    # Wide dock deck
    plank.add_box((0.0, VFH - 0.05, -vporch * 0.5), (vw + 0.55, 0.10, vd + vporch + 0.45))
    _add_front_stairs(plank, pilings, vw, vd, vporch, concrete=False)
    _add_shell_walls(plank, vw, vd, vwh, gable_h=1.05, skip_back_upper=True)
    # Hanging bamboo fish-net drying rack + draped net on side eaves
    bamb.add_tube([(-hw - 0.72, VFH, -0.8), (-hw - 0.72, VFH + 1.85, -0.8)], 0.045, sides=6)
    bamb.add_tube([(-hw - 0.72, VFH, 1.2), (-hw - 0.72, VFH + 1.85, 1.2)], 0.045, sides=6)
    bamb.add_tube([(-hw - 0.72, VFH + 1.75, -0.9), (-hw - 0.72, VFH + 1.75, 1.3)], 0.035, sides=6)
    bamb.add_box((-hw - 0.72, VFH + 1.05, 0.2), (0.04, 1.35, 1.90), rot_xyz=(0.0, 0.0, 0.06))
    # Coiled mooring rope bollards on front corners
    for bx in (-hw + 0.15, hw - 0.15):
        pilings.add_tube([(bx, VFH, -hd - vporch + 0.08), (bx, VFH + 0.62, -hd - vporch + 0.08)], 0.095, sides=8)
        rope.add_lathe([(0.12, VFH + 0.04), (0.145, VFH + 0.14), (0.135, VFH + 0.28), (0.11, VFH + 0.34)], center=(bx, 0.0, -hd - vporch + 0.08), sides=8)
    # Broad low-slung gable roof overhang
    _add_gable_roof(roof, vw, vd, vwh, vporch, peak_h=1.18, overhang=0.92)
    _add_porch_lantern(brass, glow, -0.95, VFH + 1.74, -hd - vporch + 0.24)

    for nm, mb, mi in [
        ("BoathousePilings", pilings, dark_m),
        ("BoathousePlanks", plank, plank_m),
        ("BoathouseNetRack", bamb, bamb_m),
        ("BoathouseRoof", roof, zinc_m),
        ("BoathousePlinths", cem, cem_m),
        ("BoathouseRopes", rope, rope_m),
        ("BoathouseLantern", brass, brass_m),
        ("BoathouseGlow", glow, glow_m),
    ]:
        gb.add_part(nm, mb, mi)
    out = PROPS_DIR / "house_boathouse.glb"
    gb.save(out)
    print(f"built {out.name}: tris={_count_tris(gb)} size={out.stat().st_size // 1024}KB")


def build_ruin() -> None:
    """Half-collapsed haunted Thai stilt ruin: torn roof hole, tilted rafters, splintered shutter, wet vines."""
    vw, vd, vwh, vporch = 4.6, 3.9, 1.92, 1.10
    hw, hd = vw * 0.5, vd * 0.5
    gb = GLBBuilder()
    rot_m = gb.add_material("darkwood", tex_img=paint_wood_planks(512, "#3f3024", "#1d1510", 12, 0.42, seed=731), roughness=0.92)
    wall_m = gb.add_material("wornwood", tex_img=paint_wood_planks(512, "#594b3b", "#2d251d", 10, 0.36, seed=732), roughness=0.90)
    zinc_m = gb.add_material("zinc_rust", tex_img=paint_corrugated_zinc(512, "#634638", RUST, 20, 0.52, seed=733), roughness=0.80, metallic=0.22)
    brick_m = gb.add_material("cement", tex_img=paint_earth(256, "#58443a", "#30241f", 734), roughness=0.94)
    vine_m = gb.add_material("OvergrownVine", tex_img=paint_foliage(256, "#1f3426", "#3d593e", 735), roughness=0.90)

    stilts, walls, roof, brick, vines = (MeshBuf() for _ in range(5))
    for sx in (-hw + 0.22, 0.0, hw - 0.22):
        for sz in (-hd - vporch + 0.22, -hd + 0.22, hd - 0.22):
            _add_plinth_stilt(stilts, brick, sx, sz)
    walls.add_box((0.0, VFH - 0.04, -vporch * 0.5), (vw + 0.16, 0.09, vd + vporch + 0.16))
    _add_front_stairs(walls, stilts, vw, vd, vporch, concrete=False)
    _add_shell_walls(walls, vw, vd, vwh, gable_h=0.95)
    # Crooked splintered shutter hanging diagonally beside doorway
    stilts.add_box((-1.35, VFH + 1.05, -hd - 0.10), (0.85, 0.65, 0.05), rot_xyz=(0.08, 0.0, -0.34))
    # Torn / partially collapsed gable roof: left side intact, right side snapped & missing front corner
    half_span = hw + 0.55
    peak_h = 1.25
    slope_len = math.hypot(half_span, peak_h)
    angle = math.atan2(peak_h, half_span)
    roof_len = vd + vporch + 0.70
    yc = VFH + vwh + peak_h * 0.48
    roof.add_corrugated_sheet((-half_span * 0.5, yc, -vporch * 0.4), slope_len, roof_len, waves=9, amp=0.028, rot_xyz=(0.0, 0.0, angle))
    roof.add_corrugated_sheet((half_span * 0.5, yc - 0.16, 0.45), slope_len * 0.92, roof_len * 0.55, waves=7, amp=0.032, rot_xyz=(0.12, 0.0, -angle - 0.18))
    # Exposed broken rafters poking out over missing roof hole
    for rz in (-hd - 0.5, -hd + 0.15, -0.45):
        stilts.add_tube([(0.0, VFH + vwh + peak_h * 0.95, rz), (half_span * 0.95, VFH + vwh - 0.18, rz + 0.08)], 0.052, sides=5)
    # Dark overgrown moss/vine clumps clinging to plinths and collapsed corner
    for vx, vy, vz, vr in [
        (-hw - 0.08, VFH + 0.85, -hd + 0.25, (0.36, 0.65, 0.34)),
        (hw + 0.06, VFH + 1.45, -hd + 0.35, (0.38, 0.52, 0.42)),
        (-hw + 0.2, 0.32, hd + 0.12, (0.55, 0.32, 0.35)),
        (hw - 0.3, 0.45, -hd - 0.2, (0.48, 0.38, 0.32)),
        (0.65, VFH + vwh + 0.28, -hd + 0.2, (0.45, 0.30, 0.45)),
    ]:
        vines.add_sphere((vx, vy, vz), vr, 8, 6, noise_amp=0.26, seed=int((vx + vz + 10) * 17))

    for nm, mb, mi in [
        ("RuinTimber", stilts, rot_m),
        ("RuinWalls", walls, wall_m),
        ("RuinRoof", roof, zinc_m),
        ("RuinBrick", brick, brick_m),
        ("RuinVines", vines, vine_m),
    ]:
        gb.add_part(nm, mb, mi)
    out = PROPS_DIR / "house_ruin.glb"
    gb.save(out)
    print(f"built {out.name}: tris={_count_tris(gb)} size={out.stat().st_size // 1024}KB")


def main() -> None:
    PROPS_DIR.mkdir(parents=True, exist_ok=True)
    build_shophouse()
    build_concrete_mix()
    build_boathouse()
    build_ruin()


if __name__ == "__main__":
    main()
