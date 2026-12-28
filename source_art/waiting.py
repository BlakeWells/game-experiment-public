"""Draws what lies around where rescued people wait: a crate to sit on, a wool blanket on the floor and one over whoever sleeps, and
a pack to lean on. Run it from the folder of the game: python3 source_art/waiting.py"""
from pathlib import Path

from PIL import Image, ImageDraw

ART = Path(__file__).parent.parent / "art"
LINE = "#191b16"
WOOD = ("#4a4631", "#6b6644", "#857f57", "#9c966b")
WOOL = ("#3b4148", "#50575f", "#646c75", "#7b848d")
CLOTH = ("#33402f", "#475740", "#5c6e52", "#73866a")
STRIPE = "#8d3b34"


def new(wide, tall):
    image = Image.new("RGBA", (wide, tall))
    return image, ImageDraw.Draw(image)


def crate():
    image, draw = new(42, 31)
    draw.rectangle((0, 0, 41, 30), fill=WOOD[1], outline=LINE)
    draw.rectangle((1, 1, 40, 4), fill=WOOD[3])
    draw.line((1, 5, 40, 5), fill=LINE)
    for y in (13, 21):
        draw.line((1, y, 40, y), fill=WOOD[0])
        draw.line((1, y + 1, 40, y + 1), fill=WOOD[2])
    for x in (3, 34):
        draw.rectangle((x, 6, x + 4, 29), fill=WOOD[2], outline=WOOD[0])
        for y in (9, 17, 26):
            draw.point((x + 2, y), fill=LINE)
    draw.rectangle((16, 9, 25, 11), fill=LINE)  # a hole for the hand
    for x in (13, 16, 18, 21, 24, 27):  # stencilled letters
        draw.rectangle((x, 16, x + 1, 18), fill="#c9bd8c")
    for x, y in ((10, 24), (22, 26), (29, 24), (12, 8)):
        draw.line((x, y, x + 3, y), fill=WOOD[0])
    return image


def blanket():
    image, draw = new(136, 9)
    draw.rectangle((3, 4, 133, 7), fill=WOOL[1])
    draw.line((2, 8, 134, 8), fill=WOOL[0])
    draw.line((4, 4, 132, 4), fill=WOOL[3])
    for x in (31, 34, 108, 111):
        draw.line((x, 4, x - 1, 8), fill=STRIPE)
    for x in (52, 77, 96, 121):  # folds
        draw.line((x, 5, x + 4, 7), fill=WOOL[0])
        draw.line((x + 1, 5, x + 5, 7), fill=WOOL[2])
    draw.rounded_rectangle((3, 0, 25, 6), 3, fill=WOOL[2], outline=WOOL[0])  # rolled up below the head
    draw.line((6, 1, 21, 1), fill=WOOL[3])
    draw.line((8, 4, 19, 4), fill=WOOL[1])
    return image


def cover():
    """Over somebody who lies there with the head at the left end: shoulders, hips, and the feet standing up."""
    image, draw = new(103, 36)
    tops = [(0, 9), (6, 6), (20, 5), (34, 6), (48, 7), (62, 9), (76, 9), (85, 7), (91, 3), (97, 2), (102, 8)]
    for (x0, y0), (x1, y1) in zip(tops, tops[1:]):
        for x in range(x0, x1 + 1):
            top = round(y0 + (y1 - y0) * (x - x0) / (x1 - x0))
            draw.line((x, top, x, 35), fill=WOOL[1])
            draw.line((x, top, x, top + 1), fill=WOOL[3])
            draw.line((x, top + 2, x, top + 5), fill=WOOL[2])
            draw.line((x, 33, x, 35), fill=WOOL[0])
            if x in (12, 13, 16, 17):
                draw.line((x, top + 1, x, 34), fill=STRIPE)
    for x, y in ((26, 11), (41, 13), (55, 13), (70, 14)):
        draw.line((x, y, x + 6, 32), fill=WOOL[0])
        draw.line((x + 1, y, x + 7, 32), fill=WOOL[2])
    return image


def pack():
    image, draw = new(26, 38)
    draw.rounded_rectangle((2, 4, 23, 37), 5, fill=CLOTH[1], outline=LINE)
    draw.rounded_rectangle((3, 1, 22, 11), 4, fill=CLOTH[2], outline=LINE)  # the lid
    draw.line((6, 2, 18, 2), fill=CLOTH[3])
    draw.rectangle((5, 21, 18, 33), fill=CLOTH[2], outline=CLOTH[0])
    draw.line((6, 22, 17, 22), fill=CLOTH[3])
    for x in (8, 16):
        draw.line((x, 8, x, 20), fill=CLOTH[0])
        draw.rectangle((x - 1, 15, x + 1, 16), fill="#a9a48c")
    draw.line((21, 14, 21, 34), fill=CLOTH[0])
    return image


if __name__ == "__main__":
    for name, image in {"waiting_crate": crate(), "waiting_blanket": blanket(), "waiting_cover": cover(), "waiting_pack": pack()}.items():
        image.save(ART / f"{name}.png")
