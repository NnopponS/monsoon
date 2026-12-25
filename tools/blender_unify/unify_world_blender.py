"""Phase 4B — Real Blender 4.0.2 world, prop, and flora art-unification & optimization.

Run headless via:
  blender -b --python-exit-code 1 -P tools/blender_unify/unify_world_blender.py

Reads pristine donors from git commit 473d8b2, preserves ALL node/mesh names,
transforms, and bounding boxes, unifies materials into the 2004 Thai Flood Noir
palette, replaces raw CC0 prop_vcol materials with cohesive painted wood/bamboo/iron,
decimates oversized palm crowns for mobile/WebGL FPS, downscales oversized textures
(max 1024px buildings / 512px props & flora), saves .blend masters under
art/blender_unified/world/, and exports optimized GLBs.
"""
from __future__ import annotations

import math
import subprocess
import tempfile
from pathlib import Path

import bpy
import numpy as np

REPO_ROOT = Path(__file__).resolve().parent.parent.parent
BLEND_DIR = REPO_ROOT / "art/blender_unified/world"
DONOR_COMMIT = "d390232"

BUILDINGS = [
    "assets/models/props/school.glb",
    "assets/models/props/temple.glb",
    "assets/models/props/pump_house.glb",
    "assets/models/props/loudspeaker_tower.glb",
    "assets/models/props/spirit_house.glb",
    "assets/models/props/boat_hull.glb",
    "assets/models/districts/landing_booth.glb",
    "assets/models/districts/market_walk.glb",
]

CC0_PROPS = [
    ("assets/models/props/cc0_cart.glb", "#9c6d49", 0.80, 0.0, 0.55),
    ("assets/models/props/cc0_crate.glb", "#b07c52", 0.82, 0.0, 1.0),
    ("assets/models/props/cc0_barrel.glb", "#8a6144", 0.78, 0.12, 0.72),
    ("assets/models/props/cc0_bamboo.glb", "#8da058", 0.78, 0.0, 1.0),
    ("assets/models/props/cc0_bambooleaf.glb", "#4c9666", 0.80, 0.0, 1.0),
]

FLORA = [
    ("assets/models/flora/palm_v0.glb", 0.44),
    ("assets/models/flora/palm_v1.glb", 0.46),
    ("assets/models/flora/palm_v2.glb", 0.45),
    ("assets/models/flora/tree_v0.glb", 0.72),
    ("assets/models/flora/tree_v1.glb", 0.75),
    ("assets/models/flora/tree_v2.glb", 0.70),
]


def hex_c(h: str, a: float = 1.0) -> tuple[float, float, float, float]:
    h = h.lstrip("#")
    return (int(h[0:2], 16) / 255.0, int(h[2:4], 16) / 255.0, int(h[4:6], 16) / 255.0, a)


def _fetch_donor(relpath: str, tmp_dir: Path) -> Path:
    raw = subprocess.check_output(["git", "show", f"{DONOR_COMMIT}:{relpath}"], cwd=str(REPO_ROOT))
    out = tmp_dir / Path(relpath).name
    out.write_bytes(raw)
    return out


def _reset() -> None:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.context.scene.unit_settings.system = "METRIC"


def _grade_and_scale_image(img: bpy.types.Image, max_dim: int, keep_sign_bright: bool = False) -> None:
    w, h = img.size[0], img.size[1]
    if w <= 0 or h <= 0:
        return
    if max(w, h) > max_dim:
        scale = max_dim / float(max(w, h))
        nw = max(16, int(round(w * scale)))
        nh = max(16, int(round(h * scale)))
        img.scale(nw, nh)
        w, h = nw, nh

    if w < 16 or h < 16:
        return
    px = np.array(img.pixels[:], dtype=np.float32).reshape((h, w, 4))
    rgb = px[:, :, :3]
    # Lift dark values + boost retro-modern saturation & readability (zero Sobel black mud!)
    rgb = np.clip(rgb * 1.18 + 0.04, 0.0, 1.0)
    rgb = (rgb - 0.5) * 1.08 + 0.5
    luma = (0.299 * rgb[:, :, 0] + 0.587 * rgb[:, :, 1] + 0.114 * rgb[:, :, 2])[:, :, None]
    sat = 1.08 if keep_sign_bright else 1.22
    rgb = luma + (rgb - luma) * sat
    rgb = np.clip(rgb, 0.0, 1.0)
    if not keep_sign_bright:
        # Subtle warm-key / cool-teal-shadow push like POSTAL: Brain Damaged daylight/dusk balance
        shadow_mask = np.clip((0.36 - luma) / 0.36, 0.0, 1.0)
        teal_tint = np.array([0.86, 1.00, 1.06], dtype=np.float32)
        rgb = rgb * (1.0 - 0.16 * shadow_mask) + (rgb * teal_tint) * (0.16 * shadow_mask)
        # Subtle hand-painted highlight bevel on crisp value transitions (no black edge crush)
        q = np.round(rgb * 10.0) / 10.0
        rgb = rgb * 0.72 + q * 0.28
    px[:, :, :3] = np.clip(rgb, 0.0, 1.0)
    img.pixels.foreach_set(px.ravel().tolist())
    try:
        img.pack()
    except Exception:
        pass


def _roughness_for_name(mat_name: str, is_flora: bool = False) -> float:
    n = mat_name.lower()
    if is_flora:
        return 0.78 if any(k in n for k in ("leaf", "frond", "canopy")) else 0.86
    if any(k in n for k in ("glass", "water", "enamel", "gold")):
        return 0.32
    if any(k in n for k in ("zinc", "tin", "metal", "iron", "brass", "pipe", "machine", "horn", "awning")):
        return 0.44
    if any(k in n for k in ("teak", "wood", "timber", "plank", "darkwood", "bark", "rail", "wharf")):
        return 0.78
    return 0.86


def _count_tris() -> int:
    deps = bpy.context.evaluated_depsgraph_get()
    tris = 0
    for obj in bpy.context.scene.objects:
        if obj.type == "MESH":
            me = obj.to_mesh(preserve_all_data_layers=False, depsgraph=deps)
            me.calc_loop_triangles()
            tris += len(me.loop_triangles)
            obj.to_mesh_clear()
    return tris


def _export(relpath: str, stem: str) -> tuple[int, float]:
    BLEND_DIR.mkdir(parents=True, exist_ok=True)
    tris = _count_tris()
    blend_path = BLEND_DIR / f"{stem}.blend"
    out_glb = REPO_ROOT / relpath
    bpy.ops.wm.save_as_mainfile(filepath=str(blend_path))
    bpy.ops.export_scene.gltf(
        filepath=str(out_glb),
        export_format="GLB",
        export_yup=True,
        export_apply=False,
        export_image_format="AUTO",
        export_materials="EXPORT",
    )
    return tris, out_glb.stat().st_size / 1024.0


def process_building(relpath: str, tmp_dir: Path) -> None:
    _reset()
    donor = _fetch_donor(relpath, tmp_dir)
    bpy.ops.import_scene.gltf(filepath=str(donor))
    old_tris = _count_tris()
    is_market = "market_walk" in relpath

    seen_imgs = set()
    for mat in bpy.data.materials:
        if not mat.use_nodes:
            continue
        mn = mat.name.lower()
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        if bsdf:
            bsdf.inputs["Roughness"].default_value = _roughness_for_name(mn)
            if "Specular IOR Level" in bsdf.inputs:
                bsdf.inputs["Specular IOR Level"].default_value = 0.28 if _roughness_for_name(mn) > 0.7 else 0.48
            # Warm subtle glow on temple/school/pumphouse windows if named window/glass/lamp
            if any(k in mn for k in ("window", "glass", "lamp", "lantern", "glow")) and not is_market:
                if "Emission Color" in bsdf.inputs:
                    bsdf.inputs["Emission Color"].default_value = (1.0, 0.70, 0.30, 1.0)
                    bsdf.inputs["Emission Strength"].default_value = 0.85
        for node in mat.node_tree.nodes:
            if node.type == "TEX_IMAGE" and node.image and node.image.name not in seen_imgs:
                seen_imgs.add(node.image.name)
                keep_sign = is_market and any(k in (node.image.name + mn).lower() for k in ("sign", "atlas", "menu", "paper", "card"))
                max_dim = 1024 if keep_sign else 512
                _grade_and_scale_image(node.image, max_dim=max_dim, keep_sign_bright=keep_sign)

    stem = Path(relpath).stem
    tris, kb = _export(relpath, stem)
    print(f"[BLENDER WORLD] {relpath:46s} tris={old_tris:6d} -> {tris:6d}  size={kb:6.1f} KB")


def process_cc0(relpath: str, tint_hex: str, roughness: float, metallic: float, dec_ratio: float, tmp_dir: Path) -> None:
    _reset()
    donor = _fetch_donor(relpath, tmp_dir)
    bpy.ops.import_scene.gltf(filepath=str(donor))
    old_tris = _count_tris()

    # Crisp 256px hand-painted wood/bamboo/iron texture (soft AO seams + bright edge wear)
    tint = np.clip(np.array(hex_c(tint_hex)[:3], dtype=np.float32) * 1.12 + 0.03, 0.0, 1.0)
    dark_ao = np.clip(tint * 0.45, 0.05, 0.38)
    size = 256
    rng = np.random.default_rng(hash(relpath) & 0xFFFF)
    yy, xx = np.mgrid[0:size, 0:size].astype(np.float32) / float(size)
    yi, xi = np.mgrid[0:size, 0:size]
    px = np.ones((size, size, 4), dtype=np.float32)
    if "bambooleaf" in relpath:
        pat = np.sin(xx * math.pi * 10.0) * np.cos(yy * math.pi * 10.0)
        rgb = tint[None, None, :] * (0.86 + 0.44 * (pat * 0.5 + 0.5))[:, :, None]
        hi = pat > 0.55
        rgb[hi] = np.clip(rgb[hi] * 1.24 + np.array([0.08, 0.12, 0.02]), 0.0, 1.0)
    elif "bamboo" in relpath:
        seg = (yy * 6.0) % 1.0
        rgb = tint[None, None, :] * (0.84 + 0.32 * np.sin(xx * math.pi * 8.0))[:, :, None]
        rgb[(seg < 0.06) | (seg > 0.94)] = dark_ao * 0.8
        rgb[(seg > 0.06) & (seg < 0.13)] = np.clip(rgb[(seg > 0.06) & (seg < 0.13)] * 1.24, 0.0, 1.0)
    else:
        planks = 6
        pf = (yy * planks) % 1.0
        grain = 0.5 * np.sin(xx * math.pi * 12.0 + np.floor(yy * planks)) + 0.5 * rng.normal(0.0, 0.12, (size, size)).astype(np.float32)
        rgb = tint[None, None, :] * (0.94 + 0.16 * grain[:, :, None])
        rgb[(pf > 0.04) & (pf < 0.11)] = np.clip(rgb[(pf > 0.04) & (pf < 0.11)] * 1.22 + 0.04, 0.0, 1.0)
        ao = np.clip(np.minimum(pf / 0.045, (1.0 - pf) / 0.045), 0.0, 1.0)
        rgb = rgb * (0.62 + 0.38 * ao[:, :, None]) + dark_ao[None, None, :] * (0.38 * (1.0 - ao[:, :, None]))
        if "barrel" in relpath:
            hoop = (np.abs(yy - 0.18) < 0.042) | (np.abs(yy - 0.82) < 0.042)
            rgb[hoop] = np.array([0.36, 0.44, 0.46], dtype=np.float32)
            hoop_hi = (np.abs(yy - 0.15) < 0.01) | (np.abs(yy - 0.79) < 0.01)
            rgb[hoop_hi] = np.array([0.72, 0.78, 0.80], dtype=np.float32)
        riv = (((xi % 64) < 4) & (((yi % (size // planks)) - (size // (planks * 2))) ** 2 < 4))
        rgb[riv] = dark_ao * 0.65
    q = np.round(np.clip(rgb, 0.0, 1.0) * 9.0) / 9.0
    px[:, :, :3] = np.clip(rgb * 0.70 + q * 0.30, 0.0, 1.0)
    bimg = bpy.data.images.new(Path(relpath).stem + "_painted", width=size, height=size, alpha=False)
    bimg.pixels.foreach_set(px.ravel().tolist())
    bimg.pack()

    for mat in bpy.data.materials:
        mat.use_nodes = True
        nt = mat.node_tree
        bsdf = nt.nodes.get("Principled BSDF")
        if bsdf:
            bsdf.inputs["Roughness"].default_value = roughness
            bsdf.inputs["Metallic"].default_value = metallic
            if "Specular IOR Level" in bsdf.inputs:
                bsdf.inputs["Specular IOR Level"].default_value = 0.28
            for lnk in list(bsdf.inputs["Base Color"].links):
                nt.links.remove(lnk)
            tex = nt.nodes.new("ShaderNodeTexImage")
            tex.image = bimg
            has_vc = any(o.type == "MESH" and len(o.data.color_attributes) > 0 for o in bpy.context.scene.objects)
            if has_vc:
                vc = nt.nodes.new("ShaderNodeVertexColor")
                mix = nt.nodes.new("ShaderNodeMix")
                mix.data_type = "RGBA"
                mix.blend_type = "MULTIPLY"
                mix.inputs["Factor"].default_value = 0.32
                nt.links.new(tex.outputs["Color"], mix.inputs[6])
                nt.links.new(vc.outputs["Color"], mix.inputs[7])
                nt.links.new(mix.outputs[2], bsdf.inputs["Base Color"])
            else:
                nt.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])

    if dec_ratio < 0.99:
        for obj in bpy.context.scene.objects:
            if obj.type == "MESH" and len(obj.data.polygons) > 200:
                bpy.context.view_layer.objects.active = obj
                mod = obj.modifiers.new("Dec", "DECIMATE")
                mod.ratio = dec_ratio
                bpy.ops.object.modifier_apply(modifier=mod.name)

    for obj in bpy.context.scene.objects:
        if obj.type == "MESH" and len(obj.data.uv_layers) == 0:
            bpy.ops.object.select_all(action="DESELECT")
            obj.select_set(True)
            bpy.context.view_layer.objects.active = obj
            bpy.ops.object.mode_set(mode="EDIT")
            bpy.ops.mesh.select_all(action="SELECT")
            bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.02)
            bpy.ops.object.mode_set(mode="OBJECT")

    stem = Path(relpath).stem
    tris, kb = _export(relpath, stem)
    print(f"[BLENDER CC0]   {relpath:46s} tris={old_tris:6d} -> {tris:6d}  size={kb:6.1f} KB")


def process_flora(relpath: str, dec_ratio: float, tmp_dir: Path) -> None:
    _reset()
    donor = _fetch_donor(relpath, tmp_dir)
    bpy.ops.import_scene.gltf(filepath=str(donor))
    old_tris = _count_tris()

    # Vibrant puffy boomer-shooter stylized tropical canopy (readable emerald/lime/teal vs dark mud!)
    palette_map = {
        "leaf": "#458d5c",
        "frond": "#4ea064",
        "canopy": "#3d8556",
        "rib": "#688c52",
        "bark": "#694d38",
        "bark_ring": "#493527",
        "trunk": "#694d38",
    }
    for mat in bpy.data.materials:
        mat.use_nodes = True
        bsdf = mat.node_tree.nodes.get("Principled BSDF")
        if not bsdf:
            continue
        mn = mat.name.lower()
        bsdf.inputs["Roughness"].default_value = _roughness_for_name(mn, is_flora=True)
        if "Specular IOR Level" in bsdf.inputs:
            bsdf.inputs["Specular IOR Level"].default_value = 0.25
        if not bsdf.inputs["Base Color"].is_linked:
            for k, hx in palette_map.items():
                if k in mn:
                    bsdf.inputs["Base Color"].default_value = hex_c(hx)
                    break

    if dec_ratio < 0.99:
        for obj in bpy.context.scene.objects:
            if obj.type == "MESH" and len(obj.data.polygons) > 300:
                bpy.context.view_layer.objects.active = obj
                mod = obj.modifiers.new("DecOpt", "DECIMATE")
                mod.ratio = dec_ratio
                mod.use_collapse_triangulate = True
                bpy.ops.object.modifier_apply(modifier=mod.name)

    stem = Path(relpath).stem
    tris, kb = _export(relpath, stem)
    print(f"[BLENDER FLORA] {relpath:46s} tris={old_tris:6d} -> {tris:6d}  size={kb:6.1f} KB")


def main() -> None:
    print(f"=== Blender {bpy.app.version_string} World / Prop / Flora Unification ===")
    with tempfile.TemporaryDirectory() as td:
        tmp_dir = Path(td)
        for rel in BUILDINGS:
            process_building(rel, tmp_dir)
        for rel, tint, rgh, met, dr in CC0_PROPS:
            process_cc0(rel, tint, rgh, met, dr, tmp_dir)
        for rel, dr in FLORA:
            process_flora(rel, dr, tmp_dir)
    print("=== WORLD & FLORA UNIFICATION COMPLETE ===")


if __name__ == "__main__":
    main()
