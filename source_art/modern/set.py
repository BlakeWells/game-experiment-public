"""Twenty-six modern pieces for apartments: furniture, decorations, and decals for walls and floors.
Strictly from the front, flat blocks, few colours, like the rest of the furniture (the designer's "Clean and flat").
    python3 source_art/modern/set.py            writes art/<name>.png
    python3 source_art/modern/set.py FILE.png   also writes a sheet of all pieces with their names
Things on the floor are drawn squeezed, because the floor is seen at a low angle."""
import math
import os
import random
import sys

from PIL import Image, ImageDraw, ImageFont

ART = os.path.join(os.path.dirname(os.path.abspath(__file__)), "../../art/")
DARK, INK, SLATE, STEEL, STEEL_LIGHT = "1b1f24", "262b31", "3d434c", "6f777e", "9aa1a4"
CREAM, CREAM_LIGHT, CREAM_DARK, CREAM_DEEP = "c3bdae", "d6d3c6", "a59e90", "857e72"
OAK, OAK_LIGHT, OAK_DARK, OAK_DEEP = "a98466", "bd9a78", "866450", "5f473a"
WALNUT, WALNUT_LIGHT, WALNUT_DARK = "6b4c3d", "7f5d4b", "4a352c"
RUST, RUST_LIGHT, RUST_DARK = "a2563c", "b96b4a", "7c402f"
OCHRE, OCHRE_LIGHT, OCHRE_DARK = "b98a48", "d0a45e", "8f6936"
TEAL, TEAL_LIGHT, TEAL_DARK = "3f6a6c", "5a8788", "2b4b50"
LEAF, LEAF_LIGHT, LEAF_DARK = "4b6b55", "688a6a", "2f4a41"
WINE = "5c2c34"

PIECES = {}


class Piece:
    def __init__(self, wide, high):
        self.image = Image.new("RGBA", (wide, high))
        self.draw = ImageDraw.Draw(self.image)

    def block(self, x, y, wide, high, colour):
        self.draw.rectangle([x, y, x + wide - 1, y + high - 1], fill="#" + colour)

    def soft(self, x, y, wide, high, colour, corner=2):
        self.draw.rounded_rectangle([x, y, x + wide - 1, y + high - 1], corner, fill="#" + colour)

    def round(self, x, y, wide, high, colour):
        self.draw.ellipse([x, y, x + wide - 1, y + high - 1], fill="#" + colour)

    def line(self, points, colour, thick=1):
        self.draw.line(points, fill="#" + colour, width=thick)

    def shape(self, points, colour):
        self.draw.polygon(points, fill="#" + colour)

    def dot(self, x, y, colour):
        if 0 <= x < self.image.width and 0 <= y < self.image.height:
            self.image.putpixel((int(x), int(y)), tuple(bytes.fromhex(colour)) + (255,))

    def grain(self, x, y, wide, high, colour, much, seed=1, long=7):
        """Short level streaks, only where something is drawn already."""
        chance = random.Random(seed)
        for _ in range(int(wide * high * much)):
            at, down = x + chance.randrange(wide), y + chance.randrange(high)
            for step in range(chance.randint(2, long)):
                if at + step < x + wide and self.image.getpixel((at + step, down))[3]:
                    self.dot(at + step, down, colour)

    def weave(self, x, y, wide, high, colour, much, seed=1):
        self.grain(x, y, wide, high, colour, much, seed, 2)


def piece(label, wide, high, kind):
    def made(draws):
        new = Piece(wide, high)
        draws(new)
        PIECES[draws.__name__] = (label, new.image, kind)
        return draws
    return made


def books(p, x, floor, many):
    for wide, high, colour in many:
        p.block(x, floor - high, wide, high, colour)
        if wide > 3:
            p.block(x + 1, floor - high + 3, wide - 2, 1, CREAM)
        x += wide
    return x


# --- furniture

@piece("Corner sofa", 172, 52, "Furniture")
def sofa_corner(p):
    for x in (8, 60, 112, 160):
        p.block(x, 46, 4, 6, DARK)
    p.soft(4, 4, 120, 30, CREAM_DARK, 4)  # the back
    p.block(6, 4, 116, 1, CREAM)
    for x in (12, 66):
        p.soft(x, 6, 53, 24, CREAM, 4)
        p.block(x + 3, 6, 47, 1, CREAM_LIGHT)
        p.block(x + 3, 28, 47, 1, CREAM_DEEP)
    p.soft(10, 28, 110, 10, CREAM, 3)
    p.block(12, 28, 106, 1, CREAM_LIGHT)
    p.block(65, 29, 1, 9, CREAM_DEEP)
    p.block(8, 38, 112, 8, CREAM_DARK)
    p.block(8, 38, 112, 1, CREAM_DEEP)
    p.soft(118, 28, 52, 18, CREAM, 3)  # the long seat
    p.block(120, 28, 48, 1, CREAM_LIGHT)
    p.block(119, 38, 50, 8, CREAM_DARK)
    p.block(119, 38, 50, 1, CREAM_DEEP)
    p.soft(0, 14, 13, 33, CREAM, 3)  # the arm
    p.block(2, 14, 9, 1, CREAM_LIGHT)
    p.block(12, 18, 1, 28, CREAM_DEEP)
    p.weave(0, 6, 172, 40, "bab4a5", 0.02, 2)
    p.soft(17, 11, 20, 18, RUST, 3)
    p.block(19, 11, 16, 1, RUST_LIGHT)
    p.block(19, 27, 16, 1, RUST_DARK)
    p.soft(31, 14, 17, 15, INK, 3)
    p.block(33, 14, 13, 1, SLATE)
    # a blanket over the end
    p.shape([(140, 27), (164, 27), (166, 43), (139, 41)], TEAL)
    p.block(140, 27, 25, 1, TEAL_LIGHT)
    for x in (145, 151, 157):
        p.line([(x, 28), (x + 1, 41)], TEAL_DARK)
    for x in range(140, 166, 3):
        p.block(x, 42, 1, 3, TEAL_LIGHT)


@piece("Swivel chair, round", 60, 54, "Furniture")
def chair_round(p):
    p.round(16, 48, 28, 6, DARK)
    p.block(27, 41, 6, 9, SLATE)
    p.soft(3, 0, 54, 42, OCHRE_DARK, 16)
    p.soft(8, 3, 44, 32, OCHRE, 13)
    for x in (19, 30, 41):
        p.block(x, 5, 1, 22, OCHRE_DARK)
    p.block(17, 3, 26, 1, OCHRE_LIGHT)
    p.soft(0, 14, 13, 28, OCHRE, 6)
    p.soft(47, 14, 13, 28, OCHRE, 6)
    p.block(3, 15, 6, 1, OCHRE_LIGHT)
    p.block(51, 15, 6, 1, OCHRE_LIGHT)
    p.soft(11, 25, 38, 10, OCHRE_LIGHT, 4)
    p.block(12, 33, 36, 1, OCHRE_DARK)
    p.soft(8, 34, 44, 9, OCHRE, 4)
    p.block(12, 42, 36, 1, OCHRE_DARK)


@piece("Sideboard with slats", 122, 56, "Furniture")
def sideboard_slats(p):
    for x in (10, 108):
        p.block(x, 48, 3, 8, DARK)
    p.block(0, 12, 122, 37, OAK_DARK)
    p.block(0, 12, 122, 3, OAK_LIGHT)
    p.block(0, 15, 122, 1, OAK_DEEP)
    p.block(0, 47, 122, 2, OAK_DEEP)
    for x in range(3, 38, 4):
        p.block(x, 17, 3, 29, OAK)
        p.block(x, 17, 1, 29, OAK_LIGHT)
    for x in range(84, 119, 4):
        p.block(x, 17, 3, 29, OAK)
        p.block(x, 17, 1, 29, OAK_LIGHT)
    p.block(41, 17, 40, 29, OAK_DEEP)  # open in the middle
    p.block(41, 31, 40, 2, OAK)
    books(p, 44, 31, [(3, 11, TEAL), (4, 12, CREAM_LIGHT), (3, 10, RUST), (5, 12, INK)])
    p.soft(64, 23, 13, 8, CREAM_DARK, 2)
    p.block(45, 36, 32, 10, SLATE)  # router and amplifier
    p.block(45, 36, 32, 1, STEEL)
    p.round(67, 38, 6, 6, STEEL)
    p.block(48, 40, 2, 1, "7fb58e")
    # on top: a vase with dry grass, books, a speaker
    for x, y in ((12, 0), (16, 1), (9, 3), (19, 4)):
        p.line([(14, 8), (x, y)], OCHRE)
        p.block(x - 1, y, 2, 4, OCHRE_LIGHT)
    p.soft(10, 5, 9, 7, CREAM_LIGHT, 2)
    p.block(46, 9, 25, 3, RUST_DARK)
    p.block(48, 6, 21, 3, CREAM_LIGHT)
    p.block(48, 8, 21, 1, CREAM_DARK)
    p.soft(54, 2, 9, 4, OCHRE, 1)
    p.soft(98, 1, 14, 11, INK, 2)
    p.round(101, 3, 8, 8, SLATE)
    p.round(103, 5, 4, 4, DARK)


@piece("Cube shelf", 78, 116, "Furniture")
def shelf_cubes(p):
    p.block(0, 4, 78, 112, CREAM_LIGHT)
    p.block(0, 4, 78, 1, "e4e1d6")
    p.block(76, 5, 2, 111, CREAM)
    p.block(0, 114, 78, 2, CREAM_DARK)
    for row in range(3):
        for side in range(2):
            x, y = 4 + side * 36, 8 + row * 36
            p.block(x, y, 34, 33, "5b5750")
            p.block(x, y, 34, 3, "49463f")
            p.block(x, y, 2, 33, "49463f")
            floor = y + 33
            if (row, side) in ((0, 1), (2, 0)):  # baskets
                p.soft(x + 2, y + 6, 30, 27, OAK if row else SLATE, 2)
                for down in range(y + 10, floor, 4):
                    p.block(x + 2, down, 30, 1, OAK_DARK if row else INK)
                p.block(x + 12, y + 10, 10, 4, DARK)
            elif (row, side) == (0, 0):
                end = books(p, x + 2, floor, [(4, 22, INK), (3, 19, RUST), (5, 24, CREAM), (3, 20, TEAL), (4, 23, OCHRE)])
                p.shape([(end + 1, floor - 1), (end + 7, floor - 21), (end + 10, floor - 20), (end + 5, floor - 1)], WINE)
            elif (row, side) == (1, 0):
                p.soft(x + 10, y + 12, 14, 21, TEAL, 5)
                p.block(x + 14, y + 8, 6, 5, TEAL)
                p.block(x + 12, y + 15, 1, 13, TEAL_LIGHT)
            elif (row, side) == (1, 1):
                for up in range(4):
                    p.block(x + 4, floor - 4 - up * 4, 26 - up * 2, 3, (CREAM_LIGHT, OCHRE, SLATE, RUST)[up])
                p.block(x + 9, floor - 25, 10, 9, INK)  # a camera
                p.round(x + 11, floor - 23, 6, 6, STEEL)
            else:
                for at in range(x + 3, x + 31, 2):  # records
                    p.block(at, floor - 26, 1, 26, (INK, CREAM_DARK, RUST_DARK, TEAL_DARK, OCHRE_DARK)[at * 7 % 5])
                    p.block(at + 1, floor - 26, 1, 26, DARK)


@piece("Standing desk", 128, 98, "Furniture")
def desk_standing(p):
    for x in (16, 104):
        p.block(x, 44, 7, 30, SLATE)
        p.block(x + 1, 70, 5, 24, STEEL)
        p.block(x + 1, 70, 1, 24, STEEL_LIGHT)
        p.block(x - 7, 94, 21, 4, INK)
    p.block(20, 47, 88, 3, INK)
    p.block(0, 40, 128, 4, CREAM_LIGHT)
    p.block(0, 43, 128, 1, CREAM_DARK)
    p.block(88, 45, 12, 3, DARK)  # its buttons
    p.block(90, 46, 1, 1, "7fb58e")
    p.line([(64 + x, 50 + round(18 * math.sin(math.pi * x / 40.0) ** 0.8)) for x in range(41)], DARK)
    p.soft(26, 4, 74, 29, DARK, 1)  # wide screen
    p.block(28, 6, 70, 24, "1f2a33")
    p.block(28, 6, 70, 1, "2c3a45")
    p.block(61, 33, 4, 5, SLATE)
    p.block(53, 38, 20, 2, SLATE)
    p.block(46, 38, 0 + 1, 2, DARK)
    p.soft(76, 37, 22, 3, STEEL, 1)
    p.soft(6, 32, 8, 8, RUST, 1)
    p.block(14, 34, 2, 4, RUST)
    p.block(112, 26, 9, 14, CREAM_DARK)
    for x, y in ((113, 16), (117, 13), (120, 18), (116, 19)):
        p.line([(116, 27), (x, y)], LEAF)
        p.round(x - 2, y - 2, 5, 5, LEAF_LIGHT if x % 2 else LEAF)


@piece("Side table with a cup", 38, 46, "Furniture")
def table_side(p):
    p.round(9, 40, 20, 6, DARK)
    p.block(17, 15, 4, 28, SLATE)
    p.block(17, 15, 1, 28, STEEL)
    p.block(1, 12, 36, 3, WALNUT_LIGHT)
    p.block(3, 15, 32, 1, WALNUT_DARK)
    p.block(5, 9, 17, 3, TEAL)
    p.block(6, 6, 15, 3, CREAM_LIGHT)
    p.block(6, 8, 15, 1, CREAM_DARK)
    p.soft(26, 4, 7, 8, CREAM_LIGHT, 1)
    p.block(33, 6, 2, 4, CREAM)
    p.block(26, 4, 7, 1, WALNUT_DARK)


@piece("Bar cart", 70, 78, "Furniture")
def bar_cart(p):
    for x in (6, 60):
        p.block(x, 10, 2, 60, OCHRE)
        p.block(x, 10, 1, 60, OCHRE_LIGHT)
        p.round(x - 3, 69, 9, 9, DARK)
        p.round(x - 1, 71, 5, 5, STEEL)
    p.block(0, 10, 8, 2, OCHRE_LIGHT)
    p.block(0, 10, 2, 8, OCHRE)
    p.block(4, 34, 62, 3, "4d5f63")
    p.block(4, 34, 62, 1, "8aa0a2")
    p.block(4, 62, 62, 3, "4d5f63")
    p.block(4, 62, 62, 1, "8aa0a2")
    p.block(6, 28, 56, 1, OCHRE)
    for x, wide, high, colour, light in ((11, 7, 15, "6b4a2c", "9a7142"), (21, 6, 18, LEAF_DARK, LEAF), (30, 8, 13, "8fa3a4", "b3c1c0")):
        p.soft(x, 34 - high, wide, high, colour, 1)
        p.block(x + wide // 2 - 1, 34 - high - 6, 2, 6, colour)
        p.block(x + wide // 2 - 1, 34 - high - 7, 2, 2, DARK)
        p.block(x + 1, 36 - high, 1, high - 4, light)
        p.block(x + 2, 34 - high + 5, wide - 3, 4, CREAM)
    p.block(42, 21, 8, 13, STEEL)  # shaker
    p.block(43, 17, 6, 4, STEEL_LIGHT)
    p.block(43, 22, 1, 11, STEEL_LIGHT)
    p.block(54, 29, 6, 5, "a9b6b5")
    for x in (12, 24, 36, 48):
        p.round(x, 52, 10, 10, INK)
        p.round(x + 3, 55, 4, 4, WINE)
    p.soft(15, 45, 0 + 1, 1, INK)


@piece("Pouf, knitted", 48, 28, "Furniture")
def pouf(p):
    p.soft(0, 0, 48, 28, TEAL_DARK, 9)
    p.soft(1, 0, 46, 24, TEAL, 9)
    for y in (5, 10, 15, 20):
        for x in range(4, 44, 6):
            p.line([(x, y), (x + 3, y + 2)], TEAL_DARK)
            p.line([(x + 3, y + 2), (x + 5, y)], TEAL_LIGHT)
    p.block(9, 0, 30, 1, TEAL_LIGHT)


# --- decorations

@piece("Arc lamp", 104, 154, "Decoration")
def lamp_arc(p):
    p.soft(0, 146, 34, 8, CREAM_LIGHT, 2)  # stone foot
    p.block(2, 152, 30, 2, CREAM_DARK)
    p.line([(8, 147), (18, 149)], CREAM_DARK)
    path = [(16, 146), (16, 60)]
    for step in range(0, 101, 5):
        turn = math.pi + math.radians(step * 1.8)
        path.append((52 + 36 * math.cos(turn), 48 + 44 * math.sin(turn)))
    p.line([(16, 146), (16, 48)], SLATE, 2)
    p.line(path[2:], SLATE, 2)
    p.block(16, 50, 1, 96, STEEL)
    p.block(87, 46, 2, 8, SLATE)
    p.draw.pieslice([70, 52, 105 - 1, 88], 180, 360, fill="#" + INK)
    p.block(70, 68, 34, 3, INK)
    p.block(73, 70, 28, 1, OCHRE_LIGHT)
    p.round(82, 68, 10, 6, "e6cf98")
    p.line([(77, 58), (74, 66)], SLATE)


STAY_IN = [
    [(18, 11), (13, 10), (11, 13), (17, 17), (17, 21), (11, 22)],
    [(23, 8), (23, 20), (26, 22)], [(20, 13), (27, 13)],
    [(36, 14), (31, 14), (30, 20), (33, 22), (36, 19)], [(36, 13), (36, 22)],
    [(40, 13), (41, 19), (45, 19)], [(46, 13), (45, 25), (41, 28), (38, 27)],
    [(56, 13), (56, 22)], [(56, 8), (56, 9)],
    [(61, 22), (61, 13)], [(61, 15), (64, 13), (67, 15), (67, 22)],
]


@piece("Neon sign", 78, 34, "Decoration")
def neon_sign(p):
    """Words of light on a clear board: "stay in"."""
    p.block(8, 0, 1, 5, STEEL)
    p.block(69, 0, 1, 5, STEEL)
    glow = "6f5560"  # switched off, only the tubes are left
    for line in STAY_IN:
        p.line(line, glow, 1)
    p.block(9, 5, 61, 1, "59666b")
    p.block(9, 31, 61, 1, "59666b")


@piece("Neon sign, lit", 78, 34, "Decoration")
def neon_sign_lit(p):
    """Only the light, drawn over the sign while it is on."""
    for line in STAY_IN:
        p.line(line, "a8455f", 3)
    for line in STAY_IN:
        p.line(line, "ffb9c4", 1)


@piece("Snake plant", 40, 76, "Decoration")
def plant_snake(p):
    for x, top, lean, wide in ((13, 12, -7, 6), (27, 8, 6, 6), (20, 0, 0, 7), (10, 26, -8, 5), (30, 24, 8, 5), (17, 17, -2, 6), (24, 20, 3, 6)):
        foot = 20 + (x - 20) // 2
        p.shape([(foot - 2, 50), (x + lean // 2 - wide // 2, (50 + top) // 2), (x + lean, top), (x + lean // 2 + wide // 2, (50 + top) // 2), (foot + 3, 50)], LEAF)
        p.line([(foot + 3, 50), (x + lean // 2 + wide // 2, (50 + top) // 2), (x + lean, top)], "a3a064")
        for y in range(top + 8, 48, 6):
            part = (y - top) / (50.0 - top)
            middle = (x + lean) * (1 - part) + foot * part + (lean // 2) * part * (1 - part)
            p.block(round(middle) - 1, y, 3, 1, LEAF_DARK)
    for x in (9, 29):
        p.block(x, 56, 2, 20, OAK)
    p.soft(8, 47, 24, 20, CREAM_LIGHT, 2)
    p.block(8, 47, 24, 2, "e4e1d6")
    p.block(29, 50, 2, 16, CREAM)
    p.block(7, 64, 26, 2, OAK_DARK)


def split_leaf(p, x, y, size, side, colour, vein):
    p.shape([(x, y), (x + side * size * 0.45, y - size * 0.5), (x + side * size, y - size * 0.28), (x + side * size * 1.1, y + size * 0.3), (x + side * size * 0.5, y + size * 0.5), (x + side * 1, y + size * 0.3)], colour)
    p.line([(x, y), (x + side * size * 0.95, y + size * 0.12)], vein)
    for part in (0.45, 0.75):
        at = x + side * size * part
        p.draw.line([(at, y + size * 0.55), (at + side * 1, y + size * 0.2)], fill=(0, 0, 0, 0), width=2)
        p.draw.line([(at + side * 1, y - size * 0.6), (at, y - size * 0.15)], fill=(0, 0, 0, 0), width=1)


@piece("Monstera", 76, 98, "Decoration")
def plant_monstera(p):
    leaves = [(26, 26, 22, -1, LEAF_DARK), (50, 22, 22, 1, LEAF_DARK), (38, 14, 20, 1, LEAF), (36, 18, 20, -1, LEAF), (24, 46, 20, -1, LEAF), (52, 44, 20, 1, LEAF), (34, 36, 17, -1, LEAF_LIGHT), (42, 34, 17, 1, LEAF_LIGHT)]
    for x, y, size, side, colour in leaves:
        split_leaf(p, x, y, size, side, colour, LEAF_LIGHT if colour != LEAF_LIGHT else LEAF)
    for x, y, *_ in leaves:
        p.line([(38 + (x - 38) // 4, 72), (38 + (x - 38) * 2 // 3, (72 + y) // 2), (x, y)], LEAF_DARK)
    p.shape([(23, 70), (53, 70), (49, 98), (27, 98)], RUST)
    p.block(22, 68, 32, 5, RUST_LIGHT)
    p.block(22, 72, 32, 1, RUST_DARK)
    p.shape([(48, 73), (52, 73), (49, 97), (46, 97)], RUST_DARK)


@piece("Hanging plant", 46, 84, "Decoration")
def plant_hanging(p):
    p.block(20, 0, 6, 2, STEEL)
    p.line([(23, 1), (12, 30)], CREAM_DARK)
    p.line([(23, 1), (34, 30)], CREAM_DARK)
    p.line([(23, 1), (23, 28)], CREAM_DARK)
    chance = random.Random(5)
    for start, end, low in ((13, 6, 78), (17, 14, 62), (30, 35, 82), (33, 41, 58), (23, 25, 54), (11, 3, 52)):
        for y in range(28, low):
            part = min(1.0, (y - 28) / 18.0)
            x = start + (end - start) * part + math.sin(y * 0.22 + start) * 1.4
            p.dot(round(x), y, LEAF_DARK)
            if y % 5 == start % 5:
                side = 1 if (y // 5) % 2 else -1
                colour = chance.choice((LEAF, LEAF, LEAF_LIGHT))
                p.shape([(x, y), (x + side * 4, y - 2), (x + side * 5, y + 1), (x + side * 2, y + 3)], colour)
    for x in range(10, 36, 4):
        p.round(x - 2, 22 + (x * 3) % 5, 8, 7, LEAF if x % 8 else LEAF_LIGHT)
    p.soft(11, 30, 24, 15, CREAM_LIGHT, 5)
    p.block(11, 30, 24, 3, "e4e1d6")
    p.block(13, 38, 20, 1, OCHRE)


@piece("Floating shelves", 92, 66, "Decoration")
def shelves_floating(p):
    for x, y, wide in ((0, 27, 66), (24, 61, 68)):
        p.block(x, y, wide, 4, OAK)
        p.block(x, y, wide, 1, OAK_LIGHT)
        p.block(x, y + 3, wide, 1, OAK_DEEP)
    end = books(p, 5, 27, [(4, 17, CREAM), (3, 15, TEAL), (5, 19, INK), (3, 16, RUST)])
    p.shape([(end + 1, 26), (end + 6, 10), (end + 9, 11), (end + 4, 26)], OCHRE)
    p.block(36, 9, 17, 18, INK)  # small picture
    p.block(38, 11, 13, 14, CREAM_LIGHT)
    p.round(41, 14, 7, 7, RUST)
    p.soft(56, 19, 7, 8, OCHRE, 2)
    p.soft(30, 47, 12, 14, RUST, 2)  # pot with a trailing plant
    for x, low in ((31, 64), (28, 57), (41, 61)):
        for y in range(42, low):
            p.dot(x + (y // 4) % 2, y, LEAF_DARK)
            if y % 4 == 0:
                p.block(x - 2 + (y // 4) % 2 * 3, y, 3, 2, LEAF_LIGHT if y % 8 else LEAF)
    for x in (29, 33, 37, 41):
        p.round(x - 2, 40 + x % 3, 7, 6, LEAF)
    p.block(48, 57, 20, 4, SLATE)
    p.block(49, 53, 18, 4, CREAM)
    p.round(53, 46, 8, 7, STEEL)  # small bell of a clock
    p.round(73, 43, 14, 18, CREAM_LIGHT)
    p.round(76, 47, 8, 10, CREAM_DARK)


@piece("Arched mirror", 50, 126, "Decoration")
def mirror_arched(p):
    p.draw.pieslice([0, 0, 49, 49], 180, 360, fill="#" + INK)
    p.block(0, 24, 50, 102, INK)
    p.draw.pieslice([3, 3, 46, 46], 180, 360, fill="#6d7b82")
    p.block(3, 24, 44, 99, "6d7b82")
    glass = p.image.copy()
    p.shape([(4, 72), (46, 24), (46, 42), (4, 90)], "82919a")
    p.shape([(4, 98), (46, 50), (46, 55), (4, 103)], "82919a")
    p.block(3, 112, 44, 11, "59666d")
    p.block(3, 111, 44, 1, "4b575e")
    for y in range(126):  # nothing over the edge of the glass
        for x in range(50):
            if glass.getpixel((x, y))[:3] == (38, 43, 49) or not glass.getpixel((x, y))[3]:
                p.image.putpixel((x, y), glass.getpixel((x, y)))
    p.block(0, 124, 50, 2, DARK)


@piece("Three prints", 118, 52, "Decoration")
def prints_three(p):
    for number, x in enumerate((0, 41, 82)):
        p.block(x, 0, 36, 52, OAK_LIGHT if number != 1 else INK)
        p.block(x + 2, 2, 32, 48, CREAM_LIGHT)
        p.block(x + 2, 2, 32, 1, CREAM_DARK)
    p.round(9, 12, 17, 17, RUST)
    p.draw.pieslice([7, 21, 29, 43], 0, 180, fill="#" + TEAL_DARK)
    p.block(6, 31, 24, 1, INK)
    face = [(56, 11), (63, 12), (66, 18), (65, 23), (69, 28), (65, 30), (66, 34), (62, 36), (57, 36), (56, 43)]
    p.line(face, INK)
    p.line([(56, 11), (51, 16), (50, 24), (53, 31), (50, 42)], INK)
    p.line([(59, 21), (63, 20)], INK)
    p.round(51, 13, 6, 6, OCHRE)
    p.shape([(88, 40), (97, 22), (106, 40)], SLATE)
    p.shape([(97, 40), (104, 28), (112, 40)], LEAF)
    p.round(103, 10, 7, 7, OCHRE)
    p.block(88, 40, 24, 1, INK)


# --- decals for walls

def see_through(p, much):
    """Lets the wall shine through: a decal is a stain or paint on it."""
    p.image.putalpha(p.image.getchannel("A").point(lambda a: int(a * much)))


@piece("Painted arch", 116, 142, "Decal, wall")
def wall_arch(p):
    p.draw.pieslice([0, 0, 115, 115], 180, 360, fill="#8d5541")
    p.block(0, 57, 116, 85, "8d5541")
    p.draw.pieslice([15, 15, 100, 100], 180, 360, fill="#a87256")
    p.block(15, 57, 86, 85, "a87256")
    chance = random.Random(8)
    for _ in range(60):  # strokes of the roller
        x, y = chance.randrange(116), chance.randrange(40, 138)
        now = p.image.getpixel((x, y))
        if now[3]:
            for step in range(chance.randint(3, 9)):
                if y + step < 142:
                    p.image.putpixel((x, y + step), tuple(max(0, c - 5) for c in now[:3]) + (255,))
    see_through(p, 0.82)


@piece("Gig posters", 88, 62, "Decal, wall")
def posters_gig(p):
    p.block(2, 4, 38, 54, "2b2f3f")  # moon over waves
    p.round(11, 12, 20, 20, OCHRE_LIGHT)
    for y, colour in ((26, TEAL), (32, TEAL_DARK), (38, "1f2c36")):
        p.shape([(2, y + 3), (9, y), (16, y + 3), (23, y), (31, y + 3), (39, y), (39, y + 8), (2, y + 8)], colour)
    p.block(2, 46, 38, 12, "1f2c36")
    p.block(7, 49, 28, 2, CREAM)
    p.block(12, 53, 18, 1, CREAM_DARK)
    p.shape([(46, 1), (84, 3), (82, 57), (44, 55)], CREAM)  # crooked, one corner torn
    p.shape([(50, 9), (80, 10), (79, 36), (49, 35)], RUST)
    p.round(56, 14, 17, 17, INK)
    p.round(62, 20, 5, 5, CREAM)
    p.line([(76, 11), (70, 26)], INK)
    p.block(50, 40, 26, 3, INK)
    p.block(50, 46, 18, 1, SLATE)
    p.block(50, 49, 22, 1, SLATE)
    p.draw.polygon([(74, 62), (80, 48), (88, 44), (88, 62)], fill=(0, 0, 0, 0))
    p.line([(73, 57), (80, 48), (83, 47)], "e4e1d6")
    for x, y in ((0, 2), (36, 2), (0, 54), (36, 54), (43, 0), (80, 0), (41, 52)):
        p.block(x, y, 7, 3, "8f8a78")


@piece("Sticky notes", 62, 48, "Decal, wall")
def notes_sticky(p):
    chance = random.Random(3)
    for number, (x, y, colour) in enumerate(((2, 3, "c9b05c"), (17, 0, "c9b05c"), (33, 4, "b9757a"), (48, 1, "7f9f8a"), (0, 18, "7f9f8a"), (16, 17, "c9b05c"), (32, 20, "c9b05c"), (18, 33, "b9757a"), (47, 34, "c9b05c"))):
        p.block(x, y, 13, 12, colour)
        p.block(x, y, 13, 2, "%02x%02x%02x" % tuple(int(c * 0.86) for c in bytes.fromhex(colour)))
        for down in (4, 6, 8):
            p.block(x + 2, y + down, chance.randint(4, 9), 1, INK)
        p.block(x + 10, y + 11, 3, 1, CREAM_LIGHT)
    p.line([(3, 21), (10, 27)], RUST_DARK)
    p.line([(10, 21), (3, 27)], RUST_DARK)


@piece("Crack in the plaster", 66, 92, "Decal, wall")
def wall_crack(p):
    chance = random.Random(12)

    def runs(x, y, turn, long, thick):
        for _ in range(long):
            turn += chance.uniform(-0.55, 0.55)
            turn = max(0.5, min(2.6, turn))
            nx, ny = x + math.cos(turn) * 4, y + math.sin(turn) * 4
            p.line([(x + 1, y), (nx + 1, ny)], CREAM_DARK)
            p.line([(x, y), (nx, ny)], "2a2a29", thick)
            if thick > 1 and chance.random() < 0.32:
                runs(nx, ny, chance.choice((0.6, 2.5)), chance.randint(3, 6), 1)
            x, y = nx, ny
    runs(34, 0, 1.6, 21, 2)
    hole = [(25, 27), (29, 25), (31, 21), (37, 22), (39, 19), (44, 24), (43, 30), (46, 34), (41, 37), (40, 43), (34, 41), (31, 44), (29, 38), (24, 35), (27, 31)]
    p.shape(hole, "6e675a")  # plaster has come off
    p.line(hole[:7], "3f3b34")
    p.line(hole[6:] + hole[:1], CREAM_DARK)
    for x, y in ((30, 29), (36, 27), (34, 34), (38, 33)):
        p.block(x, y, 4, 1, "5c5549")
    see_through(p, 0.9)


@piece("Water stain", 104, 58, "Decal, wall")
def stain_water(p):
    chance = random.Random(6)
    lows = [(chance.uniform(0.5, 1.0), chance.uniform(0, 6)) for _ in range(4)]
    for ring, colour, much in ((1.0, (62, 44, 26), 190), (0.95, (96, 74, 46), 105), (0.72, (62, 44, 26), 165), (0.67, (110, 86, 54), 100)):
        for x in range(104):
            across = (x - 52) / 52.0 / ring
            if abs(across) >= 1:
                continue
            uneven = sum(a * math.sin(x * 0.045 * (i + 1) + b) / (i + 1.5) for i, (a, b) in enumerate(lows))
            low = 44 * ring * (1 - across ** 2) ** 0.5 * (0.82 + 0.28 * uneven)
            for y in range(int(max(0, min(57, low)))):
                p.image.putpixel((x, y), colour + (much,))
    for x, down in ((38, 50), (43, 56), (61, 48)):  # runs below it
        for y in range(20, down):
            p.image.putpixel((x, y), (62, 44, 26, 150))


@piece("Where a picture hung", 60, 48, "Decal, wall")
def wall_ghost(p):
    p.image.paste((60, 54, 44, 80), (0, 0, 60, 48))
    p.image.paste((222, 216, 198, 60), (3, 3, 57, 45))
    p.block(30, 0, 1, 2, DARK)
    p.block(29, 6, 2, 2, DARK)
    p.block(30, 8, 1, 1, STEEL)


# --- decals for floors, squeezed

@piece("Rug with bands", 190, 26, "Decal, floor")
def rug_bands(p):
    def band(y0, y1, inset, colour):
        slant = lambda y: 11 - 11 * y / 25.0
        p.shape([(slant(y0) + inset, y0), (189 - slant(y0) - inset, y0), (189 - slant(y1) - inset, y1), (slant(y1) + inset, y1)], colour)
    band(0, 24, 4, CREAM)
    band(3, 6, 4, TEAL_DARK)
    band(17, 21, 4, TEAL_DARK)
    for x in range(20, 172, 16):
        p.shape([(x, 12), (x + 7, 8), (x + 14, 12), (x + 7, 16)], RUST)
        p.shape([(x + 4, 12), (x + 7, 10), (x + 10, 12), (x + 7, 14)], OCHRE_LIGHT)
    band(24, 25, 4, CREAM_DARK)
    for y in range(0, 25, 2):  # fringes
        edge = 11 - 11 * y / 25.0
        p.block(round(edge) + 1, y, 3, 1, CREAM_LIGHT)
        p.block(round(189 - edge) - 3, y, 3, 1, CREAM_LIGHT)


@piece("Round rug", 136, 24, "Decal, floor")
def rug_round(p):
    p.round(0, 0, 136, 24, OAK_DEEP)
    for step, colour in enumerate((OAK_LIGHT, OAK, OAK_LIGHT, INK, OAK_LIGHT, OAK, OAK_LIGHT)):
        p.round(1 + step * 9, step * 1.6, 134 - step * 18, 23 - step * 3.2, colour)
    p.weave(8, 2, 120, 19, "b08b6c", 0.02, 9)


@piece("Doormat", 66, 12, "Decal, floor")
def doormat(p):
    p.shape([(5, 0), (60, 0), (65, 10), (0, 10)], "4b4a45")
    p.block(0, 10, 66, 2, INK)
    p.shape([(8, 2), (57, 2), (60, 8), (5, 8)], "62605a")
    for x in range(12, 54, 6):
        p.shape([(x, 5), (x + 2, 3), (x + 4, 5), (x + 2, 7)], CREAM_DARK)


@piece("Spilled wine", 74, 18, "Decal, floor")
def stain_wine(p):
    for x, y, wide, high in ((12, 3, 38, 11), (30, 5, 32, 9), (4, 7, 18, 6), (60, 4, 6, 3), (68, 8, 4, 2), (0, 3, 4, 2)):
        p.draw.ellipse([x, y, x + wide - 1, y + high - 1], fill=(74, 26, 34, 215))
    p.draw.ellipse([18, 5, 40, 9], fill=(104, 44, 52, 225))
    for x, y in ((44, 13), (47, 15), (50, 12), (53, 14), (56, 16), (40, 16)):  # of the glass
        p.block(x, y, 2, 1, "aebcbc")
    p.line([(46, 11), (58, 9)], "aebcbc")
    p.round(56, 7, 7, 4, "93a3a5")


def sheet(path):
    """Every piece with its name, in groups, on a plain wall."""
    font = ImageFont.load_default(11)
    wide, rows, drawn = 900, [], []
    for kind in ("Furniture", "Decoration", "Decal, wall", "Decal, floor"):
        row, x = [], 24
        for name, (label, image, group) in PIECES.items():
            if group != kind:
                continue
            room = max(image.width, int(font.getlength(label)))
            if x + room > wide - 16:
                rows.append((kind, row))
                row, x = [], 24
            row.append((x + (room - image.width) // 2, x + room // 2, label, image))
            x += room + 22
        rows.append((kind, row))
    page = Image.new("RGB", (wide, sum(max(i[3].height for i in r) + 38 for _, r in rows) + 90), "#8b8374")
    draw, y, last = ImageDraw.Draw(page), 10, ""
    for kind, row in rows:
        if kind != last:
            draw.text((24, y), {"Decal, wall": "Decals for walls", "Decal, floor": "Decals and rugs for floors"}.get(kind, kind if kind == "Furniture" else "Decorations"), "#1b1f24", ImageFont.load_default(14))
            y, last = y + 24, kind
        high = max(i[3].height for i in row)
        for x, middle, label, image in row:
            page.paste(image, (x, y + high - image.height), image)
            draw.text((middle, y + high + 5), label, "#26241f", font, "ma")
        y += high + 32
    page.crop((0, 0, wide, y)).resize((wide * 2, y * 2), 0).save(path)


if __name__ == "__main__":
    for name, (_, image, _) in PIECES.items():
        image.save(ART + name + ".png")
    if len(sys.argv) > 1:
        sheet(sys.argv[1])
