"""Draws the candle (unlit and burning) and what is left of one: in the bag and on the floor, where it stands. Run it from the
folder of the game: python3 source_art/candles.py"""
from pathlib import Path

from PIL import Image, ImageDraw

CLOTHES = Path(__file__).parent.parent / "art" / "clothes"
LINE = "#16181c"
WAX = ("#b9ab8c", "#dccfae", "#f2e8cd")
GLOWS = ("#d8a562", "#f3cf8e", "#fff0c8")


def new(wide, tall):
    image = Image.new("RGBA", (wide, tall))
    return image, ImageDraw.Draw(image)


def icon(lit):
    image, draw = new(17, 38)
    dark, middle, light = GLOWS if lit else WAX
    draw.rectangle((3, 14, 13, 34), fill=middle, outline=LINE)
    draw.rectangle((4, 15, 5, 33), fill=light)
    draw.rectangle((11, 15, 12, 33), fill=dark)
    draw.rectangle((7, 14, 8, 21), fill=light)  # a run of wax
    draw.point((7, 22), fill=light)
    draw.rectangle((0, 33, 16, 37), fill="#6d7276", outline=LINE)
    draw.line((1, 34, 15, 34), fill="#a4a9ab")
    draw.line((8, 10, 8, 14), fill="#2a2320")
    if lit:
        draw.polygon([(8, 1), (5, 7), (6, 10), (10, 10), (11, 7)], fill="#ff9d3a")
        draw.polygon([(8, 4), (7, 8), (8, 10), (9, 8)], fill="#fff3b8")
    return image


def stands(lit):
    image, draw = new(8, 15)
    dark, middle, light = GLOWS if lit else WAX
    draw.rectangle((2, 5, 5, 13), fill=middle)
    draw.line((2, 5, 2, 13), fill=light)
    draw.line((5, 6, 5, 13), fill=dark)
    draw.line((0, 14, 7, 14), fill="#7d8285")
    draw.line((1, 13, 1, 13), fill="#a4a9ab")
    draw.line((6, 13, 6, 13), fill="#5b5f62")
    draw.point((3, 4), fill="#2a2320")
    if lit:
        draw.rectangle((3, 1, 4, 3), fill="#ffb648")
        draw.point((3, 0), fill="#ff9d3a")
        draw.point((3, 3), fill="#fff3b8")
    return image


def stub(big):
    image, draw = new(17, 9) if big else new(8, 3)
    if big:
        draw.rectangle((0, 4, 16, 8), fill="#6d7276", outline=LINE)
        draw.ellipse((3, 1, 13, 6), fill=WAX[1], outline=LINE)
        draw.line((8, 0, 8, 3), fill="#2a2320")
    else:
        draw.line((0, 2, 7, 2), fill="#7d8285")
        draw.line((2, 1, 5, 1), fill=WAX[1])
        draw.point((3, 0), fill="#2a2320")
    return image


for end, lit in (("", False), ("_lit", True)):
    icon(lit).save(CLOTHES / f"icon_candle{end}.png")
    stands(lit).save(CLOTHES / f"floor_candle{end}.png")
stub(True).save(CLOTHES / "icon_candle_stub.png")
stub(False).save(CLOTHES / "floor_candle_stub.png")
