from pathlib import Path
from PIL import Image, ImageDraw

here = Path(__file__).resolve().parent
sheet = Image.new("RGB",(1000,1096),"#172627")
draw = ImageDraw.Draw(sheet)
for row,stem in enumerate(("headwrap","field_hat","work_cap","carry_basket")):
    for col,body in enumerate(("player","villager_a","villager_b","villager_c")):
        if row==3 and col%2:
            continue
        source = here/(body+"-"+stem+".png")
        if source.exists():
            x,y = col*250,row*274
            sheet.paste(Image.open(source).resize((250,250)),(x,y))
            draw.text((x+10,y+254),body+" / "+stem,fill="#e0cba0")
sheet.save(here/"gear.png")
