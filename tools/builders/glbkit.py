"""Shared deterministic GLB builder, same pipeline as the Mali store (pure python, Y-up metric).
Usage: kit = GlbKit(); kit.box(...); kit.write(path, textures={...})
x across facade, +z into structure, floor y=0 unless noted."""
import struct, json, io, math, random
from collections import defaultdict
import numpy as np
from PIL import Image


class GlbKit:
    def __init__(self, seed=2547):
        self.groups = defaultdict(lambda: defaultdict(lambda: [[], [], [], []]))
        self.group = 'Main'
        self.rng = random.Random(seed)
        self.props = {}  # mat name -> (rgb color, texture bytes or None, opts)

    def mat(self, name, color, texture=None, metallic=0.0, roughness=0.86, emissive=None):
        self.props[name] = (color, texture, metallic, roughness, emissive)

    def face(self, mat, pts, uv=None):
        pts = np.array(pts, float)
        n = np.cross(pts[1] - pts[0], pts[2] - pts[0])
        n /= np.linalg.norm(n)
        L = np.linalg.norm(pts[1] - pts[0])
        H = np.linalg.norm(pts[-1] - pts[0])
        if uv is None:
            a, b = self.rng.random(), self.rng.random()
            if L > H:
                uv = [(a, b), (a, b + L / 2.1), (a + H / .88, b + L / 2.1), (a + H / .88, b)]
            else:
                uv = [(a, b), (a + L / .88, b), (a + L / .88, b + H / 2.1), (a, b + H / 2.1)]
        p, nn, uvs, idx = self.groups[self.group][mat]
        i = len(p)
        p.extend(pts.tolist())
        nn.extend([n.tolist()] * len(pts))
        uvs.extend(uv[:len(pts)])
        idx.extend([i, i + 1, i + 2])
        if len(pts) == 4:
            idx.extend([i, i + 2, i + 3])

    def box(self, x, y, z, w, h, d, mat, rx=0, rz=0, ry=0):
        ax, az, ay = math.radians(rx), math.radians(rz), math.radians(ry)
        pts = []
        for a, b, c in [(-1, -1, -1), (1, -1, -1), (1, 1, -1), (-1, 1, -1), (-1, -1, 1), (1, -1, 1), (1, 1, 1), (-1, 1, 1)]:
            a, b, c = a * w / 2, b * h / 2, c * d / 2
            b, c = b * math.cos(ax) - c * math.sin(ax), b * math.sin(ax) + c * math.cos(ax)
            a, b = a * math.cos(az) - b * math.sin(az), a * math.sin(az) + b * math.cos(az)
            a, c = a * math.cos(ay) - c * math.sin(ay), a * math.sin(ay) + c * math.cos(ay)
            pts.append((x + a, y + b, z + c))
        for f in [(1, 0, 3, 2), (4, 5, 6, 7), (0, 4, 7, 3), (5, 1, 2, 6), (3, 7, 6, 2), (4, 0, 1, 5)]:
            self.face(mat, [pts[i] for i in f])

    def vessel(self, x, y, z, rings, mat, n=12):
        for (h0, r0), (h1, r1) in zip(rings, rings[1:]):
            for k in range(n):
                t1, t0 = math.tau * (k + 1) / n, math.tau * k / n
                def pt(h, r, t):
                    return (x + r * math.cos(t), y + h, z + r * math.sin(t))
                self.face(mat, [pt(h0, r0, t1), pt(h0, r0, t0), pt(h1, r1, t0), pt(h1, r1, t1)])
        h, r = rings[-1]
        for i in range(n):
            self.face(mat, [(x, y + h, z), (x + r * math.cos(math.tau * (i + 1) / n), y + h, z + r * math.sin(math.tau * (i + 1) / n)), (x + r * math.cos(math.tau * i / n), y + h, z + r * math.sin(math.tau * i / n))])

    def write(self, path, generator='MONSOON glbkit'):
        blob = bytearray()
        views = []
        acc = []
        materials = []
        images = []
        textures = []
        meshes = []
        nodes = []

        def view(data, target=None):
            while len(blob) % 4:
                blob.append(0)
            i = len(views)
            d = {'buffer': 0, 'byteOffset': len(blob), 'byteLength': len(data)}
            if target:
                d['target'] = target
            views.append(d)
            blob.extend(data)
            return i

        def accessor(vals, typ, tag):
            a = np.array(vals, dtype='<u4' if typ == 'SCALAR' else '<f4')
            d = {'bufferView': view(a.tobytes(), tag), 'componentType': 5125 if typ == 'SCALAR' else 5126, 'count': len(a), 'type': typ}
            d.update(min=np.atleast_1d(a.min(axis=0)).tolist(), max=np.atleast_1d(a.max(axis=0)).tolist())
            acc.append(d)
            return len(acc) - 1

        def tex(data, name):
            mime = 'image/png' if data[:4] == b'\x89PNG' else 'image/jpeg'
            images.append({'name': name, 'mimeType': mime, 'bufferView': view(data)})
            textures.append({'source': len(images) - 1, 'sampler': 0})
            return len(textures) - 1

        mat_index = {}
        for k, (color, texture, metallic, roughness, emissive) in self.props.items():
            m = {'name': k, 'pbrMetallicRoughness': {'baseColorFactor': list(color) + [1], 'metallicFactor': metallic, 'roughnessFactor': roughness}}
            if texture is not None:
                m['pbrMetallicRoughness']['baseColorTexture'] = {'index': tex(texture, k)}
            if emissive:
                m['emissiveFactor'] = list(emissive)
            mat_index[k] = len(materials)
            materials.append(m)

        for name, mats in self.groups.items():
            prim = []
            for m, (p, n, u, idx) in mats.items():
                prim.append({'attributes': {'POSITION': accessor(p, 'VEC3', 34962), 'NORMAL': accessor(n, 'VEC3', 34962), 'TEXCOORD_0': accessor(u, 'VEC2', 34962)}, 'indices': accessor(idx, 'SCALAR', 34963), 'material': mat_index[m]})
            nodes.append({'name': name, 'mesh': len(meshes)})
            meshes.append({'name': name, 'primitives': prim})
        while len(blob) % 4:
            blob.append(0)
        g = {'asset': {'version': '2.0', 'generator': generator}, 'scene': 0, 'scenes': [{'nodes': list(range(len(nodes)))}], 'nodes': nodes, 'meshes': meshes, 'buffers': [{'byteLength': len(blob)}], 'bufferViews': views, 'accessors': acc, 'materials': materials, 'textures': textures, 'images': images, 'samplers': [{'wrapS': 10497, 'wrapT': 10497}]}
        j = json.dumps(g, separators=(',', ':')).encode()
        j += b' ' * (-len(j) % 4)
        with open(path, 'wb') as f:
            f.write(b'glTF' + struct.pack('<II', 2, 28 + len(j) + len(blob)) + struct.pack('<I4s', len(j), b'JSON') + j + struct.pack('<I4s', len(blob), b'BIN\0') + blob)
        tris = sum(len(v[3]) // 3 for m in self.groups.values() for v in m.values())
        print(f'{path}: {len(nodes)} parts, {tris} triangles.')
