"""Draws the blood decals in art/: python3 source_art/blood/draw_blood.py [folder]

Flat shapes in the colors of blood_pool.png and hand_marks.png, no outlines. Walls are seen from the front, floors very
flat, like the pool. Each picture has its own seed, so a second run gives the same pictures.
"""
import math
import random
import sys
from pathlib import Path

from PIL import Image, ImageDraw

BIG = 4  # drawn this much larger, then made small again
DARK, MID, WET = (63, 21, 18), (84, 32, 27), (122, 42, 38)  # on walls
FRESH = (44, 13, 12), (57, 17, 15), (92, 27, 24)  # so much of it that it would look pink in a beam of light
POOL, POOL_IN, SHINE = (60, 16, 15), (84, 23, 21), (122, 42, 38)  # on floors
OLD, OLD_IN = (48, 24, 19), (62, 32, 24)


class Sheet:
    """Layers of one color each. The later one lies on top, and only where the first one is."""

    def __init__(self, wide, high, *colors):
        self.size = (wide, high)
        self.colors = colors
        self.layers = [Image.new("L", (wide * BIG, high * BIG)) for _ in colors]
        self.pens = [ImageDraw.Draw(one) for one in self.layers]

    def blob(self, x, y, rx, ry=None, layer=0):
        ry = rx if ry is None else ry
        self.pens[layer].ellipse([(x - rx) * BIG, (y - ry) * BIG, (x + rx) * BIG, (y + ry) * BIG], fill=255)

    def line(self, points, thick, layer=0):
        self.pens[layer].line([(x * BIG, y * BIG) for x, y in points], fill=255, width=max(1, round(thick * BIG)))

    def bar(self, x, y, wide, high, layer=0):
        self.pens[layer].rectangle([x * BIG, y * BIG, (x + wide) * BIG - 1, (y + high) * BIG - 1], fill=255)

    def hole(self, x, y, wide, high, layer=0):
        self.pens[layer].rectangle([x * BIG, y * BIG, (x + wide) * BIG - 1, (y + high) * BIG - 1], fill=0)

    def ragged(self, x, y, rx, ry, rng, layer=0, rough=0.22, lobes=7):
        """A puddle with an uneven edge."""
        waves = [(rng.uniform(0.3, 1.0) * rough / (i * 0.5 + 1), i + 2, rng.uniform(0, math.tau)) for i in range(lobes)]
        edge = []
        for step in range(180):
            turn = step / 180 * math.tau
            far = 1.0 + sum(much * math.sin(often * turn + begin) for much, often, begin in waves)
            edge.append(((x + math.cos(turn) * rx * far) * BIG, (y + math.sin(turn) * ry * far) * BIG))
        self.pens[layer].polygon(edge, fill=255)

    def drip(self, x, y, down, thick, layer=0):
        """Runs down a wall and ends in a drop."""
        self.bar(round(x), y, thick, down, layer)
        if thick > 1:
            self.bar(round(x), y + down, 1, 2, layer)

    def save(self, path):
        small = [one.resize(self.size, Image.Resampling.BOX).point(lambda v: 255 if v >= 118 else 0) for one in self.layers]
        out = Image.new("RGBA", self.size)
        for color, mask in zip(self.colors, small):
            if color is self.colors[0]:
                out.paste((*color, 255), mask=mask)
            else:
                under = out.getchannel("A")
                out.paste((*color, 255), mask=Image.composite(mask, Image.new("L", self.size), under))
        box = out.getbbox()
        out.crop(box).save(path)
        return box[2] - box[0], box[3] - box[1]


def fling(sheet, rng, x, y, angle, spread, many, near, far, size, flat=1.0, layer=0):
    """Drops thrown from one point: small and long the further they get."""
    for _ in range(many):
        turn = angle + rng.gauss(0, spread)
        way = near + (far - near) * rng.random() ** 1.5
        r = max(0.55, size * (1.0 - 0.75 * way / far) * rng.uniform(0.5, 1.2))
        cx, cy = x + math.cos(turn) * way, y + math.sin(turn) * way * flat
        tail = r * rng.uniform(0.5, 2.6)
        sheet.line([(cx, cy), (cx - math.cos(turn) * tail, cy - math.sin(turn) * tail * flat)], r * 1.1, layer)
        sheet.blob(cx, cy, r, max(0.55, r * (0.5 if flat < 1 else 1.0)), layer)


def hand(sheet, x, y, rng, lean=0, palm=6, fingers=(5, 8, 8, 6), layer=0, whole=True):
    """One print of a hand with long fingers, as in hand_marks.png."""
    sheet.bar(x, y, palm, 5 if whole else 3, layer)
    for i, long in enumerate(fingers):
        for up in range(long):
            sheet.bar(x - 1 + i * 2 + round(lean * up / long), y - 1 - up, 1, 1, layer)
    side = palm if lean >= 0 else -2
    sheet.bar(x + side, y + 1, 2, 1, layer)
    sheet.bar(x + side + (1 if side > 0 else 0), y, 1, 1, layer)


# --- walls ---

def hand_slide(rng):
    """A hand that held on while somebody was pulled along the wall."""
    s = Sheet(110, 40, DARK, MID)
    hand(s, 8, 12, rng, lean=-2)
    for i in range(4):
        y, x = 12 + i * 1.4, 12
        long = [70, 88, 80, 52][i]
        while x < 12 + long:
            step = rng.randint(6, 15)
            s.bar(x, round(y + (x - 12) * 0.13), step, 1, rng.choice([0, 0, 1]))
            s.bar(x, round(y + (x - 12) * 0.13), step, 1)
            x += step + (rng.randint(1, 5) if x > 50 else 0)
    for x, down in [(15, 9), (22, 14), (37, 6)]:
        s.drip(x, 16 + (x - 12) * 0.13, down, 1)
    return s


def hand_prints_many(rng):
    """Beating on a wall: prints over each other."""
    s = Sheet(70, 62, DARK, MID)
    for x, y, lean, layer in [(6, 20, -1, 0), (15, 13, 0, 0), (31, 17, 1, 0), (11, 34, 0, 0), (25, 37, 2, 0), (42, 28, 1, 0)]:
        hand(s, x, y, rng, lean, fingers=(4, 6, 6, 5), whole=rng.random() < 0.7)
        if rng.random() < 0.8:
            s.bar(x + 1, y + 1, 3, 2, 1)
        for i in range(rng.randint(1, 2)):
            s.drip(x + rng.randint(0, 5), y + 4, rng.randint(4, 14), 1)
    return s


def hand_low(rng):
    """One hand, low, that slid down to the floor."""
    s = Sheet(24, 76, DARK, MID)
    hand(s, 7, 13, rng, lean=1)
    for i, down in enumerate([44, 58, 52, 36, 47, 22]):
        s.bar(7 + i + (down > 45), 17, 1, down)
        if i % 2:
            s.bar(7 + i, 20 + i * 2, 1, down * 0.5, 1)
    s.hole(9, 44, 1, 9)
    s.hole(11, 52, 1, 12)
    return s


def spray(rng):
    """An artery: an arc of heavy drops across the wall, each running down."""
    s = Sheet(150, 90, DARK, MID)
    for i in range(34):
        t = i / 33
        x, y = 8 + t * 132, 48 - math.sin(t * math.pi * 0.86) * 36 + rng.gauss(0, 1.8)
        r = (1.0 + 2.6 * math.sin(t * math.pi) ** 1.5) * rng.uniform(0.6, 1.15)
        s.blob(x, y, r * 1.25, r)
        if r > 2:
            s.blob(x, y, r * 0.6, r * 0.45, 1)
        if r > 1.6 and rng.random() < 0.75:
            s.drip(x, y, rng.randint(6, 34), 2 if r > 2.7 and rng.random() < 0.5 else 1)
        for _ in range(2):
            s.blob(x + rng.gauss(0, 5), y + rng.gauss(0, 6), rng.uniform(0.5, 1.0))
    return s


def burst(rng):
    """A shot went through somebody in front of this wall."""
    s = Sheet(100, 104, DARK, MID, WET)
    x, y = 48, 40
    s.ragged(x, y, 12, 11, rng, rough=0.4, lobes=9)
    s.ragged(x + 1, y + 1, 7, 6, rng, 1, 0.4)
    s.blob(x, y - 1, 2.2, 1.4, 2)
    for i in range(17):
        turn = i / 17 * math.tau + rng.uniform(-0.15, 0.15)
        far = rng.uniform(14, 25)
        s.line([(x + math.cos(turn) * 8, y + math.sin(turn) * 8), (x + math.cos(turn) * far, y + math.sin(turn) * far)], rng.uniform(1.0, 2.2))
    fling(s, rng, x, y, 0, 3.0, 70, 18, 42, 2.4)
    for dx, down, thick in [(-9, 24, 1), (-5, 42, 2), (-1, 30, 1), (3, 50, 2), (8, 21, 1), (11, 13, 1)]:
        s.drip(x + dx, y + 5, down, thick)
    s.bar(x - 5, y + 10, 1, 22, 1)
    s.bar(x + 3, y + 8, 1, 32, 1)
    return s


def cast_off(rng):
    """Flung off something that was swung, more than once."""
    s = Sheet(110, 84, DARK, MID)
    for begin, slope, bow, many in [(14, 0.5, 14, 20), (4, 0.72, 22, 16), (30, 0.36, 9, 13)]:
        for i in range(many):
            t = i / many + rng.uniform(-0.015, 0.015)
            x = 6 + t * 98
            y = 80 - begin - x * slope + math.sin(t * math.pi) * bow * 0.5
            r = 0.7 + 1.5 * (1 - t) * rng.uniform(0.3, 1.2)
            s.line([(x - r * 1.6, y + r * 1.2), (x + r * 1.2, y - r)], r * 1.5)
            if r > 1.7:
                s.drip(x, y, rng.randint(3, 11), 1)
    return s


def slump(rng):
    """Somebody leaned on the wall and slid down to the floor."""
    s = Sheet(64, 104, DARK, MID, WET)
    s.ragged(32, 18, 14, 11, rng, rough=0.35, lobes=9)
    s.ragged(31, 18, 8, 6, rng, 1, 0.4)
    s.blob(30, 16, 3, 1.4, 2)
    fling(s, rng, 32, 18, 0, 3.0, 34, 14, 27, 1.7)
    for i in range(25):
        x = 20 + i
        middle = 1.0 - abs(i - 12) / 13
        top, down = 18 + rng.randint(0, 5), 30 + middle * 48 + rng.randint(-12, 6)
        s.bar(x + round(math.sin(i) * 0.6), top, 1, down)
        if rng.random() < 0.5:
            s.bar(x, top + 6, 1, down * rng.uniform(0.3, 0.75), 1)
        if rng.random() < 0.55:  # worn off by the cloth
            s.hole(x, top + down * rng.uniform(0.45, 0.8), 1, rng.randint(5, 16))
    return s


def runs(rng):
    """Came through from above: a wet edge and long runs."""
    s = Sheet(76, 98, DARK, MID)
    x = 3
    while x < 71:
        thick = rng.choice([1, 1, 2, 2, 3])
        middle = 1.0 - abs(x - 37) / 42
        down = 12 + rng.random() * 70 * middle
        s.bar(x, 0, thick, down)
        s.bar(x, down, max(1, thick - 1), 3)
        if thick > 1:
            s.bar(x + thick - 1, 2, 1, down * rng.uniform(0.4, 0.9), 1)
        s.bar(x - 1, 0, thick + 3, rng.randint(2, 6) * middle + 1)
        x += thick + rng.choice([1, 2, 3, 5])
    return s


def claws(rng):
    """Four long fingers through blood that was still wet, across the wall."""
    s = Sheet(84, 70, DARK, MID)
    s.ragged(20, 18, 13, 10, rng, rough=0.45, lobes=9)
    s.ragged(20, 18, 7, 5, rng, 1, 0.5)
    for i, long in enumerate([48, 58, 54, 40]):
        for step in range(long):
            t = step / long
            x, y = 12 + i * 6 + t * long * 0.72, 14 + i * 1.5 + t * (42 - i * 3) + math.sin(t * 2.4) * 4
            if t > 0.7 and rng.random() < 0.28:
                continue
            s.bar(round(x), round(y), 3 if t < 0.4 else 2 if t < 0.75 else 1, 1)
            if t < 0.6:
                s.bar(round(x) + 1, round(y), 1, 1, 1)
    for x, down in [(12, 15), (17, 24), (25, 12)]:
        s.drip(x, 24, down, 1)
    return s


def hit(rng):
    """One bullet, and not the last one: small, so that many of them fit on one wall."""
    s = Sheet(44, 48, DARK, MID)
    x, y = 20, 16
    s.ragged(x, y, rng.uniform(2.5, 4.5), rng.uniform(2.5, 4), rng, rough=0.5)
    s.blob(x, y, 1.6, 1.2, 1)
    fling(s, rng, x, y, rng.uniform(-0.5, 0.5), 0.9, 16, 4, 20, 1.9)
    fling(s, rng, x, y, 0, 3.0, 9, 5, 13, 1.2)
    for _ in range(rng.randint(1, 3)):
        s.drip(x + rng.randint(-3, 3), y + 1, rng.randint(6, 24), 1)
    return s


def blown(rng):
    """A shell of buckshot at close range threw somebody back along this wall, to the right."""
    s = Sheet(250, 156, *FRESH)
    x, y = 44, 54
    for dx, r in [(2, 15), (16, 20), (36, 15)]:
        s.ragged(x + dx, y + rng.uniform(-4, 4), r, r * 0.86, rng, rough=0.2, lobes=14)
        s.ragged(x + dx + 1, y + rng.uniform(-3, 3), r * 0.66, r * 0.5, rng, 1, 0.3, 12)
    for i in range(20):  # and a little of it back at whoever fired
        turn = math.pi + rng.gauss(0, 0.9)
        far = rng.uniform(18, 34)
        s.line([(x + 4, y), (x + 4 + math.cos(turn) * far, y + math.sin(turn) * far)], rng.uniform(0.9, 2.6))
    for dx, dy, r in [(4, -4, 5), (16, 3, 3.4), (34, -4, 3.6), (-5, 6, 2.2)]:
        s.blob(x + dx, y + dy, r, r * 0.55, 2)
    for _ in range(46):  # torn off in long tongues, thick where they begin
        turn = rng.gauss(0, 0.34)
        near, far = rng.uniform(10, 34), rng.uniform(56, 150) * (1.0 - min(0.5, abs(turn) * 0.7))
        thick = rng.uniform(1.6, 5.2)
        for part in range(8):
            a, b = near + (far - near) * part / 8, near + (far - near) * (part + 1) / 8
            wide = max(0.8, thick * (1.0 - part / 8) ** 0.8)
            s.line([(x + math.cos(turn) * a, y + math.sin(turn) * a), (x + math.cos(turn) * b, y + math.sin(turn) * b)], wide)
            if part < 3 and thick > 3:
                s.line([(x + math.cos(turn) * a, y + math.sin(turn) * a), (x + math.cos(turn) * b, y + math.sin(turn) * b)], wide * 0.4, 1)
        s.blob(x + math.cos(turn) * far, y + math.sin(turn) * far, thick * 0.55, thick * 0.45)
    fling(s, rng, x, y, 0, 0.42, 170, 44, 196, 4.2)
    fling(s, rng, x, y, 0, 0.3, 60, 60, 200, 2.2)
    fling(s, rng, x, y, 0, 3.0, 60, 22, 52, 2.6)
    for _ in range(9):  # lumps that stuck there
        turn, far = rng.gauss(0, 0.4), rng.uniform(20, 110)
        at = (x + math.cos(turn) * far, y + math.sin(turn) * far)
        s.ragged(*at, rng.uniform(2.4, 4.6), rng.uniform(1.8, 3.4), rng, rough=0.5)
        s.blob(at[0], at[1] - 0.6, 1.5, 0.9, 2)
    for i in range(30):
        dx = rng.triangular(-22, 118, 14)
        thick = 1 if abs(dx - 14) > 40 or rng.random() < 0.5 else rng.choice([2, 2, 3])
        down = rng.uniform(16, 76) * (1.0 - min(0.6, abs(dx - 14) / 190))
        s.drip(x + dx, y + rng.uniform(2, 10), down, thick)
        if thick > 1:
            s.bar(round(x + dx), y + 8, 1, down * rng.uniform(0.3, 0.8), 1)
    return s


# --- floors ---

def fan(rng):
    """The same shell, on the floor: from the left, drawn out to the right."""
    s = Sheet(280, 26, *FRESH)
    y = 13
    s.ragged(40, y, 26, 5.6, rng, rough=0.4, lobes=10)
    s.ragged(42, y, 17, 3.2, rng, 1, 0.4)
    s.bar(32, y - 2, 13, 1, 2)
    for _ in range(15):
        turn = rng.gauss(0, 0.6)
        near, far = rng.uniform(12, 90), rng.uniform(60, 200) * (1.0 - min(0.6, abs(turn) * 0.4))
        far = max(far, near + 14)
        thick = rng.uniform(0.9, 2.2)
        rise = math.sin(turn) * 0.09
        s.line([(38 + near, y + rise * near), (38 + far, y + rise * far)], thick)
        s.blob(38 + far, y + rise * far, thick * 1.5, thick * 0.6)
        if thick > 1.7:
            s.line([(38 + near, y + rise * near), (38 + (near + far) / 2, y + rise * (near + far) / 2)], thick * 0.5, 1)
    fling(s, rng, 38, y, 0, 0.7, 200, 26, 236, 4.4, flat=0.11)
    fling(s, rng, 38, y, 0, 3.0, 30, 18, 40, 2.0, flat=0.2)
    return s


def pool_small(rng):
    s = Sheet(96, 16, POOL, POOL_IN, SHINE)
    s.ragged(42, 8, 33, 5.2, rng, rough=0.2)
    s.ragged(43, 8, 23, 3, rng, 1, 0.2)
    s.bar(32, 6, 15, 1, 2)
    s.bar(52, 9, 7, 1, 2)
    for x, y, r in [(80, 9, 3), (86, 6, 1.6), (90, 10, 1.2), (4, 6, 1.7)]:
        s.blob(x, y, r, max(0.6, r * 0.4))
    return s


def pools_joined(rng):
    """Several that ran together."""
    s = Sheet(176, 20, POOL, POOL_IN, SHINE)
    for x, y, rx, ry in [(38, 9, 30, 5), (84, 11, 36, 6.2), (132, 8, 22, 4)]:
        s.ragged(x, y, rx, ry, rng, rough=0.22)
        s.ragged(x + 2, y, rx * 0.68, ry * 0.55, rng, 1, 0.2)
    for x, y, wide in [(28, 7, 12), (72, 9, 24), (98, 13, 12), (126, 7, 9)]:
        s.bar(x, y, wide, 1, 2)
    for x, y, r in [(160, 10, 3), (168, 7, 1.7), (172, 11, 1.2)]:
        s.blob(x, y, r, max(0.6, r * 0.4))
    return s


def pool_dragged(rng):
    """Somebody lay here, and was pulled away to the right."""
    s = Sheet(260, 20, POOL, POOL_IN, SHINE)
    s.ragged(42, 10, 34, 6, rng, rough=0.2)
    s.ragged(44, 10, 23, 3.4, rng, 1, 0.2)
    s.bar(32, 8, 16, 1, 2)
    for row in range(11):
        middle = 1.0 - abs(row - 5) / 6.5
        x, end = 58, 90 + 150 * middle * rng.uniform(0.65, 1.0)
        while x < end:
            long = rng.randint(14, 42)
            s.bar(x, 5 + row, long, 1)
            if middle > 0.5 and rng.random() < 0.55:
                s.bar(x + 3, 5 + row, long * 0.6, 1, 1)
            x += long + rng.randint(0, int(2 + (x - 58) / 16))
    return s


def heels(rng):
    """Two heels that were pulled along the floor."""
    s = Sheet(230, 16, POOL, POOL_IN)
    for y, begin, often in [(3, 0, 0.045), (10, 14, 0.038)]:
        x = begin
        while x < 214 + begin:
            long = rng.randint(10, 34)
            bend = math.sin(x * often) * 1.6
            fade = x / 230
            s.bar(x, round(y + bend), long, 2 if fade < 0.6 else 1)
            if fade < 0.7:
                s.bar(x + 2, round(y + bend), long * 0.55, 1, 1)
            x += long + (rng.randint(1, 3 + int(fade * 14)) if fade > 0.4 else -1)
    return s


def drops(rng):
    """Somebody bled while walking."""
    s = Sheet(170, 14, POOL, POOL_IN)
    x = 5
    while x < 160:
        r = rng.uniform(1.3, 4.2)
        y = rng.uniform(4, 10)
        s.blob(x, y, r, max(0.7, r * 0.42))
        if r > 2.8:
            s.blob(x, y, r * 0.5, 0.6, 1)
        for _ in range(rng.randint(1, 3)):
            s.blob(x + rng.uniform(-7, 7), y + rng.uniform(-3, 3), rng.uniform(0.6, 1.1), 0.6)
        x += rng.uniform(7, 19)
    return s


def soles(rng):
    """Shoes that went through a pool, fainter with every step."""
    s = Sheet(250, 18, POOL, POOL_IN)
    s.ragged(20, 9, 17, 4.6, rng, rough=0.25)
    s.ragged(21, 9, 10, 2.4, rng, 1, 0.2)
    for i in range(7):
        x, y, left = 46 + i * 29, 4 + (i % 2) * 7, 1.0 - i / 8
        s.blob(x + 10, y + 1, 5.5, 1.7)
        s.bar(x, y, 4, 3 if left > 0.5 else 2)
        if left > 0.45:
            s.bar(x + 4, y + 1, 3, 1)
        for _ in range(int((1 - left) * 9)):
            s.hole(x + rng.randint(0, 15), y + rng.randint(-1, 2), rng.randint(1, 3), 1)
        if i < 3:
            s.bar(x + 8, y + 1, 4, 1, 1)
    return s


def pool_old(rng):
    """Dry for days, and flaking off in the middle."""
    s = Sheet(130, 18, OLD, OLD_IN)
    s.ragged(64, 9, 52, 6, rng, rough=0.22, lobes=9)
    s.ragged(62, 9, 42, 4.3, rng, 1, 0.25)
    for _ in range(30):
        s.hole(rng.gauss(64, 20), rng.uniform(5, 13), rng.randint(2, 8), 1, rng.choice([0, 1, 1]))
    return s


ALL = {
    "hand_slide": hand_slide, "hand_prints_many": hand_prints_many, "hand_low": hand_low,
    "blood_spray": spray, "blood_burst": burst, "blood_cast_off": cast_off, "blood_slump": slump, "blood_runs": runs, "blood_claws": claws,
    "blood_pool_small": pool_small, "blood_pools_joined": pools_joined, "blood_pool_dragged": pool_dragged, "blood_heels": heels,
    "blood_drops": drops, "blood_soles": soles, "blood_pool_old": pool_old,
    "blood_hit_1": hit, "blood_hit_2": hit, "blood_hit_3": hit,
    "blood_blown_1": blown, "blood_blown_2": blown, "blood_blown_3": blown, "blood_fan_1": fan, "blood_fan_2": fan,
}

if __name__ == "__main__":
    to = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).parents[2] / "art"
    for number, (name, draw) in enumerate(ALL.items()):
        print(name, *draw(random.Random(100 + number)).save(to / f"{name}.png"))
