"""Render each missing market reference with the same camera used at reimport."""
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(HERE.parent))
from compare import OUT, capture, SHOTS

if __name__ == "__main__":
    for line in (HERE / "probe.log").read_text().splitlines():
        if not line.startswith("PROBE "):
            continue
        stem = line.split()[1]
        metadata = OUT / (stem+".txt")
        png = OUT / (stem+"-before.png")
        if metadata.exists() and png.exists():
            continue
        source, = (HERE.parents[1] / "assets").rglob(stem+".glb")
        direction = SHOTS.get(stem, ("market", (.65, -1, .55)))[1]
        center, scale = capture(source, direction, png)
        metadata.write_text(" ".join(map(str, [*center, scale])), encoding="ascii")
        with (HERE / "TTD.md").open("a", encoding="utf8") as log:
            log.write(f"\n- {stem} baseline rendered. See ../comparisons/{png.name}, framing {scale:.4f} m.\n")
