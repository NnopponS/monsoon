"""Compare staged Blender candidates to the original model contracts, without Godot."""
import json
import struct
import sys
from pathlib import Path


ART = Path(__file__).resolve().parent
ROOT = ART.parent
FAMILIES = ("people", "places", "spirits", "tools", "market")


def glb(path):
    data = path.read_bytes()
    magic, version, size, length, chunk = struct.unpack_from("<4sIII4s", data)
    if (magic, version, size, chunk) != (b"glTF", 2, len(data), b"JSON"):
        raise ValueError(f"Bad GLB header: {path}")
    doc = json.loads(data[20:20 + length])
    if not doc.get("meshes") or not doc.get("scenes"):
        raise ValueError(f"No scene geometry: {path}")
    return doc


def stats(doc):
    triangles = 0
    surfaces = 0
    for mesh in doc["meshes"]:
        for primitive in mesh["primitives"]:
            surfaces += 1
            if primitive.get("mode", 4) != 4:
                raise ValueError("Expected triangle lists")
            index = primitive.get("indices", primitive["attributes"]["POSITION"])
            triangles += doc["accessors"][index]["count"] // 3
    return triangles, surfaces


def names(doc, key):
    return {item["name"] for item in doc.get(key, []) if item.get("name")}


def joints(doc):
    return {doc["nodes"][i]["name"] for skin in doc.get("skins", []) for i in skin["joints"]}


def issues(source, candidate):
    for label, before, after in (
        ("joints", joints(source), joints(candidate)),
        ("clips", names(source, "animations"), names(candidate, "animations")),
        ("nodes", names(source, "nodes"), names(candidate, "nodes")),
    ):
        missing = sorted(before - after)
        if missing:
            yield f"{label} missing/renamed ({len(missing)}): {', '.join(missing[:3])}"
    for key in ("animations", "skins", "images"):
        if len(candidate.get(key, [])) < len(source.get(key, [])):
            yield f"fewer {key}"
    if any("uri" in entry and not entry["uri"].startswith("data:")
           for key in ("images", "buffers") for entry in candidate.get(key, [])):
        yield "external dependency"


def main():
    originals = sorted((ROOT / "assets").rglob("*.glb"))
    if not originals or len({p.stem for p in originals}) != len(originals):
        raise ValueError("Expected distinct source stems in assets/")
    rows = []
    warnings = 0
    pairs = 0
    for path in originals:
        source = glb(path)
        before = stats(source)
        locations = [ART / name for name in FAMILIES
                     if (ART / name / "exports" / path.name).is_file()]
        family = "-"
        after = ("-", "-")
        flags = []
        if len(locations) != 1:
            flags.append(f"expected one export, found {len(locations)}")
        else:
            folder, = locations
            family = folder.name
            master = folder / "masters" / (path.stem + ".blend")
            if not master.is_file() or not master.stat().st_size:
                flags.append("missing master")
            else:
                pairs += 1
            exported = folder / "exports" / path.name
            candidate = glb(exported)
            after = stats(candidate)
            flags.extend(issues(source, candidate))
            if path.read_bytes() == exported.read_bytes():
                flags.append("identical GLB")
        warnings += bool(flags)
        rows.append(f"| {path.relative_to(ROOT).as_posix()} | {family} | "
                    f"{before[0]} / {after[0]} | {before[1]} / {after[1]} | "
                    f"{'; '.join(flags) or 'checked'} |")
    summary = f"{pairs}/{len(originals)} pairs present. {warnings} rows need review."
    print(summary)
    if "--write" in sys.argv:
        (ART / "coverage.md").write_text(
            "# Source model coverage\n\n" + summary +
            "\n\nRun `python art/check_models.py --write` from the repository root. "
            "Counts are source / candidate per mesh definition, not rendered instances or draw calls. "
            "Checked means paired files and structural checks only. Verify skin deformation, sockets, "
            "material fidelity, performance and visual direction separately. Additional procedural "
            "models are outside this denominator.\n\n"
            "| Source | Family | Triangles | Primitives | Contract check |\n"
            "|---|---|---:|---:|---|\n" + "\n".join(rows) + "\n", encoding="utf-8")
    return int(bool(warnings))


if __name__ == "__main__":
    sys.exit(main())
