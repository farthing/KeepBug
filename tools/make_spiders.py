"""The picture of the spider blue and red, side by side, from two captures of the same spot:
    python tools\\make_spiders.py media\\raw\\4-cleared_0.png media\\raw\\1-list_0.png media\\screens\\4-spider.png
"""
import sys
from PIL import Image, ImageDraw, ImageFont

BOX = (3330, 290, 3530, 420)  # the spider on the minimap, 3840x2160
W, H, GAP, FOOT = 600, 390, 20, 76
font = ImageFont.truetype(r"C:\Windows\Fonts\segoeui.ttf", 32)
out = Image.new("RGB", (W * 2 + GAP * 3, H + GAP + FOOT), (24, 26, 31))
draw = ImageDraw.Draw(out)
for i, (path, text, colour) in enumerate(((sys.argv[1], "Nothing caught", (79, 195, 247)), (sys.argv[2], "Something caught", (255, 100, 100)))):
    x = GAP + i * (W + GAP)
    out.paste(Image.open(path).convert("RGB").crop(BOX).resize((W, H), Image.LANCZOS), (x, GAP))
    draw.text((x + W // 2, H + GAP + FOOT // 2), text, font=font, fill=colour, anchor="mm")
out.save(sys.argv[3])
