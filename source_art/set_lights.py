"""Draws the battery lights that can be set up: puck light, LED strips, lantern, work light and warning lamp. Each in the bag, on the
floor, set up, and what of it shines while it is on. Run it from the folder of the game: python3 source_art/set_lights.py"""
from pathlib import Path

from PIL import Image

ART = Path(__file__).parent.parent / "art"
INK = {
    "w": "#d2d0ca", "g": "#b0b1b0", "m": "#808589", "d": "#565b61", "k": "#45494f", "b": "#292c31", "x": "#16181c",
    "f": "#a7a69c", "F": "#8f8f88",  # frosted plastic, dark
    "o": "#8a5526", "O": "#6b3f1e", "p": "#b07a3c",  # the dome of the warning lamp, dark
    "y": "#b08a2e", "Y": "#8a6a24",  # yellow paint
    "1": "#fff3d6", "2": "#ffd98f", "3": "#f2b45c",  # warm light
    "4": "#f4fbff", "5": "#cfe6f2",  # white light
    "6": "#ffd06a", "7": "#ff9a2e", "8": "#e0701a",  # amber light
}
STRIPS = {"blue": ("#d8f4ff", "#4ab4ff"), "pink": ("#ffe0f0", "#ff5aa8"), "green": ("#e2ffe6", "#4fe08a")}
STRIP_LONG = 68


def color(letter):
    return tuple(bytes.fromhex(INK.get(letter, letter)[1:])) + (255,)


def picture(rows):
    image = Image.new("RGBA", (max(len(row) for row in rows), len(rows)))
    for y, row in enumerate(rows):
        for x, letter in enumerate(row):
            if letter in INK:
                image.putpixel((x, y), color(letter))
    return image


def box(image, x, y, wide, tall, letter):
    image.paste(color(letter), (x, y, x + wide, y + tall))


def line(image, a, b, letter, thick=1):
    steps = max(abs(b[0] - a[0]), abs(b[1] - a[1]))
    for i in range(steps + 1):
        x, y = (round(p + (q - p) * i / steps) for p, q in zip(a, b))
        box(image, x, y, thick, 1, letter)


def twice(image):
    return image.resize((image.width * 2, image.height * 2), Image.Resampling.NEAREST)


PUCK = picture([
    "...wwwww...",
    ".wwgggggww.",
    ".wgfffffgg.",
    "wgfffffffgm",
    "wgfffffFfgm",
    "wgfffffFfgm",
    "wgffffFFfgm",
    "wgfffFFffgm",
    ".ggfffffgm.",
    ".mmgggggmm.",
    "...mmmmm...",
])
PUCK_LIT = picture([
    "",
    "",
    "...22222...",
    "..2211122..",
    "..2111112..",
    "..2111112..",
    "..2111112..",
    "..2211122..",
    "...22222...",
])
PUCK_LIES = picture([
    "..ffffff..",
    ".wggggggw.",
    "gmmmmmmmmm",
])

LANTERN = picture([
    "....mmmmmmm....",
    "...m.......m...",
    "..m.........m..",
    "..m.........m..",
    "..m.........m..",
    "..mkkkkkkkkkm..",
    "...kddddddbk...",
    "..kddddddddbk..",
    "..xbbbbbbbbbx..",
    "...fFfffffFf...",
    "...fFfffffFf...",
    "...fFfffffFf...",
    "...fFfffffFf...",
    "...fFfffffFf...",
    "...fFfffffFf...",
    "...fFfffffFf...",
    "...fFfffffFf...",
    "...fFfffffFf...",
    "..xbbbbbbbbbx..",
    "..kddddddddbk..",
    "..kddddkkddbk..",
    "..kddddddddbk..",
    ".xkkkkkkkkkkkx.",
    ".xxxxxxxxxxxxx.",
])
LANTERN_LIT = picture([""] * 9 + [
    "...3b22222b3...",
    "...2b11111b2...",
    "...2b11111b2...",
    "...2b11111b2...",
    "...2b11111b2...",
    "...2b11111b2...",
    "...2b11111b2...",
    "...2b11111b2...",
    "...3b22222b3...",
])

WARNER = picture([
    "....ooooo....",
    "..oopppooOO..",
    "..oppoooooO..",
    ".oppoooooooO.",
    ".opooxxxoooO.",
    ".opooxmxoooO.",
    ".opooxmxoooO.",
    ".oOOOxxxOOOO.",
    ".xxxxxxxxxxx.",
    ".kdddddddddb.",
    ".kdxxxxxxxdb.",
    ".kdxmmxmmxdb.",
    ".kdxxxxxxxdb.",
    "xkkkkkkkkkkbx",
    "xxxxxxxxxxxxx",
])
WARNER_LIT = picture([
    "....77777....",
    "..776667788..",
    "..766666778..",
    ".77666667778.",
    ".76661116678.",
    ".76661116678.",
    ".77661116778.",
    ".88777777888.",
])


def strip(name):
    """A channel full of small diodes, with its battery box at one end."""
    pale, strong = STRIPS[name]
    dark = Image.new("RGBA", (STRIP_LONG, 7))
    box(dark, 0, 0, 9, 7, "w")
    box(dark, 1, 6, 8, 1, "m")
    box(dark, 8, 1, 1, 6, "m")
    box(dark, 2, 2, 5, 3, "g")
    box(dark, 9, 3, 2, 1, "k")
    box(dark, 11, 1, STRIP_LONG - 11, 4, "g")
    box(dark, 11, 4, STRIP_LONG - 11, 1, "m")
    lit = Image.new("RGBA", dark.size)
    for x in range(12, STRIP_LONG - 1):
        lit.putpixel((x, 2), color(strong))
        lit.putpixel((x, 3), color(strong))
    for x in range(13, STRIP_LONG - 2, 4):
        box(dark, x, 2, 2, 2, "F")
        box(lit, x, 2, 2, 2, pale)
    return dark, lit


def rolled(name):
    """The strip as a coil, the way it is carried."""
    pale, strong = STRIPS[name]
    image = Image.new("RGBA", (26, 26))
    middle = 12.5
    for y in range(26):
        for x in range(26):
            away = ((x - middle) ** 2 + (y - middle) ** 2) ** 0.5
            if 3.5 < away < 12.6:
                ring = int(away) % 3
                image.putpixel((x, y), color(["g", "w", "d"][ring]) if (x + y * 3) % 5 or ring != 1 else color(strong))
    box(image, 16, 18, 10, 8, "w")
    box(image, 17, 25, 9, 1, "m")
    box(image, 18, 20, 6, 3, "g")
    return image


HEAD = picture([
    ".yyyyyyyyyyyyyyy.",
    "yxxxxxxxxxxxxxxxY",
    "yxfffffxfffffxxxY",
    "yxfFfFfxfFfFfxkxY",
    "yxfffffxfffffxkxY",
    "yxfFfFfxfFfFfxkxY",
    "yxfffffxfffffxxxY",
    "yxxxxxxxxxxxxxxxY",
    ".YYYYYYYYYYYYYYY.",
])
HEAD_LIT = picture([
    "", "",
    "..55555.55555....",
    "..54445.54445....",
    "..44444.44444....",
    "..54445.54445....",
    "..55555.55555....",
])


def work_light():
    """Two heads on one mast, one to each side."""
    dark = Image.new("RGBA", (44, 104))
    lit = Image.new("RGBA", dark.size)
    middle = 22
    for left, part, into in ((2, HEAD, dark), (2, HEAD_LIT, lit)):
        into.alpha_composite(part, (left, 2))
        into.alpha_composite(part.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (44 - left - 17, 2))
    box(dark, 6, 11, 32, 2, "k")
    box(dark, 6, 11, 32, 1, "d")
    box(dark, middle - 1, 11, 3, 70, "d")
    box(dark, middle - 1, 11, 1, 70, "m")
    box(dark, middle - 4, 24, 9, 12, "y")  # the batteries
    box(dark, middle - 4, 35, 9, 1, "Y")
    box(dark, middle + 4, 24, 1, 12, "Y")
    box(dark, middle - 2, 27, 5, 4, "x")
    box(dark, middle - 3, 48, 7, 5, "b")
    box(dark, middle - 3, 48, 7, 1, "k")
    for foot, letter in ((middle, "b"), (3, "k"), (39, "k")):
        line(dark, (middle - 1 if foot != 39 else middle + 1, 53), (foot, 101), letter, 2)
        if foot != middle:
            line(dark, (middle, 74), (middle + (foot - middle) // 2, 79), "k")
        box(dark, foot - 1, 101, 4, 3, "x")
    return dark, lit


def folded():
    image = Image.new("RGBA", (22, 54))
    for y in (0, 9):
        image.alpha_composite(HEAD, (3, y))
    for x, letter in ((6, "k"), (9, "d"), (13, "k")):
        box(image, x, 18, 3, 33, letter)
        box(image, x, 18, 1, 33, "m" if letter == "d" else "d")
        box(image, x, 51, 3, 2, "x")
    box(image, 5, 21, 12, 8, "y")
    box(image, 5, 28, 12, 1, "Y")
    box(image, 8, 23, 6, 3, "x")
    box(image, 5, 41, 12, 2, "b")
    return image


def main():
    gadgets, clothes = ART / "gadgets", ART / "clothes"

    def save(name, dark, lit, floor, icon):
        dark.save(gadgets / f"{name}.png")
        whole = Image.new("RGBA", dark.size)
        whole.paste(lit, (0, 0))
        whole.save(gadgets / f"{name}_lit.png")
        floor.save(clothes / f"floor_{name}.png")
        icon.save(clothes / f"icon_{name}.png")

    save("puck_light", PUCK, PUCK_LIT, PUCK_LIES, twice(PUCK))
    save("lantern", LANTERN, LANTERN_LIT, LANTERN, twice(LANTERN))
    save("warning_lamp", WARNER, WARNER_LIT, WARNER, twice(WARNER))
    for name in STRIPS:
        coil = rolled(name)
        save(f"led_strip_{name}", *strip(name), coil.resize((13, 13), Image.Resampling.NEAREST), coil)
    lies = folded().rotate(90, expand=True).resize((40, 16), Image.Resampling.NEAREST)
    save("work_light", *work_light(), lies, folded())


main()
