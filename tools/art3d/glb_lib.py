"""Shared binary glTF 2.0 editor/builder, procedural geometry primitives,
and painterly 2004 Thai Flood Noir texture generators for MONSOON Phase 2.
Zero AI rasters — deterministic NumPy + Pillow synthesis only.
"""
from __future__ import annotations

import io
import json
import math
import struct
import subprocess
from pathlib import Path
from typing import Iterable, Optional, Sequence

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

REPO_ROOT = Path(__file__).resolve().parents[2]
DONOR_COMMIT = "2abecc6"

# Unified 2004 Thai Flood Noir Palette
INK = "#172627"
DEEP = "#0e1819"
TEAL = "#316360"
TEAL_DK = "#1f4240"
OXIDE = "#9c4831"
RUST = "#6e3426"
BRASS = "#d79841"
PAPER = "#e0cba0"
IVORY = "#f5ecd4"
MIST = "#7ba8b0"
TEAK_DK = "#3b2619"
TEAK_MD = "#5a3a26"
TEAK_LT = "#7d5438"
ZINC_LT = "#6a7b79"
ZINC_DK = "#3d4d4c"

TYPES = {5126: "<f4", 5125: "<u4", 5123: "<u2", 5121: "u1"}
TYPE_WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def hex_rgb(h: str) -> tuple[int, int, int]:
    h = h.lstrip("#")
    return (int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16))


def hex_lin(h: str) -> tuple[float, float, float]:
    return tuple((c / 255.0) ** 2.2 for c in hex_rgb(h))


def read_donor_bytes(relpath: str, ref: str = DONOR_COMMIT) -> bytes:
    """Read pristine donor GLB from git commit so generators stay idempotent."""
    try:
        return subprocess.check_output(
            ["git", "show", f"{ref}:{relpath}"], cwd=REPO_ROOT, stderr=subprocess.DEVNULL
        )
    except subprocess.CalledProcessError:
        return (REPO_ROOT / relpath).read_bytes()


def _pad4(buf: bytearray) -> None:
    rem = len(buf) % 4
    if rem:
        buf.extend(b"\x00" * (4 - rem))


def _img_bytes(im: Image.Image, fmt: str = "PNG") -> tuple[bytes, str]:
    bio = io.BytesIO()
    if fmt.upper() in ("JPG", "JPEG"):
        im.convert("RGB").save(bio, format="JPEG", quality=88, optimize=True)
        return bio.getvalue(), "image/jpeg"
    im.save(bio, format="PNG", optimize=True)
    return bio.getvalue(), "image/png"


class GLBEditor:
    """Loss-minimizing editor for existing rigged or multi-material GLB files."""

    def __init__(self, relpath: str, ref: str = DONOR_COMMIT):
        self.relpath = relpath
        raw = read_donor_bytes(relpath, ref)
        if raw[:4] != b"glTF":
            raise ValueError(f"Not a valid GLB: {relpath}")
        jlen = int.from_bytes(raw[12:16], "little")
        self.d = json.loads(raw[20 : 20 + jlen].decode("utf-8"))
        self.bin = bytearray(raw[20 + jlen + 8 :])

    def read_accessor(self, idx: int) -> np.ndarray:
        a = self.d["accessors"][idx]
        bv = self.d["bufferViews"][a["bufferView"]]
        w = TYPE_WIDTH[a["type"]]
        off = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
        return np.frombuffer(
            self.bin, TYPES[a["componentType"]], count=a["count"] * w, offset=off
        ).reshape(-1, w).copy()

    def add_accessor(
        self, arr: np.ndarray, kind: int = 5126, target: Optional[int] = None
    ) -> int:
        a = np.asarray(arr, dtype=TYPES[kind])
        if a.ndim == 1:
            a = a.reshape(-1, 1)
        if not np.isfinite(a).all():
            raise ValueError(f"Non-finite values in accessor for {self.relpath}")
        _pad4(self.bin)
        bv_off = len(self.bin)
        raw = a.tobytes()
        self.bin.extend(raw)
        bv = {"buffer": 0, "byteOffset": bv_off, "byteLength": len(raw)}
        if target is not None:
            bv["target"] = target
        self.d.setdefault("bufferViews", []).append(bv)
        tname = {1: "SCALAR", 2: "VEC2", 3: "VEC3", 4: "VEC4"}[a.shape[1]]
        acc = {
            "bufferView": len(self.d["bufferViews"]) - 1,
            "componentType": kind,
            "count": int(a.shape[0]),
            "type": tname,
            "min": [float(v) if kind == 5126 else int(v) for v in a.min(axis=0)],
            "max": [float(v) if kind == 5126 else int(v) for v in a.max(axis=0)],
        }
        self.d.setdefault("accessors", []).append(acc)
        return len(self.d["accessors"]) - 1

    def get_image(self, img_idx: int) -> Image.Image:
        im_d = self.d["images"][img_idx]
        bv = self.d["bufferViews"][im_d["bufferView"]]
        off = bv.get("byteOffset", 0)
        return Image.open(io.BytesIO(self.bin[off : off + bv["byteLength"]])).convert("RGBA")

    def replace_image(self, img_idx: int, im: Image.Image, fmt: str = "PNG") -> None:
        raw, mime = _img_bytes(im, fmt)
        _pad4(self.bin)
        off = len(self.bin)
        self.bin.extend(raw)
        bv_idx = len(self.d.setdefault("bufferViews", []))
        self.d["bufferViews"].append(
            {"buffer": 0, "byteOffset": off, "byteLength": len(raw)}
        )
        self.d["images"][img_idx]["bufferView"] = bv_idx
        self.d["images"][img_idx]["mimeType"] = mime

    def add_texture(self, im: Image.Image, name: str = "tex", fmt: str = "PNG") -> int:
        raw, mime = _img_bytes(im, fmt)
        _pad4(self.bin)
        off = len(self.bin)
        self.bin.extend(raw)
        bv_idx = len(self.d.setdefault("bufferViews", []))
        self.d["bufferViews"].append(
            {"buffer": 0, "byteOffset": off, "byteLength": len(raw)}
        )
        img_idx = len(self.d.setdefault("images", []))
        self.d["images"].append({"bufferView": bv_idx, "mimeType": mime, "name": name})
        tex_idx = len(self.d.setdefault("textures", []))
        self.d["textures"].append({"source": img_idx})
        return tex_idx

    def add_material(
        self,
        name: str,
        base_color: Sequence[float] = (1.0, 1.0, 1.0, 1.0),
        tex_img: Optional[Image.Image] = None,
        roughness: float = 0.85,
        metallic: float = 0.0,
        emissive: Sequence[float] = (0.0, 0.0, 0.0),
        double_sided: bool = True,
        alpha_mode: str = "OPAQUE",
        fmt: str = "PNG",
    ) -> int:
        pbr = {
            "baseColorFactor": [float(c) for c in base_color],
            "metallicFactor": float(metallic),
            "roughnessFactor": float(roughness),
        }
        if tex_img is not None:
            pbr["baseColorTexture"] = {"index": self.add_texture(tex_img, name, fmt)}
        mat = {"name": name, "pbrMetallicRoughness": pbr, "doubleSided": double_sided}
        if any(e > 0 for e in emissive):
            mat["emissiveFactor"] = [float(e) for e in emissive]
        if alpha_mode != "OPAQUE":
            mat["alphaMode"] = alpha_mode
        self.d.setdefault("materials", []).append(mat)
        return len(self.d["materials"]) - 1

    def bone_index(self, bone_name: str, skin_idx: int = 0) -> int:
        joints = self.d["skins"][skin_idx]["joints"]
        names = [self.d["nodes"][ni]["name"] for ni in joints]
        return names.index(bone_name)

    def add_skinned_buf(
        self, mesh_idx: int, mb: "MeshBuf", mat_idx: int, bone_name: str, skin_idx: int = 0
    ) -> None:
        pos, nrm, uv, col, idx = mb.finalize()
        if len(pos) == 0:
            return
        bi = self.bone_index(bone_name, skin_idx)
        jarr = np.zeros((len(pos), 4), dtype="<u2")
        jarr[:, 0] = bi
        warr = np.zeros((len(pos), 4), dtype="<f4")
        warr[:, 0] = 1.0
        attrs = {
            "POSITION": self.add_accessor(pos, 5126, 34962),
            "NORMAL": self.add_accessor(nrm, 5126, 34962),
            "TEXCOORD_0": self.add_accessor(uv, 5126, 34962),
            "JOINTS_0": self.add_accessor(jarr, 5123, 34962),
            "WEIGHTS_0": self.add_accessor(warr, 5126, 34962),
        }
        if mb.has_colors:
            attrs["COLOR_0"] = self.add_accessor(col, 5126, 34962)
        ind_kind = 5125 if idx.max() >= 65535 else 5123
        prim = {
            "attributes": attrs,
            "indices": self.add_accessor(idx.astype(TYPES[ind_kind]), ind_kind, 34963),
            "material": mat_idx,
        }
        self.d["meshes"][mesh_idx]["primitives"].append(prim)

    def add_static_buf(self, mesh_idx: int, mb: "MeshBuf", mat_idx: int) -> None:
        pos, nrm, uv, col, idx = mb.finalize()
        if len(pos) == 0:
            return
        attrs = {
            "POSITION": self.add_accessor(pos, 5126, 34962),
            "NORMAL": self.add_accessor(nrm, 5126, 34962),
            "TEXCOORD_0": self.add_accessor(uv, 5126, 34962),
        }
        if mb.has_colors:
            attrs["COLOR_0"] = self.add_accessor(col, 5126, 34962)
        ind_kind = 5125 if idx.max() >= 65535 else 5123
        prim = {
            "attributes": attrs,
            "indices": self.add_accessor(idx.astype(TYPES[ind_kind]), ind_kind, 34963),
            "material": mat_idx,
        }
        self.d["meshes"][mesh_idx]["primitives"].append(prim)

    def clear_mesh_by_name(self, target_name: str) -> None:
        """Detach any node referencing a mesh matching target_name."""
        bad_nodes = set()
        for ni, n in enumerate(self.d.get("nodes", [])):
            if "mesh" in n:
                mname = self.d["meshes"][n["mesh"]].get("name", "")
                if mname == target_name or n.get("name", "") == target_name:
                    bad_nodes.add(ni)
        if not bad_nodes:
            return
        for ni in bad_nodes:
            self.d["nodes"][ni].pop("mesh", None)
            self.d["nodes"][ni].pop("skin", None)
        for n in self.d.get("nodes", []):
            if "children" in n:
                n["children"] = [c for c in n["children"] if c not in bad_nodes]
        for sc in self.d.get("scenes", []):
            if "nodes" in sc:
                sc["nodes"] = [c for c in sc["nodes"] if c not in bad_nodes]

    def save(self, out_path: Path) -> None:
        _pad4(self.bin)
        self.d["buffers"][0]["byteLength"] = len(self.bin)
        jraw = json.dumps(self.d, separators=(",", ":")).encode("utf-8")
        jrem = len(jraw) % 4
        if jrem:
            jraw += b" " * (4 - jrem)
        total = 12 + 8 + len(jraw) + 8 + len(self.bin)
        out_path.parent.mkdir(parents=True, exist_ok=True)
        out_path.write_bytes(
            struct.pack("<4sIII4s", b"glTF", 2, total, len(jraw), b"JSON")
            + jraw
            + struct.pack("<I4s", len(self.bin), b"BIN\x00")
            + bytes(self.bin)
        )


class MeshBuf:
    """Procedural mesh accumulator outputting glTF-ready arrays (+Y up, -Z fwd)."""

    def __init__(self, use_colors: bool = False):
        self.pos: list[tuple[float, float, float]] = []
        self.uv: list[tuple[float, float]] = []
        self.col: list[tuple[float, float, float, float]] = []
        self.idx: list[int] = []
        self.has_colors = use_colors

    def vert(
        self,
        p: Sequence[float],
        uv: Sequence[float] = (0.0, 0.0),
        color: Optional[Sequence[float]] = None,
    ) -> int:
        self.pos.append((float(p[0]), float(p[1]), float(p[2])))
        self.uv.append((float(uv[0]), float(uv[1])))
        if self.has_colors:
            if color is None:
                self.col.append((1.0, 1.0, 1.0, 1.0))
            elif len(color) == 3:
                self.col.append((float(color[0]), float(color[1]), float(color[2]), 1.0))
            else:
                self.col.append(tuple(float(c) for c in color[:4]))
        return len(self.pos) - 1

    def tri(self, a: int, b: int, c: int) -> None:
        self.idx.extend((a, b, c))

    def quad(self, a: int, b: int, c: int, d: int) -> None:
        self.idx.extend((a, b, c, a, c, d))

    def add_box(
        self,
        center: Sequence[float],
        size: Sequence[float],
        rot_xyz: Sequence[float] = (0.0, 0.0, 0.0),
        uv_scale: float = 1.0,
        color: Optional[Sequence[float]] = None,
    ) -> None:
        cx, cy, cz = center
        hx, hy, hz = size[0] * 0.5, size[1] * 0.5, size[2] * 0.5
        R = euler_matrix(*rot_xyz)
        faces = [
            # (corners, face_u_len, face_v_len)
            ([(-hx, -hy, hz), (hx, -hy, hz), (hx, hy, hz), (-hx, hy, hz)], size[0], size[1]),
            ([(hx, -hy, -hz), (-hx, -hy, -hz), (-hx, hy, -hz), (hx, hy, -hz)], size[0], size[1]),
            ([(-hx, -hy, -hz), (-hx, -hy, hz), (-hx, hy, hz), (-hx, hy, -hz)], size[2], size[1]),
            ([(hx, -hy, hz), (hx, -hy, -hz), (hx, hy, -hz), (hx, hy, hz)], size[2], size[1]),
            ([(-hx, hy, hz), (hx, hy, hz), (hx, hy, -hz), (-hx, hy, -hz)], size[0], size[2]),
            ([(-hx, -hy, -hz), (hx, -hy, -hz), (hx, -hy, hz), (-hx, -hy, hz)], size[0], size[2]),
        ]
        c_vec = np.array([cx, cy, cz], dtype=np.float64)
        for corners, uw, vh in faces:
            uvs = [(0, vh * uv_scale), (uw * uv_scale, vh * uv_scale), (uw * uv_scale, 0), (0, 0)]
            ids = [self.vert(R @ np.array(p) + c_vec, u, color) for p, u in zip(corners, uvs)]
            self.quad(*ids)

    def add_tube(
        self,
        points: Sequence[Sequence[float]],
        radii: Sequence[float] | float,
        sides: int = 8,
        cap_start: bool = True,
        cap_end: bool = True,
        uv_v_scale: float = 1.0,
        twist: float = 0.0,
        squash_x: float = 1.0,
        squash_z: float = 1.0,
        color_fn=None,
    ) -> None:
        pts = [np.array(p, dtype=np.float64) for p in points]
        n = len(pts)
        if n < 2:
            return
        rs = radii if isinstance(radii, (list, tuple, np.ndarray)) else [float(radii)] * n
        rings = []
        b1_prev = None
        v_acc = 0.0
        for i, p in enumerate(pts):
            if i > 0:
                v_acc += float(np.linalg.norm(p - pts[i - 1]))
            tang = pts[min(i + 1, n - 1)] - pts[max(i - 1, 0)]
            tl = np.linalg.norm(tang)
            tang = tang / tl if tl > 1e-6 else np.array([0.0, 1.0, 0.0])
            if b1_prev is None:
                ref = np.array([0.0, 0.0, 1.0]) if abs(float(np.dot(tang, np.array([0.0, 0.0, 1.0])))) < 0.90 else np.array([1.0, 0.0, 0.0])
                b1 = np.cross(tang, ref)
            else:
                # Parallel transport prevents 90-degree flips and pinched bowties
                b1 = b1_prev - float(np.dot(b1_prev, tang)) * tang
                if float(np.linalg.norm(b1)) < 1e-4:
                    ref = np.array([0.0, 0.0, 1.0]) if abs(float(np.dot(tang, np.array([0.0, 0.0, 1.0])))) < 0.90 else np.array([1.0, 0.0, 0.0])
                    b1 = np.cross(tang, ref)
            b1 /= max(1e-6, float(np.linalg.norm(b1)))
            b2 = np.cross(tang, b1)
            b1_prev = b1
            r = float(rs[i])
            col = color_fn(i / max(1, n - 1)) if color_fn else None
            ring = []
            for j in range(sides + 1):
                a = math.tau * j / sides + twist * i
                off = b1 * (math.cos(a) * r * squash_x) + b2 * (math.sin(a) * r * squash_z)
                ring.append(self.vert(p + off, (j / sides, v_acc * uv_v_scale), col))
            rings.append(ring)
        for i in range(n - 1):
            r0, r1 = rings[i], rings[i + 1]
            for j in range(sides):
                self.quad(r0[j], r0[j + 1], r1[j + 1], r1[j])
        if cap_start:
            c0 = self.vert(pts[0], (0.5, 0.5), color_fn(0.0) if color_fn else None)
            for j in range(sides):
                self.tri(c0, rings[0][j + 1], rings[0][j])
        if cap_end:
            c1 = self.vert(pts[-1], (0.5, 0.5), color_fn(1.0) if color_fn else None)
            for j in range(sides):
                self.tri(c1, rings[-1][j], rings[-1][j + 1])

    def add_sphere(
        self,
        center: Sequence[float],
        radius: Sequence[float] | float,
        u_segs: int = 14,
        v_segs: int = 10,
        rot_xyz: Sequence[float] = (0.0, 0.0, 0.0),
        color: Optional[Sequence[float]] = None,
        noise_amp: float = 0.0,
        seed: int = 0,
    ) -> None:
        rx, ry, rz = (radius, radius, radius) if isinstance(radius, (int, float)) else radius
        R = euler_matrix(*rot_xyz)
        c_vec = np.array(center, dtype=np.float64)
        grid = []
        for iv in range(v_segs + 1):
            v = iv / v_segs
            phi = math.pi * v
            sp, cp = math.sin(phi), math.cos(phi)
            row = []
            for iu in range(u_segs + 1):
                u = iu / u_segs
                th = math.tau * u
                mod = 1.0
                if noise_amp > 0:
                    mod += noise_amp * (
                        math.sin(th * 3.0 + phi * 2.0 + seed) * 0.6
                        + math.cos(th * 5.0 - phi * 3.0 + seed * 1.7) * 0.4
                    )
                local = np.array([math.cos(th) * sp * rx * mod, cp * ry * mod, math.sin(th) * sp * rz * mod])
                row.append(self.vert(R @ local + c_vec, (u, v), color))
            grid.append(row)
        for iv in range(v_segs):
            for iu in range(u_segs):
                a, b = grid[iv][iu], grid[iv][iu + 1]
                c, d = grid[iv + 1][iu + 1], grid[iv + 1][iu]
                if iv > 0:
                    self.tri(a, b, d)
                if iv < v_segs - 1:
                    self.tri(b, c, d)

    def add_lathe(
        self,
        profile: Sequence[tuple[float, float]],
        center: Sequence[float] = (0.0, 0.0, 0.0),
        sides: int = 16,
        rot_xyz: Sequence[float] = (0.0, 0.0, 0.0),
        color: Optional[Sequence[float]] = None,
        double_ring_wobble: float = 0.0,
    ) -> None:
        """profile is list of (radius, y_local)."""
        R = euler_matrix(*rot_xyz)
        c_vec = np.array(center, dtype=np.float64)
        rings = []
        m = len(profile)
        for ip, (rad, yl) in enumerate(profile):
            v = ip / max(1, m - 1)
            row = []
            for j in range(sides + 1):
                u = j / sides
                a = math.tau * u
                wr = rad + double_ring_wobble * math.sin(a * 3.0 + ip * 0.7)
                local = np.array([math.cos(a) * wr, yl, math.sin(a) * wr])
                row.append(self.vert(R @ local + c_vec, (u, v), color))
            rings.append(row)
        for ip in range(m - 1):
            r0, r1 = rings[ip], rings[ip + 1]
            for j in range(sides):
                self.quad(r0[j], r1[j], r1[j + 1], r0[j + 1])

    def add_ribbon_grid(
        self,
        cols: int,
        rows: int,
        point_fn,
        double_sided: bool = False,
        color_fn=None,
    ) -> None:
        grid = []
        for r in range(rows + 1):
            v = r / rows
            row = []
            for c in range(cols + 1):
                u = c / cols
                p = point_fn(u, v)
                col = color_fn(u, v) if color_fn else None
                row.append(self.vert(p, (u, v), col))
            grid.append(row)
        for r in range(rows):
            for c in range(cols):
                a, b = grid[r][c], grid[r][c + 1]
                c1, d = grid[r + 1][c + 1], grid[r + 1][c]
                self.quad(a, b, c1, d)
                if double_sided:
                    self.quad(a, d, c1, b)

    def add_corrugated_sheet(
        self,
        center: Sequence[float],
        width: float,
        length: float,
        waves: int = 12,
        amp: float = 0.025,
        thick: float = 0.015,
        rot_xyz: Sequence[float] = (0.0, 0.0, 0.0),
        color: Optional[Sequence[float]] = None,
    ) -> None:
        R = euler_matrix(*rot_xyz)
        c_vec = np.array(center, dtype=np.float64)
        cols = waves * 2
        top_grid, bot_grid = [], []
        for r in range(2):
            v = float(r)
            z = (v - 0.5) * length
            trow, brow = [], []
            for c in range(cols + 1):
                u = c / cols
                x = (u - 0.5) * width
                y = math.sin(u * waves * math.tau) * amp
                trow.append(self.vert(R @ np.array([x, y + thick * 0.5, z]) + c_vec, (u, v), color))
                brow.append(self.vert(R @ np.array([x, y - thick * 0.5, z]) + c_vec, (u, v), color))
            top_grid.append(trow)
            bot_grid.append(brow)
        for c in range(cols):
            self.quad(top_grid[0][c], top_grid[1][c], top_grid[1][c + 1], top_grid[0][c + 1])
            self.quad(bot_grid[0][c + 1], bot_grid[1][c + 1], bot_grid[1][c], bot_grid[0][c])
            self.quad(top_grid[0][c], top_grid[0][c + 1], bot_grid[0][c + 1], bot_grid[0][c])
            self.quad(top_grid[1][c + 1], top_grid[1][c], bot_grid[1][c], bot_grid[1][c + 1])

    def finalize(self) -> tuple[np.ndarray, np.ndarray, np.ndarray, np.ndarray, np.ndarray]:
        if not self.pos or not self.idx:
            return (
                np.zeros((0, 3), dtype="<f4"),
                np.zeros((0, 3), dtype="<f4"),
                np.zeros((0, 2), dtype="<f4"),
                np.zeros((0, 4), dtype="<f4"),
                np.zeros((0,), dtype="<u4"),
            )
        pos = np.array(self.pos, dtype="<f4")
        uv = np.array(self.uv, dtype="<f4")
        idx = np.array(self.idx, dtype="<u4")
        col = np.array(self.col, dtype="<f4") if self.has_colors else np.zeros((0, 4), dtype="<f4")
        nrm = np.zeros_like(pos, dtype=np.float64)
        tris = idx.reshape(-1, 3)
        v0 = pos[tris[:, 0]].astype(np.float64)
        v1 = pos[tris[:, 1]].astype(np.float64)
        v2 = pos[tris[:, 2]].astype(np.float64)
        fn = np.cross(v1 - v0, v2 - v0)
        np.add.at(nrm, tris[:, 0], fn)
        np.add.at(nrm, tris[:, 1], fn)
        np.add.at(nrm, tris[:, 2], fn)
        lens = np.linalg.norm(nrm, axis=1, keepdims=True)
        bad = lens[:, 0] < 1e-8
        nrm[bad] = np.array([0.0, 1.0, 0.0])
        lens[bad] = 1.0
        nrm = (nrm / lens).astype("<f4")
        return pos, nrm, uv, col, idx


def euler_matrix(rx: float, ry: float, rz: float) -> np.ndarray:
    cx, sx = math.cos(rx), math.sin(rx)
    cy, sy = math.cos(ry), math.sin(ry)
    cz, sz = math.cos(rz), math.sin(rz)
    Rx = np.array([[1, 0, 0], [0, cx, -sx], [0, sx, cx]], dtype=np.float64)
    Ry = np.array([[cy, 0, sy], [0, 1, 0], [-sy, 0, cy]], dtype=np.float64)
    Rz = np.array([[cz, -sz, 0], [sz, cz, 0], [0, 0, 1]], dtype=np.float64)
    return Ry @ Rx @ Rz


class GLBBuilder:
    """Builds clean standalone binary glTF 2.0 files from named MeshBuf parts."""

    def __init__(self):
        self.bin = bytearray()
        self.d = {
            "asset": {"version": "2.0", "generator": "MONSOON art3d"},
            "scene": 0,
            "scenes": [{"nodes": []}],
            "nodes": [],
            "meshes": [],
            "materials": [],
            "textures": [],
            "images": [],
            "bufferViews": [],
            "accessors": [],
            "buffers": [{"byteLength": 0}],
        }

    def _add_acc(self, arr: np.ndarray, kind: int = 5126, target: Optional[int] = None) -> int:
        a = np.asarray(arr, dtype=TYPES[kind])
        if a.ndim == 1:
            a = a.reshape(-1, 1)
        if not np.isfinite(a).all():
            raise ValueError("Non-finite value in GLBBuilder accessor")
        _pad4(self.bin)
        off = len(self.bin)
        raw = a.tobytes()
        self.bin.extend(raw)
        bv = {"buffer": 0, "byteOffset": off, "byteLength": len(raw)}
        if target is not None:
            bv["target"] = target
        self.d["bufferViews"].append(bv)
        tname = {1: "SCALAR", 2: "VEC2", 3: "VEC3", 4: "VEC4"}[a.shape[1]]
        self.d["accessors"].append(
            {
                "bufferView": len(self.d["bufferViews"]) - 1,
                "componentType": kind,
                "count": int(a.shape[0]),
                "type": tname,
                "min": [float(v) if kind == 5126 else int(v) for v in a.min(axis=0)],
                "max": [float(v) if kind == 5126 else int(v) for v in a.max(axis=0)],
            }
        )
        return len(self.d["accessors"]) - 1

    def add_material(
        self,
        name: str,
        base_color: Sequence[float] = (1.0, 1.0, 1.0, 1.0),
        tex_img: Optional[Image.Image] = None,
        roughness: float = 0.85,
        metallic: float = 0.0,
        emissive: Sequence[float] = (0.0, 0.0, 0.0),
        double_sided: bool = True,
        alpha_mode: str = "OPAQUE",
        fmt: str = "PNG",
    ) -> int:
        pbr = {
            "baseColorFactor": [float(c) for c in base_color],
            "metallicFactor": float(metallic),
            "roughnessFactor": float(roughness),
        }
        if tex_img is not None:
            raw, mime = _img_bytes(tex_img, fmt)
            _pad4(self.bin)
            off = len(self.bin)
            self.bin.extend(raw)
            bv_idx = len(self.d["bufferViews"])
            self.d["bufferViews"].append(
                {"buffer": 0, "byteOffset": off, "byteLength": len(raw)}
            )
            img_idx = len(self.d["images"])
            self.d["images"].append({"bufferView": bv_idx, "mimeType": mime, "name": name})
            tex_idx = len(self.d["textures"])
            self.d["textures"].append({"source": img_idx})
            pbr["baseColorTexture"] = {"index": tex_idx}
        mat = {"name": name, "pbrMetallicRoughness": pbr, "doubleSided": double_sided}
        if any(e > 0 for e in emissive):
            mat["emissiveFactor"] = [float(e) for e in emissive]
        if alpha_mode != "OPAQUE":
            mat["alphaMode"] = alpha_mode
        self.d["materials"].append(mat)
        return len(self.d["materials"]) - 1

    def add_part(self, name: str, mb: MeshBuf, mat_idx: int) -> None:
        pos, nrm, uv, col, idx = mb.finalize()
        if len(pos) == 0:
            return
        attrs = {
            "POSITION": self._add_acc(pos, 5126, 34962),
            "NORMAL": self._add_acc(nrm, 5126, 34962),
            "TEXCOORD_0": self._add_acc(uv, 5126, 34962),
        }
        if mb.has_colors:
            attrs["COLOR_0"] = self._add_acc(col, 5126, 34962)
        ind_kind = 5125 if idx.max() >= 65535 else 5123
        prim = {
            "attributes": attrs,
            "indices": self._add_acc(idx.astype(TYPES[ind_kind]), ind_kind, 34963),
            "material": mat_idx,
        }
        mi = len(self.d["meshes"])
        self.d["meshes"].append({"name": name, "primitives": [prim]})
        ni = len(self.d["nodes"])
        self.d["nodes"].append({"name": name, "mesh": mi})
        self.d["scenes"][0]["nodes"].append(ni)

    def save(self, out_path: Path) -> None:
        _pad4(self.bin)
        self.d["buffers"][0]["byteLength"] = len(self.bin)
        jraw = json.dumps(self.d, separators=(",", ":")).encode("utf-8")
        jrem = len(jraw) % 4
        if jrem:
            jraw += b" " * (4 - jrem)
        total = 12 + 8 + len(jraw) + 8 + len(self.bin)
        out_path.parent.mkdir(parents=True, exist_ok=True)
        out_path.write_bytes(
            struct.pack("<4sIII4s", b"glTF", 2, total, len(jraw), b"JSON")
            + jraw
            + struct.pack("<I4s", len(self.bin), b"BIN\x00")
            + bytes(self.bin)
        )


# ---------- Painterly 2004 Thai Flood Noir Texture Generators ----------

def _fbm_grid(h: int, w: int, seed: int, octaves: int = 4, stretch_y: float = 1.0) -> np.ndarray:
    rng = np.random.default_rng(seed)
    out = np.zeros((h, w), dtype=np.float32)
    amp = 0.5
    norm = 0.0
    for o in range(octaves):
        sh = max(2, int(round((2 ** (o + 2)) * stretch_y)))
        sw = max(2, 2 ** (o + 2))
        grid = rng.random((sh, sw), dtype=np.float32)
        im = Image.fromarray((grid * 255).astype(np.uint8)).resize((w, h), Image.BICUBIC)
        out += (np.asarray(im, dtype=np.float32) / 255.0) * amp
        norm += amp
        amp *= 0.5
    return out / max(1e-6, norm)


def paint_wood_planks(
    size: int = 512,
    base_hex: str = TEAK_MD,
    grain_hex: str = TEAK_DK,
    planks: int = 8,
    waterline: float = 0.0,
    moss_hex: str = "#2f4034",
    seed: int = 1,
    vertical: bool = False,
) -> Image.Image:
    h = w = size
    base = np.array(hex_rgb(base_hex), dtype=np.float32)
    grain_c = np.array(hex_rgb(grain_hex), dtype=np.float32)
    moss = np.array(hex_rgb(moss_hex), dtype=np.float32)
    n1 = _fbm_grid(h, w, seed, 4, stretch_y=0.25 if not vertical else 3.5)
    n2 = _fbm_grid(h, w, seed + 17, 3, stretch_y=1.0)
    rng = np.random.default_rng(seed + 31)
    y_idx = np.linspace(0, 1, h, dtype=np.float32)[:, None]
    x_idx = np.linspace(0, 1, w, dtype=np.float32)[None, :]
    coord = x_idx if vertical else y_idx
    pid = np.floor(coord * planks).astype(np.int32).clip(0, planks - 1)
    plank_var = rng.uniform(0.84, 1.14, size=planks).astype(np.float32)[pid]
    seam = np.abs((coord * planks) - np.round(coord * planks)) < 0.032
    img = base[None, None, :] * plank_var[:, :, None]
    g_mix = np.clip((n1 - 0.35) * 1.65, 0.0, 1.0)
    img = img * (1.0 - g_mix[:, :, None] * 0.45) + grain_c[None, None, :] * (g_mix[:, :, None] * 0.45)
    img += (n2[:, :, None] - 0.5) * 20.0
    img[np.broadcast_to(seam, (h, w))] *= 0.42
    if waterline > 0:
        wgrad = np.clip((y_idx - (1.0 - waterline) + (n2 - 0.5) * 0.12) / max(0.08, waterline * 0.4), 0.0, 1.0)
        img = img * (1.0 - wgrad[:, :, None] * 0.62) + (moss * 0.72)[None, None, :] * (wgrad[:, :, None] * 0.62)
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB")


def paint_corrugated_zinc(
    size: int = 512,
    base_hex: str = ZINC_LT,
    rust_hex: str = OXIDE,
    ribs: int = 20,
    rust_amt: float = 0.34,
    seed: int = 7,
) -> Image.Image:
    h = w = size
    base = np.array(hex_rgb(base_hex), dtype=np.float32)
    rust = np.array(hex_rgb(rust_hex), dtype=np.float32)
    ink = np.array(hex_rgb(INK), dtype=np.float32)
    x = np.linspace(0, 1, w, dtype=np.float32)[None, :]
    y = np.linspace(0, 1, h, dtype=np.float32)[:, None]
    wave = 0.5 + 0.5 * np.sin(x * ribs * math.tau)
    n_rust = _fbm_grid(h, w, seed, 4, stretch_y=1.8)
    n_fine = _fbm_grid(h, w, seed + 23, 3, stretch_y=0.6)
    img = base[None, None, :] * (0.76 + 0.34 * wave[:, :, None])
    rmask = np.clip((n_rust - (0.66 - rust_amt * 0.55)) * 3.8, 0.0, 1.0)
    # Streak rust down from horizontal seam lines
    seam = np.exp(-((y - 0.5) / 0.035) ** 2) * 0.55
    rmask = np.clip(rmask + seam * (0.4 + 0.6 * n_fine), 0.0, 1.0)
    img = img * (1.0 - rmask[:, :, None] * 0.85) + rust[None, None, :] * (rmask[:, :, None] * 0.85)
    # Horizontal overlap shadow
    ov = np.abs(y - 0.5) < 0.008
    img[np.broadcast_to(ov, (h, w))] = img[np.broadcast_to(ov, (h, w))] * 0.35 + ink * 0.65
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB")


def paint_bamboo_weave(
    size: int = 512, base_hex: str = "#8f754a", dark_hex: str = "#4c3923", seed: int = 11
) -> Image.Image:
    h = w = size
    base = np.array(hex_rgb(base_hex), dtype=np.float32)
    dark = np.array(hex_rgb(dark_hex), dtype=np.float32)
    y = np.arange(h)[:, None] // 16
    x = np.arange(w)[None, :] // 16
    checker = (x + y) % 2
    in_y = (np.arange(h)[:, None] % 16) / 16.0
    in_x = (np.arange(w)[None, :] % 16) / 16.0
    bevel = np.where(checker == 0, np.sin(in_y * math.pi), np.sin(in_x * math.pi))
    n = _fbm_grid(h, w, seed, 3)
    img = base[None, None, :] * (0.62 + 0.44 * bevel[:, :, None]) + (n[:, :, None] - 0.5) * 28.0
    gap = np.where(checker == 0, (in_y < 0.08) | (in_y > 0.92), (in_x < 0.08) | (in_x > 0.92))
    img[gap] = dark
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB")


def paint_fabric(
    size: int = 256,
    base_hex: str = TEAL,
    stripe_hex: Optional[str] = None,
    seed: int = 3,
    plaid: bool = False,
) -> Image.Image:
    h = w = size
    base = np.array(hex_rgb(base_hex), dtype=np.float32)
    n = _fbm_grid(h, w, seed, 3)
    y = np.arange(h)[:, None]
    x = np.arange(w)[None, :]
    weave = 0.93 + 0.07 * (((x + y) % 4) < 2)
    img = base[None, None, :] * weave[:, :, None] + (n[:, :, None] - 0.5) * 22.0
    if stripe_hex:
        sc = np.array(hex_rgb(stripe_hex), dtype=np.float32)
        if plaid:
            sm = ((y % 48) < 8) | ((x % 48) < 6)
            img = np.where(sm[:, :, None], img * 0.78 + sc * 0.22, img)
        else:
            sm = ((y % 32) < 4) & ((x % 8) < 6)
            img = np.where(sm[:, :, None], img * 0.88 + sc * 0.12, img)
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB")


def paint_foliage(
    size: int = 256, base_hex: str = "#2a4437", tip_hex: str = "#4c6c56", seed: int = 19
) -> Image.Image:
    h = w = size
    c0 = np.array(hex_rgb(base_hex), dtype=np.float32)
    c1 = np.array(hex_rgb(tip_hex), dtype=np.float32)
    im = Image.new("RGB", (w, h), hex_rgb(base_hex))
    draw = ImageDraw.Draw(im)
    rng = np.random.default_rng(seed)
    for _ in range(360):
        lx, ly = int(rng.integers(0, w)), int(rng.integers(0, h))
        r = int(rng.integers(6, 20))
        t = float(rng.random())
        col = tuple(int(np.clip(c0[k] * (1 - t) + c1[k] * t + rng.integers(-12, 12), 0, 255)) for k in range(3))
        draw.ellipse((lx - r, ly - r // 2, lx + r, ly + r // 2), fill=col)
    arr = np.asarray(im, dtype=np.float32)
    n = _fbm_grid(h, w, seed + 9, 3)
    arr += (n[:, :, None] - 0.5) * 20.0
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB")


def paint_earth(size: int = 256, base_hex: str = "#5b3626", dark_hex: str = "#2c1d16", seed: int = 41) -> Image.Image:
    h = w = size
    c0 = np.array(hex_rgb(base_hex), dtype=np.float32)
    c1 = np.array(hex_rgb(dark_hex), dtype=np.float32)
    n = _fbm_grid(h, w, seed, 4)
    img = c0[None, None, :] * (0.65 + 0.55 * n[:, :, None]) + c1[None, None, :] * (0.35 * (1.0 - n[:, :, None]))
    return Image.fromarray(np.clip(img, 0, 255).astype(np.uint8), "RGB")


def paint_stylized_face(
    size: int = 512,
    skin_hex: str = "#c59472",
    shadow_hex: str = "#8a5c44",
    hair_hex: str = "#1c1f22",
    lip_hex: str = "#8f4e45",
    brow_w: int = 12,
    eye_h: int = 22,
    elder: bool = False,
    stubble: bool = False,
    feminine: bool = False,
    ghostly: bool = False,
) -> Image.Image:
    """Paint a cohesive gouache-stylized Thai face into a 512x512 UV portrait tile.
    Matches Phase 1 portraits: ink-softened brows, clear warm catchlights, sculpted cheek planes.
    """
    S = size
    im = Image.new("RGB", (S, S), hex_rgb(skin_hex))
    draw = ImageDraw.Draw(im, "RGBA")
    sk = hex_rgb(skin_hex)
    sh = hex_rgb(shadow_hex)
    hr = hex_rgb(hair_hex)
    lp = hex_rgb(lip_hex)
    ink = (22, 28, 30) if not ghostly else (18, 28, 32)
    ivory = (238, 232, 214) if not ghostly else (175, 206, 210)

    # Soft cheek/temple sculptural shading (gouache planes)
    draw.ellipse((0, int(S * 0.14), int(S * 0.24), int(S * 0.88)), fill=(*sh, 42))
    draw.ellipse((int(S * 0.76), int(S * 0.14), S, int(S * 0.88)), fill=(*sh, 42))
    draw.ellipse((int(S * 0.16), int(S * 0.78), int(S * 0.84), S), fill=(*sh, 38))
    # Subtle warm cheekbone plane
    cheek_col = (196, 114, 96, 26) if feminine and not ghostly else (*sh, 18)
    draw.ellipse((int(S * 0.16), int(S * 0.50), int(S * 0.36), int(S * 0.64)), fill=cheek_col)
    draw.ellipse((int(S * 0.64), int(S * 0.50), int(S * 0.84), int(S * 0.64)), fill=cheek_col)

    # Forehead light plane
    hi = tuple(min(255, int(c * 1.12 + 12)) for c in sk)
    draw.ellipse((int(S * 0.28), int(S * 0.18), int(S * 0.72), int(S * 0.38)), fill=(*hi, 65))

    # Hairline band across top
    draw.rectangle((0, 0, S, int(S * 0.17)), fill=(*hr, 255))
    if feminine:
        draw.polygon([(0, int(S * 0.17)), (int(S * 0.22), int(S * 0.17)), (int(S * 0.08), int(S * 0.36)), (0, int(S * 0.36))], fill=(*hr, 240))
        draw.polygon([(S, int(S * 0.17)), (int(S * 0.78), int(S * 0.17)), (int(S * 0.92), int(S * 0.36)), (S, int(S * 0.36))], fill=(*hr, 240))
    for i in range(18):
        hx = int(i * S / 17)
        draw.line([(hx, 0), (hx + (8 if i % 2 else -6), int(S * 0.20))], fill=(*ink, 75), width=4)

    # Orbital shadow & brows
    for sx in (-1, 1):
        ex = int(S * (0.5 + sx * 0.20))
        ey = int(S * 0.40)
        draw.ellipse((ex - 58, ey - 32, ex + 58, ey + 34), fill=(*sh, 85 if not ghostly else 155))
        # Brow
        bx0, bx1 = ex - 54, ex + 54
        arch = -12 if feminine else -5
        by_in = ey - 38 + (2 if sx == -1 else 2)
        by_out = ey - 34 + (0 if elder else arch)
        pts_b = [(ex - sx * 52, by_in), (ex, ey - 46 + arch), (ex + sx * 52, by_out)]
        draw.line(pts_b, fill=(*hr, 235), width=brow_w, joint="curve")
        # Eye
        eh = eye_h
        if not ghostly:
            draw.ellipse((ex - 40, ey - eh // 2, ex + 40, ey + eh // 2 + 4), fill=(*ivory, 245))
            draw.ellipse((ex - 16, ey - eh // 2 - 1, ex + 16, ey + eh // 2 + 3), fill=(36, 28, 25, 255))
            draw.ellipse((ex - 8, ey - 6, ex + 8, ey + 8), fill=(12, 12, 14, 255))
            # Catchlight
            draw.ellipse((ex - 9, ey - 8, ex - 2, ey - 1), fill=(248, 240, 220, 255))
        else:
            draw.ellipse((ex - 42, ey - eh // 2 - 4, ex + 42, ey + eh // 2 + 10), fill=(16, 26, 28, 255))
            draw.ellipse((ex - 10, ey - 4, ex + 10, ey + 8), fill=(123, 168, 176, 175))
        # Upper lash line
        draw.arc((ex - 44, ey - eh // 2 - 3, ex + 44, ey + eh // 2 + 8), 190, 350, fill=(*ink, 255), width=8 if feminine else 6)
        if elder:
            draw.line([(ex + sx * 42, ey), (ex + sx * 58, ey - 5)], fill=(*sh, 130), width=3)
            draw.line([(ex + sx * 42, ey + 8), (ex + sx * 58, ey + 10)], fill=(*sh, 110), width=3)
            draw.arc((ex - 36, ey + 8, ex + 36, ey + 34), 15, 165, fill=(*sh, 120), width=3)

    # Nose bridge, shadow side & nostrils
    draw.polygon([(int(S * 0.45), int(S * 0.40)), (int(S * 0.50), int(S * 0.40)), (int(S * 0.48), int(S * 0.61)), (int(S * 0.43), int(S * 0.61))], fill=(*sh, 75))
    draw.line([(int(S * 0.51), int(S * 0.41)), (int(S * 0.51), int(S * 0.58))], fill=(*hi, 95), width=8)
    draw.ellipse((int(S * 0.43), int(S * 0.59), int(S * 0.57), int(S * 0.65)), fill=(*sh, 95))
    draw.ellipse((int(S * 0.44), int(S * 0.605), int(S * 0.48), int(S * 0.635)), fill=(*ink, 175))
    draw.ellipse((int(S * 0.52), int(S * 0.605), int(S * 0.56), int(S * 0.635)), fill=(*ink, 175))

    if elder:
        draw.line([(int(S * 0.39), int(S * 0.57)), (int(S * 0.32), int(S * 0.72))], fill=(*sh, 130), width=4)
        draw.line([(int(S * 0.61), int(S * 0.57)), (int(S * 0.68), int(S * 0.72))], fill=(*sh, 130), width=4)

    if stubble:
        draw.ellipse((int(S * 0.28), int(S * 0.66), int(S * 0.72), int(S * 0.96)), fill=(*hr, 38))
        draw.arc((int(S * 0.39), int(S * 0.64), int(S * 0.61), int(S * 0.73)), 190, 350, fill=(*hr, 105), width=8)

    # Mouth (calm, grounded expression — slight warmth for Mali)
    my = int(S * 0.74)
    if ghostly:
        draw.ellipse((int(S * 0.44), my - 10, int(S * 0.56), my + 12), fill=(26, 30, 32, 240))
    else:
        draw.polygon([(int(S * 0.39), my), (int(S * 0.50), my - 11), (int(S * 0.61), my), (int(S * 0.50), my + 14)], fill=(*lp, 200 if feminine else 160))
        smile = 5 if elder else 0
        draw.line([(int(S * 0.38), my - smile), (int(S * 0.50), my + 2), (int(S * 0.62), my - smile)], fill=(*ink, 195), width=4, joint="curve")
        draw.arc((int(S * 0.43), my + 8, int(S * 0.57), my + 24), 10, 170, fill=(*sh, 110), width=4)

    # Gouache brush grain overlay so it feels hand-painted, never plastic vector
    im = im.filter(ImageFilter.GaussianBlur(radius=0.8))
    arr = np.asarray(im, dtype=np.float32)
    grain = _fbm_grid(S, S, 77 + (11 if feminine else 0) + (5 if elder else 0), 3)
    arr += (grain[:, :, None] - 0.5) * 16.0
    return Image.fromarray(np.clip(arr, 0, 255).astype(np.uint8), "RGB")
