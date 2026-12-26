"""Phase 9 — Blender 4.0.2 Thai Folk-Horror Ghost Sculpting Overhaul.

Run headless via:
  blender -b --python-exit-code 1 -P tools/blender_unify/sculpt_ghosts_blender.py

Rebuilds all 9 non-rigged spirits/ghosts in a genuinely terrifying desaturated
2004 Thai flood-horror style: corpse-ash/charcoal-teal/dried-blood palettes,
weeping streaks, bruised rot gradients, sculpted hollow eye sockets, unhinged
jaws, crooked broken-neck postures, elongated 5-finger bony claws, and ragged
shredded funeral garments.
Blender Z-up, facing -Y exports via export_yup=True to Godot Y-up, facing +Z.
Saves editable .blend masters in art/blender_unified/ghosts/.
"""
from __future__ import annotations

import math
from pathlib import Path

import bpy
import bmesh
import numpy as np
from mathutils import Euler, Vector

REPO_ROOT = Path(__file__).resolve().parent.parent.parent
GHOST_DIR = REPO_ROOT / "assets/models/enemies/ghosts"
BLEND_DIR = REPO_ROOT / "art/blender_unified/ghosts"


def hex_c(h: str, a: float = 1.0) -> tuple[float, float, float, float]:
    h = h.lstrip("#")
    return (int(h[0:2], 16) / 255.0, int(h[2:4], 16) / 255.0, int(h[4:6], 16) / 255.0, a)


# Necrotic 2004 Thai Flood-Horror Palette
INK = "#090c0d"
VOID = "#050708"
CORPSE_ASH = "#5d6969"
CORPSE_PALE = "#6e7a78"
SWAMP_TEAL = "#1d2e2f"
SWAMP_MUD = "#1a241c"
ROTTED_LINEN = "#6b6659"
DRIED_BLOOD = "#5c1714"
BRUISE = "#2c2430"
RUST_IRON = "#3e261d"
TARNISHED_GOLD = "#9b7a3c"
HAIR_WET = "#0b0e10"


def reset_scene() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    scene = bpy.context.scene
    scene.unit_settings.system = "METRIC"
    scene.unit_settings.scale_length = 1.0


def _grade_horror_np(rgb: np.ndarray, contrast: float = 1.18, sat: float = 0.72) -> np.ndarray:
    out = (rgb - 0.45) * contrast + 0.45
    luma = (0.299 * out[:, :, 0] + 0.587 * out[:, :, 1] + 0.114 * out[:, :, 2])[:, :, None]
    out = luma + (out - luma) * sat
    return np.clip(out, 0.0, 1.0)


def _make_painted_image(
    name: str,
    base_hex: str,
    accent_hex: str | None = None,
    size: int = 256,
    hem_hex: str | None = None,
    weave: bool = False,
    blood_stain: float = 0.0,
    seed: int = 1,
) -> bpy.types.Image:
    rng = np.random.default_rng(seed)
    base = np.array(hex_c(base_hex)[:3], dtype=np.float32)
    dark_ao = np.clip(base * 0.32, 0.015, 0.25)
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32) / float(size)
    yi, xi = np.mgrid[0:size, 0:size]

    # Bruising blotches & necrotic mottling
    mottle = (
        0.52 * np.sin(xx * math.pi * 7.0 + seed) * np.cos(yy * math.pi * 5.0 + seed * 0.7)
        + 0.28 * np.sin((xx * 1.4 - yy) * math.pi * 11.0 + seed * 1.9)
        + 0.20 * rng.normal(0.0, 0.22, (size, size)).astype(np.float32)
    )
    img = np.empty((size, size, 4), dtype=np.float32)
    img[:, :, :3] = base[None, None, :] * (1.0 + 0.28 * mottle[:, :, None])
    img[:, :, 3] = 1.0

    # Vertical weeping damp & mud streaks dripping downward
    streak_freq = np.sin(xx * math.pi * 22.0 + seed * 3.1) * np.cos(xx * math.pi * 9.0 + seed)
    streak = np.clip((streak_freq - 0.15) * 1.9, 0.0, 1.0) * np.clip(1.15 - yy * 1.05, 0.0, 1.0)
    img[:, :, :3] *= (1.0 - 0.42 * streak[:, :, None])

    if weave:
        step = max(8, size // 22)
        cx = (xi // step) % 2
        cy = (yi // step) % 2
        checker = ((cx + cy) % 2).astype(np.float32)
        in_x = (xi % step) / float(step)
        in_y = (yi % step) / float(step)
        bevel = np.where(checker == 0, np.sin(in_y * math.pi), np.sin(in_x * math.pi))
        img[:, :, :3] *= (0.60 + 0.48 * bevel[:, :, None])
        gap = np.where(checker == 0, (in_y < 0.14) | (in_y > 0.86), (in_x < 0.14) | (in_x > 0.86))
        img[gap, :3] = dark_ao * 0.55
    else:
        fold = np.sin(xx * math.pi * 12.0 + seed) * 0.5 + 0.5
        img[:, :, :3] *= (0.70 + 0.40 * fold[:, :, None])

    if accent_hex:
        acc = np.array(hex_c(accent_hex)[:3], dtype=np.float32)
        field = np.sin(xx * math.pi * 10.0 + seed * 2.1) * np.cos(yy * math.pi * 4.5 + seed * 0.8)
        blend = np.clip((field - 0.08) * 2.1, 0.0, 0.68)
        img[:, :, :3] = img[:, :, :3] * (1.0 - blend[:, :, None]) + acc[None, None, :] * blend[:, :, None]

    # Heavy swamp-mud rot crawling up from bottom hem (v -> 0)
    rot = np.clip((0.46 - yy + 0.08 * np.sin(xx * math.pi * 14.0 + seed)) / 0.46, 0.0, 1.0)
    mud = np.array([0.04, 0.055, 0.045], dtype=np.float32)
    img[:, :, :3] = img[:, :, :3] * (1.0 - 0.72 * rot[:, :, None]) + mud * (0.72 * rot[:, :, None])

    # Optional dried-blood rust blotches & drips
    if blood_stain > 0.0:
        bl_col = np.array(hex_c(DRIED_BLOOD)[:3], dtype=np.float32)
        bl_field = (
            np.sin(xx * math.pi * 9.0 + seed * 4.3) * np.sin(yy * math.pi * 5.0 + seed)
            + 0.45 * np.cos(xx * math.pi * 23.0 + seed * 1.7) * np.clip(0.8 - yy, 0.0, 1.0)
        )
        bl_mask = np.clip((bl_field - (0.70 - blood_stain * 0.65)) * 2.8, 0.0, 0.85)
        img[:, :, :3] = img[:, :, :3] * (1.0 - bl_mask[:, :, None]) + bl_col * bl_mask[:, :, None]

    # Tattered dark hem border (never bright cartoon yellow!)
    if hem_hex:
        hem = np.array(hex_c(hem_hex)[:3], dtype=np.float32)
        jag = 0.045 * np.abs(np.sin(xx * math.pi * 19.0 + seed)) + 0.02 * np.sin(xx * math.pi * 37.0)
        band = yy < (0.14 + jag)
        img[:, :, :3] = np.where(band[:, :, None], hem[None, None, :] * 0.78, img[:, :, :3])

    img[:, :, :3] = _grade_horror_np(img[:, :, :3], contrast=1.18, sat=0.78 if blood_stain > 0 else 0.72)
    bimg = bpy.data.images.new(name, width=size, height=size, alpha=False)
    bimg.pixels.foreach_set(img.ravel().tolist())
    bimg.pack()
    return bimg


def _make_face_image(
    name: str,
    skin_hex: str,
    eye_hex: str = "#d9e8e4",
    lip_hex: str = "#1a0b0b",
    size: int = 256,
    mood: str = "drowned_horror",
) -> bpy.types.Image:
    base = np.array(hex_c(skin_hex)[:3], dtype=np.float32)
    void = np.array([0.015, 0.018, 0.020], dtype=np.float32)
    blood = np.array(hex_c(DRIED_BLOOD)[:3], dtype=np.float32)
    bruise = np.array(hex_c(BRUISE)[:3], dtype=np.float32)
    eye_c = np.array(hex_c(eye_hex)[:3], dtype=np.float32)
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32) / float(size)
    yi, xi = np.mgrid[0:size, 0:size]
    img = np.ones((size, size, 4), dtype=np.float32)
    img[:, :, :3] = base[None, None, :]

    if mood == "uncanny_mask":
        # Antique cracked porcelain-gold temple mask for Mae Ya Nang
        edge_ao = np.clip((np.abs(xx - 0.5) - 0.28) * 3.0, 0.0, 1.0)
        img[:, :, :3] = img[:, :, :3] * (1.0 - 0.35 * edge_ao[:, :, None]) + np.array([0.28, 0.20, 0.12]) * (0.35 * edge_ao[:, :, None])
        for cx in (0.36, 0.64):
            slit = ((xx - cx) / 0.082) ** 2 + ((yy - 0.57) / 0.026) ** 2 < 1.0
            img[slit, :3] = void
            glint = ((xx - cx) / 0.022) ** 2 + ((yy - 0.57) / 0.014) ** 2 < 1.0
            img[glint, :3] = eye_c
            brow_y = 0.66 - 0.26 * ((xx - cx) ** 2) * 14.0
            brow = (np.abs(xx - cx) < 0.095) & (np.abs(yy - brow_y) < 0.010)
            img[brow, :3] = np.array([0.14, 0.10, 0.07])
        # Subtle hairline lacquer cracks down cheek & brow
        crack1 = (np.abs(xx - (0.31 + 0.02 * np.sin(yy * 28.0))) < 0.004) & (yy > 0.20) & (yy < 0.72)
        crack2 = (np.abs(xx - (0.69 - 0.018 * np.sin(yy * 21.0))) < 0.003) & (yy > 0.35) & (yy < 0.80)
        img[crack1 | crack2, :3] = np.array([0.12, 0.09, 0.07])
        mouth = ((xx - 0.50) / 0.064) ** 2 + ((yy - 0.30) / 0.014) ** 2 < 1.0
        img[mouth, :3] = np.array(hex_c(lip_hex)[:3])
    elif mood == "watcher_mask":
        # Blank cracked bone mask with weeping vertical black eye fissures (no mouth)
        bru = np.clip((np.abs(xx - 0.5) - 0.22) * 2.5, 0.0, 1.0)
        img[:, :, :3] = img[:, :, :3] * (1.0 - 0.48 * bru[:, :, None]) + bruise * (0.48 * bru[:, :, None])
        for cx in (0.35, 0.65):
            pit = ((xx - cx) / 0.088) ** 2 + ((yy - 0.56) / 0.070) ** 2 < 1.0
            img[pit, :3] = void
            tear = (np.abs(xx - cx) < (0.020 + 0.014 * np.clip(0.54 - yy, 0.0, 0.4))) & (yy < 0.56) & (yy > 0.14)
            img[tear, :3] = void * 0.8 + bruise * 0.2
            pin = ((xx - cx) / 0.012) ** 2 + ((yy - 0.56) / 0.012) ** 2 < 1.0
            img[pin, :3] = eye_c
        # Hairline bone fractures radiating from eye sockets
        cr = (np.abs((yy - 0.62) - (xx - 0.5) * 0.55) < 0.005) & (xx > 0.28) & (xx < 0.72)
        cr2 = (np.abs(xx - (0.50 + 0.015 * np.sin(yy * 32.0))) < 0.004) & (yy > 0.10) & (yy < 0.45)
        img[cr | cr2, :3] = void
    elif mood == "drowned_horror":
        # Gaunt hollowed grey cheeks, weeping black ichor tears, dead pinprick eyes, gaping black scream
        hollow = np.clip(
            np.exp(-(((xx - 0.26) / 0.11) ** 2 + ((yy - 0.42) / 0.16) ** 2))
            + np.exp(-(((xx - 0.74) / 0.11) ** 2 + ((yy - 0.42) / 0.16) ** 2)),
            0.0,
            1.0,
        )
        img[:, :, :3] = img[:, :, :3] * (1.0 - 0.58 * hollow[:, :, None]) + bruise * (0.58 * hollow[:, :, None])
        for cx in (0.35, 0.65):
            # Deep dark sunken orbital cavity
            d_orb = ((xx - cx) / 0.105) ** 2 + ((yy - 0.57) / 0.095) ** 2
            img[d_orb < 1.35, :3] *= 0.26
            img[d_orb < 0.92, :3] = void
            # Tiny uncanny milky pinprick stares
            iris = ((xx - cx) / 0.020) ** 2 + ((yy - 0.565) / 0.020) ** 2 < 1.0
            img[iris, :3] = eye_c
            # Weeping black ichor tear trails down cheeks
            wob = 0.012 * np.sin(yy * 40.0 + cx * 10.0)
            tear = (np.abs(xx - cx - wob) < 0.022) & (yy < 0.54) & (yy > 0.16)
            img[tear, :3] = void
            tear2 = (np.abs(xx - (cx + (0.04 if cx < 0.5 else -0.04)) + wob) < 0.010) & (yy < 0.52) & (yy > 0.24)
            img[tear2, :3] = blood * 0.55 + void * 0.45
        nose_pit = (((xx - 0.47) / 0.016) ** 2 + ((yy - 0.43) / 0.020) ** 2 < 1.0) | (
            ((xx - 0.53) / 0.016) ** 2 + ((yy - 0.43) / 0.020) ** 2 < 1.0
        )
        img[nose_pit, :3] = void
        # Unhinged elongated black gaping screaming mouth + dark fractured teeth
        mouth = ((xx - 0.50) / 0.095) ** 2 + ((yy - 0.25) / 0.115) ** 2 < 1.0
        rim = ((xx - 0.50) / 0.115) ** 2 + ((yy - 0.25) / 0.132) ** 2 < 1.0
        img[rim, :3] = blood * 0.60 + bruise * 0.40
        img[mouth, :3] = void
        teeth = mouth & (((xi // 9) % 2) == 0) & ((np.abs(yy - 0.325) < 0.016) | (np.abs(yy - 0.178) < 0.013))
        img[teeth, :3] = np.array([0.48, 0.46, 0.38], dtype=np.float32)
        chin_drip = (np.abs(xx - 0.50 - 0.01 * np.sin(yy * 50.0)) < 0.018) & (yy < 0.16)
        img[chin_drip, :3] = blood * 0.5 + void * 0.5
    elif mood == "starved_agony":
        # Skull-stretched Preta face — huge cavernous orbital pits w/ pinpoint red embers + vertical shriek
        edge_ao = np.clip((np.abs(xx - 0.5) - 0.22) * 3.0, 0.0, 1.0)
        img[:, :, :3] *= (1.0 - 0.55 * edge_ao[:, :, None])
        for cx in (0.35, 0.65):
            pit = ((xx - cx) / 0.115) ** 2 + ((yy - 0.58) / 0.115) ** 2
            img[pit < 1.25, :3] *= 0.25
            img[pit < 0.90, :3] = void
            ember = ((xx - cx) / 0.022) ** 2 + ((yy - 0.58) / 0.016) ** 2 < 1.0
            img[ember, :3] = eye_c
        # Exposed nasal cavity
        nasal = ((xx - 0.50) / 0.036) ** 2 + ((yy - 0.43) / 0.042) ** 2 < 1.0
        img[nasal, :3] = void
        # Impossibly tall hollow screaming jaw
        jaw_pit = ((xx - 0.50) / 0.072) ** 2 + ((yy - 0.22) / 0.145) ** 2 < 1.0
        img[jaw_pit, :3] = void
        fang = jaw_pit & (np.abs(xx - 0.50) > 0.032) & (yy > 0.31) & (yy < 0.35)
        img[fang, :3] = np.array([0.58, 0.54, 0.44], dtype=np.float32)
    else:
        # "bloat_corpse" (Stepsire, Krahang) — bruised veins, asymmetric milky/crimson glare, decayed snarl
        vein = np.clip((np.sin((xx * 26.0 + np.sin(yy * 14.0)) * 1.3) - 0.86) * 8.0, 0.0, 1.0)
        img[:, :, :3] = img[:, :, :3] * (1.0 - 0.45 * vein[:, :, None]) + bruise * (0.45 * vein[:, :, None])
        for idx, cx in enumerate((0.35, 0.65)):
            d_orb = ((xx - cx) / 0.100) ** 2 + ((yy - 0.57) / 0.088) ** 2
            img[d_orb < 1.28, :3] = bruise * 0.45
            img[d_orb < 0.88, :3] = void
            col_use = eye_c if idx == 0 else np.array([0.92, 0.96, 0.90], dtype=np.float32)
            rad = 0.026 if idx == 0 else 0.036
            dot = ((xx - cx) / rad) ** 2 + ((yy - 0.57) / (rad * 0.85)) ** 2 < 1.0
            img[dot, :3] = col_use
        nasal = (((xx - 0.46) / 0.020) ** 2 + ((yy - 0.42) / 0.022) ** 2 < 1.0) | (
            ((xx - 0.54) / 0.020) ** 2 + ((yy - 0.42) / 0.022) ** 2 < 1.0
        )
        img[nasal, :3] = void
        snarl = ((xx - 0.50) / 0.118) ** 2 + ((yy - 0.27) / 0.068) ** 2 < 1.0
        img[snarl, :3] = void
        teeth = snarl & (((xi // 8) % 2) == 0) & (np.abs(yy - 0.285) < 0.024)
        img[teeth, :3] = np.array([0.52, 0.48, 0.36], dtype=np.float32)
        blood_lip = ((xx - 0.50) / 0.125) ** 2 + ((yy - 0.25) / 0.080) ** 2 < 1.0
        img[blood_lip & (~snarl), :3] = blood * 0.72 + bruise * 0.28

    img[:, :, :3] = _grade_horror_np(img[:, :, :3], contrast=1.16, sat=0.88)
    bimg = bpy.data.images.new(name, width=size, height=size, alpha=False)
    bimg.pixels.foreach_set(img.ravel().tolist())
    bimg.pack()
    return bimg


def make_mat(
    name: str,
    base_hex: str,
    roughness: float = 0.86,
    metallic: float = 0.0,
    emission_hex: str | None = None,
    emission_strength: float = 0.0,
    alpha: float = 1.0,
    accent_hex: str | None = None,
    hem_hex: str | None = None,
    weave: bool = False,
    blood_stain: float = 0.0,
    face: bool = False,
    eye_hex: str = "#d9e8e4",
    lip_hex: str = "#1a0b0b",
    mood: str = "drowned_horror",
    seed: int = 1,
) -> bpy.types.Material:
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    nt = mat.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    bsdf.inputs["Roughness"].default_value = roughness
    bsdf.inputs["Metallic"].default_value = metallic
    if "Specular IOR Level" in bsdf.inputs:
        bsdf.inputs["Specular IOR Level"].default_value = 0.32 if roughness < 0.7 else 0.18
    if alpha < 0.999:
        bsdf.inputs["Alpha"].default_value = alpha
        mat.blend_method = "BLEND"
    tex = nt.nodes.new("ShaderNodeTexImage")
    tex.location = (-360, 220)
    if face:
        tex.image = _make_face_image(name + "_tex", base_hex, eye_hex=eye_hex, lip_hex=lip_hex, mood=mood)
    else:
        tex.image = _make_painted_image(
            name + "_tex", base_hex, accent_hex=accent_hex, hem_hex=hem_hex, weave=weave, blood_stain=blood_stain, seed=seed
        )
    nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
    if emission_hex and emission_strength > 0.0:
        bsdf.inputs["Emission Color"].default_value = hex_c(emission_hex)
        bsdf.inputs["Emission Strength"].default_value = emission_strength
    return mat


def _finish_obj(obj: bpy.types.Object, mat: bpy.types.Material, uv_mode: str = "smart", flat_shade: bool = False) -> bpy.types.Object:
    obj.data.materials.append(mat)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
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
                    loop[uv_layer].uv = ((loop.vert.co.x - minx) / dx, (loop.vert.co.z - minz) / dz)
            bmesh.update_edit_mesh(obj.data)
        else:
            bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.02)
        bpy.ops.object.mode_set(mode="OBJECT")
    return obj


def add_lathe_z(
    name: str,
    profile_rz: list[tuple[float, float]],
    mat: bpy.types.Material,
    segs: int = 12,
    scale_xy: tuple[float, float] = (1.0, 1.0),
    pleats: float = 0.0,
    pleat_freq: int = 7,
    twist: float = 0.0,
    jagged_hem: float = 0.0,
    offset: tuple[float, float, float] = (0.0, 0.0, 0.0),
    cap_bottom: bool = True,
    cap_top: bool = True,
) -> bpy.types.Object:
    mesh = bpy.data.meshes.new(name)
    bm = bmesh.new()
    rings = []
    z0 = profile_rz[0][1]
    z1 = profile_rz[-1][1]
    span = max(0.01, z1 - z0)
    for ri, (r, z) in enumerate(profile_rz):
        t = (z - z0) / span
        ring = []
        for i in range(segs):
            ang = i * (math.tau / segs) + twist * t
            mod = 1.0 + pleats * (1.0 - t) * math.sin(ang * pleat_freq)
            x = math.cos(ang) * r * mod * scale_xy[0] + offset[0]
            y = math.sin(ang) * r * mod * scale_xy[1] + offset[1]
            jz = jagged_hem * abs(math.sin(ang * 5.0 + 0.7)) if ri == 0 and jagged_hem > 0.0 else 0.0
            ring.append(bm.verts.new((x, y, z + jz + offset[2])))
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
    return _finish_obj(obj, mat, uv_mode="keep")


def add_tube(
    name: str,
    pts: list[tuple[float, float, float]],
    radii: list[float],
    mat: bpy.types.Material,
    segs: int = 6,
    cap: bool = True,
) -> bpy.types.Object:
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
            tan = (vecs[i + 1] - vecs[i]).normalized() if tan.length < 1e-5 else tan.normalized()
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
        rings.append([bm.verts.new(p + (n1 * math.cos(s * math.tau / segs) + b1 * math.sin(s * math.tau / segs)) * r) for s in range(segs)])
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
    return _finish_obj(obj, mat)


def add_sculpt_head(
    name: str,
    center: tuple[float, float, float],
    scale: tuple[float, float, float],
    mat: bpy.types.Material,
    tilt_euler: tuple[float, float, float] = (0.0, 0.0, 0.0),
    hollow_sockets: bool = True,
    open_jaw: bool = False,
) -> bpy.types.Object:
    bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=12, radius=1.0, location=center)
    obj = bpy.context.active_object
    obj.name = name
    bm = bmesh.new()
    bm.from_mesh(obj.data)
    rmat = Euler(tilt_euler).to_matrix()
    uv_layer = bm.loops.layers.uv.verify()
    untilt: dict = {}
    for v in bm.verts:
        x, y, z = v.co.x, v.co.y, v.co.z
        # Gaunt elongated jaw / skull taper
        if z < 0.0:
            t = min(1.0, -z)
            x *= 1.0 - 0.36 * t
            if open_jaw and y < -0.15:
                z -= 0.24 * t  # Unhinged dropped screaming jaw
        if hollow_sockets and y < -0.30 and 0.02 < z < 0.38 and 0.14 < abs(x) < 0.56:
            y += 0.22  # Real carved orbital pits catch shadow
        if hollow_sockets and y < -0.35 and -0.22 < z < 0.08 and abs(x) > 0.36:
            y -= 0.09  # Protruding gaunt cheekbones
        if y < -0.28 and abs(x) < 0.18 and -0.30 < z < 0.15:
            y -= 0.08 * (1.0 - abs(x) / 0.18)
        p = Vector((x * scale[0], y * scale[1], z * scale[2]))
        untilt[v] = p
        v.co = rmat @ p
    xs = [p.x for p in untilt.values()]
    zs = [p.z for p in untilt.values()]
    minx, maxx = min(xs), max(xs)
    minz, maxz = min(zs), max(zs)
    dx = max(0.01, maxx - minx)
    dz = max(0.01, maxz - minz)
    for f in bm.faces:
        for lp in f.loops:
            up = untilt[lp.vert]
            lp[uv_layer].uv = ((up.x - minx) / dx, (up.z - minz) / dz)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(obj.data)
    bm.free()
    return _finish_obj(obj, mat, uv_mode="keep")


def add_claw_hand(
    name: str,
    pos: tuple[float, float, float],
    mat: bpy.types.Material,
    claw_mat: bpy.types.Material | None = None,
    scale: float = 1.0,
    spread: float = 1.25,
    rot_euler: tuple[float, float, float] = (0.0, 0.0, 0.0),
) -> list[bpy.types.Object]:
    objs = []
    bpy.ops.mesh.primitive_uv_sphere_add(segments=7, ring_count=5, radius=0.036 * scale, location=pos)
    palm = bpy.context.active_object
    palm.name = f"{name}_palm"
    palm.scale = (1.05, 0.45, 1.38)
    palm.rotation_euler = rot_euler
    bpy.ops.object.transform_apply(scale=True, rotation=True)
    objs.append(_finish_obj(palm, mat))
    rmat = Euler(rot_euler).to_matrix()
    f_specs = ((-0.032, 0.072), (-0.014, 0.102), (0.004, 0.114), (0.022, 0.098), (0.036, 0.078))
    for fi, (fx, flen) in enumerate(f_specs):
        fl = flen * scale
        base = Vector(pos) + rmat @ Vector((fx * scale * spread, -0.01 * scale, -0.035 * scale))
        mid = base + rmat @ Vector((fx * 0.42 * scale * spread, -0.038 * scale, -fl * 0.52))
        tip = mid + rmat @ Vector((fx * 0.12 * scale * spread, -0.075 * scale, -fl * 0.58))
        objs.append(add_tube(f"{name}_f{fi}", [tuple(base), tuple(mid), tuple(tip)], [0.009 * scale, 0.006 * scale, 0.0025 * scale], claw_mat or mat, segs=5))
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


# -------------------- 9 Terrifying Thai Folk-Horror Ghost Builders --------------------

def build_belle() -> None:
    reset_scene()
    skin = make_mat("Belle Corpse Skin", CORPSE_PALE, roughness=0.72, accent_hex=BRUISE, blood_stain=0.25, seed=11)
    claw = make_mat("Belle Blood Claws", DRIED_BLOOD, roughness=0.45, seed=16)
    face = make_mat("Belle Horror Face", "#6e7a78", roughness=0.74, face=True, eye_hex="#e6f5f5", mood="drowned_horror", seed=12)
    dress = make_mat("Belle Torn Dress", "#1e2729", roughness=0.92, accent_hex=SWAMP_MUD, hem_hex=INK, blood_stain=0.65, seed=13)
    hair = make_mat("Belle Wet Hair", HAIR_WET, roughness=0.42, accent_hex="#182226", seed=14)
    pin = make_mat("Belle Crooked Pin", TARNISHED_GOLD, roughness=0.45, metallic=0.78, seed=15)

    add_lathe_z("BelleDress", [(0.42, 0.04), (0.31, 0.36), (0.19, 0.78), (0.13, 1.00), (0.17, 1.24), (0.15, 1.36), (0.06, 1.41)], dress, segs=12, scale_xy=(1.04, 0.86), pleats=0.22, pleat_freq=7, jagged_hem=0.14, offset=(0.0, -0.04, 0.0))
    # Torn shredded side dress strips
    for ri in range(6):
        ang = ri * (math.tau / 6.0) + 0.3
        ca, sa = math.cos(ang), math.sin(ang)
        add_tube(f"BelleRag_{ri}", [(ca * 0.30, sa * 0.25 - 0.04, 0.42), (ca * 0.38, sa * 0.30, 0.16), (ca * 0.42, sa * 0.32, 0.02)], [0.042, 0.032, 0.008], dress, segs=4)
    for sx in (-1, 1):
        # Twisted forward-reaching predatory arms
        add_tube(f"BelleArm_{sx}", [(sx * 0.16, -0.04, 1.34), (sx * 0.28, -0.18, 1.12), (sx * 0.24, -0.44, 0.94)], [0.042, 0.032, 0.022], skin, segs=6)
        add_claw_hand(f"BelleHand_{sx}", (sx * 0.24, -0.46, 0.93), skin, claw_mat=claw, scale=1.08, spread=1.35, rot_euler=(math.radians(65), 0.0, sx * -0.18))
    add_tube("BelleNeck", [(0.0, -0.04, 1.38), (0.03, -0.10, 1.50)], [0.042, 0.038], skin, segs=7)
    # Broken-neck 26-degree tilt peering right at player
    add_sculpt_head("BelleHead", (0.04, -0.12, 1.60), (0.095, 0.105, 0.135), face, tilt_euler=(math.radians(14), math.radians(-26), math.radians(8)), hollow_sockets=True, open_jaw=True)
    # Stringy wet hair curtains framing & veiling one hollow eye
    add_lathe_z("BelleHairCrown", [(0.116, 1.58), (0.118, 1.69), (0.088, 1.75), (0.02, 1.78)], hair, segs=10, offset=(0.03, -0.06, 0.0))
    for i in range(-4, 5):
        ox = i * 0.034
        front_veil = -0.14 if i in (-1, 0) else 0.02
        pts = [(ox * 0.8 + 0.03, -0.06 + front_veil * 0.3, 1.68), (ox * 1.12 + 0.02, front_veil + 0.04, 1.34), (ox * 1.20, front_veil + 0.06, 0.86), (ox * 1.12, front_veil + 0.04, 0.56)]
        add_tube(f"BelleLock_{i}", pts, [0.024, 0.026, 0.018, 0.005], hair, segs=4)
    # Crooked brass hairpin jammed diagonally
    add_tube("BellePin", [(-0.02, -0.08, 1.66), (0.20, -0.04, 1.82)], [0.009, 0.003], pin, segs=5)
    export_ghost("belle")


def build_stepsire() -> None:
    reset_scene()
    skin = make_mat("Stepsire Bloated Skin", "#4d5e5f", roughness=0.78, accent_hex=BRUISE, blood_stain=0.35, seed=21)
    claw = make_mat("Stepsire Dark Claws", INK, roughness=0.55, seed=28)
    face = make_mat("Stepsire Corpse Face", "#526264", roughness=0.74, face=True, eye_hex="#b8241d", mood="bloat_corpse", seed=22)
    shirt = make_mat("Stepsire Rotted Shirt", "#1b2826", roughness=0.92, accent_hex=SWAMP_MUD, weave=True, blood_stain=0.45, seed=23)
    pants = make_mat("Stepsire Mud Trousers", "#111618", roughness=0.94, accent_hex=SWAMP_MUD, seed=24)
    chain = make_mat("Stepsire Iron Chain", RUST_IRON, roughness=0.58, metallic=0.82, seed=25)
    reeds = make_mat("Stepsire Dead Algae", "#22331f", roughness=0.90, seed=26)
    hair = make_mat("Stepsire Wet Hair", HAIR_WET, roughness=0.52, seed=27)

    # Hunched heavy bloated torso
    add_lathe_z("StepsireTorso", [(0.21, 0.86), (0.28, 1.06), (0.31, 1.32), (0.26, 1.48), (0.10, 1.54)], shirt, segs=10, scale_xy=(1.14, 0.90), pleats=0.10, pleat_freq=5, offset=(0.0, -0.06, 0.0))
    for sx in (-1, 1):
        add_tube(f"StepArm_{sx}", [(sx * 0.28, -0.06, 1.42), (sx * 0.36, -0.18, 1.06), (sx * 0.30, -0.36, 0.78)], [0.072, 0.052, 0.036], skin, segs=6)
        add_claw_hand(f"StepHand_{sx}", (sx * 0.30, -0.38, 0.76), skin, claw_mat=claw, scale=1.22, spread=1.35, rot_euler=(math.radians(52), 0.0, 0.0))
        add_tube(f"StepLeg_{sx}", [(sx * 0.13, 0.0, 0.90), (sx * 0.15, -0.03, 0.48), (sx * 0.14, 0.0, 0.06)], [0.10, 0.08, 0.068], pants, segs=7)
    add_tube("StepNeck", [(0.0, -0.08, 1.50), (-0.04, -0.18, 1.62)], [0.076, 0.066], skin, segs=7)
    add_sculpt_head("StepHead", (-0.05, -0.22, 1.70), (0.115, 0.125, 0.138), face, tilt_euler=(math.radians(22), math.radians(24), 0.0), hollow_sockets=True, open_jaw=True)
    add_lathe_z("StepHair", [(0.118, 1.71), (0.122, 1.80), (0.085, 1.86), (0.02, 1.88)], hair, segs=9, offset=(-0.05, -0.16, 0.0))
    # Heavy rusted iron anchor chain wrapped across neck & chest + hanging weight
    add_tube("StepChainChest", [(-0.26, -0.22, 1.48), (-0.08, -0.32, 1.24), (0.18, -0.30, 1.00), (0.28, -0.22, 0.66), (0.28, -0.18, 0.30)], [0.026] * 5, chain, segs=5)
    add_tube("StepChainNeck", [(0.14 * math.cos(a), -0.16 + 0.13 * math.sin(a), 1.55) for a in [i * math.tau / 10 for i in range(11)]], [0.024] * 11, chain, segs=5, cap=False)
    bpy.ops.mesh.primitive_cube_add(size=0.14, location=(0.28, -0.18, 0.24))
    _finish_obj(bpy.context.active_object, chain)
    for k in range(8):
        ox = -0.24 + k * 0.055
        add_tube(f"StepReed_{k}", [(ox, -0.16, 1.46), (ox - 0.04, -0.28, 1.12), (ox - 0.06, -0.26, 0.72 - (k % 3) * 0.08)], [0.012, 0.008, 0.003], reeds, segs=4)
    export_ghost("g03_drowned_stepsire")


def build_phrai_nam() -> None:
    reset_scene()
    skin = make_mat("Phrai Corpse Skin", "#5f7072", roughness=0.70, accent_hex=BRUISE, blood_stain=0.18, seed=31)
    claw = make_mat("Phrai Black Claws", INK, roughness=0.50, seed=36)
    face = make_mat("Phrai Horror Face", "#67787a", roughness=0.70, face=True, eye_hex="#b6f6ff", mood="drowned_horror", seed=32)
    phasin = make_mat("Phrai Ragged PhaSin", SWAMP_TEAL, roughness=0.90, accent_hex=INK, hem_hex=DRIED_BLOOD, blood_stain=0.35, seed=33)
    sabai = make_mat("Phrai Torn Sabai", "#405659", roughness=0.88, alpha=0.84, blood_stain=0.25, seed=34)
    hair = make_mat("Phrai Wet Hair", HAIR_WET, roughness=0.38, seed=35)

    # Floating hunched lower silhouette with torn tattered hem (no bright yellow!)
    add_lathe_z("PhraiSkirt", [(0.44, 0.06), (0.34, 0.36), (0.20, 0.74), (0.13, 1.00), (0.17, 1.24), (0.14, 1.38), (0.06, 1.42)], phasin, segs=12, scale_xy=(1.04, 0.88), pleats=0.22, pleat_freq=7, twist=0.40, jagged_hem=0.18, offset=(0.0, -0.05, 0.0))
    add_tube("PhraiSabai", [(-0.17, -0.18, 1.36), (0.02, -0.22, 1.14), (0.20, -0.05, 0.96), (0.18, 0.22, 0.72), (0.14, 0.44, 0.42)], [0.062, 0.070, 0.056, 0.042, 0.012], sabai, segs=6)
    for sx in (-1, 1):
        # Reaching skeletal arms thrust far forward
        add_tube(f"PhraiArm_{sx}", [(sx * 0.17, -0.04, 1.34), (sx * 0.28, -0.28, 1.16), (sx * 0.22, -0.58, 1.04)], [0.042, 0.030, 0.020], skin, segs=6)
        add_claw_hand(f"PhraiHand_{sx}", (sx * 0.22, -0.60, 1.03), skin, claw_mat=claw, scale=1.14, spread=1.42, rot_euler=(math.radians(82), 0.0, sx * -0.15))
    add_tube("PhraiNeck", [(0.0, -0.04, 1.40), (-0.03, -0.12, 1.52)], [0.040, 0.036], skin, segs=6)
    add_sculpt_head("PhraiHead", (-0.04, -0.14, 1.62), (0.094, 0.108, 0.138), face, tilt_euler=(math.radians(16), math.radians(22), 0.0), hollow_sockets=True, open_jaw=True)
    add_lathe_z("PhraiHairCrown", [(0.118, 1.60), (0.122, 1.72), (0.090, 1.78), (0.02, 1.80)], hair, segs=10, offset=(-0.04, -0.06, 0.0))
    # Draping drowned hair framing face + shrouding left eye
    for i in range(-5, 6):
        ox = i * 0.030
        front = -0.16 if i in (-2, -1) else 0.06
        add_tube(f"PhraiLock_{i}", [(ox - 0.02, front * 0.4, 1.72), (ox * 1.32, front + 0.08, 1.38), (ox * 1.56, front + 0.24, 0.96), (ox * 1.40, front + 0.34, 0.54)], [0.026, 0.026, 0.018, 0.005], hair, segs=4)
    export_ghost("g01_phrai_nam")


def build_preta() -> None:
    reset_scene()
    skin = make_mat("Preta Ash Skin", "#495252", roughness=0.90, accent_hex=BRUISE, blood_stain=0.30, seed=41)
    claw = make_mat("Preta Bone Claws", "#8b8373", roughness=0.68, seed=45)
    face = make_mat("Preta Agony Face", "#525c5a", roughness=0.86, face=True, eye_hex="#ff3a24", mood="starved_agony", seed=42)
    cloth = make_mat("Preta Charred Cloth", "#0f1211", roughness=0.96, hem_hex=DRIED_BLOOD, seed=43)

    for sx in (-1, 1):
        add_tube(f"PretaLeg_{sx}", [(sx * 0.14, 0.0, 1.54), (sx * 0.18, -0.08, 0.80), (sx * 0.15, 0.02, 0.04)], [0.046, 0.028, 0.020], skin, segs=6)
    add_lathe_z("PretaLoin", [(0.29, 0.98), (0.22, 1.28), (0.16, 1.54)], cloth, segs=10, pleats=0.25, pleat_freq=6, jagged_hem=0.16)
    # Distended starved belly tapering sharply to emaciated chest
    add_lathe_z("PretaTorso", [(0.14, 1.50), (0.31, 1.76), (0.17, 2.04), (0.12, 2.28), (0.21, 2.52), (0.06, 2.66)], skin, segs=10, scale_xy=(1.08, 0.92), offset=(0.0, -0.05, 0.0))
    # Prominent skeletal ribcage + arched vertebral spine ridge
    for ri in range(6):
        rz = 2.06 + ri * 0.072
        add_tube(f"PretaRib_{ri}", [(0.19 * math.cos(a), -0.06 - 0.16 * math.sin(a), rz) for a in [0.22 + k * 0.27 for k in range(11)]], [0.017] * 11, claw, segs=4)
    for si in range(7):
        sz = 1.92 + si * 0.11
        bpy.ops.mesh.primitive_uv_sphere_add(segments=6, ring_count=4, radius=0.030, location=(0.0, 0.14 - si * 0.02, sz))
        _finish_obj(bpy.context.active_object, claw)
    # Impossibly long forward-craned broken neck peering DOWN at the player
    add_tube("PretaNeck", [(0.0, -0.04, 2.64), (0.04, -0.18, 2.98), (0.02, -0.42, 3.26), (0.0, -0.58, 3.32)], [0.036, 0.026, 0.024, 0.022], skin, segs=6)
    add_sculpt_head("PretaHead", (0.0, -0.62, 3.30), (0.090, 0.105, 0.140), face, tilt_euler=(math.radians(38), math.radians(-14), 0.0), hollow_sockets=True, open_jaw=True)
    # Spider-like knee-length gnarled arms & huge skeletal claws
    for sx in (-1, 1):
        add_tube(f"PretaArm_{sx}", [(sx * 0.22, -0.04, 2.48), (sx * 0.42, -0.18, 1.78), (sx * 0.36, -0.34, 1.00), (sx * 0.28, -0.46, 0.48)], [0.034, 0.024, 0.018, 0.014], skin, segs=6)
        add_claw_hand(f"PretaHand_{sx}", (sx * 0.28, -0.48, 0.46), skin, claw_mat=claw, scale=1.42, spread=1.55, rot_euler=(math.radians(42), 0.0, 0.0))
    export_ghost("g02_preta")


def build_phi_khomot() -> None:
    reset_scene()
    husk = make_mat("Khomot Blackened Urn", "#1c1714", roughness=0.92, accent_hex=DRIED_BLOOD, blood_stain=0.30, seed=51)
    skull_m = make_mat("Khomot Skull Core", "#9bb892", roughness=0.55, face=True, eye_hex="#4eff88", mood="starved_agony", emission_hex="#68ff8a", emission_strength=1.4, seed=52)
    flame = make_mat("Khomot Corpse Flame", "#5ce87a", roughness=0.25, alpha=0.65, emission_hex="#5ce87a", emission_strength=2.8, seed=54)
    smoke = make_mat("Khomot Ash Tendril", "#0c1112", roughness=0.90, alpha=0.88, seed=53)

    add_lathe_z("KhomotUrn", [(0.09, 0.0), (0.26, 0.10), (0.29, 0.26), (0.22, 0.38), (0.16, 0.30)], husk, segs=10, pleats=0.09, pleat_freq=5, jagged_hem=0.04)
    # Screaming glowing skull trapped inside the cracked funeral urn ribcage
    add_sculpt_head("KhomotSkull", (0.0, -0.02, 0.48), (0.115, 0.125, 0.155), skull_m, hollow_sockets=True, open_jaw=True)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=6, radius=0.165, location=(0.0, 0.0, 0.46))
    core = bpy.context.active_object
    core.name = "KhomotAura"
    core.scale = (1.0, 1.0, 1.25)
    bpy.ops.object.transform_apply(scale=True)
    _finish_obj(core, flame)
    for i in range(6):
        a = i * math.tau / 6.0 + 0.3
        ca, sa = math.cos(a), math.sin(a)
        add_tube(f"KhomotRib_{i}", [(ca * 0.24, sa * 0.24, 0.30), (ca * 0.29, sa * 0.29, 0.48), (ca * 0.14, sa * 0.14, 0.72), (0.0, 0.0, 0.86)], [0.022, 0.017, 0.012, 0.005], husk, segs=4)
    for i in range(5):
        a = i * math.tau / 5.0
        pts = [(math.cos(a + t * 1.9) * (0.10 + t * 0.18), math.sin(a + t * 1.9) * (0.10 + t * 0.18), 0.70 + t * 0.74) for t in (0.0, 0.35, 0.70, 1.0)]
        add_tube(f"KhomotSmoke_{i}", pts, [0.055, 0.062, 0.032, 0.008], smoke, segs=5)
    export_ghost("g03_phi_khomot")


def build_many_hands() -> None:
    reset_scene()
    rift = make_mat("Shadow Void Rift", VOID, roughness=0.98, accent_hex=DRIED_BLOOD, blood_stain=0.55, seed=61)
    hand_mat = make_mat("Pale Reaching Arm", "#8d9998", roughness=0.76, accent_hex=BRUISE, blood_stain=0.22, seed=62)
    claw = make_mat("Bloody Nails", DRIED_BLOOD, roughness=0.45, seed=64)
    face = make_mat("Rift Emergent Face", "#7d8887", roughness=0.74, face=True, eye_hex="#ff6b52", mood="drowned_horror", seed=63)
    hair = make_mat("Rift Hair", HAIR_WET, roughness=0.45, seed=65)

    bpy.ops.mesh.primitive_uv_sphere_add(segments=14, ring_count=10, radius=1.0, location=(0.0, 0.04, 1.24))
    tear = bpy.context.active_object
    tear.name = "ShadowRift"
    bm = bmesh.new()
    bm.from_mesh(tear.data)
    for v in bm.verts:
        ang = math.atan2(v.co.z, v.co.x)
        jag = 1.0 + 0.24 * math.sin(ang * 5.0) + 0.14 * math.cos(ang * 9.0)
        v.co = Vector((v.co.x * 0.72 * jag, v.co.y * 0.14, v.co.z * 1.22 * jag))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(tear.data)
    bm.free()
    _finish_obj(tear, rift)

    # Half-emerged pale screaming face pressing out of the void tear center
    add_sculpt_head("RiftFace", (0.0, -0.14, 1.36), (0.14, 0.14, 0.18), face, tilt_euler=(math.radians(8), math.radians(-10), 0.0), hollow_sockets=True, open_jaw=True)
    for hi in range(-3, 4):
        ox = hi * 0.042
        add_tube(f"RiftHair_{hi}", [(ox, -0.05, 1.54), (ox * 1.4, -0.12, 1.26), (ox * 1.5, -0.08, 0.96)], [0.025, 0.022, 0.008], hair, segs=4)

    # 14 desperate skeletal arms bursting outward at clawing angles
    specs = [
        (-0.36, 2.02, -0.52, 0.36), (0.32, 2.06, -0.54, -0.34),
        (-0.48, 1.72, -0.62, 0.44), (0.46, 1.76, -0.64, -0.40),
        (-0.38, 1.44, -0.72, 0.30), (0.40, 1.48, -0.68, -0.32),
        (-0.54, 1.22, -0.58, 0.48), (0.52, 1.20, -0.60, -0.46),
        (-0.30, 0.96, -0.66, 0.25), (0.32, 0.94, -0.66, -0.25),
        (-0.44, 0.72, -0.52, 0.38), (0.42, 0.68, -0.54, -0.36),
        (-0.20, 0.48, -0.48, 0.20), (0.22, 0.46, -0.46, -0.20),
    ]
    for i, (sx, sz, reach, tilt) in enumerate(specs):
        pts = [(sx * 0.48, 0.02, sz), (sx * 0.96, reach * 0.56, sz + 0.05), (sx * 1.12, reach, sz + 0.08)]
        add_tube(f"ReachArm_{i}", pts, [0.044, 0.032, 0.022], hand_mat, segs=5)
        add_claw_hand(f"ReachHand_{i}", pts[-1], hand_mat, claw_mat=claw, scale=1.10, spread=1.55, rot_euler=(math.radians(82), 0.0, tilt))
    export_ghost("g04_shadow_many_hands")


def build_krahang() -> None:
    reset_scene()
    body = make_mat("Krahang Charred Skin", "#181d1f", roughness=0.80, accent_hex=BRUISE, blood_stain=0.35, seed=71)
    claw = make_mat("Krahang Bone Claws", "#8d8374", roughness=0.65, seed=77)
    face = make_mat("Krahang Predator Face", "#263033", roughness=0.76, face=True, eye_hex="#ff3a24", mood="bloat_corpse", seed=75)
    cloth = make_mat("Krahang Dark Cloth", "#4d1a16", roughness=0.92, weave=True, blood_stain=0.55, seed=72)
    basket = make_mat("Tattered Basket Wing", "#5a4229", roughness=0.90, weave=True, blood_stain=0.50, seed=73)
    rim = make_mat("Spiked Basket Rim", "#1e1610", roughness=0.88, seed=74)
    sak_mat = make_mat("Bloodied Rice Pestle", "#3f291c", roughness=0.84, blood_stain=0.60, seed=76)

    add_lathe_z("KrahangTorso", [(0.15, 0.86), (0.20, 1.12), (0.25, 1.38), (0.19, 1.49), (0.07, 1.53)], body, segs=10, scale_xy=(1.12, 0.82), offset=(0.0, -0.08, 0.0))
    for ri in range(4):
        rz = 1.14 + ri * 0.068
        add_tube(f"KRib_{ri}", [(0.18 * math.cos(a), -0.08 - 0.14 * math.sin(a), rz) for a in [0.3 + k * 0.3 for k in range(9)]], [0.014] * 9, claw, segs=4)
    add_lathe_z("KrahangLoin", [(0.22, 0.58), (0.23, 0.84), (0.17, 0.94)], cloth, segs=10, pleats=0.18, pleat_freq=5, jagged_hem=0.10)
    for sx in (-1, 1):
        add_tube(f"KrahangLeg_{sx}", [(sx * 0.10, 0.0, 0.82), (sx * 0.12, 0.08, 0.44), (sx * 0.09, 0.16, 0.08)], [0.062, 0.048, 0.032], body, segs=6)
        add_tube(f"KrahangArm_{sx}", [(sx * 0.20, -0.06, 1.40), (sx * 0.58, -0.02, 1.54), (sx * 0.94, 0.06, 1.66)], [0.052, 0.040, 0.028], body, segs=6)
        bpy.ops.mesh.primitive_uv_sphere_add(segments=12, ring_count=7, radius=0.52, location=(sx * 1.02, 0.10, 1.68))
        w = bpy.context.active_object
        w.name = f"KrahangWing_{sx}"
        w.scale = (1.14, 0.14, 0.96)
        w.rotation_euler = (math.radians(18), sx * math.radians(-22), sx * math.radians(18))
        bpy.ops.object.transform_apply(scale=True, rotation=True)
        _finish_obj(w, basket)
        bpy.ops.mesh.primitive_torus_add(major_segments=14, minor_segments=5, major_radius=0.51, minor_radius=0.032, location=(sx * 1.02, 0.10, 1.68))
        r = bpy.context.active_object
        r.name = f"KrahangRim_{sx}"
        r.scale = (1.14, 0.96, 1.0)
        r.rotation_euler = (math.radians(90 + 18), sx * math.radians(-22), sx * math.radians(18))
        bpy.ops.object.transform_apply(scale=True, rotation=True)
        _finish_obj(r, rim)
        # Jagged spiky wing tears along outer rim
        for si in range(4):
            a = math.radians(-50 + si * 34)
            base_x = sx * (1.02 + math.cos(a) * 0.54)
            base_z = 1.68 + math.sin(a) * 0.44
            add_tube(f"KSpike_{sx}_{si}", [(base_x, 0.12, base_z), (base_x + sx * 0.20, 0.16, base_z - 0.08)], [0.022, 0.004], rim, segs=4)
    # Rice pestle slung diagonally underneath/behind
    add_tube("KrahangSak", [(-0.52, 0.22, 0.98), (0.0, 0.16, 1.24), (0.54, 0.10, 1.50)], [0.052, 0.030, 0.052], sak_mat, segs=7)
    add_tube("KrahangNeck", [(0.0, -0.06, 1.50), (0.0, -0.14, 1.62)], [0.052, 0.046], body, segs=6)
    add_sculpt_head("KrahangHead", (0.0, -0.16, 1.72), (0.100, 0.112, 0.132), face, tilt_euler=(math.radians(20), 0.0, 0.0), hollow_sockets=True, open_jaw=True)
    export_ghost("g05_krahang")


def build_mae_ya_nang() -> None:
    reset_scene()
    silk = make_mat("MaeYaNang Antique Silk", "#bfb08d", roughness=0.72, hem_hex=TARNISHED_GOLD, emission_hex="#8f7342", emission_strength=0.14, seed=81)
    gold = make_mat("MaeYaNang Tarnished Gold", TARNISHED_GOLD, roughness=0.38, metallic=0.80, emission_hex="#c9953c", emission_strength=0.22, seed=82)
    face = make_mat("MaeYaNang Lacquer Mask", "#c7b897", roughness=0.58, face=True, eye_hex="#ffd257", lip_hex="#5c2824", mood="uncanny_mask", seed=83)

    add_lathe_z("GuardianRobe", [(0.30, 0.04), (0.23, 0.36), (0.16, 0.80), (0.13, 1.04), (0.17, 1.28), (0.14, 1.44), (0.06, 1.48)], silk, segs=12, scale_xy=(1.04, 0.88), pleats=0.11, pleat_freq=8)
    add_lathe_z("GuardianCollar", [(0.22, 1.38), (0.16, 1.46), (0.07, 1.50)], gold, segs=10)
    add_tube("GuardianSabai", [(-0.15, -0.10, 1.44), (0.0, -0.15, 1.18), (0.16, -0.05, 0.90), (0.15, 0.18, 0.42)], [0.056, 0.062, 0.054, 0.040], gold, segs=6)
    for sx in (-1, 1):
        add_tube(f"GuardianArm_{sx}", [(sx * 0.17, 0.0, 1.38), (sx * 0.21, -0.14, 1.22), (sx * 0.032, -0.23, 1.32)], [0.042, 0.034, 0.024], silk, segs=6)
        # Ornate Chada ear-wing fins (Kannachon)
        add_tube(f"ChadaWing_{sx}", [(sx * 0.10, -0.01, 1.72), (sx * 0.20, 0.04, 1.88), (sx * 0.18, 0.08, 2.02)], [0.026, 0.018, 0.004], gold, segs=4)
    add_tube("GuardianNeck", [(0.0, 0.0, 1.46), (0.0, 0.0, 1.56)], [0.042, 0.040], face, segs=7)
    add_sculpt_head("GuardianHead", (0.0, -0.01, 1.65), (0.090, 0.096, 0.120), face, hollow_sockets=False)
    add_lathe_z("ChadaCrown", [(0.114, 1.72), (0.122, 1.76), (0.088, 1.86), (0.098, 1.90), (0.056, 2.04), (0.062, 2.08), (0.026, 2.24), (0.005, 2.42)], gold, segs=8)
    export_ghost("g07_mae_ya_nang")


def build_unnamed_watcher() -> None:
    reset_scene()
    mist = make_mat("Watcher Funeral Shroud", "#162428", roughness=0.92, alpha=0.84, accent_hex=VOID, blood_stain=0.15, seed=91)
    face = make_mat("Watcher Bone Mask", "#9da39a", roughness=0.68, face=True, eye_hex="#ffce68", mood="watcher_mask", emission_hex="#68787a", emission_strength=0.12, seed=94)
    tunic = make_mat("Watcher Soaked Coat", "#101b1f", roughness=0.94, weave=True, seed=92)
    iron = make_mat("Watcher Iron Cage", RUST_IRON, roughness=0.62, metallic=0.78, seed=95)
    glow = make_mat("Watcher Grave Flame", "#d49b3e", roughness=0.25, emission_hex="#ffad42", emission_strength=3.2, seed=93)

    add_lathe_z("WatcherShroud", [(0.34, 0.22), (0.28, 0.56), (0.24, 0.90), (0.18, 1.18)], mist, segs=12, scale_xy=(1.08, 0.90), pleats=0.20, pleat_freq=7, twist=0.24, jagged_hem=0.14, cap_bottom=False)
    for ri in range(8):
        ang = ri * (math.tau / 8.0) + 0.2
        ca, sa = math.cos(ang), math.sin(ang)
        add_tube(f"WatcherRibbon_{ri}", [(ca * 0.30, sa * 0.26, 0.42), (ca * 0.34, sa * 0.30 + 0.04, 0.20), (ca * 0.26, sa * 0.22 + 0.08, 0.02)], [0.048, 0.036, 0.008], mist, segs=4)
    add_lathe_z("WatcherTunic", [(0.24, 1.02), (0.27, 1.40), (0.25, 1.72), (0.09, 1.80)], tunic, segs=12, scale_xy=(1.12, 0.80), offset=(0.0, -0.05, 0.0))
    for sx in (-1, 1):
        reach = -0.34 if sx > 0 else -0.18
        add_tube(f"WatcherArm_{sx}", [(sx * 0.24, -0.05, 1.66), (sx * 0.32, reach * 0.55, 1.34), (sx * 0.30, reach, 1.06)], [0.050, 0.036, 0.024], tunic, segs=6)
        add_claw_hand(f"WatcherHand_{sx}", (sx * 0.30, reach - 0.02, 1.04), face, claw_mat=iron, scale=1.08, spread=1.18, rot_euler=(math.radians(55), 0.0, 0.0))
    add_tube("WatcherNeck", [(0.0, -0.06, 1.76), (0.02, -0.12, 1.90)], [0.048, 0.044], mist, segs=6)
    # Towering hunched faceless bone mask peering silently downward
    add_sculpt_head("WatcherHead", (0.02, -0.14, 2.02), (0.105, 0.115, 0.145), face, tilt_euler=(math.radians(24), math.radians(-12), 0.0), hollow_sockets=True)
    # Dangling rusted iron grave lantern
    add_tube("WatcherChain", [(0.30, -0.34, 1.04), (0.31, -0.36, 0.78)], [0.008, 0.008], iron, segs=4)
    add_lathe_z("LanternCage", [(0.075, 0.50), (0.105, 0.62), (0.085, 0.78), (0.03, 0.82)], iron, segs=6, offset=(0.31, -0.36, 0.0), cap_bottom=True)
    bpy.ops.mesh.primitive_uv_sphere_add(segments=8, ring_count=6, radius=0.068, location=(0.31, -0.36, 0.64))
    _finish_obj(bpy.context.active_object, glow)
    export_ghost("g10_unnamed_watcher")


def main() -> None:
    print(f"=== Blender {bpy.app.version_string} Thai Folk-Horror Ghost Sculpting ===")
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
    print("=== ALL 9 HORROR GHOSTS SCULPTED & EXPORTED ===")


if __name__ == "__main__":
    main()
