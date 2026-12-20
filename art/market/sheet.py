"""Assemble review sheets from Blender renders without touching the source frames."""
from pathlib import Path
import sys

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
OUT = HERE.parent / "comparisons"
STEMS = [line.split()[1] for line in (HERE/"probe.log").read_text().splitlines()
         if line.startswith("PROBE ")]


def sheet(stems, views, columns, width, output):
    font = ImageFont.truetype("C:/Windows/Fonts/arial.ttf", 15)
    tiles = [(stem, view) for stem in stems for view in views]
    rows = (len(tiles)+columns-1)//columns
    board = Image.new("RGB", (columns*width, rows*(width+28)), "#172627")
    draw = ImageDraw.Draw(board)
    for i, (stem, view) in enumerate(tiles):
        x, y = (i % columns)*width, (i//columns)*(width+28)
        if stem == "trap" and view == "before" and len(views)>1:
            view = "matched"
        with Image.open(OUT/f"{stem}-{view}.png") as frame:
            board.paste(frame.resize((width, width), Image.Resampling.LANCZOS), (x, y))
        draw.text((x+8, y+width+4), f"{stem}   /   {view}", font=font, fill="#e0cba0")
    board.save(output)


if __name__ == "__main__":
    if sys.argv[1:] == ["before"]:
        sheet(STEMS, ["before"], 5, 195, HERE/"baseline.png")
    elif len(sys.argv) > 1:
        selected = sys.argv[1:]
        if not set(selected) <= set(STEMS):
            raise ValueError("Unknown market stem")
        sheet(selected, ["before", "after", "detail"], 3, 300, HERE/(selected[0]+"-review.png"))
    else:
        sheet(STEMS, ["after"], 5, 400, HERE/"preview.png")
