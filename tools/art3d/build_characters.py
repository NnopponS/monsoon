"""Phase 2A — Rebuild all 8 character GLBs and 5 villager cloth atlases
in unified Stylized Hand-Painted Thai Flood Noir 2004 style.

Preserves exact 19-bone skeletons, inverse bind matrices, node hierarchies,
and Idle_Breathe / Inspect_Ledger / Walk animations from git commit 2abecc6.
"""
from __future__ import annotations

import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

from glb_lib import (
    BRASS,
    INK,
    IVORY,
    OXIDE,
    PAPER,
    REPO_ROOT,
    RUST,
    TEAL,
    TEAL_DK,
    GLBEditor,
    MeshBuf,
    hex_lin,
    hex_rgb,
    paint_bamboo_weave,
    paint_fabric,
    paint_stylized_face,
)

CHAR_DIR = REPO_ROOT / "assets/models/characters"
CLOTH_DIR = CHAR_DIR / "cloth"


def _fill_cell(canvas: Image.Image, c0: int, r0: int, cw: int, rh: int, tile: Image.Image) -> None:
    tw, th = cw * 128, rh * 128
    canvas.paste(tile.resize((tw, th), Image.BICUBIC), (c0 * 128, r0 * 128))


def _comic_panel_lines(im: Image.Image, c0: int, r0: int, cw: int, rh: int, accent: str | None = None) -> None:
    """Draw bold dark ink panel/seam/pocket lines onto a clothing atlas cell."""
    d = ImageDraw.Draw(im, "RGBA")
    x0, y0 = c0 * 128, r0 * 128
    x1, y1 = x0 + cw * 128, y0 + rh * 128
    ink = (13, 20, 22, 235)
    d.rectangle((x0 + 2, y0 + 2, x1 - 3, y1 - 3), outline=ink, width=2)
    if rh >= 4:
        d.line([(x0 + 22, y0 + 6), (x0 + 22, y1 - 6)], fill=ink, width=4)
        for yy in range(y0 + 36, y1 - 24, 64):
            d.ellipse((x0 + 16, yy - 5, x0 + 28, yy + 5), fill=hex_rgb(accent) if accent else (215, 152, 65), outline=ink, width=2)
    else:
        d.line([(x0 + 10, (y0 + y1) // 2), (x1 - 10, (y0 + y1) // 2)], fill=ink, width=3)


def build_standard_atlas(
    face_kwargs: dict,
    skin_hex: str,
    hair_hex: str,
    shirt_hex: str,
    shirt_stripe: str | None,
    pants_hex: str,
    trim_hex: str,
    shoe_hex: str,
    strap_hex: str,
    accent_hex: str,
    seed: int = 1,
) -> Image.Image:
    im = Image.new("RGB", (1024, 1024), hex_rgb(shirt_hex))
    # Top-left 512x512: punchy comic-noir Thai face
    face = paint_stylized_face(512, **face_kwargs)
    im.paste(face, (0, 0))
    # Top-right 4x4 grid (128px per cell)
    _fill_cell(im, 4, 0, 1, 2, paint_fabric(256, skin_hex, None, seed + 1))          # skin (hands/neck)
    _fill_cell(im, 5, 0, 1, 2, paint_fabric(256, hair_hex, "#2c3236", seed + 2))     # hair
    _fill_cell(im, 6, 0, 1, 2, paint_fabric(256, shirt_hex, shirt_stripe, seed + 3)) # shirt / sleeves
    _fill_cell(im, 7, 0, 1, 2, paint_fabric(256, trim_hex, None, seed + 4))          # collar / trim
    _comic_panel_lines(im, 7, 0, 1, 2, accent_hex)
    _fill_cell(im, 4, 2, 1, 2, paint_fabric(256, pants_hex, None, seed + 5))         # pants / lower
    _fill_cell(im, 5, 2, 1, 2, paint_fabric(256, shoe_hex, None, seed + 6))          # boots / shoes
    _fill_cell(im, 6, 2, 1, 2, paint_fabric(256, strap_hex, None, seed + 7))         # belt / brass
    _comic_panel_lines(im, 6, 2, 1, 2, BRASS)
    _fill_cell(im, 7, 2, 1, 2, paint_fabric(256, pants_hex, "#0d1416", seed + 8))    # dark cuff trim
    # Bottom-left 4 tall strips (rows 4..7)
    _fill_cell(im, 0, 4, 1, 4, paint_fabric(256, trim_hex, None, seed + 9))          # linen trim
    _comic_panel_lines(im, 0, 4, 1, 4, accent_hex)
    _fill_cell(im, 1, 4, 1, 4, paint_fabric(256, pants_hex, None, seed + 10))        # trousers
    _fill_cell(im, 2, 4, 1, 4, paint_fabric(256, shirt_hex, None, seed + 11))        # shirt panel
    _comic_panel_lines(im, 2, 4, 1, 4, BRASS)
    _fill_cell(im, 3, 4, 1, 4, paint_fabric(256, trim_hex, None, seed + 12))         # sleeve / pocket
    _comic_panel_lines(im, 3, 4, 1, 4, accent_hex)
    # Bottom-right 4 tall strips (rows 4..7)
    _fill_cell(im, 4, 4, 1, 4, paint_fabric(256, strap_hex, None, seed + 13))        # khaki / bag
    _fill_cell(im, 5, 4, 1, 4, paint_fabric(256, shirt_hex, shirt_stripe, seed + 14, plaid=True))  # shirt weave
    _fill_cell(im, 6, 4, 1, 4, paint_fabric(256, BRASS, None, seed + 15))            # brass / strap
    _fill_cell(im, 7, 4, 1, 4, paint_fabric(256, accent_hex, None, seed + 16))       # oxide / accent
    return im


def build_mali_atlas() -> Image.Image:
    im = Image.new("RGB", (1024, 1024), hex_rgb(TEAL))
    face = paint_stylized_face(
        512,
        skin_hex="#c69574",
        shadow_hex="#735847",
        hair_hex="#43474a",
        lip_hex="#92504c",
        brow_w=10,
        eye_h=20,
        elder=True,
        feminine=True,
    )
    # Crisp silver comic streaks in Mali's hair band
    d = ImageDraw.Draw(face, "RGBA")
    for i in range(0, 512, 20):
        d.line([(i, 0), (i + 10, 76)], fill=(214, 224, 220, 175), width=4)
    im.paste(face, (0, 0))
    _fill_cell(im, 4, 0, 1, 2, paint_fabric(256, "#9e4942", None, 21))         # punched mauve-oxide blouse
    _fill_cell(im, 5, 0, 1, 2, paint_fabric(256, "#3f4345", "#c2cac6", 22))    # silver-streaked hair
    _fill_cell(im, 6, 0, 1, 2, paint_fabric(256, "#635b52", None, 23))         # shadow / collar
    _comic_panel_lines(im, 6, 0, 1, 2, BRASS)
    _fill_cell(im, 7, 0, 1, 2, paint_fabric(256, "#ae5448", None, 24))         # blouse trim
    _fill_cell(im, 4, 2, 1, 2, paint_fabric(256, TEAL_DK, None, 25))           # apron dark
    _fill_cell(im, 5, 2, 1, 2, paint_fabric(256, "#452e22", None, 26))         # sandals
    _fill_cell(im, 6, 2, 1, 2, paint_fabric(256, BRASS, None, 27))             # brass
    _fill_cell(im, 7, 2, 1, 2, paint_fabric(256, INK, None, 28))               # dark trim
    # Bottom half matching Mali UV map
    _fill_cell(im, 0, 4, 2, 2, paint_fabric(256, "#c29170", None, 29))         # skin
    _fill_cell(im, 0, 6, 1, 2, paint_fabric(256, "#bc8b6a", None, 30))         # ear/skin detail
    _fill_cell(im, 1, 6, 1, 2, paint_fabric(256, "#3c3e40", "#b8c0bc", 31))    # hair
    _fill_cell(im, 2, 4, 2, 4, paint_fabric(256, "#2c6d69", "#173332", 32))    # canal-teal apron
    _comic_panel_lines(im, 2, 4, 2, 4, BRASS)
    _fill_cell(im, 4, 4, 1, 4, paint_fabric(256, "#3f4345", "#c8d0cc", 33))    # hair panel
    # Pha-sin traditional sarong (punchy teal + crisp ink/gold diamonds & border)
    sarong = paint_fabric(256, "#286461", "#183b3a", 34)
    sd = ImageDraw.Draw(sarong, "RGBA")
    for yy in range(12, 256, 22):
        for xx in range(10, 256, 24):
            sd.polygon([(xx, yy - 4), (xx + 4, yy), (xx, yy + 4), (xx - 4, yy)], fill=(238, 210, 148, 235), outline=(13, 20, 22, 210))
    sd.rectangle((0, 222, 256, 238), fill=(180, 68, 44, 255), outline=(13, 20, 22, 255), width=2)
    sd.rectangle((0, 238, 256, 248), fill=(232, 162, 58, 255), outline=(13, 20, 22, 255), width=2)
    _fill_cell(im, 5, 4, 1, 4, sarong)
    _fill_cell(im, 6, 4, 2, 4, paint_fabric(256, "#9e4d45", "#d7a968", 35))    # blouse / tie
    return im


def head_metrics(ed: GLBEditor) -> tuple[float, float, float, float, float]:
    """Return (cx, y_min, y_max, cz, front_z) of the head-weighted vertices."""
    prim = ed.d["meshes"][0]["primitives"][0]
    pos = ed.read_accessor(prim["attributes"]["POSITION"])
    j = ed.read_accessor(prim["attributes"]["JOINTS_0"])[:, 0]
    bi = ed.bone_index("head")
    hp = pos[j == bi]
    cx = float((hp[:, 0].min() + hp[:, 0].max()) * 0.5)
    y0, y1 = float(hp[:, 1].min()), float(hp[:, 1].max())
    cz = float((hp[:, 2].min() + hp[:, 2].max()) * 0.5)
    fz = float(hp[:, 2].min())
    return cx, y0, y1, cz, fz


def soften_shoulders(ed: GLBEditor, x_scale: float = 0.87) -> None:
    """Gently refine male donor shoulder width on female/stylized characters."""
    prim = ed.d["meshes"][0]["primitives"][0]
    pos = ed.read_accessor(prim["attributes"]["POSITION"]).astype(np.float32)
    j = ed.read_accessor(prim["attributes"]["JOINTS_0"])[:, 0]
    bones = [ed.d["nodes"][ni]["name"] for ni in ed.d["skins"][0]["joints"]]
    cx = float(np.median(pos[j == bones.index("chest"), 0]))
    arm_ids = {bones.index(b) for b in ("chest", "clavicle_L", "clavicle_R", "arm_L", "arm_R", "elbow_L", "elbow_R", "wrist_L", "wrist_R") if b in bones}
    y_chest_lo = float(pos[j == bones.index("spine"), 1].max()) - 0.04
    y_chest_hi = float(pos[j == bones.index("neck"), 1].min()) + 0.03
    for i in range(len(pos)):
        if int(j[i]) in arm_ids and pos[i, 1] > y_chest_lo and pos[i, 1] < y_chest_hi + 0.08:
            t = np.clip((pos[i, 1] - y_chest_lo) / max(0.05, y_chest_hi - y_chest_lo), 0.0, 1.0)
            fac = 1.0 - (1.0 - x_scale) * float(t)
            pos[i, 0] = cx + (pos[i, 0] - cx) * fac
        elif int(j[i]) in arm_ids:
            # Follow slightly inward for lower arms so elbows never flare awkwardly
            pos[i, 0] = cx + (pos[i, 0] - cx) * (0.5 + 0.5 * x_scale)
    prim["attributes"]["POSITION"] = ed.add_accessor(pos, 5126, 34962)


def add_hair_bob(ed: GLBEditor, cx: float, y0: float, y1: float, cz: float, fz: float, color_hex: str) -> None:
    """Shoulder-length parted stylized bob hair for Aom (eyes/brows kept completely clear)."""
    mat = ed.add_material("Aom Hair Bob", tex_img=paint_fabric(128, color_hex, "#191513", 101), roughness=0.72)
    mb = MeshBuf()
    h = y1 - y0
    # Crown shell shifted up and back so forehead/eyes stay 100% open
    mb.add_sphere((cx, y0 + h * 0.84, cz + 0.042), (0.104, h * 0.28, 0.096), 14, 8)
    # Side locks draping cleanly against cheekbones to jaw/collar
    for sx in (-1, 1):
        for k in range(3):
            ox = sx * (0.084 + k * 0.006)
            oz = cz + 0.008 + k * 0.032
            pts = [
                (cx + ox * 0.90, y1 - 0.025, oz),
                (cx + ox * 1.03, y0 + h * 0.56, oz + 0.012),
                (cx + ox * 1.01, y0 + h * 0.16, oz + 0.020),
                (cx + ox * 0.92, y0 - 0.045, oz + 0.018),
            ]
            mb.add_tube(pts, [0.026, 0.030, 0.026, 0.014], sides=6)
    # Back curtain of hair
    for bi in range(-2, 3):
        bx = cx + bi * 0.036
        pts = [
            (bx, y1 - 0.025, cz + 0.065),
            (cx + bi * 0.040, y0 + h * 0.52, cz + 0.105),
            (cx + bi * 0.042, y0 + h * 0.10, cz + 0.108),
            (cx + bi * 0.038, y0 - 0.06, cz + 0.088),
        ]
        mb.add_tube(pts, [0.030, 0.035, 0.032, 0.016], sides=6)
    # Short high side-swept bangs strictly above brows
    for off in (-0.056, -0.020, 0.028, 0.060):
        pts = [
            (cx + off * 0.6, y1 + 0.005, cz + 0.01),
            (cx + off, y1 - 0.022, fz + 0.036),
            (cx + off * 1.12, y1 - 0.044, fz + 0.030),
        ]
        mb.add_tube(pts, [0.020, 0.017, 0.008], sides=5)
    ed.add_skinned_buf(0, mb, mat, "head")


def add_hair_ponytail(ed: GLBEditor, cx: float, y0: float, y1: float, cz: float, fz: float, color_hex: str) -> None:
    """High ponytail with oxide cloth tie + high side-swept bangs for Khim."""
    mat = ed.add_material("Khim Hair", tex_img=paint_fabric(128, color_hex, "#141114", 102), roughness=0.72)
    tie_mat = ed.add_material("Khim Hair Tie", tex_img=paint_fabric(64, OXIDE, BRASS, 103), roughness=0.82)
    mb = MeshBuf()
    h = y1 - y0
    mb.add_sphere((cx, y0 + h * 0.84, cz + 0.042), (0.101, h * 0.28, 0.095), 14, 8)
    for sx in (-1, 1):
        pts = [(cx + sx * 0.086, y0 + h * 0.66, cz + 0.015), (cx + sx * 0.096, y0 + h * 0.62, cz + 0.055), (cx + sx * 0.024, y0 + h * 0.74, cz + 0.112)]
        mb.add_tube(pts, [0.020, 0.022, 0.018], sides=6)
    for off in (-0.056, -0.022, 0.030, 0.060):
        mb.add_tube([(cx + off * 0.6, y1 + 0.004, cz + 0.01), (cx + off, y1 - 0.022, fz + 0.038), (cx + off * 1.12, y1 - 0.042, fz + 0.034)], [0.018, 0.015, 0.007], sides=5)
    tail = [
        (cx, y0 + h * 0.73, cz + 0.118),
        (cx + 0.010, y0 + h * 0.68, cz + 0.175),
        (cx + 0.018, y0 + h * 0.42, cz + 0.195),
        (cx + 0.016, y0 + h * 0.08, cz + 0.172),
        (cx + 0.012, y0 - 0.12, cz + 0.145),
    ]
    mb.add_tube(tail, [0.028, 0.040, 0.036, 0.024, 0.009], sides=7)
    ed.add_skinned_buf(0, mb, mat, "head")
    tie = MeshBuf()
    tie.add_sphere((cx, y0 + h * 0.73, cz + 0.128), (0.036, 0.026, 0.030), 10, 6)
    ed.add_skinned_buf(0, tie, tie_mat, "head")


def add_hair_short_styled(ed: GLBEditor, cx: float, y0: float, y1: float, cz: float, fz: float, color_hex: str, headband: str | None = None, windswept: bool = False, crown_spikes: bool = True) -> None:
    """Sculpted comic-noir angular short hair sitting cleanly above brows."""
    mat = ed.add_material("Stylized Short Hair", tex_img=paint_fabric(128, color_hex, "#0d1416", 104), roughness=0.72)
    mb = MeshBuf()
    h = y1 - y0
    dome_y = y0 + h * (0.85 if crown_spikes else 0.79)
    dome_ry = h * (0.27 if crown_spikes else 0.21)
    mb.add_sphere((cx, dome_y, cz + 0.044), (0.104 if not crown_spikes else 0.106, dome_ry, 0.096 if not crown_spikes else 0.098), 10, 7)
    lean = 0.022 if windswept else 0.008
    for i, off in enumerate((-0.068, -0.036, -0.002, 0.032, 0.066)):
        mb.add_tube(
            [
                (cx + off * 0.68, y1 + (0.010 if crown_spikes else -0.002), cz + 0.01),
                (cx + off + lean, y1 - 0.016 - (i % 2) * 0.008, fz + 0.042),
                (cx + off + lean * 1.7, y1 - 0.042 - (i % 2) * 0.008, fz + 0.034),
            ],
            [0.026, 0.022, 0.007],
            sides=4,
        )
    if crown_spikes:
        # Angular crown spikes for bold comic silhouette (omitted under ngob hat)
        for sx in (-1, 1):
            mb.add_tube(
                [
                    (cx + sx * 0.042, y1 + 0.004, cz + 0.05),
                    (cx + sx * 0.072, y1 + 0.036, cz + 0.07),
                    (cx + sx * 0.096, y1 + 0.048, cz + 0.09),
                ],
                [0.024, 0.016, 0.006],
                sides=4,
            )
    ed.add_skinned_buf(0, mb, mat, "head")
    if headband:
        hb_mat = ed.add_material("Cloth Headband", tex_img=paint_fabric(64, headband, BRASS, 105), roughness=0.84)
        hb = MeshBuf()
        hb.add_lathe(
            [(0.105, y0 + h * 0.77), (0.110, y0 + h * 0.82), (0.105, y0 + h * 0.86)],
            center=(cx, 0.0, cz + 0.008),
            sides=12,
        )
        for sx in (-1, 1):
            hb.add_tube([(cx + sx * 0.01, y0 + h * 0.80, cz + 0.11), (cx + sx * 0.042, y0 + h * 0.54, cz + 0.142)], [0.014, 0.008], sides=4)
        ed.add_skinned_buf(0, hb, hb_mat, "head")


def add_hair_bun(ed: GLBEditor, cx: float, y0: float, y1: float, cz: float, fz: float, color_hex: str) -> None:
    """Neat low Thai hair bun with brass hairpin for Villager C (forehead completely clear)."""
    mat = ed.add_material("Bun Hair", tex_img=paint_fabric(128, color_hex, "#141416", 106), roughness=0.72)
    pin_mat = ed.add_material("Wood Hairpin", base_color=(*hex_lin(BRASS), 1.0), roughness=0.45, metallic=0.55)
    mb = MeshBuf()
    h = y1 - y0
    mb.add_sphere((cx, y0 + h * 0.85, cz + 0.046), (0.098, h * 0.25, 0.090), 12, 8)
    mb.add_sphere((cx, y0 + h * 0.44, cz + 0.132), (0.056, 0.050, 0.048), 10, 8)
    ed.add_skinned_buf(0, mb, mat, "head")
    pin = MeshBuf()
    pin.add_tube([(cx - 0.088, y0 + h * 0.42, cz + 0.136), (cx + 0.088, y0 + h * 0.48, cz + 0.128)], [0.004, 0.007], sides=5)
    ed.add_skinned_buf(0, pin, pin_mat, "head")


def add_ngob_hat(ed: GLBEditor, cx: float, y0: float, y1: float, cz: float) -> None:
    """Authentic woven bamboo Thai farmer hat (ngob) rigged to head."""
    hat_tex = paint_bamboo_weave(256, "#9e8150", "#554126", 44)
    mat = ed.add_material("Ngob Bamboo Hat", tex_img=hat_tex, roughness=0.84)
    cord_mat = ed.add_material("Hat Chin Cord", base_color=(*hex_lin(INK), 1.0), roughness=0.9)
    mb = MeshBuf()
    y_top = y1 + 0.105
    profile = [(0.006, y_top), (0.08, y_top - 0.03), (0.15, y_top - 0.075), (0.245, y_top - 0.115), (0.248, y_top - 0.126), (0.145, y_top - 0.092), (0.08, y_top - 0.05), (0.006, y_top - 0.015)]
    mb.add_lathe(profile, center=(cx, 0.0, cz + 0.008), sides=20)
    ed.add_skinned_buf(0, mb, mat, "head")
    cord = MeshBuf()
    cord.add_tube([(cx - 0.085, y1 - 0.02, cz + 0.01), (cx - 0.068, y0 + 0.03, cz - 0.02), (cx, y0 - 0.01, cz - 0.045), (cx + 0.068, y0 + 0.03, cz - 0.02), (cx + 0.085, y1 - 0.02, cz + 0.01)], 0.0045, sides=4)
    ed.add_skinned_buf(0, cord, cord_mat, "head")


def add_belt_gear(ed: GLBEditor, kind: str) -> None:
    """Add silhouette-defining gear rigged to pelvis/chest."""
    prim = ed.d["meshes"][0]["primitives"][0]
    pos = ed.read_accessor(prim["attributes"]["POSITION"])
    j = ed.read_accessor(prim["attributes"]["JOINTS_0"])[:, 0]
    pp = pos[j == ed.bone_index("pelvis")]
    cp = pos[j == ed.bone_index("chest")]
    py = float(pp[:, 1].mean() + 0.04)
    px_max = float(pp[:, 0].max())
    px_min = float(pp[:, 0].min())
    pz_mid = float(pp[:, 2].mean())
    cx = float(cp[:, 0].mean())
    cy = float(cp[:, 1].mean())
    cz = float(cp[:, 2].mean())

    if kind == "ton_recorder":
        mat = ed.add_material("Recorder Pouch", tex_img=paint_fabric(128, "#3a2c22", BRASS, 201), roughness=0.78)
        mb = MeshBuf()
        mb.add_box((px_max + 0.028, py - 0.02, pz_mid - 0.02), (0.065, 0.11, 0.095))
        ed.add_skinned_buf(0, mb, mat, "pelvis")
    elif kind == "khim_bell":
        bmat = ed.add_material("Clinic Brass Bell", base_color=(*hex_lin(BRASS), 1.0), roughness=0.32, metallic=0.82)
        pmat = ed.add_material("Medic Pouch", tex_img=paint_fabric(128, OXIDE, IVORY, 202), roughness=0.85)
        bmb = MeshBuf()
        bmb.add_lathe([(0.008, 0.0), (0.028, -0.02), (0.036, -0.055), (0.042, -0.065)], center=(px_min - 0.03, py + 0.02, pz_mid - 0.04), sides=12)
        ed.add_skinned_buf(0, bmb, bmat, "pelvis")
        pmb = MeshBuf()
        pmb.add_box((px_max + 0.025, py - 0.01, pz_mid - 0.01), (0.06, 0.10, 0.09))
        ed.add_skinned_buf(0, pmb, pmat, "pelvis")
    elif kind == "aom_satchel":
        smat = ed.add_material("Aom Satchel", tex_img=paint_fabric(128, "#6f5338", PAPER, 203), roughness=0.88)
        mb = MeshBuf()
        mb.add_box((px_max + 0.03, py - 0.06, pz_mid + 0.03), (0.075, 0.16, 0.14))
        ed.add_skinned_buf(0, mb, smat, "pelvis")
    elif kind == "ek_toolbelt":
        bmat = ed.add_material("Ek Toolbelt", tex_img=paint_fabric(128, "#473527", BRASS, 204), roughness=0.80)
        wmat = ed.add_material("Steel Wrench", base_color=(0.45, 0.48, 0.50, 1.0), roughness=0.38, metallic=0.78)
        mb = MeshBuf()
        mb.add_box((px_max + 0.032, py - 0.01, pz_mid - 0.01), (0.07, 0.12, 0.11))
        mb.add_box((px_min - 0.028, py - 0.02, pz_mid + 0.02), (0.055, 0.11, 0.09))
        ed.add_skinned_buf(0, mb, bmat, "pelvis")
        wmb = MeshBuf()
        wmb.add_tube([(px_min - 0.035, py + 0.06, pz_mid + 0.02), (px_min - 0.035, py - 0.08, pz_mid + 0.02)], 0.010, sides=6)
        ed.add_skinned_buf(0, wmb, wmat, "pelvis")
    elif kind == "pha_khao_ma":
        pmat = ed.add_material("Pha Khao Ma Cloth", tex_img=paint_fabric(128, RUST, PAPER, 205, plaid=True), roughness=0.88)
        mb = MeshBuf()
        mb.add_ribbon_grid(4, 8, lambda u, v: (
            cx - 0.10 + (u - 0.5) * 0.085 + v * 0.15,
            cy + 0.11 - v * 0.25,
            cz - 0.095 - 0.022 * math.sin(v * math.pi),
        ))
        ed.add_skinned_buf(0, mb, pmat, "chest")
    elif kind == "shawl":
        smat = ed.add_material("Woven Shawl", tex_img=paint_fabric(128, "#7e5d3b", PAPER, 206, plaid=True), roughness=0.90)
        mb = MeshBuf()
        mb.add_lathe([(0.125, cy + 0.065), (0.145, cy + 0.095), (0.095, cy + 0.120)], center=(cx, 0.0, cz + 0.01), sides=14)
        ed.add_skinned_buf(0, mb, smat, "chest")
    elif kind == "fon_headset":
        # Radio operator headset resting around Fon's collar + handheld transceiver at waist
        band_m = ed.add_material("Headset Band", base_color=(*hex_lin(INK), 1.0), roughness=0.55, metallic=0.25)
        cup_m = ed.add_material("Headset Cups", base_color=(*hex_lin(OXIDE), 1.0), roughness=0.45, metallic=0.15)
        ant_m = ed.add_material("Radio Metal", base_color=(*hex_lin(BRASS), 1.0), roughness=0.38, metallic=0.72)
        hmb = MeshBuf()
        hmb.add_tube([(cx - 0.088, cy + 0.135, cz - 0.055), (cx - 0.095, cy + 0.115, cz + 0.065), (cx, cy + 0.105, cz + 0.105), (cx + 0.095, cy + 0.115, cz + 0.065), (cx + 0.088, cy + 0.135, cz - 0.055)], 0.012, sides=6)
        ed.add_skinned_buf(0, hmb, band_m, "chest")
        cmb = MeshBuf()
        for sx in (-1.0, 1.0):
            cmb.add_sphere((cx + sx * 0.084, cy + 0.132, cz - 0.068), (0.030, 0.040, 0.042), 10, 7)
        ed.add_skinned_buf(0, cmb, cup_m, "chest")
        rmb = MeshBuf()
        rmb.add_box((px_max + 0.030, py + 0.01, pz_mid - 0.02), (0.055, 0.13, 0.042))
        ed.add_skinned_buf(0, rmb, band_m, "pelvis")
        amb = MeshBuf()
        amb.add_tube([(px_max + 0.038, py + 0.07, pz_mid - 0.02), (px_max + 0.042, py + 0.21, pz_mid - 0.02)], [0.006, 0.003], sides=5)
        ed.add_skinned_buf(0, amb, ant_m, "pelvis")


def rebuild_all() -> None:
    specs = {
        "player": {
            "atlas": build_standard_atlas(
                face_kwargs=dict(skin_hex="#c6916d", shadow_hex="#86563d", hair_hex="#1c2224", lip_hex="#8c4e46", brow_w=13, eye_h=22),
                skin_hex="#c6916d", hair_hex="#1c2224", shirt_hex="#294f52", shirt_stripe="#1f3b3e",
                pants_hex="#263137", trim_hex="#dfd1b2", shoe_hex="#3a281d", strap_hex="#7d5b3b", accent_hex=OXIDE, seed=10,
            ),
            "hair": ("short", "#1c2224", None, True),
            "gear": "ton_recorder",
            "shoulder": None,
        },
        "party_aom": {
            "atlas": build_standard_atlas(
                face_kwargs=dict(skin_hex="#cfa07c", shadow_hex="#92644a", hair_hex="#261f1d", lip_hex="#a05650", brow_w=10, eye_h=25, feminine=True),
                skin_hex="#cfa07c", hair_hex="#261f1d", shirt_hex="#475e49", shirt_stripe="#344636",
                pants_hex="#2c3533", trim_hex="#e2d4b4", shoe_hex="#3e2d22", strap_hex="#876644", accent_hex=BRASS, seed=20,
            ),
            "hair": ("bob", "#261f1d", None, False),
            "gear": "aom_satchel",
            "shoulder": 0.85,
        },
        "party_khim": {
            "atlas": build_standard_atlas(
                face_kwargs=dict(skin_hex="#d1a180", shadow_hex="#946249", hair_hex="#1d1a1f", lip_hex="#9e524f", brow_w=10, eye_h=25, feminine=True),
                skin_hex="#d1a180", hair_hex="#1d1a1f", shirt_hex="#5d3343", shirt_stripe="#462432",
                pants_hex="#2c333c", trim_hex="#e5d7ba", shoe_hex="#3a2a24", strap_hex="#7c5540", accent_hex=OXIDE, seed=30,
            ),
            "hair": ("ponytail", "#1d1a1f", None, False),
            "gear": "khim_bell",
            "shoulder": 0.84,
        },
        "party_ek": {
            "atlas": build_standard_atlas(
                face_kwargs=dict(skin_hex="#ba8360", shadow_hex="#7a4c34", hair_hex="#1b1c1f", lip_hex="#82463d", brow_w=15, eye_h=21, stubble=True),
                skin_hex="#ba8360", hair_hex="#1b1c1f", shirt_hex="#2d4456", shirt_stripe="#213342",
                pants_hex="#3e4738", trim_hex="#d4b986", shoe_hex="#35251a", strap_hex="#765336", accent_hex=BRASS, seed=40,
            ),
            "hair": ("short", "#1b1c1f", OXIDE, False),
            "gear": "ek_toolbelt",
            "shoulder": 0.91,
        },
        "villager_a": {
            "atlas": build_standard_atlas(
                face_kwargs=dict(skin_hex="#bd8762", shadow_hex="#7d4f35", hair_hex="#1d1d1f", lip_hex="#864b42", brow_w=14, eye_h=21, stubble=True),
                skin_hex="#bd8762", hair_hex="#1d1d1f", shirt_hex="#7a3e30", shirt_stripe="#592b21",
                pants_hex="#2b333a", trim_hex="#d8c39b", shoe_hex="#36261d", strap_hex="#6f5336", accent_hex=BRASS, seed=50,
            ),
            "hair": ("short", "#1d1d1f", None, False),
            "gear": "pha_khao_ma",
            "shoulder": None,
        },
        "villager_b": {
            "atlas": build_standard_atlas(
                face_kwargs=dict(skin_hex="#c38e6a", shadow_hex="#825339", hair_hex="#262728", lip_hex="#894e45", brow_w=12, eye_h=21, elder=True),
                skin_hex="#c38e6a", hair_hex="#262728", shirt_hex="#8c6d3e", shirt_stripe="#6c512a",
                pants_hex="#26333d", trim_hex="#e0cba0", shoe_hex="#3b2b20", strap_hex="#6b5134", accent_hex=TEAL, seed=60,
            ),
            "hair": ("ngob", "#262728", None, False),
            "gear": None,
            "shoulder": None,
        },
        "villager_c": {
            "atlas": build_standard_atlas(
                face_kwargs=dict(skin_hex="#cca07c", shadow_hex="#8c5f47", hair_hex="#221e1d", lip_hex="#9c5550", brow_w=10, eye_h=24, feminine=True),
                skin_hex="#cca07c", hair_hex="#221e1d", shirt_hex="#3b5446", shirt_stripe="#2a3e33",
                pants_hex="#342c33", trim_hex="#dfd0b0", shoe_hex="#3d2c22", strap_hex="#82603d", accent_hex=OXIDE, seed=70,
            ),
            "hair": ("bun", "#221e1d", None, False),
            "gear": "shawl",
            "shoulder": 0.86,
        },
        "npc_fon": {
            "donor": "assets/models/characters/player.glb",
            "atlas": build_standard_atlas(
                face_kwargs=dict(skin_hex="#d6a988", shadow_hex="#9c6c50", hair_hex="#1b181b", lip_hex="#aa5654", brow_w=9, eye_h=25, feminine=True),
                skin_hex="#d6a988", hair_hex="#1b181b", shirt_hex="#466873", shirt_stripe="#314b54",
                pants_hex="#263038", trim_hex="#eadec2", shoe_hex="#36261d", strap_hex="#7d5940", accent_hex=OXIDE, seed=90,
            ),
            "hair": ("bob", "#1b181b", None, False),
            "gear": "fon_headset",
            "shoulder": 0.82,
        },
    }

    # 1. Mali (untouched geometry/rig for gesture & framing tests!)
    mali_ed = GLBEditor("assets/models/characters/mali.glb")
    mali_ed.replace_image(0, build_mali_atlas(), fmt="PNG")
    mali_ed.save(CHAR_DIR / "mali.glb")
    print("rebuilt mali.glb (rig & gesture geometry untouched)")

    # 2. Rest of cast
    for name, cfg in specs.items():
        rel = cfg.get("donor", f"assets/models/characters/{name}.glb")
        ed = GLBEditor(rel)
        ed.replace_image(0, cfg["atlas"], fmt="PNG")
        if cfg["shoulder"] is not None:
            soften_shoulders(ed, cfg["shoulder"])
        cx, y0, y1, cz, fz = head_metrics(ed)
        hkind, hcol, hband, hwind = cfg["hair"]
        if hkind == "bob":
            add_hair_bob(ed, cx, y0, y1, cz, fz, hcol)
        elif hkind == "ponytail":
            add_hair_ponytail(ed, cx, y0, y1, cz, fz, hcol)
        elif hkind == "short":
            add_hair_short_styled(ed, cx, y0, y1, cz, fz, hcol, hband, hwind)
        elif hkind == "ngob":
            add_hair_short_styled(ed, cx, y0, y1, cz, fz, hcol, None, False, crown_spikes=False)
            add_ngob_hat(ed, cx, y0, y1, cz)
        elif hkind == "bun":
            add_hair_bun(ed, cx, y0, y1, cz, fz, hcol)
        if cfg["gear"] is not None:
            add_belt_gear(ed, cfg["gear"])
        ed.save(CHAR_DIR / f"{name}.glb")
        print(f"rebuilt {name}.glb (hair={hkind}, gear={cfg['gear']})")

    # 3. 5 male villager cloth atlases + 3 feminine cloth atlases (no male faces on women!)
    CLOTH_DIR.mkdir(parents=True, exist_ok=True)
    cloth_palettes = {
        "indigo": ("#2c4154", "#1d2c3a", "#26313a", OXIDE, 81),
        "ochre": ("#94713e", "#6e5128", "#35332d", TEAL, 82),
        "olive": ("#4d5c42", "#35402d", "#2c312e", BRASS, 83),
        "plum": ("#5c3d4b", "#412a35", "#2d2a33", PAPER, 84),
        "rust": ("#854330", "#612e20", "#2f2c2b", IVORY, 85),
    }
    for key, (sh, st, pa, ac, sd) in cloth_palettes.items():
        atlas = build_standard_atlas(
            face_kwargs=dict(skin_hex="#c4906b", shadow_hex="#84563c", hair_hex="#1f2124", lip_hex="#8b4f46", brow_w=12, eye_h=22),
            skin_hex="#c4906b", hair_hex="#1f2124", shirt_hex=sh, shirt_stripe=st,
            pants_hex=pa, trim_hex="#dfd1b2", shoe_hex="#3a291f", strap_hex="#73563a", accent_hex=ac, seed=sd,
        )
        atlas.save(CLOTH_DIR / f"{key}.png", optimize=True)
        print(f"rebuilt cloth/{key}.png")
    fem_palettes = {
        "f_plum": ("#6b3d4f", "#4c2938", "#312833", PAPER, 91),
        "f_olive": ("#4f664b", "#374934", "#2c312e", BRASS, 92),
        "f_ochre": ("#a67a45", "#7a582e", "#35302a", OXIDE, 93),
    }
    for key, (sh, st, pa, ac, sd) in fem_palettes.items():
        atlas = build_standard_atlas(
            face_kwargs=dict(skin_hex="#d1a280", shadow_hex="#926348", hair_hex="#201a1b", lip_hex="#a55752", brow_w=9, eye_h=25, feminine=True),
            skin_hex="#d1a280", hair_hex="#201a1b", shirt_hex=sh, shirt_stripe=st,
            pants_hex=pa, trim_hex="#e6d7ba", shoe_hex="#3c2b22", strap_hex="#825f40", accent_hex=ac, seed=sd,
        )
        atlas.save(CLOTH_DIR / f"{key}.png", optimize=True)
        print(f"rebuilt cloth/{key}.png")


if __name__ == "__main__":
    rebuild_all()
