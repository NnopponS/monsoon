"""Phase 4A — Real Blender 4.0.2 sculpting & art-unification for all 9 spirits/ghosts.

Run headless via:
  blender -b --python-exit-code 1 -P tools/blender_unify/sculpt_ghosts_blender.py

Replaces all non-rigged ghost meshes (including third-party Belle and Chan/Stepsire)
with cohesive Stylized Hand-Painted 2004 Thai Flood Noir sculpts built with
bmesh + Subdivision Surface + smooth shading + procedural packed RGBA textures.
Blender Z-up, facing -Y exports via export_yup=True to Godot Y-up, facing +Z.
Saves editable .blend masters in art/blender_unified/ghosts/.
"""
from __future__ import annotations

import math
import os
from pathlib import Path

import bpy
import bmesh
import numpy as np
from mathutils import Euler, Matrix, Vector

REPO_ROOT = Path(__file__).resolve().parent.parent.parent
GHOST_DIR = REPO_ROOT / "assets/models/enemies/ghosts"
BLEND_DIR = REPO_ROOT / "art/blender_unified/ghosts"

# 2004 Thai Flood Noir palette (sRGB 0..1)
def hex_c(h: str, a: float = 1.0) -> tuple[float, float, float, float]:
    h = h.lstrip("#")
    return (int(h[0:2], 16) / 255.0, int(h[2:4], 16) / 255.0, int(h[4:6], 16) / 255.0, a)

INK = "#141f21"
CANAL = "#0e1819"
TEAL = "#316360"
OXIDE = "#9c4831"
BRASS = "#d79841"
PAPER = "#e0cba0"
IVORY = "#f5ecd4"
MIST = "#7ba8b0"
SKIN_SPIRIT = "#9db8bc"
HAIR_DARK = "#12171a"


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0


def _make_painted_image(
    name: str,
    base_hex: str,
    accent_hex: str | None = None,
    size: int = 256,
    hem_hex: str | None = None,
    weave: bool = False,
    seed: int = 1,
) -> bpy.types.Image:
    rng = np.random.default_rng(seed)
    base = np.array(hex_c(base_hex)[:3], dtype=np.float32)
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32) / float(size)

    # Soft painterly brush mottling + vertical damp water staining
    mottle = (
        0.5 * np.sin(xx * math.pi * 6.0 + seed) * np.cos(yy * math.pi * 4.0 + seed * 0.7)
        + 0.3 * np.sin((xx + yy) * math.pi * 10.0 + seed * 1.3)
        + 0.2 * rng.normal(0.0, 0.35, (size, size)).astype(np.float32)
    )
    img = np.empty((size, size, 4), dtype=np.float32)
    img[:, :, :3] = base[None, None, :] * (1.0 + 0.08 * mottle[:, :, None])
    img[:, :, 3] = 1.0

    # Damp waterline darkening toward bottom (v -> 0)
    damp = np.clip((0.35 - yy) / 0.35, 0.0, 1.0)
    img[:, :, :3] *= (1.0 - 0.28 * damp[:, :, None])

    if weave:
        gx = np.sin(xx * math.pi * 64.0) * 0.5 + 0.5
        gy = np.sin(yy * math.pi * 64.0) * 0.5 + 0.5
        checker = ((np.floor(xx * 24.0) + np.floor(yy * 24.0)) % 2.0) * 0.14 - 0.07
        grain = 0.09 * (gx * gy - 0.25) + checker
        img[:, :, :3] += grain[:, :, None]

    if accent_hex:
        acc = np.array(hex_c(accent_hex)[:3], dtype=np.float32)
        streak = np.clip(np.sin(xx * math.pi * 14.0 + seed * 2.1) * np.sin(yy * math.pi * 3.0), 0.0, 1.0)
        img[:, :, :3] = img[:, :, :3] * (1.0 - 0.22 * streak[:, :, None]) + acc[None, None, :] * (0.22 * streak[:, :, None])

    if hem_hex:
        hem = np.array(hex_c(hem_hex)[:3], dtype=np.float32)
        band = (yy < 0.13).astype(np.float32)
        stripe = ((yy >= 0.13) & (yy < 0.16)).astype(np.float32)
        brass = np.array(hex_c(BRASS)[:3], dtype=np.float32)
        img[:, :, :3] = img[:, :, :3] * (1.0 - band[:, :, None]) + hem[None, None, :] * band[:, :, None]
        img[:, :, :3] = img[:, :, :3] * (1.0 - 0.65 * stripe[:, :, None]) + brass[None, None, :] * (0.65 * stripe[:, :, None])

    img = np.clip(img, 0.0, 1.0)
    bimg = bpy.data.images.new(name, width=size, height=size, alpha=False)
    bimg.pixels.foreach_set(img.ravel().tolist())
    bimg.pack()
    return bimg


def _make_face_image(name: str, skin_hex: str, eye_hex: str = "#162022", lip_hex: str = "#5b3b3b", size: int = 256) -> bpy.types.Image:
    base = np.array(hex_c(skin_hex)[:3], dtype=np.float32)
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32) / float(size)
    # Center front UV sits near (0.5, 0.5)
    img = np.ones((size, size, 4), dtype=np.float32)
    img[:, :, :3] = base[None, None, :]

    # Cheek / brow hollows (subtle watercolor noir shading)
    for cx in (0.37, 0.63):
        d_eye = ((xx - cx) / 0.085) ** 2 + ((yy - 0.56) / 0.075) ** 2
        socket = np.exp(-d_eye * 1.4)
        img[:, :, :3] *= (1.0 - 0.34 * socket[:, :, None])
        # Sclera + hollow dark iris
        iris_d = ((xx - cx) / 0.042) ** 2 + ((yy - 0.56) / 0.032) ** 2
        scl = (iris_d < 1.0).astype(np.float32)
        img[:, :, :3] = img[:, :, :3] * (1.0 - scl[:, :, None]) + np.array([0.82, 0.87, 0.88]) * scl[:, :, None]
        pup_d = ((xx - cx) / 0.022) ** 2 + ((yy - 0.56) / 0.022) ** 2
        pup = (pup_d < 1.0).astype(np.float32)
        img[:, :, :3] = img[:, :, :3] * (1.0 - pup[:, :, None]) + np.array(hex_c(eye_hex)[:3]) * pup[:, :, None]
        # Brows
        brow = (np.abs(xx - cx) < 0.085) & (np.abs(yy - 0.655) < 0.014)
        img[brow, :3] *= 0.35

    # Nose shadow & pale lips
    nose = np.exp(-(((xx - 0.50) / 0.035) ** 2 + ((yy - 0.45) / 0.07) ** 2))
    img[:, :, :3] *= (1.0 - 0.14 * nose[:, :, None])
    mouth = ((xx - 0.50) / 0.075) ** 2 + ((yy - 0.33) / 0.022) ** 2 < 1.0
    lip = np.array(hex_c(lip_hex)[:3], dtype=np.float32)
    img[mouth, :3] = img[mouth, :3] * 0.35 + lip * 0.65

    img = np.clip(img, 0.0, 1.0)
    bimg = bpy.data.images.new(name, width=size, height=size, alpha=False)
    bimg.pixels.foreach_set(img.ravel().tolist())
    bimg.pack()
    return bimg


def make_mat(
    name: str,
    base_hex: str,
    roughness: float = 0.84,
    metallic: float = 0.0,
    emission_hex: str | None = None,
    emission_strength: float = 0.0,
    alpha: float = 1.0,
    accent_hex: str | None = None,
    hem_hex: str | None = None,
    weave: bool = False,
    face: bool = False,
    eye_hex: str = "#162022",
    lip_hex: str = "#5b3b3b",
    seed: int = 1,
) -> bpy.types.Material:
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.25 if roughness > 0.7 else 0.45
    if alpha < 0.999:
        bsdf.inputs["Alpha"].default_value = alpha
        mat.blend_method = "BLEND"

    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.location = (-360, 220)
    if face:
        tex.image = _make_face_image(name + "_tex", base_hex, eye_hex=eye_hex, lip_hex=lip_hex)
    else:
        tex.image = _make_painted_image(name + "_tex", base_hex, accent_hex=accent_hex, hem_hex=hem_hex, weave=weave, seed=seed)
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])

    if emission_hex and emission_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = hex_c(emission_hex)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def _finish_obj(obj: bpy.types.Object, mat: bpy.types.Material, subsurf: int = 1, uv_mode: str = "smart") -> bpy.types.Object:
    obj.data.materials.append(mat)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    if subsurf > 0:
        mod = obj.modifiers.new("Subsurf", "SUBSURF")
        mod.levels = subsurf
        mod.render_levels = subsurf
        bpy.ops.object.modifier_apply(modifier=mod.name)
    bpy.ops.object.shade_smooth()
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    if uv_mode == "front":
        bm = bmesh.from_edit_mesh(obj.data)
        uv_layer = bm.loops.layers.uv.verify()
        xs = [v.co.x for v in bm.verts]
        zs = [v.co.z for v in bm.verts]
        minx, maxx = min(xs), max(xs)
        minz, maxz = min(zs), max(zs)
        dx = max(0.01, maxx - minx)
        dz = max(0.01, maxz - minz)
        for f in bm.faces:
            for loop in f.loops:
                u = (loop.vert.co.x - minx) / dx
                v = (loop.vert.co.z - minz) / dz
                loop[uv_layer].uv = (u, v)
        bmesh.update_edit_mesh(obj.data)
    else:
        bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.02)
    bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def add_lathe_z(
    name: str,
    profile_rz: list[tuple[float, float]],
    mat: bpy.types.Material,
    segs: int = 16,
    scale_xy: tuple[float, float] = (1.0, 1.0),
    pleats: float = 0.0,
    pleat_freq: int = 7,
    twist: float = 0.0,
    offset: tuple[float, float, float] = (0.0, 0.0, 0.0),
    subsurf: int = 1,
    cap_bottom: bool = True,
    cap_top: bool = True,
) -> bpy.types.Object:
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    rings = []
    z0 = profile_rz[0][1]
    z1 = profile_rz[-1][1]
    span = max(0.01, z1 - z0)
    for r, z in profile_rz:
        t = (z - z0) / span
        ring = []
        for i in range(segs):
            ang = i * (math.tau / segs) + twist * t
            mod = 1.0 + pleats * (1.0 - t) * math.sin(ang * pleat_freq)
            x = math.cos(ang) * r * mod * scale_xy[0] + offset[0]
            y = math.sin(ang) * r * mod * scale_xy[1] + offset[1]
            ring.append(bm.verts.new((x, y, z + offset[2])))
        rings.append(ring)
    for k in range(len(rings) - 1):
        ra, rb = rings[k], rings[k + 1]
        for i in range(segs):
            ni = (i + 1) % segs
            bm.faces.new((ra[i], ra[ni], rb[ni], rb[i]))
    if cap_bottom and profile_rz[0][0] > 0.002:
        c = bm.verts.new((offset[0], offset[1], z0 + offset[2]))
        for i in range(segs):
            bm.faces.new((rings[0][(i + 1) % segs], rings[0][i], c))
    if cap_top and profile_rz[-1][0] > 0.002:
        c = bm.verts.new((offset[0], offset[1], z1 + offset[2]))
        for i in range(segs):
            bm.faces.new((rings[-1][i], rings[-1][(i + 1) % segs], c))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return _finish_obj(obj, mat, subsurf=subsurf)


def add_tube(
    name: str,
    pts: list[tuple[float, float, float]],
    radii: list[float],
    mat: bpy.types.Material,
    segs: int = 8,
    subsurf: int = 1,
    cap: bool = True,
) -> bpy.types.Object:
    """Smooth parallel-transport tube along 3D points (zero twist/pinch)."""
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    vecs = [Vector(p) for p in pts]
    rings = []
    n_prev = None
    for i, p in enumerate(vecs):
        if i == 0:
            tan = (vecs[1] - vecs[0]).normalized()
        elif i == len(vecs) - 1:
            tan = (vecs[-1] - vecs[-2]).normalized()
        else:
            tan = ((vecs[i + 1] - vecs[i]).normalized() + (vecs[i] - vecs[i - 1]).normalized())
            if tan.length < 1e-5:
                tan = (vecs[i + 1] - vecs[i]).normalized()
            else:
                tan.normalize()
        if n_prev is None:
            ref = Vector((1.0, 0.0, 0.0)) if abs(tan.x) < 0.85 else Vector((0.0, 1.0, 0.0))
            n1 = (ref - tan * ref.dot(tan)).normalized()
        else:
            n1 = n_prev - tan * n_prev.dot(tan)
            if n1.length < 1e-4:
                ref = Vector((0.0, 1.0, 0.0))
                n1 = (ref - tan * ref.dot(tan)).normalized()
            else:
                n1.normalize()
        b1 = tan.cross(n1).normalized()
        n_prev = n1
        r = radii[i]
        ring = []
        for s in range(segs):
            a = s * (math.tau / segs)
            v = p + (n1 * math.cos(a) + b1 * math.sin(a)) * r
            ring.append(bm.verts.new(v))
        rings.append(ring)
    for k in range(len(rings) - 1):
        ra, rb = rings[k], rings[k + 1]
        for s in range(segs):
            ns = (s + 1) % segs
            bm.faces.new((ra[s], ra[ns], rb[ns], rb[s]))
    if cap:
        c0 = bm.verts.new(vecs[0])
        c1 = bm.verts.new(vecs[-1])
        for s in range(segs):
            ns = (s + 1) % segs
            bm.faces.new((rings[0][ns], rings[0][s], c0))
            bm.faces.new((rings[-1][s], rings[-1][ns], c1))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return _finish_obj(obj, mat, subsurf=subsurf)


def add_sculpt_head(name: str, center: tuple[float, float, float], scale: tuple[float, float, float], mat: bpy.types.Material, subsurf: int = 1) -> bpy.types.Object:
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=12, radius=1.0, location=center)
    obj = bpy.context.active_object
    obj.name = name
    # Taper jawline & sculpt subtle cheekbone planes (facing -Y in Blender)
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    for v in bm.verts:
        x, y, z = v.co.x, v.co.y, v.co.z
        if z < 0.0:
            t = min(1.0, -z)
            x *= 1.0 - 0.30 * t
            y *= 1.0 - 0.14 * t
        if y < -0.25 and abs(x) < 0.22 and z > -0.35 and z < 0.18:
            y -= 0.10 * (1.0 - abs(x) / 0.22)  # gentle sculpted nose bridge
        v.co = Vector((x * scale[0], y * scale[1], z * scale[2]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()
    return _finish_obj(obj, mat, subsurf=subsurf, uv_mode="front")


def add_hand(name: str, pos: tuple[float, float, float], mat: bpy.types.Material, scale: float = 1.0, spread: float = 1.0, rot_euler: tuple[float, float, float] = (0.0, 0.0, 0.0)) -> list[bpy.types.Object]:
    objs = []
    bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=6, radius=0.036 * scale, location=pos)
    palm = bpy.context.active_object
    palm.name = f"{name}_palm"
    palm.scale = (1.0, 0.55, 1.25)
    palm.rotation_euler = rot_euler
    bpy.ops.object.transform_apply(scale=True, rotation=True)
    objs.append(_finish_obj(palm, mat, subsurf=0))
    rmat = Euler(rot_euler).to_matrix()
    for fi, fx in enumerate((-0.028, -0.010, 0.008, 0.024)):
        flen = (0.072 if fi in (1, 2) else 0.056) * scale
        base = Vector(pos) + rmat @ Vector((fx * scale * spread, -0.01 * scale, -0.03 * scale))
        mid = base + rmat @ Vector((fx * 0.28 * scale * spread, -0.02 * scale, -flen * 0.55))
        tip = mid + rmat @ Vector((fx * 0.35 * scale * spread, -0.01 * scale, -flen * 0.45))
        objs.append(add_tube(f"{name}_f{fi}", [tuple(base), tuple(mid), tuple(tip)], [0.010 * scale, 0.008 * scale, 0.005 * scale], mat, segs=6, subsurf=0))
    return objs


def export_ghost(stem: str) -> None:
    BLEND_DIR.mkdir(parents=True, exist_ok=True)
    GHOST_DIR.mkdir(parents=True, exist_ok=True)
    # Count final triangles
    deps = bpy.context.evaluated_depsgraph_get()
    tris = 0
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH":
            me = obj.to_mesh(preserve_all_data_layers=False, depsgraph=deps)
            me.calc_loop_triangles()
            tris += len(me.loop_triangles)
            obj.to_mesh_clear()
    blend_path = BLEND_DIR / f"{stem}.blend"
    glb_path = GHOST_DIR / f"{stem}.glb"
    bpy.ops.wm.save_as_mainfile(filepath=str(blend_path))
    bpy.ops.export_scene.gltf(
        filepath=str(glb_path),
        export_format="GLB",
        export_yup=True,
        export_apply=True,
        export_image_format="AUTO",
        export_materials="EXPORT",
    )
    kb = glb_path.stat().st_size / 1024.0
    print(f"[BLENDER] {stem}.glb  tris={tris:5d}  size={kb:6.1f} KB  master={blend_path.name}")


# -------------------- 9 Sculpted Spirit Builders --------------------

def build_belle() -> None:
    reset_scene()
    skin = make_mat("Belle Skin", SKIN_SPIRIT, roughness=0.82, seed=11)
    face = make_mat("Belle Face", "#a7bfc2", roughness=0.80, face=True, seed=12)
    dress = make_mat("Belle Vintage Dress", "#213234", roughness=0.90, accent_hex=TEAL, hem_hex=OXIDE, seed=13)
    hair = make_mat("Belle Wet Hair", HAIR_DARK, roughness=0.58, accent_hex="#223033", seed=14)
    pin = make_mat("Belle Hairpin", BRASS, roughness=0.45, metallic=0.65, seed=15)

    # Flowing sculpted vintage dress (y=0.06..1.38)
    add_lathe_z("BelleDress", [(0.34, 0.08), (0.29, 0.36), (0.20, 0.72), (0.145, 0.96), (0.17, 1.18), (0.155, 1.32), (0.065, 1.38)], dress, segs=18, scale_xy=(1.04, 0.86), pleats=0.085, pleat_freq=8, subsurf=1)
    # Sleeves
    for sx in (-1, 1):
        add_tube(f"BelleSleeve_{sx}", [(sx * 0.16, 0.0, 1.29), (sx * 0.25, -0.02, 1.22)], [0.068, 0.056], dress, segs=10, subsurf=1)
        # Bare pale arms slightly hanging away from skirt
        add_tube(f"BelleArm_{sx}", [(sx * 0.24, -0.02, 1.21), (sx * 0.28, -0.06, 0.98), (sx * 0.25, -0.11, 0.75)], [0.044, 0.036, 0.025], skin, segs=8, subsurf=1)
        add_hand(f"BelleHand_{sx}", (sx * 0.25, -0.11, 0.73), skin, scale=0.88)
        # Bare feet peeking under hem
        add_tube(f"BelleLeg_{sx}", [(sx * 0.09, 0.0, 0.14), (sx * 0.09, -0.02, 0.02)], [0.034, 0.026], skin, segs=8, subsurf=0)
    # Neck + sculpted stylized face
    add_tube("BelleNeck", [(0.0, 0.0, 1.35), (0.0, -0.01, 1.46)], [0.048, 0.044], skin, segs=10, subsurf=0)
    add_sculpt_head("BelleHead", (0.0, -0.02, 1.56), (0.094, 0.102, 0.122), face, subsurf=1)
    # Layered wet hair curtains framing cheeks + back waterfall
    add_lathe_z("BelleHairCrown", [(0.112, 1.55), (0.115, 1.65), (0.088, 1.71), (0.02, 1.73)], hair, segs=16, scale_xy=(0.98, 1.08), offset=(0.0, 0.035, 0.0), subsurf=1)
    for i in range(-3, 4):
        ox = i * 0.036
        oy = 0.088 - abs(i) * 0.018
        pts = [(ox * 0.9, oy, 1.64), (ox * 1.12, oy + 0.03, 1.34), (ox * 1.18, oy + 0.05, 0.98), (ox * 1.02, oy + 0.02, 0.72)]
        add_tube(f"BelleLock_{i}", pts, [0.028, 0.032, 0.026, 0.012], hair, segs=6, subsurf=1)
    # Wooden/brass hairpin angled cleanly behind right ear
    add_tube("BellePin", [(0.04, 0.05, 1.60), (0.16, 0.09, 1.72)], [0.006, 0.004], pin, segs=6, subsurf=0)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=6, radius=0.016, location=(0.165, 0.092, 1.725))
    bpy.context.active_object.data.materials.append(pin)
    export_ghost("belle")


def build_stepsire() -> None:
    reset_scene()
    skin = make_mat("Stepsire Skin", "#8aa8ab", roughness=0.84, accent_hex="#5d787b", seed=21)
    face = make_mat("Stepsire Face", "#93b0b3", roughness=0.82, face=True, lip_hex="#46585a", seed=22)
    shirt = make_mat("Stepsire Soaked Shirt", "#243b39", roughness=0.92, accent_hex="#152322", weave=True, seed=23)
    pants = make_mat("Stepsire Mud Trousers", "#1a2021", roughness=0.94, accent_hex="#332c24", seed=24)
    rope = make_mat("Stepsire Black Hemp Cord", "#1b1714", roughness=0.95, weave=True, seed=25)
    reeds = make_mat("Stepsire Wet Reeds", "#394d32", roughness=0.88, seed=26)
    hair = make_mat("Stepsire Wet Hair", HAIR_DARK, roughness=0.62, seed=27)

    # Broad hunched fisherman torso
    add_lathe_z("StepsireTorso", [(0.19, 0.88), (0.21, 1.06), (0.24, 1.28), (0.21, 1.44), (0.09, 1.48)], shirt, segs=16, scale_xy=(1.12, 0.78), pleats=0.04, pleat_freq=6, subsurf=1)
    # Rolled sleeves & slumped arms
    for sx in (-1, 1):
        add_tube(f"StepSleeve_{sx}", [(sx * 0.22, 0.0, 1.40), (sx * 0.30, -0.04, 1.25)], [0.082, 0.068], shirt, segs=10, subsurf=1)
        add_tube(f"StepArm_{sx}", [(sx * 0.29, -0.04, 1.25), (sx * 0.32, -0.09, 1.00), (sx * 0.29, -0.14, 0.76)], [0.050, 0.040, 0.030], skin, segs=8, subsurf=1)
        add_hand(f"StepHand_{sx}", (sx * 0.29, -0.14, 0.74), skin, scale=1.0)
        # Mud-heavy trousers & bare/booted feet
        add_tube(f"StepLeg_{sx}", [(sx * 0.11, 0.0, 0.90), (sx * 0.12, -0.02, 0.48), (sx * 0.12, 0.0, 0.08)], [0.088, 0.072, 0.062], pants, segs=10, subsurf=1)
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(sx * 0.12, -0.06, 0.045))
        ft = bpy.context.active_object
        ft.name = f"StepFoot_{sx}"
        ft.scale = (0.11, 0.23, 0.085)
        bpy.ops.object.transform_apply(scale=True)
        _finish_obj(ft, pants, subsurf=1)

    # Thick forward-leaning neck + drowned head
    add_tube("StepNeck", [(0.0, -0.02, 1.45), (0.0, -0.05, 1.56)], [0.064, 0.058], skin, segs=10, subsurf=0)
    add_sculpt_head("StepHead", (0.0, -0.07, 1.66), (0.104, 0.110, 0.126), face, subsurf=1)
    add_lathe_z("StepHair", [(0.112, 1.67), (0.114, 1.75), (0.082, 1.80), (0.02, 1.815)], hair, segs=14, offset=(0.0, -0.035, 0.0), subsurf=1)

    # Black hemp mooring cord coiled across chest & waist + trailing tail
    add_tube("StepCordWaist", [(0.23 * math.cos(a), 0.175 * math.sin(a), 0.94 + 0.015 * math.sin(a * 2)) for a in [i * math.tau / 16 for i in range(17)]], [0.020] * 17, rope, segs=7, subsurf=0, cap=False)
    add_tube("StepCordChest", [(-0.20, -0.14, 1.40), (-0.06, -0.19, 1.18), (0.14, -0.18, 0.98), (0.22, -0.12, 0.72), (0.24, -0.10, 0.42)], [0.018, 0.018, 0.018, 0.016, 0.012], rope, segs=7, subsurf=0)
    # Draped canal reeds over left shoulder
    for k in range(5):
        ox = -0.18 + k * 0.028
        add_tube(f"StepReed_{k}", [(ox, -0.06, 1.44), (ox - 0.04, -0.17, 1.18), (ox - 0.06, -0.18, 0.88 - k * 0.04)], [0.008, 0.007, 0.003], reeds, segs=5, subsurf=0)
    export_ghost("g03_drowned_stepsire")


def build_phrai_nam() -> None:
    reset_scene()
    skin = make_mat("Phrai Skin", "#9cbcc2", roughness=0.78, accent_hex=MIST, seed=31)
    face = make_mat("Phrai Face", "#a9c7cc", roughness=0.78, face=True, eye_hex="#0c181a", seed=32)
    phasin = make_mat("Phrai Wet PhaSin", "#2c5f61", roughness=0.88, accent_hex="#18383a", hem_hex=BRASS, seed=33)
    sabai = make_mat("Phrai Torn Sabai", "#7ca3a8", roughness=0.82, alpha=0.88, seed=34)
    hair = make_mat("Phrai Wet Hair", HAIR_DARK, roughness=0.52, seed=35)

    # Flowing wet pha-sin dress
    add_lathe_z("PhraiSkirt", [(0.42, 0.06), (0.34, 0.34), (0.21, 0.74), (0.14, 1.00), (0.175, 1.24), (0.15, 1.38), (0.065, 1.42)], phasin, segs=18, scale_xy=(1.05, 0.90), pleats=0.11, pleat_freq=9, twist=0.22, subsurf=1)
    # Draped sabai sash diagonally across torso & drifting behind
    add_tube("PhraiSabai", [(-0.16, -0.13, 1.36), (0.02, -0.16, 1.15), (0.18, -0.02, 0.98), (0.16, 0.22, 0.78), (0.14, 0.42, 0.56)], [0.065, 0.072, 0.064, 0.052, 0.026], sabai, segs=8, subsurf=1)
    for sx in (-1, 1):
        add_tube(f"PhraiArm_{sx}", [(sx * 0.17, 0.0, 1.34), (sx * 0.27, -0.10, 1.14), (sx * 0.23, -0.22, 0.92)], [0.044, 0.036, 0.025], skin, segs=8, subsurf=1)
        add_hand(f"PhraiHand_{sx}", (sx * 0.23, -0.22, 0.90), skin, scale=0.90)
    add_tube("PhraiNeck", [(0.0, 0.0, 1.40), (0.0, -0.01, 1.50)], [0.046, 0.042], skin, segs=10, subsurf=0)
    add_sculpt_head("PhraiHead", (0.0, -0.02, 1.60), (0.095, 0.104, 0.122), face, subsurf=1)
    # Floating wet hair halo fanning out in water/wind
    add_lathe_z("PhraiHairCrown", [(0.114, 1.59), (0.116, 1.69), (0.088, 1.75), (0.02, 1.77)], hair, segs=16, offset=(0.0, 0.035, 0.0), subsurf=1)
    for i in range(-4, 5):
        ox = i * 0.035
        spread = abs(i) * 0.028
        add_tube(f"PhraiLock_{i}", [(ox, 0.08, 1.68), (ox * 1.35, 0.16 + spread, 1.42), (ox * 1.6, 0.28 + spread, 1.06), (ox * 1.45, 0.36 + spread, 0.78)], [0.028, 0.030, 0.024, 0.010], hair, segs=6, subsurf=1)
    export_ghost("g01_phrai_nam")


def build_preta() -> None:
    reset_scene()
    skin = make_mat("Preta Ash Skin", "#7d8885", roughness=0.90, accent_hex="#464d4a", seed=41)
    face = make_mat("Preta Face", "#8a9491", roughness=0.90, face=True, eye_hex="#0c1010", lip_hex="#332220", seed=42)
    cloth = make_mat("Preta Funeral Cloth", "#1c201e", roughness=0.95, hem_hex=OXIDE, seed=43)

    # Tall (~3.15 m) emaciated Preta silhouette
    for sx in (-1, 1):
        add_tube(f"PretaLeg_{sx}", [(sx * 0.12, 0.0, 1.45), (sx * 0.14, -0.04, 0.75), (sx * 0.13, 0.0, 0.04)], [0.042, 0.032, 0.024], skin, segs=8, subsurf=1)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=6, radius=0.055, location=(sx * 0.13, -0.06, 0.035))
        ft = bpy.context.active_object
        ft.scale = (0.9, 1.8, 0.55)
        bpy.ops.object.transform_apply(scale=True)
        _finish_obj(ft, skin, subsurf=0)
    # Tattered funeral waist cloth
    add_lathe_z("PretaLoincloth", [(0.24, 1.02), (0.20, 1.24), (0.16, 1.48)], cloth, segs=14, scale_xy=(1.05, 0.85), pleats=0.14, pleat_freq=6, subsurf=1)
    # Swollen belly + concave gaunt ribcage
    add_lathe_z("PretaTorso", [(0.15, 1.44), (0.25, 1.66), (0.19, 1.90), (0.14, 2.08), (0.18, 2.30), (0.065, 2.42)], skin, segs=16, scale_xy=(1.06, 0.84), subsurf=1)
    # Rib ridges
    for ri in range(4):
        rz = 2.02 + ri * 0.07
        add_tube(f"PretaRib_{ri}", [(0.16 * math.cos(a), -0.14 * math.sin(a), rz) for a in [0.35 + k * 0.24 for k in range(11)]], [0.012] * 11, skin, segs=5, subsurf=0)
    # Long drooping neck + tiny gaunt head
    add_tube("PretaNeck", [(0.0, 0.0, 2.40), (0.0, -0.03, 2.74), (0.0, -0.07, 2.98)], [0.036, 0.028, 0.028], skin, segs=8, subsurf=1)
    add_sculpt_head("PretaHead", (0.0, -0.09, 3.06), (0.078, 0.088, 0.104), face, subsurf=1)
    # Very long gaunt reaching arms down past knees
    for sx in (-1, 1):
        add_tube(f"PretaArm_{sx}", [(sx * 0.19, 0.0, 2.28), (sx * 0.30, -0.06, 1.72), (sx * 0.31, -0.14, 1.05), (sx * 0.28, -0.20, 0.62)], [0.034, 0.025, 0.021, 0.016], skin, segs=8, subsurf=1)
        add_hand(f"PretaHand_{sx}", (sx * 0.28, -0.20, 0.60), skin, scale=1.05, spread=1.25)
    export_ghost("g02_preta")


def build_phi_khomot() -> None:
    reset_scene()
    husk = make_mat("Earthen Husk", "#35261e", roughness=0.92, accent_hex=OXIDE, seed=51)
    orb = make_mat("Spirit Orb", "#f0b95a", roughness=0.35, emission_hex=BRASS, emission_strength=3.6, seed=52)
    smoke = make_mat("Dark Mist Tendril", "#1b282b", roughness=0.88, alpha=0.82, seed=53)

    # Carved earthen lantern bowl
    add_lathe_z("KhomotBowl", [(0.08, 0.0), (0.22, 0.08), (0.26, 0.22), (0.22, 0.30), (0.18, 0.26)], husk, segs=16, subsurf=1)
    # Glowing turmeric spirit core
    bpy.ops.mesh.primitive_uv_sphere_add(segments=16, ring_count=12, radius=0.145, location=(0.0, 0.0, 0.38))
    core = bpy.context.active_object
    core.name = "KhomotCore"
    _finish_obj(core, orb, subsurf=0)
    # 4 arched bronze-earthen ribs framing the orb + curling smoke wisps above
    for i in range(4):
        a = i * math.pi * 0.5 + 0.4
        ca, sa = math.cos(a), math.sin(a)
        add_tube(f"KhomotRib_{i}", [(ca * 0.22, sa * 0.22, 0.26), (ca * 0.24, sa * 0.24, 0.42), (ca * 0.12, sa * 0.12, 0.58), (0.0, 0.0, 0.64)], [0.018, 0.016, 0.014, 0.012], husk, segs=6, subsurf=0)
    for i in range(3):
        a = i * math.tau / 3.0
        pts = [(math.cos(a + t * 1.4) * (0.08 + t * 0.12), math.sin(a + t * 1.4) * (0.08 + t * 0.12), 0.58 + t * 0.58) for t in (0.0, 0.35, 0.70, 1.0)]
        add_tube(f"KhomotSmoke_{i}", pts, [0.045, 0.056, 0.036, 0.012], smoke, segs=7, subsurf=1)
    export_ghost("g03_phi_khomot")


def build_many_hands() -> None:
    reset_scene()
    rift = make_mat("Shadow Rift", "#090f11", roughness=0.96, accent_hex="#182426", seed=61)
    hand_mat = make_mat("Pale Reaching Hand", "#c8d5d6", roughness=0.78, accent_hex=MIST, seed=62)

    # Organic oval wall-shadow tear flattened against wall (X-Z plane, emerging toward -Y -> Godot +Z)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=20, ring_count=14, radius=1.0, location=(0.0, 0.02, 1.18))
    tear = bpy.context.active_object
    tear.name = "ShadowRift"
    bm = bmesh.new()
    bm.from_mesh(tear.data)
    for v in bm.verts:
        ang = math.atan2(v.co.z, v.co.x)
        jag = 1.0 + 0.11 * math.sin(ang * 5.0) + 0.06 * math.cos(ang * 9.0)
        v.co = Vector((v.co.x * 0.62 * jag, v.co.y * 0.12, v.co.z * 1.12 * jag))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(tear.data)
    bm.free()
    _finish_obj(tear, rift, subsurf=1)

    # 10 sculpted pale arms with splayed reaching hands emerging forward (-Y)
    specs = [
        (-0.34, 1.88, -0.44, 0.35), (0.30, 1.94, -0.46, -0.32),
        (-0.42, 1.48, -0.54, 0.42), (0.38, 1.54, -0.52, -0.38),
        (-0.26, 1.24, -0.58, 0.22), (0.28, 1.20, -0.56, -0.25),
        (-0.36, 0.90, -0.48, 0.38), (0.34, 0.86, -0.50, -0.36),
        (-0.18, 0.56, -0.42, 0.20), (0.20, 0.54, -0.44, -0.20),
    ]
    for i, (sx, sz, reach, tilt) in enumerate(specs):
        pts = [(sx * 0.55, 0.02, sz), (sx * 0.95, reach * 0.52, sz + 0.05), (sx * 1.05, reach, sz + 0.08)]
        add_tube(f"ReachArm_{i}", pts, [0.044, 0.036, 0.028], hand_mat, segs=8, subsurf=1)
        add_hand(f"ReachHand_{i}", pts[-1], hand_mat, scale=0.95, spread=1.35, rot_euler=(math.radians(82), 0.0, tilt))
    export_ghost("g04_shadow_many_hands")


def build_krahang() -> None:
    reset_scene()
    body = make_mat("Krahang Shadow Skin", "#181d1e", roughness=0.86, accent_hex="#2f3b3c", seed=71)
    cloth = make_mat("Krahang ChongKraben", "#633223", roughness=0.92, weave=True, seed=72)
    basket = make_mat("Winnowing Basket", "#9b7640", roughness=0.90, weave=True, accent_hex="#684a22", seed=73)
    rim = make_mat("Basket Rim", "#593e1e", roughness=0.88, seed=74)

    # Dark sculpted human silhouette floating slightly off ground
    add_lathe_z("KrahangTorso", [(0.16, 0.86), (0.19, 1.12), (0.22, 1.36), (0.18, 1.48), (0.07, 1.52)], body, segs=14, scale_xy=(1.08, 0.78), subsurf=1)
    add_lathe_z("KrahangLoin", [(0.18, 0.66), (0.21, 0.84), (0.17, 0.94)], cloth, segs=14, scale_xy=(1.08, 0.86), pleats=0.06, pleat_freq=5, subsurf=1)
    for sx in (-1, 1):
        add_tube(f"KrahangLeg_{sx}", [(sx * 0.10, 0.0, 0.82), (sx * 0.11, 0.05, 0.44), (sx * 0.09, 0.12, 0.10)], [0.068, 0.054, 0.036], body, segs=8, subsurf=1)
        add_tube(f"KrahangArm_{sx}", [(sx * 0.19, 0.0, 1.40), (sx * 0.56, 0.06, 1.52), (sx * 0.90, 0.10, 1.60)], [0.052, 0.042, 0.032], body, segs=8, subsurf=1)
        # Woven bamboo Kradong winnowing-basket wings!
        bpy.ops.mesh.primitive_uv_sphere_add(segments=18, ring_count=10, radius=0.46, location=(sx * 0.96, 0.14, 1.62))
        w = bpy.context.active_object
        w.name = f"KrahangWing_{sx}"
        w.scale = (1.05, 0.18, 0.92)
        w.rotation_euler = (math.radians(14), sx * math.radians(-18), sx * math.radians(16))
        bpy.ops.object.transform_apply(scale=True, rotation=True)
        _finish_obj(w, basket, subsurf=1)
        bpy.ops.mesh.primitive_torus_add(major_segments=20, minor_segments=8, major_radius=0.45, minor_radius=0.025, location=(sx * 0.96, 0.14, 1.62))
        r = bpy.context.active_object
        r.name = f"KrahangRim_{sx}"
        r.scale = (1.05, 0.92, 1.0)
        r.rotation_euler = (math.radians(90 + 14), sx * math.radians(-18), sx * math.radians(16))
        bpy.ops.object.transform_apply(scale=True, rotation=True)
        _finish_obj(r, rim, subsurf=0)
    add_tube("KrahangNeck", [(0.0, 0.0, 1.50), (0.0, -0.02, 1.60)], [0.055, 0.048], body, segs=8, subsurf=0)
    add_sculpt_head("KrahangHead", (0.0, -0.03, 1.70), (0.092, 0.100, 0.118), body, subsurf=1)
    export_ghost("g05_krahang")


def build_mae_ya_nang() -> None:
    reset_scene()
    ivory = make_mat("MaeYaNang Silk", IVORY, roughness=0.72, emission_hex=PAPER, emission_strength=0.35, hem_hex=BRASS, seed=81)
    gold = make_mat("MaeYaNang Gold", BRASS, roughness=0.36, metallic=0.72, emission_hex=BRASS, emission_strength=0.45, seed=82)
    face = make_mat("MaeYaNang Face", "#f2e7cc", roughness=0.72, emission_hex=PAPER, emission_strength=0.28, seed=83)

    # Serene Thai guardian silhouette
    add_lathe_z("GuardianRobe", [(0.26, 0.04), (0.21, 0.36), (0.16, 0.80), (0.13, 1.04), (0.165, 1.28), (0.135, 1.44), (0.06, 1.48)], ivory, segs=18, scale_xy=(1.02, 0.88), pleats=0.05, pleat_freq=8, subsurf=1)
    # Golden shoulder collar & sabai drape
    add_lathe_z("GuardianCollar", [(0.19, 1.38), (0.15, 1.46), (0.07, 1.49)], gold, segs=16, subsurf=1)
    add_tube("GuardianSabai", [(-0.14, -0.10, 1.44), (0.0, -0.14, 1.18), (0.15, -0.05, 0.90), (0.14, 0.16, 0.45)], [0.052, 0.058, 0.052, 0.042], gold, segs=8, subsurf=1)
    # Arms gracefully folded in traditional wai greeting pose
    for sx in (-1, 1):
        add_tube(f"GuardianArm_{sx}", [(sx * 0.17, 0.0, 1.38), (sx * 0.20, -0.13, 1.22), (sx * 0.032, -0.22, 1.32)], [0.040, 0.034, 0.024], ivory, segs=8, subsurf=1)
    add_tube("GuardianNeck", [(0.0, 0.0, 1.46), (0.0, 0.0, 1.56)], [0.042, 0.040], face, segs=10, subsurf=0)
    add_sculpt_head("GuardianHead", (0.0, -0.01, 1.65), (0.088, 0.095, 0.114), face, subsurf=1)
    # Traditional Thai golden Chada spire crown
    add_lathe_z("ChadaCrown", [(0.106, 1.72), (0.112, 1.76), (0.082, 1.84), (0.052, 1.96), (0.026, 2.08), (0.008, 2.20)], gold, segs=16, subsurf=1)
    export_ghost("g07_mae_ya_nang")


def build_unnamed_watcher() -> None:
    reset_scene()
    mist = make_mat("Watcher Mist Body", MIST, roughness=0.88, alpha=0.68, emission_hex=MIST, emission_strength=0.18, seed=91)
    tunic = make_mat("Watcher Mo Hom", "#2b4d56", roughness=0.90, alpha=0.80, weave=True, seed=92)
    glow = make_mat("Watcher Lantern", "#f3c76e", roughness=0.35, emission_hex=BRASS, emission_strength=2.8, seed=93)

    # Mist-fading conical lower shroud
    add_lathe_z("WatcherShroud", [(0.04, 0.02), (0.20, 0.36), (0.22, 0.88), (0.16, 1.00)], mist, segs=16, scale_xy=(1.04, 0.84), subsurf=1)
    # Faded indigo Mo Hom shirt upper torso
    add_lathe_z("WatcherTunic", [(0.21, 0.88), (0.22, 1.18), (0.21, 1.44), (0.08, 1.50)], tunic, segs=16, scale_xy=(1.08, 0.78), subsurf=1)
    for sx in (-1, 1):
        add_tube(f"WatcherArm_{sx}", [(sx * 0.21, 0.0, 1.40), (sx * 0.26, -0.05, 1.14), (sx * 0.25, -0.10, 0.90)], [0.050, 0.040, 0.030], tunic, segs=8, subsurf=1)
    add_sculpt_head("WatcherHead", (0.0, -0.01, 1.66), (0.095, 0.102, 0.120), mist, subsurf=1)
    # Held glowing turmeric paper lantern / name-tag
    add_tube("WatcherString", [(0.25, -0.10, 0.90), (0.26, -0.12, 0.72)], [0.006, 0.006], tunic, segs=5, subsurf=0)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=8, radius=0.075, location=(0.26, -0.12, 0.64))
    lan = bpy.context.active_object
    lan.name = "WatcherLantern"
    lan.scale = (0.9, 0.9, 1.25)
    bpy.ops.object.transform_apply(scale=True)
    _finish_obj(lan, glow, subsurf=0)
    export_ghost("g10_unnamed_watcher")


def main() -> None:
    print(f"=== Blender {bpy.app.version_string} Ghost Unification ===")
    for fn in (
        build_belle,
        build_stepsire,
        build_phrai_nam,
        build_preta,
        build_phi_khomot,
        build_many_hands,
        build_krahang,
        build_mae_ya_nang,
        build_unnamed_watcher,
    ):
        fn()
    print("=== ALL 9 GHOSTS SCULPTED & EXPORTED FROM BLENDER ===")


if __name__ == "__main__":
    main()
