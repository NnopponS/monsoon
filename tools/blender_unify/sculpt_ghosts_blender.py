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


def _posterize_np(rgb: np.ndarray, levels: int = 10, contrast: float = 1.08, sat: float = 1.14) -> np.ndarray:
    out = (rgb - 0.5) * contrast + 0.5
    luma = (0.299 * out[:, :, 0] + 0.587 * out[:, :, 1] + 0.114 * out[:, :, 2])[:, :, None]
    out = luma + (out - luma) * sat
    out = np.clip(out, 0.0, 1.0)
    lv = max(2, levels - 1)
    q = np.round(out * lv) / lv
    return np.clip(out * 0.65 + q * 0.35, 0.0, 1.0)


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
    base = np.clip(np.array(hex_c(base_hex)[:3], dtype=np.float32) * 1.24 + 0.05, 0.0, 1.0)
    dark_ao = np.clip(base * 0.52, 0.04, 0.55)
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32) / float(size)
    yi, xi = np.mgrid[0:size, 0:size]

    # Chunky painterly brush mottling (readable retro-modern diffuse)
    mottle = (
        0.5 * np.sin(xx * math.pi * 6.0 + seed) * np.cos(yy * math.pi * 4.0 + seed * 0.7)
        + 0.3 * np.sin((xx + yy) * math.pi * 10.0 + seed * 1.3)
        + 0.2 * rng.normal(0.0, 0.18, (size, size)).astype(np.float32)
    )
    img = np.empty((size, size, 4), dtype=np.float32)
    img[:, :, :3] = base[None, None, :] * (1.0 + 0.16 * mottle[:, :, None])
    img[:, :, 3] = 1.0

    if weave:
        step = max(8, size // 24)
        cx = (xi // step) % 2
        cy = (yi // step) % 2
        checker = ((cx + cy) % 2).astype(np.float32)
        in_x = (xi % step) / float(step)
        in_y = (yi % step) / float(step)
        bevel = np.where(checker == 0, np.sin(in_y * math.pi), np.sin(in_x * math.pi))
        img[:, :, :3] *= (0.76 + 0.38 * bevel[:, :, None])
        gap = np.where(checker == 0, (in_y < 0.10) | (in_y > 0.90), (in_x < 0.10) | (in_x > 0.90))
        img[gap, :3] = dark_ao * 0.75
    else:
        # Soft sculpted cloth/skin fold AO + warm highlight ridges
        fold = np.sin(xx * math.pi * 10.0 + seed) * 0.5 + 0.5
        img[:, :, :3] *= (0.82 + 0.32 * fold[:, :, None])

    if accent_hex:
        acc = np.clip(np.array(hex_c(accent_hex)[:3], dtype=np.float32) * 1.18 + 0.04, 0.0, 1.0)
        field = np.sin(xx * math.pi * 12.0 + seed * 2.1) * np.sin(yy * math.pi * 3.0)
        blend = np.clip((field - 0.15) * 2.2, 0.0, 0.72)
        img[:, :, :3] = img[:, :, :3] * (1.0 - blend[:, :, None]) + acc[None, None, :] * blend[:, :, None]

    # Gentle monsoon dampness gradient toward bottom (v -> 0), no muddy black cross-hatch
    damp = np.clip((0.34 - yy) / 0.34, 0.0, 1.0)
    img[:, :, :3] = img[:, :, :3] * (1.0 - 0.28 * damp[:, :, None]) + np.array([0.08, 0.16, 0.18], dtype=np.float32) * (0.28 * damp[:, :, None])

    # Vivid woven Thai hem trim stripes
    if hem_hex:
        hem = np.clip(np.array(hex_c(hem_hex)[:3], dtype=np.float32) * 1.22 + 0.04, 0.0, 1.0)
        brass = np.array(hex_c("#f0bc58")[:3], dtype=np.float32)
        jag = 0.032 * np.abs(np.sin(xx * math.pi * 16.0 + seed))
        band = yy < (0.14 + jag)
        stripe = (yy >= (0.14 + jag)) & (yy < (0.18 + jag))
        img[:, :, :3] = np.where(band[:, :, None], hem[None, None, :], img[:, :, :3])
        img[:, :, :3] = np.where(stripe[:, :, None], brass[None, None, :], img[:, :, :3])

    img[:, :, :3] = _posterize_np(img[:, :, :3], levels=10, contrast=1.08, sat=1.16)
    bimg = bpy.data.images.new(name, width=size, height=size, alpha=False)
    bimg.pixels.foreach_set(img.ravel().tolist())
    bimg.pack()
    return bimg


def _make_face_image(name: str, skin_hex: str, eye_hex: str = "#7ef4ff", lip_hex: str = "#5b3b3b", size: int = 256, mood: str = "tragic") -> bpy.types.Image:
    base = np.array(hex_c(skin_hex)[:3], dtype=np.float32)
    ink = np.array(hex_c("#0d1416")[:3], dtype=np.float32)
    eye_c = np.array(hex_c(eye_hex)[:3], dtype=np.float32)
    lip = np.array(hex_c(lip_hex)[:3], dtype=np.float32)
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32) / float(size)
    yi, xi = np.mgrid[0:size, 0:size]
    img = np.ones((size, size, 4), dtype=np.float32)
    img[:, :, :3] = base[None, None, :]

    if mood == "serene":
        # Luminous ivory face for Mae Ya Nang — NO black sockets, NO cross-hatch, NO skeleton teeth
        cheek_sh = (xx < 0.16) | (xx > 0.84) | (yy < 0.12)
        img[cheek_sh, :3] *= 0.84
        for sx, cx in ((-1.0, 0.36), (1.0, 0.64)):
            # Warm radiant golden eyes with delicate crisp comic eyeliner
            eye_oval = ((xx - cx) / 0.068) ** 2 + ((yy - 0.56) / 0.036) ** 2
            lid = (eye_oval < 1.35) & (eye_oval >= 0.85) & (yy >= 0.55)
            sclera = eye_oval < 0.90
            iris = ((xx - cx) / 0.036) ** 2 + ((yy - 0.56) / 0.028) ** 2 < 1.0
            core = ((xx - cx) / 0.015) ** 2 + ((yy - 0.56) / 0.014) ** 2 < 1.0
            img[sclera, :3] = np.array([0.98, 0.96, 0.88], dtype=np.float32)
            img[iris, :3] = eye_c
            img[core, :3] = np.array([0.24, 0.16, 0.08], dtype=np.float32)
            img[lid, :3] = ink
            # Graceful arched comic brows
            arch = 0.655 - 0.30 * ((xx - cx) ** 2) * 14.0
            brow = (np.abs(xx - cx) < 0.095) & (np.abs(yy - arch) < 0.012)
            img[brow, :3] = np.array([0.22, 0.16, 0.11], dtype=np.float32)
        nose = (np.abs(xx - 0.495) < 0.008) & (yy > 0.43) & (yy < 0.56)
        img[nose, :3] *= 0.72
        mouth = ((xx - 0.50) / 0.068) ** 2 + ((yy - 0.32) / 0.018) ** 2 < 1.0
        img[mouth, :3] = lip
        smile_line = (np.abs(xx - 0.50) < 0.072) & (np.abs(yy - (0.315 + ((xx - 0.50) ** 2) * 3.0)) < 0.006)
        img[smile_line, :3] = np.array([0.28, 0.14, 0.11], dtype=np.float32)
    elif mood == "tragic":
        # Haunting spectral face (Belle, Phrai Nam, Watcher) — solemn parted lips, NO checkerboard teeth
        cheek_sh = (xx < 0.22) | (xx > 0.78) | (yy < 0.16)
        img[cheek_sh, :3] *= 0.66
        jaw_line = (np.abs((yy - 0.18) - np.abs(xx - 0.50) * 1.15) < 0.012) & (yy < 0.44)
        img[jaw_line, :3] = ink
        for sx, cx in ((-1.0, 0.36), (1.0, 0.64)):
            # Soft-angled dark eyeliner hollows + glowing spectral diamond eyes
            d_hollow = ((xx - cx) / 0.088) ** 2 + ((yy - 0.56) / 0.064) ** 2
            img[d_hollow < 1.0, :3] *= 0.34
            liner = ((xx - cx) / 0.076) ** 2 + ((yy - 0.56) / 0.044) ** 2 < 1.0
            img[liner, :3] = ink
            glow = (np.abs(xx - cx) / 0.048 + np.abs(yy - 0.56) / 0.026) < 1.0
            core = (np.abs(xx - cx) / 0.020 + np.abs(yy - 0.56) / 0.013) < 1.0
            img[glow, :3] = eye_c
            img[core, :3] = np.array([1.0, 1.0, 0.98], dtype=np.float32)
            # Sad/haunted comic brows lifted gently toward center
            brow_y = 0.655 + sx * (xx - cx) * 0.20
            brow = (np.abs(xx - cx) < 0.098) & (np.abs(yy - brow_y) < 0.014)
            img[brow, :3] = ink
        nose = (np.abs(xx - 0.492) < 0.010) & (yy > 0.41) & (yy < 0.57)
        img[nose, :3] = ink
        nostrils = ((np.abs(xx - 0.465) < 0.013) | (np.abs(xx - 0.535) < 0.013)) & (np.abs(yy - 0.415) < 0.011)
        img[nostrils, :3] = ink
        # Solemn dark parted lips (no teeth!)
        mouth_lip = ((xx - 0.50) / 0.076) ** 2 + ((yy - 0.305) / 0.026) ** 2 < 1.0
        mouth_part = ((xx - 0.50) / 0.056) ** 2 + ((yy - 0.305) / 0.011) ** 2 < 1.0
        img[mouth_lip, :3] = lip * 0.65 + ink * 0.35
        img[mouth_part, :3] = ink
    else:
        # "fierce" (Stepsire, Preta, Krahang) — deep sockets, furious brows, jagged snarl
        cheek_sh = (xx < 0.20) | (xx > 0.80) | (yy < 0.14)
        img[cheek_sh, :3] *= 0.66
        jaw_line = (np.abs((yy - 0.18) - np.abs(xx - 0.50) * 1.15) < 0.013) & (yy < 0.44)
        img[jaw_line, :3] = ink
        for sx, cx in ((-1.0, 0.36), (1.0, 0.64)):
            d_eye = ((xx - cx) / 0.095) ** 2 + ((yy - 0.56) / 0.088) ** 2
            img[d_eye < 1.0, :3] = ink
            glow = (np.abs(xx - cx) / 0.056 + np.abs(yy - 0.56) / 0.032) < 1.0
            core = (np.abs(xx - cx) / 0.024 + np.abs(yy - 0.56) / 0.016) < 1.0
            img[glow, :3] = eye_c
            img[core, :3] = np.array([1.0, 1.0, 0.96], dtype=np.float32)
            brow_y = 0.66 - sx * (xx - cx) * 0.42
            brow = (np.abs(xx - cx) < 0.115) & (np.abs(yy - brow_y) < 0.022)
            img[brow, :3] = ink
        nose = (np.abs(xx - 0.49) < 0.012) & (yy > 0.40) & (yy < 0.58)
        img[nose, :3] *= 0.45
        nostrils = ((np.abs(xx - 0.46) < 0.018) | (np.abs(xx - 0.54) < 0.018)) & (np.abs(yy - 0.41) < 0.016)
        img[nostrils, :3] = ink
        mouth_outer = ((xx - 0.50) / 0.092) ** 2 + ((yy - 0.30) / 0.038) ** 2 < 1.0
        mouth_in = ((xx - 0.50) / 0.072) ** 2 + ((yy - 0.30) / 0.022) ** 2 < 1.0
        img[mouth_outer, :3] = ink
        img[mouth_in, :3] = lip * 0.4 + ink * 0.6
        teeth = mouth_in & (((xi // 10) % 2) == 0) & (np.abs(yy - 0.308) < 0.009)
        img[teeth, :3] = np.array([0.94, 0.96, 0.90], dtype=np.float32)

    img[:, :, :3] = _posterize_np(img[:, :, :3], levels=10, contrast=1.08, sat=1.16)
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
    eye_hex: str = "#7ef4ff",
    lip_hex: str = "#5b3b3b",
    mood: str = "tragic",
    seed: int = 1,
) -> bpy.types.Material:
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.25 if roughness > 0.7 else 0.48
    if alpha < 0.999:
        bsdf.inputs["Alpha"].default_value = alpha
        mat.blend_method = "BLEND"

    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.location = (-360, 220)
    if face:
        tex.image = _make_face_image(name + "_tex", base_hex, eye_hex=eye_hex, lip_hex=lip_hex, mood=mood)
    else:
        tex.image = _make_painted_image(name + "_tex", base_hex, accent_hex=accent_hex, hem_hex=hem_hex, weave=weave, seed=seed)
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])

    if emission_hex and emission_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = hex_c(emission_hex)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def _finish_obj(obj: bpy.types.Object, mat: bpy.types.Material, subsurf: int = 0, uv_mode: str = "smart", flat_shade: bool = False) -> bpy.types.Object:
    obj.data.materials.append(mat)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    if subsurf > 0:
        # Phase 5 comic-horror aesthetic keeps chiseled angular planes (subsurf capped at 0)
        pass
    if flat_shade:
        bpy.ops.object.shade_flat()
    else:
        bpy.ops.object.shade_smooth()
    if uv_mode != "keep":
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
    uv_layer = bm.loops.layers.uv.verify()
    for k in range(len(rings) - 1):
        ra, rb = rings[k], rings[k + 1]
        va = (profile_rz[k][1] - z0) / span
        vb = (profile_rz[k + 1][1] - z0) / span
        for i in range(segs):
            ni = (i + 1) % segs
            ua = float(i) / float(segs)
            ub = float(i + 1) / float(segs)
            f = bm.faces.new((ra[i], ra[ni], rb[ni], rb[i]))
            f.loops[0][uv_layer].uv = (ua, va)
            f.loops[1][uv_layer].uv = (ub, va)
            f.loops[2][uv_layer].uv = (ub, vb)
            f.loops[3][uv_layer].uv = (ua, vb)
    if cap_bottom and profile_rz[0][0] > 0.002:
        c = bm.verts.new((offset[0], offset[1], z0 + offset[2]))
        for i in range(segs):
            f = bm.faces.new((rings[0][(i + 1) % segs], rings[0][i], c))
            for lp in f.loops:
                lp[uv_layer].uv = (0.5, 0.02)
    if cap_top and profile_rz[-1][0] > 0.002:
        c = bm.verts.new((offset[0], offset[1], z1 + offset[2]))
        for i in range(segs):
            f = bm.faces.new((rings[-1][i], rings[-1][(i + 1) % segs], c))
            for lp in f.loops:
                lp[uv_layer].uv = (0.5, 0.98)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    return _finish_obj(obj, mat, subsurf=subsurf, uv_mode="keep")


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


def _merge_meshes_by_material(stem: str) -> None:
    groups: dict[str, list] = {}
    for obj in list(bpy.context.scene.objects):
        if obj.type != "MESH" or obj.data is None or len(obj.data.polygons) == 0:
            continue
        mat_name = obj.data.materials[0].name if obj.data.materials and obj.data.materials[0] else "__none__"
        groups.setdefault(mat_name, []).append(obj)
    for mat_name, objs in groups.items():
        if len(objs) < 2:
            if objs:
                objs[0].name = f"{stem}_{mat_name}"
            continue
        # Ensure all objects share the same UV layer name before join so UVs merge cleanly
        for o in objs:
            if o.data.uv_layers:
                o.data.uv_layers[0].name = "UVMap"
            o.data = o.data.copy()
        bpy.ops.object.select_all(action="DESELECT")
        for o in objs:
            o.select_set(True)
        bpy.context.view_layer.objects.active = objs[0]
        bpy.ops.object.convert(target="MESH")
        bpy.ops.object.join()
        merged = bpy.context.view_layer.objects.active
        merged.name = f"{stem}_{mat_name}"
    bpy.ops.object.select_all(action="DESELECT")


def export_ghost(stem: str) -> None:
    BLEND_DIR.mkdir(parents=True, exist_ok=True)
    GHOST_DIR.mkdir(parents=True, exist_ok=True)
    _merge_meshes_by_material(stem)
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
    skin = make_mat("Belle Skin", SKIN_SPIRIT, roughness=0.80, seed=11)
    face = make_mat("Belle Face", "#a7bfc2", roughness=0.78, face=True, eye_hex="#7ef4ff", lip_hex="#3c2628", mood="tragic", seed=12)
    dress = make_mat("Belle Vintage Dress", "#243b3e", roughness=0.88, accent_hex="#3f8a86", hem_hex="#b5442b", seed=13)
    hair = make_mat("Belle Wet Hair", HAIR_DARK, roughness=0.52, accent_hex="#264044", seed=14)
    pin = make_mat("Belle Hairpin", BRASS, roughness=0.40, metallic=0.72, emission_hex=BRASS, emission_strength=0.4, seed=15)

    add_lathe_z("BelleDress", [(0.38, 0.06), (0.31, 0.34), (0.20, 0.72), (0.14, 0.96), (0.18, 1.20), (0.16, 1.32), (0.065, 1.38)], dress, segs=12, scale_xy=(1.06, 0.88), pleats=0.145, pleat_freq=8, subsurf=0)
    for sx in (-1, 1):
        add_tube(f"BelleSleeve_{sx}", [(sx * 0.16, 0.0, 1.29), (sx * 0.27, -0.02, 1.21)], [0.072, 0.058], dress, segs=7, subsurf=0)
        add_tube(f"BelleArm_{sx}", [(sx * 0.25, -0.02, 1.21), (sx * 0.30, -0.08, 0.96), (sx * 0.27, -0.15, 0.73)], [0.044, 0.036, 0.024], skin, segs=7, subsurf=0)
        add_hand(f"BelleHand_{sx}", (sx * 0.27, -0.15, 0.71), skin, scale=0.96, spread=1.28)
        add_tube(f"BelleLeg_{sx}", [(sx * 0.09, 0.0, 0.14), (sx * 0.09, -0.02, 0.02)], [0.034, 0.024], skin, segs=6, subsurf=0)
    add_tube("BelleNeck", [(0.0, 0.0, 1.35), (0.0, -0.01, 1.46)], [0.046, 0.042], skin, segs=8, subsurf=0)
    add_sculpt_head("BelleHead", (0.0, -0.02, 1.56), (0.096, 0.104, 0.126), face, subsurf=0)
    add_lathe_z("BelleHairCrown", [(0.118, 1.55), (0.120, 1.66), (0.090, 1.72), (0.02, 1.75)], hair, segs=10, scale_xy=(0.98, 1.08), offset=(0.0, 0.035, 0.0), subsurf=0)
    for i in range(-3, 4):
        ox = i * 0.038
        oy = 0.088 - abs(i) * 0.018
        pts = [(ox * 0.9, oy, 1.64), (ox * 1.18, oy + 0.04, 1.34), (ox * 1.24, oy + 0.07, 0.94), (ox * 1.10, oy + 0.03, 0.66)]
        add_tube(f"BelleLock_{i}", pts, [0.030, 0.034, 0.024, 0.008], hair, segs=5, subsurf=0)
    add_tube("BellePin", [(0.04, 0.05, 1.60), (0.20, 0.10, 1.77)], [0.008, 0.004], pin, segs=5, subsurf=0)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=6, ring_count=4, radius=0.022, location=(0.205, 0.102, 1.775))
    bpy.context.active_object.data.materials.append(pin)
    export_ghost("belle")


def build_stepsire() -> None:
    reset_scene()
    skin = make_mat("Stepsire Skin", "#8aa8ab", roughness=0.82, accent_hex="#4e6e72", seed=21)
    face = make_mat("Stepsire Face", "#93b0b3", roughness=0.80, face=True, eye_hex="#ff5538", lip_hex="#331c1b", mood="fierce", seed=22)
    shirt = make_mat("Stepsire Soaked Shirt", "#243f3c", roughness=0.90, accent_hex="#101c1c", weave=True, seed=23)
    pants = make_mat("Stepsire Mud Trousers", "#182022", roughness=0.92, accent_hex="#443528", seed=24)
    rope = make_mat("Stepsire Black Hemp Cord", "#1b1714", roughness=0.95, weave=True, seed=25)
    reeds = make_mat("Stepsire Wet Reeds", "#3e5c34", roughness=0.86, seed=26)
    hair = make_mat("Stepsire Wet Hair", HAIR_DARK, roughness=0.58, seed=27)

    add_lathe_z("StepsireTorso", [(0.19, 0.88), (0.22, 1.06), (0.27, 1.30), (0.23, 1.46), (0.09, 1.50)], shirt, segs=10, scale_xy=(1.16, 0.82), pleats=0.08, pleat_freq=6, subsurf=0)
    for sx in (-1, 1):
        add_tube(f"StepSleeve_{sx}", [(sx * 0.24, 0.0, 1.42), (sx * 0.34, -0.05, 1.25)], [0.088, 0.072], shirt, segs=7, subsurf=0)
        add_tube(f"StepArm_{sx}", [(sx * 0.32, -0.05, 1.25), (sx * 0.36, -0.11, 0.99), (sx * 0.32, -0.17, 0.74)], [0.052, 0.042, 0.030], skin, segs=6, subsurf=0)
        add_hand(f"StepHand_{sx}", (sx * 0.32, -0.17, 0.72), skin, scale=1.10, spread=1.32)
        add_tube(f"StepLeg_{sx}", [(sx * 0.12, 0.0, 0.90), (sx * 0.13, -0.02, 0.48), (sx * 0.13, 0.0, 0.08)], [0.092, 0.074, 0.062], pants, segs=7, subsurf=0)
        bpy.ops.mesh.primitive_cube_add(size=1.0, location=(sx * 0.13, -0.06, 0.045))
        ft = bpy.context.active_object
        ft.name = f"StepFoot_{sx}"
        ft.scale = (0.12, 0.25, 0.09)
        bpy.ops.object.transform_apply(scale=True)
        _finish_obj(ft, pants, subsurf=0)

    add_tube("StepNeck", [(0.0, -0.02, 1.46), (0.0, -0.06, 1.58)], [0.068, 0.060], skin, segs=7, subsurf=0)
    add_sculpt_head("StepHead", (0.0, -0.08, 1.67), (0.110, 0.114, 0.132), face, subsurf=0)
    add_lathe_z("StepHair", [(0.118, 1.68), (0.120, 1.76), (0.084, 1.82), (0.02, 1.84)], hair, segs=9, offset=(0.0, -0.035, 0.0), subsurf=0)

    add_tube("StepCordWaist", [(0.24 * math.cos(a), 0.185 * math.sin(a), 0.94 + 0.02 * math.sin(a * 3)) for a in [i * math.tau / 14 for i in range(15)]], [0.024] * 15, rope, segs=5, subsurf=0, cap=False)
    add_tube("StepCordChest", [(-0.22, -0.15, 1.42), (-0.06, -0.21, 1.18), (0.16, -0.20, 0.96), (0.24, -0.13, 0.70), (0.26, -0.10, 0.36)], [0.022, 0.022, 0.022, 0.018, 0.012], rope, segs=5, subsurf=0)
    for k in range(6):
        ox = -0.20 + k * 0.028
        add_tube(f"StepReed_{k}", [(ox, -0.06, 1.48), (ox - 0.05, -0.19, 1.18), (ox - 0.08, -0.20, 0.82 - k * 0.05)], [0.011, 0.008, 0.003], reeds, segs=4, subsurf=0)
    export_ghost("g03_drowned_stepsire")


def build_phrai_nam() -> None:
    reset_scene()
    skin = make_mat("Phrai Skin", "#9cbcc2", roughness=0.76, accent_hex=MIST, seed=31)
    face = make_mat("Phrai Face", "#a9c7cc", roughness=0.76, face=True, eye_hex="#7ef4ff", lip_hex="#243a3d", mood="tragic", seed=32)
    phasin = make_mat("Phrai Wet PhaSin", "#2b6b6e", roughness=0.86, accent_hex="#132e30", hem_hex=BRASS, seed=33)
    sabai = make_mat("Phrai Torn Sabai", "#86b9bf", roughness=0.80, alpha=0.88, seed=34)
    hair = make_mat("Phrai Wet Hair", HAIR_DARK, roughness=0.48, seed=35)

    add_lathe_z("PhraiSkirt", [(0.45, 0.05), (0.36, 0.34), (0.21, 0.74), (0.14, 1.00), (0.18, 1.24), (0.15, 1.38), (0.065, 1.42)], phasin, segs=12, scale_xy=(1.06, 0.90), pleats=0.16, pleat_freq=7, twist=0.32, subsurf=0)
    add_tube("PhraiSabai", [(-0.17, -0.14, 1.36), (0.02, -0.17, 1.15), (0.20, -0.02, 0.98), (0.18, 0.25, 0.76), (0.16, 0.48, 0.50)], [0.068, 0.076, 0.064, 0.050, 0.020], sabai, segs=6, subsurf=0)
    for sx in (-1, 1):
        add_tube(f"PhraiArm_{sx}", [(sx * 0.17, 0.0, 1.34), (sx * 0.29, -0.12, 1.14), (sx * 0.25, -0.26, 0.90)], [0.044, 0.036, 0.024], skin, segs=6, subsurf=0)
        add_hand(f"PhraiHand_{sx}", (sx * 0.25, -0.26, 0.88), skin, scale=0.96, spread=1.35)
    add_tube("PhraiNeck", [(0.0, 0.0, 1.40), (0.0, -0.01, 1.50)], [0.046, 0.042], skin, segs=7, subsurf=0)
    add_sculpt_head("PhraiHead", (0.0, -0.02, 1.60), (0.098, 0.106, 0.126), face, subsurf=0)
    add_lathe_z("PhraiHairCrown", [(0.118, 1.59), (0.122, 1.70), (0.092, 1.76), (0.02, 1.79)], hair, segs=10, offset=(0.0, 0.035, 0.0), subsurf=0)
    for i in range(-4, 5):
        ox = i * 0.038
        spread = abs(i) * 0.036
        add_tube(f"PhraiLock_{i}", [(ox, 0.08, 1.68), (ox * 1.42, 0.18 + spread, 1.42), (ox * 1.72, 0.32 + spread, 1.04), (ox * 1.58, 0.44 + spread, 0.72)], [0.030, 0.032, 0.022, 0.007], hair, segs=5, subsurf=0)
    export_ghost("g01_phrai_nam")


def build_preta() -> None:
    reset_scene()
    skin = make_mat("Preta Ash Skin", "#7d8b87", roughness=0.88, accent_hex="#3c4542", seed=41)
    face = make_mat("Preta Face", "#8c9a95", roughness=0.88, face=True, eye_hex="#ff5538", lip_hex="#261412", mood="fierce", seed=42)
    cloth = make_mat("Preta Funeral Cloth", "#181d1b", roughness=0.94, hem_hex=OXIDE, seed=43)

    for sx in (-1, 1):
        add_tube(f"PretaLeg_{sx}", [(sx * 0.13, 0.0, 1.48), (sx * 0.16, -0.05, 0.76), (sx * 0.14, 0.0, 0.04)], [0.044, 0.032, 0.022], skin, segs=6, subsurf=0)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=6, ring_count=5, radius=0.06, location=(sx * 0.14, -0.06, 0.035))
        ft = bpy.context.active_object
        ft.scale = (0.9, 1.9, 0.55)
        bpy.ops.object.transform_apply(scale=True)
        _finish_obj(ft, skin, subsurf=0)
    add_lathe_z("PretaLoincloth", [(0.26, 1.00), (0.21, 1.24), (0.16, 1.48)], cloth, segs=10, scale_xy=(1.08, 0.86), pleats=0.20, pleat_freq=6, subsurf=0)
    add_lathe_z("PretaTorso", [(0.15, 1.44), (0.28, 1.68), (0.18, 1.92), (0.13, 2.12), (0.20, 2.34), (0.065, 2.46)], skin, segs=10, scale_xy=(1.08, 0.86), subsurf=0)
    for ri in range(5):
        rz = 2.00 + ri * 0.068
        add_tube(f"PretaRib_{ri}", [(0.18 * math.cos(a), -0.15 * math.sin(a), rz) for a in [0.30 + k * 0.25 for k in range(11)]], [0.015] * 11, skin, segs=4, subsurf=0)
    add_tube("PretaNeck", [(0.0, 0.0, 2.44), (0.0, -0.04, 2.78), (0.0, -0.09, 3.04)], [0.038, 0.028, 0.026], skin, segs=6, subsurf=0)
    add_sculpt_head("PretaHead", (0.0, -0.11, 3.12), (0.084, 0.094, 0.114), face, subsurf=0)
    for sx in (-1, 1):
        add_tube(f"PretaArm_{sx}", [(sx * 0.21, 0.0, 2.32), (sx * 0.34, -0.08, 1.72), (sx * 0.35, -0.16, 1.02), (sx * 0.31, -0.24, 0.56)], [0.036, 0.026, 0.020, 0.015], skin, segs=6, subsurf=0)
        add_hand(f"PretaHand_{sx}", (sx * 0.31, -0.24, 0.54), skin, scale=1.22, spread=1.45)
    export_ghost("g02_preta")


def build_phi_khomot() -> None:
    reset_scene()
    husk = make_mat("Earthen Husk", "#35261e", roughness=0.90, accent_hex="#c44e2b", seed=51)
    orb = make_mat("Spirit Orb", "#ffd257", roughness=0.30, emission_hex="#ffd257", emission_strength=4.5, seed=52)
    smoke = make_mat("Dark Mist Tendril", "#182428", roughness=0.86, alpha=0.86, seed=53)

    add_lathe_z("KhomotBowl", [(0.08, 0.0), (0.24, 0.08), (0.28, 0.22), (0.23, 0.32), (0.18, 0.26)], husk, segs=10, pleats=0.06, pleat_freq=5, subsurf=0)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=10, ring_count=8, radius=0.16, location=(0.0, 0.0, 0.40))
    core = bpy.context.active_object
    core.name = "KhomotCore"
    _finish_obj(core, orb, subsurf=0)
    for i in range(6):
        a = i * math.tau / 6.0 + 0.3
        ca, sa = math.cos(a), math.sin(a)
        add_tube(f"KhomotRib_{i}", [(ca * 0.23, sa * 0.23, 0.26), (ca * 0.28, sa * 0.28, 0.42), (ca * 0.14, sa * 0.14, 0.62), (0.0, 0.0, 0.72)], [0.022, 0.018, 0.014, 0.008], husk, segs=4, subsurf=0)
    for i in range(4):
        a = i * math.tau / 4.0
        pts = [(math.cos(a + t * 1.6) * (0.09 + t * 0.15), math.sin(a + t * 1.6) * (0.09 + t * 0.15), 0.62 + t * 0.64) for t in (0.0, 0.35, 0.70, 1.0)]
        add_tube(f"KhomotSmoke_{i}", pts, [0.052, 0.062, 0.036, 0.010], smoke, segs=5, subsurf=0)
    export_ghost("g03_phi_khomot")


def build_many_hands() -> None:
    reset_scene()
    rift = make_mat("Shadow Rift", "#070b0d", roughness=0.96, accent_hex="#233638", seed=61)
    hand_mat = make_mat("Pale Reaching Hand", "#d4e4e5", roughness=0.76, accent_hex=MIST, seed=62)

    bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=10, radius=1.0, location=(0.0, 0.02, 1.18))
    tear = bpy.context.active_object
    tear.name = "ShadowRift"
    bm = bmesh.new()
    bm.from_mesh(tear.data)
    for v in bm.verts:
        ang = math.atan2(v.co.z, v.co.x)
        jag = 1.0 + 0.18 * math.sin(ang * 5.0) + 0.10 * math.cos(ang * 9.0)
        v.co = Vector((v.co.x * 0.66 * jag, v.co.y * 0.12, v.co.z * 1.16 * jag))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(tear.data)
    bm.free()
    _finish_obj(tear, rift, subsurf=0)

    specs = [
        (-0.34, 1.88, -0.48, 0.35), (0.30, 1.94, -0.50, -0.32),
        (-0.42, 1.48, -0.58, 0.42), (0.38, 1.54, -0.56, -0.38),
        (-0.26, 1.24, -0.64, 0.22), (0.28, 1.20, -0.62, -0.25),
        (-0.36, 0.90, -0.52, 0.38), (0.34, 0.86, -0.54, -0.36),
        (-0.18, 0.56, -0.46, 0.20), (0.20, 0.54, -0.48, -0.20),
    ]
    for i, (sx, sz, reach, tilt) in enumerate(specs):
        pts = [(sx * 0.55, 0.02, sz), (sx * 0.98, reach * 0.54, sz + 0.06), (sx * 1.08, reach, sz + 0.10)]
        add_tube(f"ReachArm_{i}", pts, [0.048, 0.036, 0.026], hand_mat, segs=6, subsurf=0)
        add_hand(f"ReachHand_{i}", pts[-1], hand_mat, scale=1.08, spread=1.50, rot_euler=(math.radians(82), 0.0, tilt))
    export_ghost("g04_shadow_many_hands")


def build_krahang() -> None:
    reset_scene()
    body = make_mat("Krahang Shadow Skin", "#263236", roughness=0.82, accent_hex="#475c62", seed=71)
    face = make_mat("Krahang Face", "#34454a", roughness=0.80, face=True, eye_hex="#ff5538", lip_hex="#3a1612", mood="fierce", seed=75)
    cloth = make_mat("Krahang ChongKraben", "#8a3e28", roughness=0.88, weave=True, seed=72)
    basket = make_mat("Winnowing Basket", "#b58742", roughness=0.88, weave=True, accent_hex="#684a22", seed=73)
    rim = make_mat("Basket Rim", "#4c3216", roughness=0.86, seed=74)
    sak_mat = make_mat("Rice Pestle Sak", "#6b4728", roughness=0.84, accent_hex="#26190d", seed=76)

    add_lathe_z("KrahangTorso", [(0.16, 0.86), (0.20, 1.12), (0.24, 1.38), (0.19, 1.49), (0.07, 1.53)], body, segs=10, scale_xy=(1.12, 0.80), subsurf=0)
    add_lathe_z("KrahangLoin", [(0.20, 0.64), (0.23, 0.84), (0.18, 0.94)], cloth, segs=10, scale_xy=(1.10, 0.86), pleats=0.12, pleat_freq=5, subsurf=0)
    for sx in (-1, 1):
        add_tube(f"KrahangLeg_{sx}", [(sx * 0.10, 0.0, 0.82), (sx * 0.11, 0.05, 0.44), (sx * 0.09, 0.12, 0.10)], [0.068, 0.054, 0.036], body, segs=6, subsurf=0)
        add_tube(f"KrahangArm_{sx}", [(sx * 0.19, 0.0, 1.40), (sx * 0.56, 0.06, 1.52), (sx * 0.92, 0.10, 1.62)], [0.054, 0.044, 0.032], body, segs=6, subsurf=0)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=7, radius=0.49, location=(sx * 0.98, 0.14, 1.64))
        w = bpy.context.active_object
        w.name = f"KrahangWing_{sx}"
        w.scale = (1.08, 0.16, 0.94)
        w.rotation_euler = (math.radians(14), sx * math.radians(-18), sx * math.radians(16))
        bpy.ops.object.transform_apply(scale=True, rotation=True)
        _finish_obj(w, basket, subsurf=0)
        bpy.ops.mesh.primitive_torus_add(major_segments=14, minor_segments=6, major_radius=0.48, minor_radius=0.030, location=(sx * 0.98, 0.14, 1.64))
        r = bpy.context.active_object
        r.name = f"KrahangRim_{sx}"
        r.scale = (1.08, 0.94, 1.0)
        r.rotation_euler = (math.radians(90 + 14), sx * math.radians(-18), sx * math.radians(16))
        bpy.ops.object.transform_apply(scale=True, rotation=True)
        _finish_obj(r, rim, subsurf=0)
    # Traditional wooden rice pestle (sak) slung diagonally behind Krahang's back
    add_tube(
        "KrahangSak",
        [(-0.48, 0.24, 1.02), (-0.16, 0.21, 1.18), (0.0, 0.19, 1.26), (0.16, 0.17, 1.34), (0.50, 0.14, 1.50)],
        [0.048, 0.042, 0.028, 0.042, 0.048],
        sak_mat,
        segs=7,
        subsurf=0,
    )
    add_tube("KrahangNeck", [(0.0, 0.0, 1.50), (0.0, -0.02, 1.60)], [0.055, 0.048], body, segs=6, subsurf=0)
    add_sculpt_head("KrahangHead", (0.0, -0.03, 1.70), (0.096, 0.102, 0.122), face, subsurf=0)
    export_ghost("g05_krahang")


def build_mae_ya_nang() -> None:
    reset_scene()
    ivory = make_mat("MaeYaNang Silk", IVORY, roughness=0.70, emission_hex=PAPER, emission_strength=0.38, hem_hex=BRASS, seed=81)
    gold = make_mat("MaeYaNang Gold", BRASS, roughness=0.34, metallic=0.78, emission_hex="#ffd257", emission_strength=0.55, seed=82)
    face = make_mat("MaeYaNang Face", "#f2e7cc", roughness=0.70, face=True, eye_hex="#ffd257", lip_hex="#9c5648", mood="serene", emission_hex=PAPER, emission_strength=0.28, seed=83)

    add_lathe_z("GuardianRobe", [(0.28, 0.04), (0.22, 0.36), (0.16, 0.80), (0.13, 1.04), (0.17, 1.28), (0.14, 1.44), (0.06, 1.48)], ivory, segs=12, scale_xy=(1.04, 0.88), pleats=0.09, pleat_freq=8, subsurf=0)
    add_lathe_z("GuardianCollar", [(0.21, 1.38), (0.16, 1.46), (0.07, 1.50)], gold, segs=10, subsurf=0)
    add_tube("GuardianSabai", [(-0.15, -0.10, 1.44), (0.0, -0.15, 1.18), (0.16, -0.05, 0.90), (0.15, 0.18, 0.42)], [0.056, 0.062, 0.054, 0.040], gold, segs=6, subsurf=0)
    for sx in (-1, 1):
        add_tube(f"GuardianArm_{sx}", [(sx * 0.17, 0.0, 1.38), (sx * 0.21, -0.14, 1.22), (sx * 0.032, -0.23, 1.32)], [0.042, 0.034, 0.024], ivory, segs=6, subsurf=0)
    add_tube("GuardianNeck", [(0.0, 0.0, 1.46), (0.0, 0.0, 1.56)], [0.042, 0.040], face, segs=7, subsurf=0)
    add_sculpt_head("GuardianHead", (0.0, -0.01, 1.65), (0.090, 0.096, 0.118), face, subsurf=0)
    # Tiered angular golden Chada spire crown
    add_lathe_z("ChadaCrown", [(0.112, 1.72), (0.120, 1.76), (0.088, 1.84), (0.096, 1.87), (0.056, 1.98), (0.062, 2.01), (0.028, 2.14), (0.006, 2.30)], gold, segs=8, subsurf=0)
    export_ghost("g07_mae_ya_nang")


def build_unnamed_watcher() -> None:
    reset_scene()
    mist = make_mat("Watcher Mist Body", "#426872", roughness=0.86, alpha=0.76, accent_hex="#233b42", emission_hex=MIST, emission_strength=0.14, seed=91)
    face = make_mat("Watcher Face", "#8ec0c9", roughness=0.82, face=True, eye_hex="#ffd257", lip_hex="#1c2a2e", mood="tragic", emission_hex=MIST, emission_strength=0.18, seed=94)
    tunic = make_mat("Watcher Mo Hom", "#2b525c", roughness=0.88, alpha=0.88, weave=True, seed=92)
    glow = make_mat("Watcher Lantern", "#ffd257", roughness=0.30, emission_hex="#ffd257", emission_strength=3.8, seed=93)

    # Wider flowing mist cloak instead of faceted cone
    add_lathe_z("WatcherShroud", [(0.28, 0.24), (0.24, 0.48), (0.22, 0.78), (0.16, 1.00)], mist, segs=14, scale_xy=(1.08, 0.88), pleats=0.14, pleat_freq=7, twist=0.20, subsurf=0, cap_bottom=False)
    for ri in range(6):
        ang = ri * (math.tau / 6.0) + 0.25
        ca, sa = math.cos(ang), math.sin(ang)
        add_tube(
            f"WatcherRibbon_{ri}",
            [
                (ca * 0.26, sa * 0.22, 0.36),
                (ca * 0.29, sa * 0.25 + 0.03, 0.20),
                (ca * 0.23, sa * 0.21 + 0.06, 0.05),
            ],
            [0.058, 0.044, 0.012],
            mist,
            segs=5,
            subsurf=0,
        )
    add_lathe_z("WatcherTunic", [(0.22, 0.88), (0.24, 1.18), (0.22, 1.44), (0.08, 1.50)], tunic, segs=12, scale_xy=(1.10, 0.78), subsurf=0)
    for sx in (-1, 1):
        add_tube(f"WatcherArm_{sx}", [(sx * 0.22, 0.0, 1.40), (sx * 0.28, -0.05, 1.14), (sx * 0.26, -0.10, 0.90)], [0.052, 0.040, 0.030], tunic, segs=6, subsurf=0)
    add_sculpt_head("WatcherHead", (0.0, -0.01, 1.66), (0.098, 0.104, 0.124), face, subsurf=0)
    add_tube("WatcherString", [(0.26, -0.10, 0.90), (0.27, -0.12, 0.72)], [0.008, 0.008], tunic, segs=4, subsurf=0)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=6, radius=0.085, location=(0.27, -0.12, 0.64))
    lan = bpy.context.active_object
    lan.name = "WatcherLantern"
    lan.scale = (0.95, 0.95, 1.32)
    bpy.ops.object.transform_apply(scale=True)
    _finish_obj(lan, glow, subsurf=0)
    export_ghost("g10_unnamed_watcher")


def main() -> None:
    print(f"=== Blender {bpy.app.version_string} Comic-Noir Ghost Sculpting ===")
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
