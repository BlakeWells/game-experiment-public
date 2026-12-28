"""Draws the broken and the repaired spark plug, in the bag and on the floor, from the pictures of the good one.
Run it from the folder of the game: python3 source_art/spark_plugs.py"""
from pathlib import Path

from PIL import Image

ART = Path(__file__).parent.parent / "art" / "clothes"
NONE = (0, 0, 0, 0)
SOOT = (43, 40, 41)
TAPE = (52, 56, 64, 255)
SHINE = (86, 92, 104, 255)
WIRE = (196, 121, 72, 255)


def mixed(color, other, part):
    return tuple(round(a + (b - a) * part) for a, b in zip(color[:3], other)) + (color[3],)


def broken(image):
    """Sooty at the bottom, a crack through the porcelain, and the hook at the tip burnt off."""
    wide, tall = image.size
    for y in range(tall):
        for x in range(wide):
            color = image.getpixel((x, y))
            if color[3]:
                image.putpixel((x, y), mixed(color, SOOT, 0.25 + 0.45 * (y / tall if tall > 10 else x / wide)))
    return image


def icon_broken(image):
    image = broken(image)
    for x, y in ((7, 7), (8, 8), (9, 8), (9, 9), (10, 10), (11, 10)):
        image.putpixel((x, y), SOOT + (255,))
    for x, y in ((11, 4), (11, 5), (10, 4)): # a piece is out of it
        image.putpixel((x, y), NONE)
    for y in range(31, 35):
        for x in range(10, 18):
            image.putpixel((x, y), NONE)
    return image


def icon_repaired(image):
    for y, color in ((8, TAPE), (9, SHINE), (10, TAPE), (12, TAPE), (13, SHINE)): # tape round the porcelain
        for x in range(7, 12):
            image.putpixel((x, y), color)
    for x, y in ((12, 9), (13, 10), (13, 11), (13, 12), (12, 13), (13, 14)): # and a new wire down the side
        image.putpixel((x, y), WIRE)
    return image


def floor_repaired(image):
    for y in (1, 2):
        image.putpixel((1, y), TAPE)
        image.putpixel((3, y), WIRE)
    return image


def main():
    def good(kind):
        return Image.open(ART / f"{kind}_spark_plug.png").convert("RGBA")

    icon_broken(good("icon")).save(ART / "icon_broken_plug.png")
    icon_repaired(good("icon")).save(ART / "icon_repaired_plug.png")
    broken(good("floor")).save(ART / "floor_broken_plug.png")
    floor_repaired(good("floor")).save(ART / "floor_repaired_plug.png")


main()
