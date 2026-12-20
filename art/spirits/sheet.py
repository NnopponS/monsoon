"""Compare matching Stepsire renders."""
from pathlib import Path
from PIL import Image, ImageDraw

here = Path(__file__).resolve().parent
sheet = Image.new("RGB",(1200,1256),"#172627")
draw = ImageDraw.Draw(sheet)
for row,angle in enumerate(("front","side")):
    for col,name in enumerate(("full","near")):
        x,y = col*600,row*628
        sheet.paste(Image.open(here/(name+"-"+angle+".png")),(x,y))
        draw.text((x+12,y+605),name+" / "+angle,fill="#e0cba0")
sheet.save(here/"stepsire.png")
