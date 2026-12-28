"""Everything of the building that glows: neon signs, LED strips, lit signs, warning lamps, emergency lamps.
Each has a picture while it is off, art/<name>.png, and one of the light alone, art/<name>_lit.png, drawn over it while it is on.
    python3 source_art/modern/signs.py            writes art/<name>.png and art/<name>_lit.png
    python3 source_art/modern/signs.py FILE.png   also writes a sheet of all of them, off and on
Letters are strokes on a grid of 4 by 6, as a glass tube would be bent."""
import os
import sys

from PIL import Image

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from set import ART, DARK, INK, SLATE, STEEL, STEEL_LIGHT, CREAM, Piece  # noqa: E402

TUBE = "78737c"  # glass with no light in it
RAIL = "59666b"
PINK, PINK_CORE = "a8455f", "ffb9c4"
CYAN, CYAN_CORE = "2f7f90", "b9f2f5"
AMBER, AMBER_CORE = "a86a2c", "ffdf9e"
GREEN, GREEN_CORE = "2f8a5c", "bdf5cf"
VIOLET, VIOLET_CORE = "6a4aa8", "dcc8ff"
RED, RED_CORE = "a8322a", "ffb5a0"

LETTERS = {
    "A": [[(0, 6), (0, 2), (2, 0), (4, 2), (4, 6)], [(0, 4), (4, 4)]], "B": [[(0, 0), (0, 6), (3, 6), (4, 5), (4, 4), (3, 3), (0, 3)], [(0, 0), (3, 0), (4, 1), (4, 2), (3, 3)]],
    "C": [[(4, 1), (3, 0), (1, 0), (0, 1), (0, 5), (1, 6), (3, 6), (4, 5)]], "D": [[(0, 0), (0, 6), (3, 6), (4, 5), (4, 1), (3, 0), (0, 0)]],
    "E": [[(4, 0), (0, 0), (0, 6), (4, 6)], [(0, 3), (3, 3)]], "G": [[(4, 1), (3, 0), (1, 0), (0, 1), (0, 5), (1, 6), (3, 6), (4, 5), (4, 3), (2, 3)]],
    "H": [[(0, 0), (0, 6)], [(4, 0), (4, 6)], [(0, 3), (4, 3)]], "I": [[(2, 0), (2, 6)]], "K": [[(0, 0), (0, 6)], [(4, 0), (0, 3), (4, 6)]],
    "L": [[(0, 0), (0, 6), (4, 6)]], "M": [[(0, 6), (0, 0), (2, 3), (4, 0), (4, 6)]], "N": [[(0, 6), (0, 0), (4, 6), (4, 0)]],
    "O": [[(1, 0), (3, 0), (4, 1), (4, 5), (3, 6), (1, 6), (0, 5), (0, 1), (1, 0)]], "P": [[(0, 6), (0, 0), (3, 0), (4, 1), (4, 2), (3, 3), (0, 3)]],
    "R": [[(0, 6), (0, 0), (3, 0), (4, 1), (4, 2), (3, 3), (0, 3)], [(2, 3), (4, 6)]], "S": [[(4, 1), (3, 0), (1, 0), (0, 1), (0, 2), (1, 3), (3, 3), (4, 4), (4, 5), (3, 6), (1, 6), (0, 5)]],
    "T": [[(0, 0), (4, 0)], [(2, 0), (2, 6)]], "U": [[(0, 0), (0, 5), (1, 6), (3, 6), (4, 5), (4, 0)]], "V": [[(0, 0), (0, 3), (2, 6), (4, 3), (4, 0)]],
    "X": [[(0, 0), (4, 6)], [(4, 0), (0, 6)]], "Y": [[(0, 0), (2, 3), (4, 0)], [(2, 3), (2, 6)]], "2": [[(0, 1), (1, 0), (3, 0), (4, 1), (4, 2), (0, 6), (4, 6)]], "4": [[(3, 6), (3, 0), (0, 4), (4, 4)]],
}
LIGHTS = {}


def word(text, x, y, size=1, gap=7):
    """The strokes of a word whose upper left corner is there."""
    lines = []
    for letter in text:
        if letter != " ":
            lines += [[(x + a * size, y + b * size) for a, b in line] for line in LETTERS[letter]]
        x += gap * size
    return lines


def shifted(lines, x, y):
    return [[(a + x, b + y) for a, b in line] for line in lines]


class Neon:
    """Tubes on a wall. Each group of them has its own colour."""

    def __init__(self, wide, high, groups, rails=()):
        self.size, self.groups, self.rails = (wide, high), groups, rails

    def off(self):
        p = Piece(*self.size)
        for x, y, wide in self.rails:
            p.block(x, y, wide, 1, RAIL)
        for lines, _, _ in self.groups:
            for line in lines:
                p.line(line, TUBE, 1)
        return p.image

    def lit(self):
        p = Piece(*self.size)
        for lines, glow, _ in self.groups:
            for line in lines:
                p.line(line, glow, 3)
        for lines, _, core in self.groups:
            for line in lines:
                p.line(line, core, 1)
        return p.image


def light(label, wide, high):
    def made(draws):
        off, lit = Piece(wide, high), Piece(wide, high)
        draws(off, lit)
        LIGHTS[draws.__name__] = (label, off.image, lit.image)
        return draws
    return made


def neon(name, label, *what, **more):
    one = Neon(*what, **more)
    LIGHTS[name] = (label, one.off(), one.lit())


neon("neon_laundry", "Neon sign: Laundry 24h", 112, 42, [
    (word("LAUNDRY", 5, 6, 2, 7.4), CYAN, CYAN_CORE),
    (word("24H", 40, 27, 1.6, 7), PINK, PINK_CORE),
    ([[(5, 32), (32, 32)], [(76, 32), (106, 32)]], PINK, PINK_CORE),
], rails=[(4, 22, 104)])
neon("neon_snacks", "Neon sign: Cold drinks", 78, 44, [
    (word("COLD", 5, 5, 1.7, 7), CYAN, CYAN_CORE),
    (word("DRINKS", 5, 25, 1.7, 6.4), CYAN, CYAN_CORE),
    ([[(58, 4), (58, 13)], [(54, 10), (58, 14), (62, 10)], [(68, 4), (68, 13)], [(64, 10), (68, 14), (72, 10)]], AMBER, AMBER_CORE),
], rails=[(4, 19, 70), (4, 40, 70)])
neon("neon_over", "Neon sign: Game over", 78, 44, [
    (word("GAME", 6, 5, 2, 8.4), VIOLET, VIOLET_CORE),
    (word("OVER", 6, 25, 2, 8.4), PINK, PINK_CORE),
], rails=[(4, 21, 70)])
neon("neon_moon", "Neon sign: Moon", 40, 40, [
    ([[(24, 4), (15, 6), (8, 13), (6, 21), (9, 29), (16, 35), (25, 36), (31, 33), (23, 30), (18, 24), (17, 16), (20, 9), (24, 4)]], AMBER, AMBER_CORE),
    ([[(32, 11), (32, 19)], [(28, 15), (36, 15)]], CYAN, CYAN_CORE),
])
neon("neon_bolt", "Neon sign: Lightning", 30, 46, [
    ([[(18, 3), (5, 25), (14, 25), (10, 42), (25, 18), (15, 18), (18, 3)]], AMBER, AMBER_CORE),
])
neon("neon_cocktail", "Neon sign: Cocktail", 44, 50, [
    ([[(5, 10), (37, 10), (21, 28), (5, 10)], [(21, 28), (21, 44)], [(12, 45), (30, 45)]], PINK, PINK_CORE),
    ([[(24, 20), (36, 3)], [(12, 15), (30, 15)]], CYAN, CYAN_CORE),
    ([[(30, 5), (33, 3), (37, 5), (37, 9), (33, 11)]], GREEN, GREEN_CORE),
])
neon("neon_noodles", "Neon sign: Noodles", 60, 48, [
    ([[(5, 24), (54, 24), (50, 34), (42, 41), (17, 41), (9, 34), (5, 24)], [(20, 45), (39, 45)]], RED, RED_CORE),
    ([[(18, 19), (16, 15), (19, 11), (17, 6)], [(28, 19), (26, 15), (29, 11), (27, 6)]], CYAN, CYAN_CORE),
    ([[(36, 20), (53, 3)], [(41, 20), (57, 6)]], AMBER, AMBER_CORE),
])


@light("LED strip", 120, 3)
def led_strip(off, lit):
    off.block(0, 0, 120, 3, "b4b2aa")
    off.block(0, 2, 120, 1, "7f7f7c")
    for x in range(2, 120, 6):
        off.block(x, 1, 2, 1, "8d8462")
    lit.block(0, 0, 120, 3, "8c8c8c")
    for x in range(2, 120, 6):
        lit.block(x, 0, 3, 2, "ffffff")


@light("Exit light", 46, 22)
def exit_light(off, lit):
    off.block(20, 0, 6, 3, STEEL)
    off.block(0, 3, 46, 18, "aeb4b0")
    off.block(0, 20, 46, 1, STEEL)
    off.block(2, 5, 42, 14, "24453a")
    letters = word("EXIT", 6, 8, 1.35, 6.6)
    for line in letters:
        off.line(line, "7f9a8c", 2)
    lit.block(2, 5, 42, 14, "1f7a50")
    for line in letters:
        lit.line(line, "d6ffe4", 2)


@light("High voltage sign", 40, 42)
def sign_voltage(off, lit):
    off.block(0, 0, 40, 42, STEEL)
    off.block(0, 41, 40, 1, SLATE)
    off.block(2, 2, 36, 38, "4a4234")
    bolt = [(22, 7), (14, 18), (19, 18), (17, 27), (26, 15), (21, 15), (23, 7)]
    off.shape([(20, 3), (36, 30), (4, 30)], "8a6f35")
    off.shape(bolt, DARK)
    for x in (6, 12, 18, 26, 32):  # what it says is too small to read
        off.block(x, 34, 4, 2, "8a7f66")
    lit.block(2, 2, 36, 38, "6b4a1a")
    lit.shape([(20, 3), (36, 30), (4, 30)], "ffc24a")
    lit.shape(bolt, "2a1c0a")
    for x in (6, 12, 18, 26, 32):
        lit.block(x, 34, 4, 2, "ffdf9e")


def beacon(off, lit, glass, glass_dark, glow, core):
    """A dome in a cage on a round foot, on the wall over a door."""
    off.block(2, 12, 14, 4, SLATE)
    off.block(3, 16, 12, 2, INK)
    off.soft(4, 2, 10, 11, glass, 4)
    off.block(11, 5, 2, 7, glass_dark)
    off.block(6, 4, 1, 5, STEEL_LIGHT)
    off.block(3, 7, 12, 1, SLATE)
    off.block(9, 0, 1, 12, SLATE)
    lit.soft(4, 2, 10, 11, glow, 4)
    lit.block(7, 5, 4, 6, core)
    lit.block(3, 7, 12, 1, "3a2a20")
    lit.block(9, 1, 1, 11, "3a2a20")


@light("Warning lamp, amber", 18, 18)
def beacon_amber(off, lit):
    beacon(off, lit, "8f6936", "6b4c28", "d98a2a", "ffe3a6")


@light("Warning lamp, red", 18, 18)
def beacon_red(off, lit):
    beacon(off, lit, "7a3730", "552622", "c23a2c", "ffc2ae")


@light("Emergency light", 44, 20)
def emergency_light(off, lit):
    off.block(8, 8, 28, 11, "c3c4be")
    off.block(8, 18, 28, 1, "85898a")
    off.block(8, 8, 28, 1, "dcdcd4")
    off.block(20, 13, 4, 2, "7a3730")
    for x in (1, 29):
        off.soft(x, 0, 14, 9, "c3c4be", 2)
        off.block(x + 2, 2, 10, 5, "7d8587")
        lit.block(x + 2, 2, 10, 5, "cfe2e6")
        lit.block(x + 4, 3, 6, 3, "ffffff")


@light("Smoke detector", 18, 6)
def smoke_detector(off, lit):
    off.block(0, 0, 18, 2, "c9cac4")
    off.block(2, 2, 14, 2, "aeb1ae")
    off.block(4, 4, 10, 1, "7f8586")
    off.block(12, 3, 2, 1, "5a2b28")
    lit.block(12, 3, 2, 1, "ff6a55")


@light("Board with running text", 124, 20)
def led_board(off, lit):
    off.block(0, 0, 124, 20, SLATE)
    off.block(0, 0, 124, 1, STEEL)
    off.block(2, 2, 120, 16, "101317")
    for y in range(4, 17, 2):
        for x in range(4, 121, 2):
            off.dot(x, y, "1f1c1a")
    lit.block(2, 2, 120, 16, "160a04")


def sheet(path):
    out = Image.new("RGB", (560, 700), "#3a3f48")
    x, y, tall = 12, 12, 0
    for _, off, lit in LIGHTS.values():
        if x + off.width * 2 + 20 > 550:
            x, y, tall = 12, y + tall + 14, 0
        out.paste(off, (x, y), off)
        both = off.copy()
        both.alpha_composite(lit)
        out.paste(both, (x + off.width + 6, y), both)
        x, tall = x + off.width * 2 + 24, max(tall, off.height)
    out.crop((0, 0, 560, y + tall + 12)).resize((1680, (y + tall + 12) * 3), 0).save(path)


if __name__ == "__main__":
    for name, (_, off, lit) in LIGHTS.items():
        off.save(ART + name + ".png")
        lit.save(ART + name + "_lit.png")
    if len(sys.argv) > 1:
        sheet(sys.argv[1])
    print("%d lights" % len(LIGHTS))
