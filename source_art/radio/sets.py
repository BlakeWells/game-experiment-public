"""The radio of the rooms and the field radio on its table, strictly from the front and in flat blocks like the furniture.
    python3 source_art/radio/sets.py    writes art/radio.png and art/field_radio.png
The window of the dial has to stay where Radio.DIAL is: it is lit there when the radio is on."""
import os

from PIL import Image, ImageDraw

ART = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../art/")
WOOD, WOOD_LIGHT, WOOD_DARK = "775d4e", "977b64", "594538"
DARK, SLATE, SLATE_LIGHT, STEEL, PALE = "212429", "2c3036", "3d434c", "8a9095", "cdcfcd"
OLIVE, OLIVE_LIGHT, OLIVE_DARK = "59624c", "717b60", "454d3c"
GLASS, TEAL, AMBER, TOP, TOP_DARK = "866450", "507d7e", "be8e54", "a98466", "866450"


class Sheet:
    def __init__(self, wide, high):
        self.image = Image.new("RGBA", (wide, high))
        self.draw = ImageDraw.Draw(self.image)

    def block(self, x, y, wide, high, colour):
        self.draw.rectangle([x, y, x + wide - 1, y + high - 1], fill="#" + colour)

    def save(self, name):
        self.image.save(ART + name + ".png")


def radio():
    s = Sheet(32, 27)
    s.block(26, 0, 1, 9, STEEL)  # the aerial
    s.block(25, 7, 3, 2, SLATE)
    s.block(1, 9, 30, 17, WOOD)
    s.block(1, 9, 30, 1, WOOD_LIGHT)
    s.block(1, 25, 30, 1, WOOD_DARK)
    s.block(4, 26, 4, 1, DARK)
    s.block(24, 26, 4, 1, DARK)
    s.block(3, 12, 14, 11, DARK)  # the speaker
    for y in range(13, 22, 2):
        s.block(4, y, 12, 1, SLATE_LIGHT)
    s.block(18, 12, 11, 5, DARK)  # the dial
    s.block(19, 13, 9, 3, GLASS)
    s.block(24, 13, 1, 3, PALE)
    for x in (19, 25):  # and two knobs
        s.block(x, 19, 3, 3, STEEL)
        s.block(x, 22, 3, 1, WOOD_DARK)
        s.block(x + 1, 19, 1, 1, PALE)
    s.save("radio")


def field_radio():
    s = Sheet(78, 71)
    s.block(1, 34, 76, 3, TOP)  # a folding table
    s.block(1, 37, 76, 1, TOP_DARK)
    for x in (5, 70):
        s.block(x, 38, 3, 33, SLATE)
    s.block(8, 40, 62, 3, SLATE_LIGHT)
    s.block(8, 58, 62, 2, SLATE)
    s.block(17, 0, 1, 15, STEEL)  # the set
    s.block(16, 12, 3, 3, SLATE)
    s.block(12, 15, 32, 18, OLIVE)
    s.block(12, 15, 32, 1, OLIVE_LIGHT)
    s.block(12, 32, 32, 1, OLIVE_DARK)
    s.block(14, 33, 4, 1, DARK)
    s.block(38, 33, 4, 1, DARK)
    s.block(15, 18, 14, 7, DARK)
    s.block(16, 19, 12, 5, TEAL)
    s.block(18, 21, 6, 1, PALE)
    for x in (32, 38):
        s.block(x, 19, 4, 4, SLATE)
        s.block(x + 1, 19, 1, 2, STEEL)
    for x in range(15, 28, 4):
        s.block(x, 28, 3, 2, OLIVE_DARK)
    s.block(32, 26, 10, 5, OLIVE_DARK)
    for y in (27, 29):
        s.block(33, y, 8, 1, DARK)
    s.block(49, 33, 23, 1, PALE)  # a pad, and the headset on it
    s.block(53, 21, 14, 1, SLATE)
    s.block(51, 22, 3, 2, SLATE)
    s.block(66, 22, 3, 2, SLATE)
    s.block(51, 24, 1, 2, SLATE)
    s.block(68, 24, 1, 2, SLATE)
    for x in (50, 66):
        s.block(x, 25, 4, 8, DARK)
        s.block(x + (3 if x == 50 else 0), 26, 1, 6, SLATE_LIGHT)
    s.save("field_radio")


radio()
field_radio()
