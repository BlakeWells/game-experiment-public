"""Draws the wallet: its icon for the bag, and how it lies on the floor. Run it from the project's folder. It uses no generations."""
from PIL import Image, ImageDraw

OUT = "art/clothes/"
EDGE, DARK, MID, LIGHT, SHINE = "#20140e", "#4a2f20", "#6e4a33", "#8a6146", "#a87d5c"

# Folded, seen from the front: two cards look out at the top.
icon = Image.new("RGBA", (36, 30))
d = ImageDraw.Draw(icon)
d.rectangle((5, 1, 29, 12), fill="#dedcd2", outline="#5f6468")
d.rectangle((6, 2, 28, 4), fill="#2f5b60")
d.rectangle((3, 4, 27, 14), fill="#c9ccc4", outline="#5f6468")
d.rectangle((4, 6, 26, 7), fill="#51606f")
d.rounded_rectangle((0, 8, 35, 29), 3, fill=MID, outline=EDGE)
d.line((3, 9, 32, 9), fill=SHINE)
d.line((1, 11, 1, 26), fill=LIGHT)
d.line((3, 28, 32, 28), fill=DARK)
d.line((34, 11, 34, 26), fill=DARK)
for x in range(4, 32, 3):  # the seam
    d.point([(x, 11), (x, 26)], fill=LIGHT)
for x, y in [(8, 16), (9, 16), (10, 17), (20, 22), (21, 22), (22, 21), (13, 23), (27, 14)]:  # worn
    d.point((x, y), fill=LIGHT)
d.rectangle((25, 15, 35, 21), fill=DARK, outline=EDGE)
d.rectangle((27, 17, 29, 19), fill="#c9a75a", outline="#7a5a26")
icon.save(OUT + "icon_wallet.png")

floor = Image.new("RGBA", (12, 5))
d = ImageDraw.Draw(floor)
d.line((2, 0, 8, 0), fill="#c9ccc4")
d.rectangle((0, 1, 11, 4), fill=MID, outline=EDGE)
d.line((1, 1, 10, 1), fill=SHINE)
d.point((9, 2), fill="#c9a75a")
floor.save(OUT + "floor_wallet.png")
