"""The tripwire with cans that can be carried and hung up: made of the one that has always been in the hall. Run it from the project folder."""
from pathlib import Path

from PIL import Image

ART = Path("art")


def box(image, x, y, wide, high, color):
    image.paste(color, (x, y, x + wide, y + high))


def coil():
    """Wound up, with three cans on it."""
    down = Image.open(ART / "tripwire_down.png").convert("RGBA")
    cans = [down.crop(at) for at in ((0, 3, 8, 8), (15, 11, 23, 16), (28, 5, 36, 10))]
    image = Image.new("RGBA", (18, 15))
    wire, dark = (142, 142, 150, 255), (92, 92, 102, 255)
    for x, y, wide, high in ((3, 1, 12, 9), (5, 3, 8, 5)):  # two turns of wire
        box(image, x + 1, y, wide - 2, 1, wire)
        box(image, x + 1, y + high - 1, wide - 2, 1, dark)
        box(image, x, y + 1, 1, high - 2, wire)
        box(image, x + wide - 1, y + 1, 1, high - 2, dark)
    for can, at in zip(cans, ((0, 8), (10, 9), (5, 4))):
        image.alpha_composite(can, at)
    return image


def main():
    up = Image.open(ART / "tripwire.png").convert("RGBA")
    up.save(ART / "gadgets" / "can_wire.png")
    lies = coil()
    lies.save(ART / "clothes" / "floor_can_wire.png")
    lies.resize((36, 30), Image.Resampling.NEAREST).save(ART / "clothes" / "icon_can_wire.png")


main()
