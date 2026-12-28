"""Draws the USB stick and the laptop as things to carry, in the bag and on the floor, and the icons of the programs USB and
NETSCAN: the fourteenth and fifteenth in art/desk_icons.png. Can be run again: python3 source_art/usb.py"""
from pathlib import Path

from PIL import Image, ImageDraw

ART = Path(__file__).resolve().parent.parent / "art"
CLOTHES = ART / "clothes"


def blank(wide, tall):
    image = Image.new("RGBA", (wide, tall))
    return image, ImageDraw.Draw(image)


def box(on, x, y, wide, tall, color):
    on.rectangle((x, y, x + wide - 1, y + tall - 1), fill=color)


# The stick in the bag: standing, metal plug on top.
image, on = blank(14, 30)
box(on, 3, 0, 8, 9, "#b0b1b0")
box(on, 3, 0, 8, 1, "#d2d0ca")
box(on, 5, 3, 2, 2, "#45494f")
box(on, 8, 3, 2, 2, "#45494f")
box(on, 1, 9, 12, 20, "#35505a")
box(on, 1, 9, 1, 20, "#4f8a8c")
box(on, 12, 9, 1, 20, "#26383f")
box(on, 2, 29, 10, 1, "#26383f")
box(on, 4, 13, 6, 9, "#d2d0ca")
box(on, 5, 15, 4, 1, "#808589")
box(on, 5, 17, 3, 1, "#808589")
box(on, 6, 25, 2, 2, "#16181c")
image.save(CLOTHES / "icon_usb_stick.png")

image, on = blank(11, 4)
box(on, 0, 1, 8, 3, "#35505a")
box(on, 0, 1, 8, 1, "#4f8a8c")
box(on, 2, 2, 3, 1, "#d2d0ca")
box(on, 8, 1, 3, 3, "#808589")
box(on, 8, 1, 3, 1, "#b0b1b0")
image.save(CLOTHES / "floor_usb_stick.png")

# The laptop in the bag: shut, seen from above. On the floor it is the open one from the tables.
image, on = blank(34, 26)
box(on, 1, 1, 32, 23, "#4e555f")
box(on, 1, 1, 32, 1, "#808589")
box(on, 1, 1, 1, 23, "#666f78")
box(on, 32, 1, 1, 23, "#3a4149")
box(on, 1, 24, 32, 1, "#23272e")
box(on, 14, 10, 6, 4, "#666f78")
box(on, 15, 11, 4, 2, "#86b4b3")
box(on, 6, 22, 22, 1, "#3a4149")
image.save(CLOTHES / "icon_laptop.png")
Image.open(ART / "laptop.png").save(CLOTHES / "floor_laptop.png")

icons = Image.open(ART / "desk_icons.png").convert("RGBA").crop((0, 0, 260, 20))
wider = Image.new("RGBA", (300, 20))
wider.paste(icons, (0, 0))
on = ImageDraw.Draw(wider)
box(on, 262, 6, 10, 8, "#4f8a8c")
box(on, 262, 6, 10, 1, "#8fc0bd")
box(on, 262, 13, 10, 1, "#346063")
box(on, 264, 9, 5, 2, "#e6e5df")
box(on, 272, 7, 6, 6, "#aab0b4")
box(on, 272, 7, 6, 1, "#e6e5df")
box(on, 274, 9, 2, 1, "#3d434c")
box(on, 274, 11, 2, 1, "#3d434c")
box(on, 282, 2, 16, 16, "#16241d")
for radius in (7, 4):
    on.arc((290 - radius, 14 - radius, 290 + radius, 14 + radius), 200, 340, fill="#6fbf8f")
box(on, 289, 13, 3, 3, "#6fbf8f")
box(on, 294, 5, 2, 2, "#e0835f")
wider.save(ART / "desk_icons.png")
