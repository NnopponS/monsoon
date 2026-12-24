"""Phase 2C — Upgrade stilt_house.glb and house_v0..v3.glb into distinct
Thai village architectural variants while preserving floor height (y=1.7m),
doorway/stair clearance (-Z), and khlong_tan.gd _shelter() compatibility.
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
    TEAL_DK,
    ZINC_DK,
    ZINC_LT,
    GLBEditor,
    MeshBuf,
    hex_lin,
    paint_bamboo_weave,
    paint_corrugated_zinc,
    paint_earth,
    paint_foliage,
    paint_wood_planks,
)

PROPS_DIR = REPO_ROOT / "assets/models/props"


def _add_ong_jar(mb: MeshBuf, cx: float, by: float, cz: float, scale: float = 1.0) -> None:
    prof = [
        (0.14 * scale, by),
        (0.24 * scale, by + 0.14 * scale),
        (0.26 * scale, by + 0.34 * scale),
        (0.21 * scale, by + 0.50 * scale),
        (0.18 * scale, by + 0.58 * scale),
        (0.22 * scale, by + 0.62 * scale),
    ]
    mb.add_lathe(prof, center=(cx, 0.0, cz), sides=12)


def _add_fish_trap(mb: MeshBuf, cx: float, cy: float, cz: float) -> None:
    # Woven bamboo lob fish trap hanging beneath eaves
    mb.add_lathe(
        [(0.04, -0.34), (0.14, -0.22), (0.17, 0.0), (0.13, 0.22), (0.05, 0.32)],
        center=(cx, cy, cz),
        sides=10,
        rot_xyz=(0.0, 0.0, 1.38),
    )


def _add_house_dressing(ed: GLBEditor, variant: str) -> None:
    # Keep static mesh node index 0 intact; append a fresh dressing node or primitives on last mesh
    m_idx = len(ed.d["meshes"]) - 1
    bamb_m = ed.add_material("Porch Bamboo", tex_img=paint_bamboo_weave(256, "#9c7e4c", "#4c3820", 501), roughness=0.88)
    clay_m = ed.add_material("Glazed Ong Clay", tex_img=paint_earth(128, "#6e3d28", "#331e14", 502), roughness=0.62)
    teal_m = ed.add_material("Painted Teal Wood", tex_img=paint_wood_planks(256, TEAL, TEAL_DK, 6, 0.0, seed=503), roughness=0.84)
    ox_m = ed.add_material("Oxide Awning Zinc", tex_img=paint_corrugated_zinc(256, OXIDE, RUST, 14, 0.25, seed=504), roughness=0.72, metallic=0.25)
    ivory_m = ed.add_material("Aged Ivory Trim", tex_img=paint_wood_planks(256, PAPER, "#968566", 8, 0.0, seed=505), roughness=0.86)
    leaf_m = ed.add_material("Hanging Fern", tex_img=paint_foliage(128, "#294635", "#517556", 506), roughness=0.86)
    brass_m = ed.add_material("Porch Lantern Brass", (*hex_lin(BRASS), 1.0), roughness=0.40, metallic=0.72, emissive=(0.35, 0.22, 0.08))
    teak_m = ed.add_material("Seasoned Teak Trim", tex_img=paint_wood_planks(256, TEAK_MD, TEAK_DK, 8, 0.0, seed=507), roughness=0.88)

    if variant in ("stilt_house", "house_v0"):
        # Fisherman's Dark Teak House: hanging fish trap, clay ong jar on porch, bamboo blind
        bmb = MeshBuf()
        _add_fish_trap(bmb, -1.85, 2.75, -2.55)
        # Rolled bamboo blind under front eave (cleared from door center x=0)
        bmb.add_tube([(-2.15, 3.28, -2.42), (-0.85, 3.28, -2.42)], 0.065, sides=8)
        bmb.add_tube([(0.85, 3.28, -2.42), (2.15, 3.28, -2.42)], 0.065, sides=8)
        ed.add_static_buf(m_idx, bmb, bamb_m)
        cmb = MeshBuf()
        _add_ong_jar(cmb, -1.75, 1.70, -2.18, 0.95)
        ed.add_static_buf(m_idx, cmb, clay_m)
        # Teal louver trim accent panels flanking door
        tmb = MeshBuf()
        tmb.add_box((-1.52, 2.65, -2.04), (0.86, 0.08, 0.06))
        tmb.add_box((1.52, 2.65, -2.04), (0.86, 0.08, 0.06))
        ed.add_static_buf(m_idx, tmb, teal_m)

    elif variant == "house_v1":
        # Canal-Teal Weaver/Shopkeeper House: propped oxide rain awning, carved gable trim, hanging ferns, drying rail
        amb = MeshBuf()
        amb.add_corrugated_sheet((0.0, 3.30, -2.75), 3.6, 1.15, waves=14, amp=0.025, rot_xyz=(0.30, 0.0, 0.0))
        ed.add_static_buf(m_idx, amb, ox_m)
        tmb = MeshBuf()
        # Awning bamboo/teak props cleared to outer edges so stair path stays open
        tmb.add_tube([(-1.72, 1.70, -3.15), (-1.72, 3.12, -3.15)], 0.042, sides=6)
        tmb.add_tube([(1.72, 1.70, -3.15), (1.72, 3.12, -3.15)], 0.042, sides=6)
        # Under-stilt drying rail & woven bench
        tmb.add_tube([(-1.9, 0.92, -0.6), (1.9, 0.92, -0.6)], 0.032, sides=6)
        ed.add_static_buf(m_idx, tmb, teak_m)
        imb = MeshBuf()
        # Front gable fascia band
        imb.add_box((0.0, 3.55, -2.26), (4.6, 0.14, 0.05))
        ed.add_static_buf(m_idx, imb, ivory_m)
        lmb = MeshBuf()
        for fx in (-1.45, 1.45):
            lmb.add_sphere((fx, 2.75, -2.85), (0.24, 0.18, 0.22), 10, 7, noise_amp=0.18, seed=int((fx + 2) * 10))
        ed.add_static_buf(m_idx, lmb, leaf_m)

    elif variant == "house_v2":
        # Compact Ochre-Bamboo Elder Cottage: crossed Thai kalae gable finials, rattan rail, stacked firewood, spirit shelf
        tmb = MeshBuf()
        # Crossed northern/central kalae roof finials at ridge ends
        for gz in (-2.05, 1.85):
            tmb.add_box((-0.18, 5.10, gz), (0.06, 0.65, 0.05), rot_xyz=(0.0, 0.0, 0.42))
            tmb.add_box((0.18, 5.10, gz), (0.06, 0.65, 0.05), rot_xyz=(0.0, 0.0, -0.42))
        # Stacked firewood pile beneath stilts
        for row in range(3):
            for col in range(5):
                tmb.add_tube([(-1.2 + col * 0.14, 0.08 + row * 0.10, -0.8), (-1.2 + col * 0.14, 0.08 + row * 0.10, -0.15)], 0.048, sides=6)
        ed.add_static_buf(m_idx, tmb, teak_m)
        bmb = MeshBuf()
        # Small rattan porch rail & woven wall panel overlays
        bmb.add_box((-1.55, 2.25, -1.92), (1.15, 0.07, 0.05))
        bmb.add_box((1.55, 2.25, -1.92), (1.15, 0.07, 0.05))
        bmb.add_box((-1.95, 2.65, 0.0), (0.06, 1.65, 2.8))
        bmb.add_box((1.95, 2.65, 0.0), (0.06, 1.65, 2.8))
        ed.add_static_buf(m_idx, bmb, bamb_m)
        imb = MeshBuf()
        # Small brass-lit porch spirit shelf
        imb.add_box((1.48, 2.75, -1.98), (0.36, 0.04, 0.24))
        ed.add_static_buf(m_idx, imb, ivory_m)
        lmb = MeshBuf()
        lmb.add_sphere((1.48, 2.86, -1.98), (0.04, 0.08, 0.04), 8, 6)
        ed.add_static_buf(m_idx, lmb, brass_m)

    elif variant == "house_v3":
        # Indigo-Shutter Carpenter's House: side lean-to awning, lattice balustrade, porch lantern cage, number board
        tmb = MeshBuf()
        # Side lean-to awning posts (X+)
        tmb.add_tube([(3.15, 0.0, -1.6), (3.15, 2.65, -1.6)], 0.06, sides=6)
        tmb.add_tube([(3.15, 0.0, 1.2), (3.15, 2.65, 1.2)], 0.06, sides=6)
        # Porch lattice balustrade segments (cleared from stair opening)
        for bx in (-2.05, -1.75, -1.45, 1.45, 1.75, 2.05):
            tmb.add_box((bx, 2.15, -2.06), (0.04, 0.72, 0.04))
        ed.add_static_buf(m_idx, tmb, teak_m)
        amb = MeshBuf()
        amb.add_corrugated_sheet((2.85, 2.82, -0.2), 1.35, 3.2, waves=8, amp=0.02, rot_xyz=(0.0, 0.0, -0.28))
        ed.add_static_buf(m_idx, amb, ox_m)
        # Warm brass hanging porch lantern beside doorway
        lmb = MeshBuf()
        lmb.add_tube([(0.98, 3.35, -2.28), (0.98, 2.98, -2.28)], 0.012, sides=4)
        lmb.add_lathe([(0.06, 2.80), (0.10, 2.86), (0.09, 2.96), (0.04, 3.00)], center=(0.98, 0.0, -2.28), sides=8)
        ed.add_static_buf(m_idx, lmb, brass_m)
        # Pale painted Thai house number plate
        imb = MeshBuf()
        imb.add_box((-0.95, 2.96, -2.08), (0.28, 0.16, 0.025))
        ed.add_static_buf(m_idx, imb, ivory_m)


def rebuild_all() -> None:
    configs = {
        "stilt_house": {
            "dark": (TEAK_DK, "#21150e", 0.35, 11),
            "pale": (TEAK_MD, "#342216", 0.25, 12),
            "teak": ("#5c3b26", TEAK_DK, 0.20, 13),
            "zinc": (ZINC_LT, OXIDE, 0.36, 14),
        },
        "house_v0": {
            "dark": ("#3a2518", "#20130c", 0.38, 21),
            "pale": ("#593824", "#2f1e13", 0.28, 22),
            "teak": ("#5e3c25", "#362214", 0.24, 23),
            "zinc": ("#5d706e", RUST, 0.42, 24),
        },
        "house_v1": {
            "dark": (TEAL_DK, "#152c2b", 0.26, 31),
            "pale": ("#687c76", "#3b4c47", 0.20, 32),
            "teak": (TEAL, TEAL_DK, 0.22, 33),
            "zinc": (OXIDE, "#5a281d", 0.30, 34),
        },
        "house_v2": {
            "dark": ("#452e1e", "#26180f", 0.34, 41),
            "pale": ("#9c7e4e", "#5b4528", 0.18, 42),
            "teak": ("#85673e", "#4b3820", 0.20, 43),
            "zinc": ("#42494a", RUST, 0.48, 44),
        },
        "house_v3": {
            "dark": ("#2e3945", "#1c232b", 0.28, 51),
            "pale": ("#8f6541", "#573b24", 0.15, 52),
            "teak": ("#765034", "#472f1e", 0.18, 53),
            "zinc": ("#5c6e73", OXIDE, 0.28, 54),
        },
    }
    for name, c in configs.items():
        rel = f"assets/models/props/{name}.glb"
        ed = GLBEditor(rel)
        # Tone down bright linear donor material factors so trims/cement never blow out white
        for m in ed.d.get("materials", []):
            mn = m.get("name", "")
            if mn == "cement":
                m["pbrMetallicRoughness"]["baseColorFactor"] = [0.16, 0.17, 0.16, 1.0]
            elif mn == "zinc_rust":
                m["pbrMetallicRoughness"]["baseColorFactor"] = [0.28, 0.16, 0.11, 1.0]
            elif "painted salvage" in mn:
                m["pbrMetallicRoughness"]["baseColorFactor"] = [0.32, 0.30, 0.28, 1.0]
        # Replace the 4 embedded house textures (0=darkwood, 1=pale, 2=teak, 3=zinc)
        ed.replace_image(0, paint_wood_planks(512, c["dark"][0], c["dark"][1], 10, c["dark"][2], seed=c["dark"][3]), fmt="PNG")
        if name == "house_v2":
            ed.replace_image(1, paint_bamboo_weave(512, c["pale"][0], c["pale"][1], seed=c["pale"][3]), fmt="PNG")
            ed.replace_image(2, paint_bamboo_weave(512, c["teak"][0], c["teak"][1], seed=c["teak"][3]), fmt="PNG")
        else:
            ed.replace_image(1, paint_wood_planks(512, c["pale"][0], c["pale"][1], 9, c["pale"][2], seed=c["pale"][3]), fmt="PNG")
            ed.replace_image(2, paint_wood_planks(512, c["teak"][0], c["teak"][1], 12, c["teak"][2], seed=c["teak"][3]), fmt="PNG")
        ed.replace_image(3, paint_corrugated_zinc(512, c["zinc"][0], c["zinc"][1], 22, c["zinc"][2], seed=c["zinc"][3]), fmt="PNG")
        _add_house_dressing(ed, name)
        ed.save(PROPS_DIR / f"{name}.glb")
        print(f"rebuilt {name}.glb")


if __name__ == "__main__":
    rebuild_all()
