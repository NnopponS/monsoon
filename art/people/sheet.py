"""Match original, staged and refitted clothing at two fixed frames."""
from pathlib import Path
from PIL import Image, ImageDraw

here = Path(__file__).resolve().parent
sheet = Image.new("RGB",(1800,1256),"#172627")
draw = ImageDraw.Draw(sheet)
for row,clip in enumerate(("Inspect_Ledger","Walk")):
    for col,name in enumerate(("source","candidate","refit")):
        x,y = col*600,row*628
        sheet.paste(Image.open(here/(clip+"-"+name+".png")),(x,y))
        draw.text((x+12,y+605),name+" / "+clip,fill="#e0cba0")
sheet.save(here/"shoulders.png")
