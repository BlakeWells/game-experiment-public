"""The closed cocoon of the parasites: threads wound round and round, nobody to be seen in there. Writes art/cocoon.png.

It hangs: the threads that hold it are at the top. Run from the project: python3 source_art/cocoon.py"""
import math
import random

from PIL import Image

WIDE, HIGH = 84, 158
DARK = (11, 11, 15)
# From the deepest shade to the edge that catches the light.
SILK = [(24, 24, 30), (40, 41, 48), (62, 66, 73), (88, 95, 101), (117, 126, 130), (150, 160, 161), (184, 192, 188)]
SMEAR = [(44, 24, 26), (70, 36, 36)]
MIDDLE = WIDE / 2 - 0.5
TOP, LOW = 2, HIGH - 5


def half(y):
    """How far it reaches to each side in that row."""
    part = (y - TOP) / (LOW - TOP)
    if part < 0 or part > 1:
        return 0.0
    neck = 3.0 + 6.0 * part
    belly = 37.0 * math.sin(math.pi * min(1.0, max(0.0, (part - 0.10) / 0.90)) ** 1.35) ** 0.62 if part > 0.10 else 0.0
    return max(neck if part < 0.35 else 0.0, belly) + 0.8 * math.sin(y * 0.33) + 0.6 * math.sin(y * 0.81)


def main():
    dice = random.Random(11)
    picture = Image.new("RGBA", (WIDE, HIGH))
    put = picture.load()
    inside = set()
    for y in range(HIGH):
        for x in range(WIDE):
            if half(y) > 0 and abs(x - MIDDLE) <= half(y):
                inside.add((x, y))
                put[x, y] = DARK + (255,)
    # Each thread lies over those before it: [height, how steep, how thick, bend, how light].
    threads = []
    for i in range(150):
        steep = dice.choice([-1, 1]) * dice.uniform(3, 13) if i < 118 else dice.choice([-1, 1]) * dice.uniform(14, 30)
        threads.append((dice.uniform(TOP + 10, LOW + 6), steep, dice.choice([2, 3, 3, 4, 4, 5]), dice.uniform(3, 8), dice.uniform(-0.8, 0.6)))
    for at, steep, thick, bend, light in threads:
        wave = dice.uniform(0, 6)
        for x in range(WIDE):
            # Around a round body: it sags in the middle, as one sees it from a little below.
            for_y = at
            reach = half(int(max(TOP, min(LOW, for_y))))
            if reach <= 0:
                continue
            side = (x - MIDDLE) / reach
            if abs(side) > 1.0:
                continue
            y = at + steep * side + bend * (1.0 - side * side) + 0.7 * math.sin(x * 0.4 + wave)
            round_off = 1.0 - 0.75 * abs(side + 0.25) ** 1.7
            for k in range(-1, thick + 1):
                spot = (x, int(round(y)) + k)
                if spot not in inside:
                    continue
                if k in (-1, thick):
                    put[spot] = DARK + (255,)
                    continue
                shade = 2.1 + 3.6 * round_off + light - 2.6 * (k / max(1, thick - 1)) - 1.3 * max(0.0, spot[1] / HIGH - 0.62) * 2.6
                put[spot] = SILK[max(0, min(len(SILK) - 1, int(round(shade))))] + (255,)
    # What has soaked through.
    for _ in range(9):
        x, y = dice.randint(14, WIDE - 14), dice.randint(60, HIGH - 26)
        for i in range(dice.randint(9, 26)):
            spot = (x + dice.randint(-3, 3), y + i // 2)
            if spot in inside and put[spot][:3] not in (DARK, SILK[-1]):
                put[spot] = SMEAR[dice.random() < 0.4] + (255,)
    # Threads up along the neck, and an edge around all of it.
    for off in (-3, -1, 1, 3):
        for y in range(0, 44):
            x = int(round(MIDDLE + off * (0.5 + y / 13.0) + 0.8 * math.sin(y * 0.2 + off)))
            if 0 <= x < WIDE and (x, y) in inside or y < TOP:
                put[x, y] = SILK[4 if off < 0 else 2] + (255,)
    for x, y in sorted(inside):
        if any((x + a, y + b) not in inside for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
            put[x, y] = DARK + (255,)
    # Loose ends.
    for _ in range(26):
        y = dice.randint(34, LOW - 2)
        side = dice.choice([-1, 1])
        x = MIDDLE + side * (half(y) - 1)
        for i in range(dice.randint(3, 11)):
            spot = (int(round(x)), y + i)
            if 0 <= spot[0] < WIDE and spot[1] < HIGH and spot not in inside:
                put[spot] = (DARK if i % 3 else SILK[2]) + (255,)
            x += side * dice.uniform(-0.2, 0.6)
    picture.save("art/cocoon.png")


main()
