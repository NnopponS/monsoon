"""Phase 6 — Build chunky retro-modern POSTAL: Brain Damaged-style Thai Flood Noir
map detail props, glowing neon Thai signs, and hero first-person weapons/arm in Blender 4.0.2.

Run headless via:
  blender -b --python-exit-code 1 -P tools/blender_unify/build_pbd_map_props.py

Outputs cohesive GLBs under assets/models/props/ and editable .blend masters under
art/blender_unified/pbd_props/. Never touches protected paths (assets/models/weapons/*,
assets/ch1_player_hands/*, assets/ch1_p00/*, assets/ch1_mali/*, assets/ch1_gate/*).
"""
from __future__ import annotations

import json
import math
import subprocess
import tempfile
from pathlib import Path

import bpy
import bmesh
import numpy as np
from mathutils import Euler, Matrix, Vector

REPO_ROOT = Path(__file__).resolve().parent.parent.parent
PROPS_DIR = REPO_ROOT / "assets/models/props"
BLEND_DIR = REPO_ROOT / "art/blender_unified/pbd_props"
FONT_DIR = REPO_ROOT / "assets/fonts"

# Helper script run via system Python 3 (which has Pillow + FreeType Thai shaping/fonts)
_PIL_HELPER = r'''
import json, math, sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFont

out_dir = Path(sys.argv[1])
font_dir = Path(sys.argv[2])

def load_font(size):
    for name in ("Norasi-Bold.ttf", "Waree.ttf", "Laksaman.ttf"):
        p = font_dir / name
        if p.exists():
            try:
                return ImageFont.truetype(str(p), size)
            except Exception:
                pass
    return ImageFont.load_default()

def draw_enamel_sign(fname, bg_hex, border_hex, title_th, sub_en, glow_hex, seed):
    W, H = 512, 256
    def hr(h):
        h = h.lstrip("#")
        return tuple(int(h[i:i+2], 16) for i in (0, 2, 4))
    rng = np.random.default_rng(seed)
    bg = np.array(hr(bg_hex), dtype=np.float32)
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    grime = 0.90 + 0.16 * np.sin(xx * 0.04 + seed) * np.cos(yy * 0.05) + rng.normal(0, 0.04, (H, W))
    arr = np.clip(bg[None, None, :] * grime[:, :, None], 0, 255).astype(np.uint8)
    # Chipped rust edge band
    edge = np.minimum(np.minimum(xx, W - 1 - xx), np.minimum(yy, H - 1 - yy))
    rust_n = np.sin(xx * 0.11 + seed) * np.cos(yy * 0.13) + rng.uniform(-0.35, 0.35, (H, W))
    rmask = (edge < 14) & (rust_n > 0.10)
    arr[rmask] = np.array([128, 56, 36], dtype=np.uint8)
    im = Image.fromarray(arr, "RGB")
    dr = ImageDraw.Draw(im)
    bc = hr(border_hex)
    gc = hr(glow_hex)
    dr.rectangle((10, 10, W - 10, H - 10), outline=bc, width=8)
    dr.rectangle((22, 22, W - 22, H - 22), outline=gc, width=4)
    # Corner mounting bolts
    for bx, by in ((32, 32), (W - 32, 32), (32, H - 32), (W - 32, H - 32)):
        dr.ellipse((bx - 7, by - 7, bx + 7, by + 7), fill=(36, 40, 42), outline=(218, 220, 210), width=2)
    f_th = load_font(62)
    f_en = load_font(30)
    # Drop shadow + crisp vintage lettering
    tb = dr.textbbox((0, 0), title_th, font=f_th)
    tw, th = tb[2] - tb[0], tb[3] - tb[1]
    tx, ty = (W - tw) // 2, 54
    dr.text((tx + 4, ty + 4), title_th, font=f_th, fill=(24, 16, 16))
    dr.text((tx, ty), title_th, font=f_th, fill=(255, 240, 206))
    # Divider stripe
    dr.rectangle((56, 146, W - 56, 154), fill=gc)
    eb = dr.textbbox((0, 0), sub_en, font=f_en)
    ew = eb[2] - eb[0]
    ex, ey = (W - ew) // 2, 168
    dr.text((ex + 3, ey + 3), sub_en, font=f_en, fill=(18, 22, 24))
    dr.text((ex, ey), sub_en, font=f_en, fill=gc)
    im.save(out_dir / fname)

def draw_hazard_zinc(fname):
    W, H = 512, 512
    x = np.linspace(0, 1, W, dtype=np.float32)[None, :]
    y = np.linspace(0, 1, H, dtype=np.float32)[:, None]
    wave = np.sin(x * 16.0 * math.tau)
    shade = 0.72 + 0.40 * (wave * 0.5 + 0.5)
    base = np.array([186, 74, 54], dtype=np.float32)[None, None, :] * shade[:, :, None]
    rng = np.random.default_rng(104)
    # Rust patches + bright chipped ridge
    rn = np.sin(x * 14.0) * np.cos(y * 9.0) + rng.uniform(-0.3, 0.3, (H, W))
    base = np.where((rn > 0.65)[:, :, None], np.array([112, 62, 42])[None, None, :] * shade[:, :, None], base)
    # Diagonal hazard stripe band across bottom 32%
    stripe_zone = (y > 0.64) & (y < 0.88)
    diag = (((x * 10.0 + y * 5.0) % 1.0) < 0.5)
    yel = np.array([236, 186, 56], dtype=np.float32)[None, None, :] * shade[:, :, None]
    blk = np.array([40, 44, 48], dtype=np.float32)[None, None, :] * shade[:, :, None]
    haz = np.where(diag[:, :, None], yel, blk)
    # Scuff chipping on hazard band
    scuff = rng.uniform(0, 1, (H, W)) > 0.94
    haz = np.where(scuff[:, :, None], base, haz)
    base = np.where(stripe_zone[:, :, None], haz, base)
    im = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), "RGB")
    dr = ImageDraw.Draw(im)
    f = load_font(44)
    dr.text((76, 128), "FLOOD", font=f, fill=(246, 232, 198))
    dr.text((76, 182), "BARRIER", font=f, fill=(238, 194, 72))
    # Rivet row
    for rx in range(24, W, 64):
        for ry in (36, 316, 466):
            dr.ellipse((rx - 4, ry - 4, rx + 4, ry + 4), fill=(36, 40, 42))
            dr.point((rx - 1, ry - 1), fill=(230, 234, 228))
    im.save(out_dir / fname)

def draw_tarp_stripe(fname):
    W, H = 512, 512
    x = np.linspace(0, 1, W, dtype=np.float32)[None, :]
    y = np.linspace(0, 1, H, dtype=np.float32)[:, None]
    rng = np.random.default_rng(205)
    stripes = (np.floor(x * 8.0) % 3).astype(np.int32)
    c0 = np.array([196, 65, 46], dtype=np.float32)   # vivid oxide red
    c1 = np.array([235, 215, 174], dtype=np.float32) # warm cream
    c2 = np.array([38, 114, 112], dtype=np.float32)  # bold canal teal
    img = np.where((stripes == 0)[:, :, None], c0, np.where((stripes == 1)[:, :, None], c1, c2))
    fold = 0.86 + 0.24 * (np.sin(x * 16.0 * math.pi + np.sin(y * 6.0)) * 0.5 + 0.5)
    damp = 1.0 - 0.16 * np.clip((y - 0.72) / 0.28, 0.0, 1.0)
    noise = rng.normal(1.0, 0.03, (H, W, 1))
    img = np.clip(img * fold[:, :, None] * damp[:, :, None] * noise, 0, 255).astype(np.uint8)
    Image.fromarray(img, "RGB").save(out_dir / fname)

def draw_concrete_pole(fname):
    W, H = 256, 512
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    yn = yy / H
    rng = np.random.default_rng(301)
    base = np.array([148, 152, 144], dtype=np.float32)[None, None, :] * (0.90 + 0.16 * np.sin(xx * 0.09) + rng.normal(0, 0.04, (H, W)))[:, :, None]
    # Red & white flood-depth markings near lower quarter
    red_band = ((yn > 0.74) & (yn < 0.80)) | ((yn > 0.86) & (yn < 0.92))
    wht_band = (yn >= 0.80) & (yn <= 0.86)
    base = np.where(red_band[:, :, None], np.array([196, 62, 46])[None, None, :], base)
    base = np.where(wht_band[:, :, None], np.array([232, 224, 200])[None, None, :], base)
    moss = np.clip((yn - 0.88) / 0.12, 0.0, 1.0)
    base = base * (1.0 - 0.36 * moss[:, :, None]) + np.array([58, 92, 74])[None, None, :] * (0.36 * moss[:, :, None])
    Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), "RGB").save(out_dir / fname)

def draw_blue_drum(fname):
    W, H = 256, 256
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    yn = yy / H
    rng = np.random.default_rng(401)
    rib = 0.84 + 0.28 * (np.sin(yn * math.pi * 10.0) * 0.5 + 0.5)
    base = np.array([34, 122, 198], dtype=np.float32)[None, None, :] * rib[:, :, None]
    band = (yn > 0.44) & (yn < 0.56)
    base = np.where(band[:, :, None], np.array([232, 224, 196])[None, None, :] * rib[:, :, None], base)
    scuff = rng.uniform(0, 1, (H, W)) > 0.965
    base = np.where(scuff[:, :, None], np.array([148, 196, 232])[None, None, :], base)
    Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), "RGB").save(out_dir / fname)

def draw_oxide_drum(fname):
    W, H = 256, 256
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    yn = yy / H
    rng = np.random.default_rng(402)
    rib = 0.82 + 0.28 * (np.sin(yn * math.pi * 10.0) * 0.5 + 0.5)
    base = np.array([186, 68, 46], dtype=np.float32)[None, None, :] * rib[:, :, None]
    band = (yn > 0.42) & (yn < 0.58)
    base = np.where(band[:, :, None], np.array([236, 192, 68])[None, None, :] * rib[:, :, None], base)
    rust = (np.sin(xx * 0.08) * np.cos(yy * 0.07) + rng.uniform(-0.3, 0.3, (H, W))) > 0.65
    base = np.where(rust[:, :, None], np.array([96, 54, 38])[None, None, :], base)
    Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), "RGB").save(out_dir / fname)

def draw_sandbag(fname):
    W, H = 256, 256
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    weave = 0.90 + 0.14 * (((xx.astype(np.int32) // 4 + yy.astype(np.int32) // 4) % 2) * 2 - 1) * 0.4
    yn = yy / H
    base = np.array([168, 142, 102], dtype=np.float32)[None, None, :] * weave[:, :, None]
    damp = np.clip((yn - 0.62) / 0.38, 0.0, 1.0)
    base = base * (1.0 - 0.35 * damp[:, :, None]) + np.array([72, 64, 48])[None, None, :] * (0.35 * damp[:, :, None])
    im = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), "RGB")
    dr = ImageDraw.Draw(im)
    for sx in range(8, W, 16):
        dr.line([(sx, 20), (sx + 8, 20)], fill=(96, 76, 50), width=3)
    im.save(out_dir / fname)

def draw_boulder(fname):
    W, H = 256, 256
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    yn, xn = yy / H, xx / W
    rng = np.random.default_rng(501)
    n = 0.5 * np.sin(xn * math.pi * 6.0) * np.cos(yn * math.pi * 5.0) + 0.5 * rng.normal(0.0, 0.18, (H, W))
    stone = np.array([118, 128, 126], dtype=np.float32)[None, None, :] * (0.90 + 0.24 * n[:, :, None])
    moss = np.clip((0.55 - yn + n * 0.2) * 2.2, 0.0, 0.72)
    base = stone * (1.0 - moss[:, :, None]) + np.array([62, 106, 76])[None, None, :] * moss[:, :, None]
    Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), "RGB").save(out_dir / fname)

def draw_pipe_metal(fname):
    W, H = 256, 256
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    yn, xn = yy / H, xx / W
    rng = np.random.default_rng(601)
    n = np.sin(yn * 26.0) * 0.06 + rng.normal(0.0, 0.05, (H, W))
    base = np.array([116, 134, 144], dtype=np.float32)[None, None, :] * (0.96 + n[:, :, None])
    # Chipped edge highlights & oil grime band
    grime = np.clip((np.sin(yn * 9.0 + xn * 4.0) - 0.55) * 2.0, 0.0, 0.5)
    base = base * (1.0 - grime[:, :, None]) + np.array([78, 56, 42])[None, None, :] * grime[:, :, None]
    hi = rng.uniform(0, 1, (H, W)) > 0.96
    base = np.where(hi[:, :, None], np.array([218, 228, 232])[None, None, :], base)
    Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), "RGB").save(out_dir / fname)

def draw_blade_steel(fname):
    W, H = 256, 256
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    yn, xn = yy / H, xx / W
    rng = np.random.default_rng(602)
    base = np.array([172, 188, 198], dtype=np.float32)[None, None, :] * (0.86 + 0.22 * (1.0 - xn[:, :, None]) + rng.normal(0, 0.03, (H, W, 1)))
    # Razor edge polish on left strip
    edge = xn < 0.16
    base[np.broadcast_to(edge, (H, W))] = np.array([232, 240, 244], dtype=np.float32)
    im = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), "RGB")
    dr = ImageDraw.Draw(im)
    # Subtle glowing Thai yant-inspired geometric etching along spine
    for ey in range(44, 210, 42):
        dr.polygon([(140, ey - 12), (168, ey), (140, ey + 12), (112, ey)], outline=(245, 190, 76), width=3)
        dr.ellipse((134, ey - 6, 146, ey + 6), fill=(112, 232, 244))
    im.save(out_dir / fname)

def draw_tape_grip(fname):
    W, H = 256, 256
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    yn, xn = yy / H, xx / W
    band = ((xn * 3.0 + yn * 8.0) % 1.0)
    col = np.array([194, 68, 46], dtype=np.float32)[None, None, :] * (0.84 + 0.28 * np.sin(band * math.pi))[:, :, None]
    seam = (band < 0.08) | (band > 0.92)
    col[seam] *= 0.45
    Image.fromarray(np.clip(col, 0, 255).astype(np.uint8), "RGB").save(out_dir / fname)

def draw_arm_skin(fname):
    W, H = 256, 256
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    yn, xn = yy / H, xx / W
    base = np.array([212, 158, 122], dtype=np.float32)
    sh = np.array([156, 102, 74], dtype=np.float32)
    hi = np.array([236, 192, 154], dtype=np.float32)
    t = np.clip(0.5 + 0.4 * np.sin(xn * math.pi * 2.0), 0.0, 1.0)
    img = sh[None, None, :] * (1.0 - t[:, :, None]) + base[None, None, :] * t[:, :, None]
    # Soft warm ridge highlight
    hmask = np.clip(1.0 - np.abs(xn - 0.35) * 4.0, 0.0, 1.0) * 0.45
    img = img * (1.0 - hmask[:, :, None]) + hi[None, None, :] * hmask[:, :, None]
    # Knuckle crease lines
    im = Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB")
    dr = ImageDraw.Draw(im)
    for ky in (86, 132, 178):
        dr.line([(60, ky), (190, ky)], fill=(122, 74, 52), width=3)
    im.save(out_dir / fname)

def draw_sleeve_teal(fname):
    W, H = 256, 256
    yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
    yn, xn = yy / H, xx / W
    fold = 0.84 + 0.28 * (np.sin(xn * math.pi * 8.0 + yn * 2.5) * 0.5 + 0.5)
    base = np.array([48, 108, 114], dtype=np.float32)[None, None, :] * fold[:, :, None]
    cuff = yn < 0.14
    base = np.where(cuff[:, :, None], np.array([68, 134, 138])[None, None, :] * fold[:, :, None], base)
    im = Image.fromarray(np.clip(base, 0, 255).astype(np.uint8), "RGB")
    dr = ImageDraw.Draw(im)
    for sx in range(6, W, 16):
        dr.line([(sx, 36), (sx + 9, 36)], fill=(214, 198, 164), width=3)
    im.save(out_dir / fname)

draw_enamel_sign("market_sign.png", "#8f241f", "#e8b658", "ตลาดคลองตาล", "KHLONG TAN MARKET", "#ffd66b", 11)
draw_enamel_sign("pier_sign.png", "#1b5862", "#f0b84e", "ท่าเรือคลองตาล", "PIER 04  •  BOATS", "#7ef2ff", 22)
draw_hazard_zinc("hazard_zinc.png")
draw_tarp_stripe("tarp_stripe.png")
draw_concrete_pole("concrete_pole.png")
draw_blue_drum("blue_drum.png")
draw_oxide_drum("oxide_drum.png")
draw_sandbag("sandbag_burlap.png")
draw_boulder("boulder_rock.png")
draw_pipe_metal("pipe_metal.png")
draw_blade_steel("blade_steel.png")
draw_tape_grip("tape_grip.png")
draw_arm_skin("arm_skin.png")
draw_sleeve_teal("sleeve_teal.png")
print("PIL_TEXTURES_OK")
'''


def _reset() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system = "METRIC"


def _load_tex_mat(
    name: str,
    tex_path: Path | None = None,
    base_rgba=(0.7, 0.7, 0.7, 1.0),
    roughness: float = 0.65,
    metallic: float = 0.0,
    emissive: tuple[float, float, float] | None = None,
    emission_strength: float = 2.0,
) -> bpy.types.Material:
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.42
    if tex_path is not None and tex_path.exists():
        img = bpy.data.images.load(str(tex_path), check_existing=True)
        img.pack()
        tex = nt.nodes.new("ShaderNodeTexImage")
        tex.image = img
        nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
        if emissive is not None and "Emission Color" in bsdf.inputs:
            nt.links.new(tex.outputs["Color"], bsdf.inputs["Emission Color"])
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    else:
        bsdf.inputs["Base Color"].default_value = base_rgba
        if emissive is not None and "Emission Color" in bsdf.inputs:
            bsdf.inputs["Emission Color"].default_value = (*emissive, 1.0)
            bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def _smart_uv(obj: bpy.types.Object, box_face: bool = False) -> None:
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    if box_face:
        bpy.ops.uv.cube_project(cube_size=2.0)
    else:
        bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")


def _new_obj(name: str, bm: bmesh.types.BMesh, mat: bpy.types.Material, smooth: bool = False, bevel_w: float = 0.0) -> bpy.types.Object:
    if bevel_w > 0.0:
        bmesh.ops.bevel(bm, geom=list(bm.edges), offset=bevel_w, segments=1, affect="EDGES", clamp_overlap=True)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    me = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(mat)
    if smooth:
        for p in obj.data.polygons:
            p.use_smooth = True
    _smart_uv(obj)
    return obj


def _bm_box(size_xyz, loc=(0, 0, 0), rot=(0, 0, 0)) -> bmesh.types.BMesh:
    bm = bmesh.new()
    m = Matrix.Translation(loc) @ Euler(rot, "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((*size_xyz, 1.0))
    bmesh.ops.create_cube(bm, size=1.0, matrix=m)
    return bm


def _bm_cyl(r1, r2, depth, segs=12, loc=(0, 0, 0), rot=(0, 0, 0)) -> bmesh.types.BMesh:
    bm = bmesh.new()
    m = Matrix.Translation(loc) @ Euler(rot, "XYZ").to_matrix().to_4x4()
    bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=segs, radius1=r1, radius2=r2, depth=depth, matrix=m)
    return bm


def _export(stem: str, out_glb: Path) -> None:
    BLEND_DIR.mkdir(parents=True, exist_ok=True)
    out_glb.parent.mkdir(parents=True, exist_ok=True)
    bpy.ops.wm.save_as_mainfile(filepath=str(BLEND_DIR / f"{stem}.blend"))
    bpy.ops.export_scene.gltf(
        filepath=str(out_glb),
        export_format="GLB",
        export_yup=True,
        export_apply=True,
        export_image_format="AUTO",
        export_materials="EXPORT",
    )
    print(f"[PBD PROP] {out_glb.name:30s} {out_glb.stat().st_size / 1024.0:6.1f} KB")


def _make_sign_face_obj(name: str, w: float, h: float, y_pos: float, face_mat: bpy.types.Material, flip_y: bool = False) -> bpy.types.Object:
    bm = bmesh.new()
    if not flip_y:
        verts = [
            bm.verts.new((-w * 0.5, y_pos, -h * 0.5)),
            bm.verts.new((w * 0.5, y_pos, -h * 0.5)),
            bm.verts.new((w * 0.5, y_pos, h * 0.5)),
            bm.verts.new((-w * 0.5, y_pos, h * 0.5)),
        ]
    else:
        verts = [
            bm.verts.new((w * 0.5, y_pos, -h * 0.5)),
            bm.verts.new((-w * 0.5, y_pos, -h * 0.5)),
            bm.verts.new((-w * 0.5, y_pos, h * 0.5)),
            bm.verts.new((w * 0.5, y_pos, h * 0.5)),
        ]
    f = bm.faces.new(verts)
    uv_layer = bm.loops.layers.uv.new("UVMap")
    uvs = [(0.0, 0.0), (1.0, 0.0), (1.0, 1.0), (0.0, 1.0)]
    for loop, uv in zip(f.loops, uvs):
        loop[uv_layer].uv = uv
    me = bpy.data.meshes.new(name + "_Mesh")
    bm.to_mesh(me)
    bm.free()
    obj = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(obj)
    obj.data.materials.append(face_mat)
    return obj


def build_neon_sign(stem: str, tex: Path, w: float, h: float, neon_rgb, trim_rgb, double_sided: bool = True) -> None:
    _reset()
    frame_m = _load_tex_mat("SignMetalFrame", base_rgba=(0.18, 0.22, 0.24, 1.0), roughness=0.45, metallic=0.65)
    face_m = _load_tex_mat("SignFaceGlow", tex_path=tex, roughness=0.35, emissive=(1.0, 0.85, 0.65), emission_strength=0.95)
    neon_m = _load_tex_mat("NeonTube", base_rgba=(*neon_rgb, 1.0), roughness=0.18, emissive=neon_rgb, emission_strength=2.6)
    trim_m = _load_tex_mat("AccentBulb", base_rgba=(*trim_rgb, 1.0), roughness=0.20, emissive=trim_rgb, emission_strength=2.1)

    _new_obj("SignBody", _bm_box((w + 0.18, 0.18, h + 0.18)), frame_m, bevel_w=0.025)
    _make_sign_face_obj("SignFront", w, h, -0.098, face_m, flip_y=False)
    if double_sided:
        _make_sign_face_obj("SignBack", w, h, 0.098, face_m, flip_y=True)

    # Chunky glowing neon border tubes flanking both sides (like reference BURGER sign!)
    bm_n = bmesh.new()
    for sx in (-1, 1):
        for sy in (-1, 1):
            bmesh.ops.create_cube(bm_n, size=1.0, matrix=Matrix.Translation((0.0, sy * 0.115, sx * (h * 0.5 + 0.045))) @ Matrix.Diagonal((w + 0.22, 0.045, 0.045, 1.0)))
            bmesh.ops.create_cube(bm_n, size=1.0, matrix=Matrix.Translation((sx * (w * 0.5 + 0.055), sy * 0.115, 0.0)) @ Matrix.Diagonal((0.045, 0.045, h + 0.12, 1.0)))
    _new_obj("NeonBorder", bm_n, neon_m, bevel_w=0.01)

    # Top glowing marquee bulbs + side mounting steel struts
    bm_b = bmesh.new()
    for i in range(7):
        bx = -w * 0.42 + (w * 0.84) * (i / 6.0)
        bmesh.ops.create_uvsphere(bm_b, u_segments=8, v_segments=6, radius=0.048, matrix=Matrix.Translation((bx, -0.10, h * 0.5 + 0.12)))
    _new_obj("MarqueeBulbs", bm_b, trim_m, smooth=True)

    bm_s = bmesh.new()
    for sx in (-w * 0.40, w * 0.40):
        bmesh.ops.create_cube(bm_s, size=1.0, matrix=Matrix.Translation((sx, 0.0, h * 0.5 + 0.34)) @ Matrix.Diagonal((0.08, 0.08, 0.58, 1.0)))
    _new_obj("SignBrackets", bm_s, frame_m)

    _export(stem, PROPS_DIR / f"{stem}.glb")


def build_utility_pole(tex: Path) -> None:
    _reset()
    pole_m = _load_tex_mat("ConcretePole", tex_path=tex, roughness=0.82)
    steel_m = _load_tex_mat("BracketSteel", base_rgba=(0.24, 0.29, 0.30, 1.0), roughness=0.48, metallic=0.65)
    ins_m = _load_tex_mat("InsulatorCeramic", base_rgba=(0.86, 0.88, 0.84, 1.0), roughness=0.25)
    lamp_m = _load_tex_mat("StreetLampGlow", base_rgba=(1.0, 0.82, 0.42, 1.0), roughness=0.18, emissive=(1.0, 0.72, 0.28), emission_strength=3.0)
    xfmr_m = _load_tex_mat("TransformerBox", base_rgba=(0.30, 0.38, 0.38, 1.0), roughness=0.58, metallic=0.45)

    # Slotted chunky Thai concrete utility pole (5.6m tall)
    _new_obj("PoleShaft", _bm_box((0.22, 0.24, 5.6), loc=(0, 0, 2.8)), pole_m, bevel_w=0.02)
    # Dual crossarms
    bm_ca = bmesh.new()
    for cz in (4.85, 5.32):
        bmesh.ops.create_cube(bm_ca, size=1.0, matrix=Matrix.Translation((0, 0, cz)) @ Matrix.Diagonal((1.75, 0.11, 0.11, 1.0)))
    # Curved gooseneck streetlamp arm sticking toward -Y (over road)
    bmesh.ops.create_cone(bm_ca, cap_ends=True, segments=8, radius1=0.036, radius2=0.028, depth=1.25,
                          matrix=Matrix.Translation((0, -0.58, 4.18)) @ Euler((math.radians(72), 0, 0), "XYZ").to_matrix().to_4x4())
    # Lamp hood
    bmesh.ops.create_cone(bm_ca, cap_ends=True, segments=10, radius1=0.26, radius2=0.09, depth=0.14,
                          matrix=Matrix.Translation((0, -1.16, 4.30)))
    _new_obj("PoleArms", bm_ca, steel_m)

    # Ceramic insulators along crossarms
    bm_in = bmesh.new()
    for cz in (4.97, 5.44):
        for ix in (-0.72, -0.26, 0.26, 0.72):
            bmesh.ops.create_cone(bm_in, cap_ends=True, segments=8, radius1=0.055, radius2=0.035, depth=0.14,
                                  matrix=Matrix.Translation((ix, 0, cz)))
    _new_obj("Insulators", bm_in, ins_m, smooth=True)

    # Transformer drum strapped at z=3.45
    _new_obj("Transformer", _bm_cyl(0.24, 0.24, 0.68, segs=12, loc=(0.30, 0.08, 3.45)), xfmr_m, smooth=True)
    # Warm glowing streetlamp bulb
    bm_l = bmesh.new()
    bmesh.ops.create_uvsphere(bm_l, u_segments=10, v_segments=8, radius=0.11, matrix=Matrix.Translation((0, -1.16, 4.21)))
    _new_obj("StreetLampBulb", bm_l, lamp_m, smooth=True)

    _export("pbd_utility_pole", PROPS_DIR / "pbd_utility_pole.glb")


def build_zinc_barricade(tex: Path) -> None:
    _reset()
    zinc_m = _load_tex_mat("HazardZinc", tex_path=tex, roughness=0.52, metallic=0.38)
    edge_m = _load_tex_mat("ZincEdge", base_rgba=(0.56, 0.24, 0.18, 1.0), roughness=0.56, metallic=0.45)
    wood_m = _load_tex_mat("BraceWood", base_rgba=(0.48, 0.31, 0.19, 1.0), roughness=0.82)

    _new_obj("ZincCore", _bm_box((2.4, 0.06, 1.28), loc=(0, 0, 0.72)), edge_m, bevel_w=0.01)
    front_p = _make_sign_face_obj("ZincFront", 2.38, 1.26, -0.042, zinc_m, flip_y=False)
    front_p.location.z = 0.72
    back_p = _make_sign_face_obj("ZincBack", 2.38, 1.26, 0.042, zinc_m, flip_y=True)
    back_p.location.z = 0.72

    bm_w = bmesh.new()
    for px in (-0.98, 0.0, 0.98):
        bmesh.ops.create_cube(bm_w, size=1.0, matrix=Matrix.Translation((px, 0.10, 0.74)) @ Matrix.Diagonal((0.11, 0.11, 1.48, 1.0)))
        bmesh.ops.create_cube(bm_w, size=1.0, matrix=Matrix.Translation((px, 0.38, 0.44)) @ Euler((0.46, 0, 0), "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((0.09, 0.09, 1.02, 1.0)))
    bmesh.ops.create_cube(bm_w, size=1.0, matrix=Matrix.Translation((0, 0.10, 1.18)) @ Matrix.Diagonal((2.50, 0.10, 0.09, 1.0)))
    bmesh.ops.create_cube(bm_w, size=1.0, matrix=Matrix.Translation((0, 0.10, 0.30)) @ Matrix.Diagonal((2.50, 0.10, 0.09, 1.0)))
    _new_obj("TimberBraces", bm_w, wood_m, bevel_w=0.01)

    _export("pbd_zinc_barricade", PROPS_DIR / "pbd_zinc_barricade.glb")


def build_sandbag_wall(tex: Path) -> None:
    _reset()
    bag_m = _load_tex_mat("BurlapSandbag", tex_path=tex, roughness=0.90)
    bm = bmesh.new()
    rows = [
        (0.13, (-0.72, -0.24, 0.24, 0.72), 0.0),
        (0.35, (-0.48, 0.0, 0.48), 0.05),
        (0.56, (-0.26, 0.26), -0.04),
    ]
    for rz, xs, rot_z in rows:
        for i, bx in enumerate(xs):
            by = 0.03 * math.sin(i * 2.3 + rz * 7.0)
            m = Matrix.Translation((bx, by, rz)) @ Euler((0.04 * math.cos(i), 0.05 * math.sin(i), rot_z + 0.06 * math.sin(i * 3)), "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((0.26, 0.16, 0.125, 1.0))
            bmesh.ops.create_uvsphere(bm, u_segments=10, v_segments=7, radius=1.0, matrix=m)
    _new_obj("Sandbags", bm, bag_m, smooth=True)
    _export("pbd_sandbag_wall", PROPS_DIR / "pbd_sandbag_wall.glb")


def build_water_drum(blue_tex: Path, ox_tex: Path) -> None:
    _reset()
    blue_m = _load_tex_mat("BluePlasticDrum", tex_path=blue_tex, roughness=0.42, metallic=0.05)
    ox_m = _load_tex_mat("OxideSteelDrum", tex_path=ox_tex, roughness=0.52, metallic=0.35)
    lid_m = _load_tex_mat("DrumLid", base_rgba=(0.14, 0.18, 0.22, 1.0), roughness=0.55)

    # Iconic Thai vivid cobalt-blue flood barrel + side oxide drum
    _new_obj("BlueBarrel", _bm_cyl(0.29, 0.29, 0.88, segs=14, loc=(-0.30, 0.0, 0.44)), blue_m, smooth=True)
    _new_obj("BlueLid", _bm_cyl(0.30, 0.30, 0.05, segs=14, loc=(-0.30, 0.0, 0.90)), lid_m, smooth=True)
    _new_obj("OxideBarrel", _bm_cyl(0.27, 0.27, 0.82, segs=14, loc=(0.30, 0.12, 0.41)), ox_m, smooth=True)
    _export("pbd_water_drum", PROPS_DIR / "pbd_water_drum.glb")


def build_market_tarp(tex: Path) -> None:
    _reset()
    tarp_m = _load_tex_mat("StripedMarketTarp", tex_path=tex, roughness=0.80)
    pole_m = _load_tex_mat("TarpBamboo", base_rgba=(0.56, 0.39, 0.23, 1.0), roughness=0.82)
    bulb_m = _load_tex_mat("FestoonBulb", base_rgba=(1.0, 0.85, 0.45, 1.0), roughness=0.20, emissive=(1.0, 0.72, 0.28), emission_strength=2.6)

    # Sloped striped canopy roof (no floor collision needed; open beneath)
    bm_t = _bm_box((3.2, 2.2, 0.055), loc=(0, 0, 2.55), rot=(0.24, 0, 0))
    _new_obj("TarpCanopy", bm_t, tarp_m)

    bm_p = bmesh.new()
    for sx in (-1.48, 1.48):
        for sy, h in ((-1.02, 2.34), (1.02, 2.86)):
            bmesh.ops.create_cone(bm_p, cap_ends=True, segments=8, radius1=0.045, radius2=0.038, depth=h,
                                  matrix=Matrix.Translation((sx, sy, h * 0.5)))
    _new_obj("TarpPoles", bm_p, pole_m)

    bm_b = bmesh.new()
    for i in range(5):
        bx = -1.2 + i * 0.6
        bmesh.ops.create_uvsphere(bm_b, u_segments=8, v_segments=6, radius=0.055, matrix=Matrix.Translation((bx, -0.95, 2.22)))
    _new_obj("TarpBulbs", bm_b, bulb_m, smooth=True)
    _export("pbd_market_tarp", PROPS_DIR / "pbd_market_tarp.glb")


def build_boulder_cluster(tex: Path) -> None:
    _reset()
    rock_m = _load_tex_mat("RiverBoulder", tex_path=tex, roughness=0.86)
    rng = np.random.default_rng(707)
    bm = bmesh.new()
    specs = [
        ((0.0, 0.0, 0.30), (0.65, 0.52, 0.42)),
        ((0.62, 0.18, 0.22), (0.44, 0.38, 0.30)),
        ((-0.55, -0.14, 0.18), (0.40, 0.34, 0.26)),
    ]
    for loc, sc in specs:
        ret = bmesh.ops.create_icosphere(bm, subdivisions=1, radius=1.0)
        for v in ret["verts"]:
            jit = float(rng.uniform(0.84, 1.18))
            v.co = Vector((v.co.x * sc[0] * jit + loc[0], v.co.y * sc[1] * jit + loc[1], max(-0.08, v.co.z * sc[2] * jit + loc[2])))
    _new_obj("EmbankmentBoulders", bm, rock_m, smooth=False)
    _export("pbd_boulder_cluster", PROPS_DIR / "pbd_boulder_cluster.glb")


def build_hero_club(metal_tex: Path, tape_tex: Path) -> None:
    """Chunky retro-FPS Heavy Thai Dockyard Flanged Pipe-Wrench (grip at origin, head along +Z)."""
    _reset()
    metal_m = _load_tex_mat("ForgedPipeMetal", tex_path=metal_tex, roughness=0.38, metallic=0.72)
    tape_m = _load_tex_mat("OxideTapeGrip", tex_path=tape_tex, roughness=0.82)
    brass_m = _load_tex_mat("BrassCollar", base_rgba=(0.86, 0.64, 0.24, 1.0), roughness=0.34, metallic=0.78)
    glow_m = _load_tex_mat("GaugeAmber", base_rgba=(1.0, 0.72, 0.22, 1.0), roughness=0.20, emissive=(1.0, 0.62, 0.14), emission_strength=2.4)

    # Taped athletic grip centered at (0,0,0) for perfect fp_melee_arm alignment
    _new_obj("PipeGrip", _bm_cyl(0.036, 0.034, 0.26, segs=12, loc=(0, 0, 0.0)), tape_m, smooth=True)
    # Pommel cap below grip
    _new_obj("PipePommel", _bm_cyl(0.044, 0.040, 0.045, segs=10, loc=(0, 0, -0.14)), brass_m, bevel_w=0.005)
    # Heavy iron shaft extending along +Z
    _new_obj("PipeShaft", _bm_cyl(0.028, 0.030, 0.44, segs=10, loc=(0, 0, 0.34)), metal_m, smooth=True)
    # Chunky bolted hex flange head + collar (flange faces +Y Blender -> -Z Godot forward)
    bm_h = bmesh.new()
    bmesh.ops.create_cone(bm_h, cap_ends=True, segments=6, radius1=0.088, radius2=0.088, depth=0.14, matrix=Matrix.Translation((0, 0, 0.56)))
    bmesh.ops.create_cone(bm_h, cap_ends=True, segments=6, radius1=0.068, radius2=0.068, depth=0.11,
                          matrix=Matrix.Translation((0, 0.08, 0.56)) @ Euler((math.pi * 0.5, 0, 0), "XYZ").to_matrix().to_4x4())
    for i in range(6):
        a = i * math.tau / 6.0
        bmesh.ops.create_cone(bm_h, cap_ends=True, segments=6, radius1=0.015, radius2=0.015, depth=0.03,
                              matrix=Matrix.Translation((math.cos(a) * 0.068, math.sin(a) * 0.068, 0.635)))
    _new_obj("PipeHead", bm_h, metal_m, bevel_w=0.006)
    # Brass pressure gauge ring with glowing amber dial facing left (-X) toward first-person camera
    _new_obj("GaugeHousing", _bm_cyl(0.042, 0.042, 0.035, segs=12, loc=(-0.055, 0.0, 0.30), rot=(0, math.pi * 0.5, 0)), brass_m, smooth=True)
    _new_obj("GaugeFace", _bm_cyl(0.030, 0.030, 0.040, segs=12, loc=(-0.058, 0.0, 0.30), rot=(0, math.pi * 0.5, 0)), glow_m, smooth=True)

    _export("club", PROPS_DIR / "club.glb")


def build_hero_knife(blade_tex: Path, tape_tex: Path) -> None:
    """Chunky retro-FPS Forged Thai E-To Utility Machete (grip at origin, blade along +Z, edge toward +Y/-Z Godot)."""
    _reset()
    blade_m = _load_tex_mat("EtoBladeSteel", tex_path=blade_tex, roughness=0.30, metallic=0.82)
    grip_m = _load_tex_mat("WrappedGrip", tex_path=tape_tex, roughness=0.82)
    brass_m = _load_tex_mat("BrassGuard", base_rgba=(0.88, 0.65, 0.25, 1.0), roughness=0.35, metallic=0.78)
    etch_m = _load_tex_mat("TalismanGlow", base_rgba=(0.45, 0.92, 0.96, 1.0), roughness=0.20, emissive=(0.40, 0.92, 0.98), emission_strength=1.8)

    _new_obj("KnifeGrip", _bm_box((0.038, 0.058, 0.20), loc=(0, 0, 0.0)), grip_m, bevel_w=0.008)
    _new_obj("KnifeGuard", _bm_box((0.054, 0.115, 0.032), loc=(0, 0.005, 0.11)), brass_m, bevel_w=0.005)
    # Sharp cutting edge faces +Y in Blender (-> -Z forward in Godot)
    bm = bmesh.new()
    prof = [
        (0.040, 0.125), (-0.045, 0.125),
        (-0.052, 0.30), (-0.072, 0.44), (-0.025, 0.56),
        (0.042, 0.47), (0.058, 0.30),
    ]
    front = [bm.verts.new((-0.011, py, pz)) for py, pz in prof]
    back = [bm.verts.new((0.011, py, pz)) for py, pz in prof]
    for i, (py, _) in enumerate(prof):
        if py > 0.02:
            front[i].co.x = -0.003
            back[i].co.x = 0.003
    bm.faces.new(front)
    bm.faces.new(list(reversed(back)))
    n = len(prof)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new([front[i], back[i], back[j], front[j]])
    _new_obj("EtoBlade", bm, blade_m, bevel_w=0.002)
    _new_obj("BladeRune", _bm_box((0.024, 0.016, 0.18), loc=(0, -0.012, 0.28)), etch_m)

    _export("knife", PROPS_DIR / "knife.glb")


def build_flashlight(metal_tex: Path, tape_tex: Path) -> None:
    """Chunky 2004 retro Thai chrome-and-oxide heavy field flashlight (grip at origin, lens toward +Y/+Z -> -Z/+Y Godot)."""
    _reset()
    body_m = _load_tex_mat("TorchMetal", tex_path=metal_tex, roughness=0.38, metallic=0.68)
    grip_m = _load_tex_mat("TorchOxideGrip", tex_path=tape_tex, roughness=0.78)
    lens_m = _load_tex_mat("TorchLensGlow", base_rgba=(1.0, 0.92, 0.68, 1.0), roughness=0.14, emissive=(1.0, 0.88, 0.56), emission_strength=3.6)

    # Rotate -78° around X so +Z cylinder aims toward +Y Blender (= forward -Z in Godot!)
    rot = (math.radians(-78), 0.0, 0.0)
    _new_obj("TorchGrip", _bm_cyl(0.036, 0.036, 0.24, segs=12, loc=(0, 0, 0), rot=rot), grip_m, smooth=True)
    _new_obj("TorchBezel", _bm_cyl(0.042, 0.068, 0.11, segs=12, loc=(0, 0.155, 0.032), rot=rot), body_m, smooth=True)
    _new_obj("TorchLens", _bm_cyl(0.056, 0.056, 0.025, segs=12, loc=(0, 0.208, 0.044), rot=rot), lens_m, smooth=True)
    _new_obj("TorchSwitch", _bm_box((0.024, 0.048, 0.022), loc=(0, 0.05, 0.044), rot=rot), body_m, bevel_w=0.004)
    _export("pbd_flashlight", PROPS_DIR / "pbd_flashlight.glb")


def build_fp_melee_arm(skin_tex: Path, sleeve_tex: Path, tape_tex: Path) -> None:
    """Chunky stylized sculpted right forearm & gripping hand centered at grip origin (0,0,0).
    Extends back-right-down (+X, -Y, -Z in Blender -> +X right, -Y down, +Z back toward shoulder in Godot).
    Never touches protected assets/ch1_player_hands/* or assets/models/weapons/*.
    """
    _reset()
    skin_m = _load_tex_mat("FpArmSkin", tex_path=skin_tex, roughness=0.68)
    sleeve_m = _load_tex_mat("FpArmSleeve", tex_path=sleeve_tex, roughness=0.84)
    tape_m = _load_tex_mat("FpWristTape", tex_path=tape_tex, roughness=0.82)

    arm_rot = (math.radians(62), math.radians(-32), 0.0)
    bm_h = bmesh.new()
    # Palm heel hugging +X side of handle
    bmesh.ops.create_cube(bm_h, size=1.0, matrix=Matrix.Translation((0.052, -0.012, -0.005)) @ Matrix.Diagonal((0.055, 0.095, 0.115, 1.0)))
    # 4 chunky curled fingers wrapping around +Y (forward knuckles) -> -X -> -Y
    for i, fz in enumerate((-0.038, -0.012, 0.014, 0.040)):
        bmesh.ops.create_cube(bm_h, size=1.0, matrix=Matrix.Translation((-0.012, 0.046, fz)) @ Matrix.Diagonal((0.088, 0.034, 0.023, 1.0)))
        bmesh.ops.create_cube(bm_h, size=1.0, matrix=Matrix.Translation((-0.046, 0.0, fz)) @ Matrix.Diagonal((0.026, 0.068, 0.022, 1.0)))
    # Chunky thumb braced across -Y side (toward player)
    bmesh.ops.create_cube(bm_h, size=1.0, matrix=Matrix.Translation((0.012, -0.048, 0.036)) @ Euler((0, 0.35, 0.25), "XYZ").to_matrix().to_4x4() @ Matrix.Diagonal((0.068, 0.032, 0.028, 1.0)))
    # Exposed lower wrist / forearm section extending toward (+X, -Y, -Z)
    bmesh.ops.create_cone(bm_h, cap_ends=True, segments=10, radius1=0.056, radius2=0.048, depth=0.22,
                          matrix=Matrix.Translation((0.12, -0.12, -0.06)) @ Euler(arm_rot, "XYZ").to_matrix().to_4x4())
    _new_obj("FpHand", bm_h, skin_m, smooth=True, bevel_w=0.008)

    bm_t = _bm_cyl(0.056, 0.054, 0.055, segs=12, loc=(0.085, -0.072, -0.035), rot=arm_rot)
    _new_obj("FpWristWrap", bm_t, tape_m, smooth=True)

    bm_s = _bm_cyl(0.084, 0.068, 0.38, segs=12, loc=(0.24, -0.28, -0.15), rot=arm_rot)
    _new_obj("FpSleeve", bm_s, sleeve_m, smooth=True)

    _export("fp_melee_arm", PROPS_DIR / "fp_melee_arm.glb")


def main() -> None:
    print(f"=== Blender {bpy.app.version_string} Phase 6 PBD Map Props & Weapons ===")
    with tempfile.TemporaryDirectory() as td:
        import shutil
        tdir = Path(td)
        py_bin = shutil.which("python3") or "/opt/pyenv/shims/python3"
        res = subprocess.check_output([py_bin, "-c", _PIL_HELPER, str(tdir), str(FONT_DIR)], text=True)
        print(res.strip())

        build_neon_sign("pbd_neon_sign_market", tdir / "market_sign.png", 3.6, 1.15, (1.0, 0.26, 0.18), (1.0, 0.78, 0.32), True)
        build_neon_sign("pbd_neon_sign_pier", tdir / "pier_sign.png", 2.8, 0.95, (0.28, 0.92, 1.0), (1.0, 0.68, 0.26), True)
        build_utility_pole(tdir / "concrete_pole.png")
        build_zinc_barricade(tdir / "hazard_zinc.png")
        build_sandbag_wall(tdir / "sandbag_burlap.png")
        build_water_drum(tdir / "blue_drum.png", tdir / "oxide_drum.png")
        build_market_tarp(tdir / "tarp_stripe.png")
        build_boulder_cluster(tdir / "boulder_rock.png")
        build_hero_club(tdir / "pipe_metal.png", tdir / "tape_grip.png")
        build_hero_knife(tdir / "blade_steel.png", tdir / "tape_grip.png")
        build_flashlight(tdir / "pipe_metal.png", tdir / "tape_grip.png")
        build_fp_melee_arm(tdir / "arm_skin.png", tdir / "sleeve_teal.png", tdir / "tape_grip.png")
    print("=== PBD MAP PROPS & WEAPONS COMPLETE ===")


if __name__ == "__main__":
    main()
