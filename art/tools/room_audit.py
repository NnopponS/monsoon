"""Blender inventory by connected component, with bounds in world millimetres."""
from pathlib import Path
from collections import Counter
import sys
import json
import bpy

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path[:0] = [str(HERE), str(HERE.parent/"market")]
from build import load
from produce import pieces


def measure():
    rows = []
    for obj in bpy.context.scene.objects:
        if obj.type != "MESH":
            continue
        costs = Counter()
        for face in obj.data.polygons:
            costs[face.vertices[0]] += len(face.vertices)-2
        for name, points, low, high in pieces(obj):
            rows.append(dict(node=obj.name, material=name, triangles=sum(costs[i] for i in points),
                             bounds_mm=[round(v*1000, 2) for v in (*low, *high)]))
    return sorted(rows, key=lambda r: -r["triangles"])


if __name__ == "__main__":
    load(HERE/"exports/room_set.glb")
    rows = measure()
    assert sum(r["triangles"] for r in rows) == 30084
    (HERE/"room_parts.json").write_text(json.dumps(rows, indent=1))
    for r in rows[:8]:
        print("PART", r)
