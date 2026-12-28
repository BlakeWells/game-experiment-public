"""Draws the glowsticks (shut, glowing and spent) and the three flashlights for the hand: in the bag, on the floor, and
art/torches.png, how they look in somebody's hand. Run it from the folder of the game: python3 source_art/hand_lights.py"""
from pathlib import Path

from PIL import Image, ImageDraw

ART = Path(__file__).parent.parent / "art"
LINE = "#16181c"
## By id: dark, middle and light of the liquid, and the same while it glows.
STICKS = {
    "glow_green": (("#3c5a3a", "#567a4e", "#7d9a70"), ("#46c84e", "#8cff7a", "#e6ffd8")),
    "glow_orange": (("#6b4228", "#935c34", "#b07f55"), ("#ff8a2a", "#ffb35a", "#fff0cf")),
    "glow_blue": (("#2f4a63", "#456a88", "#7090a8"), ("#3a9cff", "#7cc8ff", "#e2f5ff")),
    "glow_pink": (("#63344f", "#874a6c", "#a8708d"), ("#ff58b0", "#ff96cf", "#ffe6f4")),
    "glow_uv": (("#35284f", "#4d3a72", "#75619c"), ("#6a2cff", "#9a5cff", "#e4d2ff")),
    "glow_spent": (("#4b4f52", "#63686a", "#868a8a"), None),
}


def new(wide, tall):
    image = Image.new("RGBA", (wide, tall))
    return image, ImageDraw.Draw(image)


def stick(tones):
    """Standing: a loop to hang it by, a cap, and the tube."""
    image, draw = new(13, 38)
    draw.rectangle((4, 0, 8, 5), outline=LINE)
    draw.rectangle((5, 1, 7, 4), outline="#c9cbc8")
    draw.rectangle((2, 5, 10, 10), fill="#c9cbc8", outline=LINE)
    draw.rectangle((8, 6, 9, 9), fill="#8f9496")
    draw.rectangle((2, 10, 10, 37), fill=tones[1], outline=LINE)
    draw.rectangle((3, 11, 4, 36), fill=tones[2])
    draw.rectangle((8, 11, 9, 36), fill=tones[0])
    for x, y in ((2, 37), (10, 37)):
        image.putpixel((x, y), (0, 0, 0, 0))
    return image


def lying(tones):
    image, draw = new(12, 3)
    draw.rectangle((0, 0, 1, 2), fill="#a9adad")
    draw.rectangle((2, 0, 11, 2), fill=tones[1])
    draw.line((2, 0, 11, 0), fill=tones[2])
    draw.line((2, 2, 11, 2), fill=tones[0])
    return image


## By id: length and thickness of the tube, of the head, and body, light edge, dark edge, ring.
TORCHES = {
    "penlight": (26, 6, 6, 8, "#9ea3a6", "#ced1d0", "#6b7074", "#4a8a8c"),
    "hand_torch": (24, 10, 10, 16, "#b98a2e", "#dcb65c", "#80601f", "#292c31"),
    "heavy_torch": (36, 12, 12, 20, "#3a3e44", "#6a7078", "#24272c", "#808589"),
}


def torch(of, scale=1.0):
    long, thick, head, wide, body, light, dark, ring = of
    long, thick, head, wide = (max(2, round(n * scale)) for n in (long, thick, head, wide))
    line = scale == 1.0
    image, draw = new(long + head + 3, wide + 2)
    middle = (wide + 2) // 2
    top = middle - thick // 2
    draw.rectangle((0, top, long, top + thick - 1), fill=body, outline=LINE if line else None)
    a = 1 if line else 0
    draw.line((a, top + a, long, top + a), fill=light)
    draw.line((a, top + thick - 1 - a, long, top + thick - 1 - a), fill=dark)
    draw.polygon([(long, top), (long + 3 * scale, 1), (long + head, 1), (long + head, wide), (long + 3 * scale, wide), (long, top + thick - 1)], fill=body, outline=LINE if line else None)
    if line:
        draw.line((long + 4, 2, long + head - 1, 2), fill=light)
        draw.line((long + 4, wide - 1, long + head - 1, wide - 1), fill=dark)
        for x in range(5, long - 8, 3): # the grip
            draw.line((x, top + 2, x, top + thick - 3), fill=dark)
        draw.rectangle((long - 6, top - 1, long - 3, top), fill=ring)
    draw.rectangle((long + head - (1 if not line else 0), 1 if not line else 2, long + head + (0 if not line else 1), wide if not line else wide - 1), fill="#fff1c4")
    return image


def main():
    clothes = ART / "clothes"
    for name, (shut, lit) in STICKS.items():
        for tones, end in ((shut, ""), (lit, "_lit")):
            if tones:
                stick(tones).save(clothes / f"icon_{name}{end}.png")
                lying(tones).save(clothes / f"floor_{name}{end}.png")
    sheet = Image.new("RGBA", (24 * len(TORCHES), 12))
    for i, (name, of) in enumerate(TORCHES.items()):
        big = torch(of)
        side = big.rotate(-35, expand=True, resample=Image.NEAREST) if big.width > 40 else big
        side = side.crop(side.getbbox())
        side.save(clothes / f"icon_{name}.png")
        small = torch(of, 0.34)
        small = small.crop(small.getbbox())
        small.save(clothes / f"floor_{name}.png")
        # In the hand everything lies on the row of the palm, at (4, 6): see HeldLight.GRIP.
        sheet.paste(small, (24 * i, 6 - small.height // 2))
    sheet.save(ART / "torches.png")


main()
