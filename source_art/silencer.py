"""Draws the silencer of the P12: art/silencer.png as it sits on the barrel, and the pictures for the bag and the floor.

    python3 source_art/silencer.py [game folder]
"""
import os
import sys

from PIL import Image

GAME = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
# From the barrel, on the left, to its end. As dark as the gun, with a light line where the lamps catch it.
ROWS = [".hhhhhghhhhh.",
        "kccccckcccccd",
        "kmmmmmkmmmmmk",
        ".dddddkddddd."]
INKS = {"h": "6b6b72", "g": "4b4b52", "c": "4a4a51", "m": "36363c", "d": "232327", "k": "18181b"}


def picture(scale=1):
    out = Image.new("RGBA", (len(ROWS[0]), len(ROWS)))
    for y, row in enumerate(ROWS):
        for x, ink in enumerate(row):
            if ink != ".":
                out.putpixel((x, y), tuple(bytes.fromhex(INKS[ink])) + (255,))
    return out.resize((out.width * scale, out.height * scale), Image.NEAREST)


picture().save(f"{GAME}/art/silencer.png")
picture(2).save(f"{GAME}/art/clothes/icon_silencer.png")
picture().save(f"{GAME}/art/clothes/floor_silencer.png")
