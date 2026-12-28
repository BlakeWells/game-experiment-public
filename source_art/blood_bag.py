"""Draws the blood bag for the inventory and the floor, and the drop that stands for blood. Run it in the project folder."""
from PIL import Image, ImageDraw

EDGE, RED, DARK, SHINE = "#241316", "#86242a", "#5a151c", "#b0474a"
CLEAR, LABEL, GREY = "#9aa7ad", "#dcd8cb", "#8b8d88"


def bag():
    im = Image.new("RGBA", (26, 40))
    d = ImageDraw.Draw(im)
    d.rectangle((8, 0, 17, 4), fill=CLEAR)        # the flap it hangs by
    d.rectangle((11, 1, 14, 2), fill=(0, 0, 0, 0))
    d.rectangle((2, 4, 23, 33), fill=EDGE)
    d.rectangle((1, 6, 24, 31), fill=EDGE)
    d.rectangle((3, 5, 22, 32), fill=CLEAR)
    d.rectangle((3, 8, 22, 32), fill=RED)         # not quite full
    d.rectangle((19, 8, 22, 32), fill=DARK)
    d.rectangle((3, 30, 22, 32), fill=DARK)
    d.rectangle((4, 9, 4, 28), fill=SHINE)
    d.rectangle((7, 12, 18, 25), fill=LABEL)
    d.rectangle((9, 14, 12, 18), fill=RED)        # O
    d.rectangle((10, 15, 11, 17), fill=LABEL)
    d.rectangle((14, 16, 16, 16), fill=RED)       # negative
    d.rectangle((9, 21, 16, 21), fill=GREY)
    d.rectangle((9, 23, 14, 23), fill=GREY)
    for x in (7, 12, 17):                         # ports, the middle one with the line on it
        d.rectangle((x, 34, x + 1, 36), fill=CLEAR)
    d.rectangle((12, 37, 13, 39), fill=RED)
    return im


def lying():
    im = Image.new("RGBA", (19, 7))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 2, 15, 6), fill=EDGE)
    d.rectangle((1, 1, 14, 5), fill=RED)
    d.rectangle((1, 5, 14, 5), fill=DARK)
    d.rectangle((5, 1, 10, 3), fill=LABEL)
    d.rectangle((2, 1, 3, 1), fill=SHINE)
    d.rectangle((16, 4, 18, 5), fill=CLEAR)
    return im


DROP = """
............
.....##.....
....####....
....####....
...######...
...######...
..########..
..##.#####..
..##.#####..
..###..###..
...######...
....####....
"""


def drop():
    im = Image.new("RGBA", (12, 12))
    for y, row in enumerate(DROP.split()):
        for x, dot in enumerate(row):
            if dot == "#":
                im.putpixel((x, y), (255, 255, 255, 255))
    return im


bag().save("art/clothes/icon_blood_bag.png")
lying().save("art/clothes/floor_blood_bag.png")
drop().save("art/ui/blood.png")
