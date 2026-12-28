"""Doors whose lock was shot out with a shotgun: one picture after the first shot, one for a lock that is gone.
Run from the project's folder: python3 source_art/door_shot.py"""
import math
import random

from PIL import Image

AT = (50, 79)
KINDS = {"door": ((150, 118, 82), (92, 70, 48), (24, 26, 32)), "door_metal": ((190, 199, 206), (96, 106, 116), (30, 33, 40))}


def shoot(image, inks, radius, rays, seed):
    pale, middle, dark = inks
    rng = random.Random(seed)
    wide, high = image.size
    edge = [radius * rng.uniform(0.8, 1.15) for _ in range(12)]
    for y in range(high):
        for x in range(wide):
            dx, dy = x - AT[0], (y - AT[1]) * 0.85
            turn = (math.atan2(dy, dx) / math.tau * 12) % 12
            limit = edge[int(turn)] * (1 - turn % 1) + edge[(int(turn) + 1) % 12] * (turn % 1)
            far = math.hypot(dx, dy)
            if far < limit - 1.6:
                image.putpixel((x, y), (7, 8, 11, 255))
            elif far < limit:
                image.putpixel((x, y), (*(pale if dx + dy > 0 else middle), 255))
    for _ in range(rays):  # splinters and tears away from the hole, longer up and down along the grain
        turn = rng.uniform(0, math.tau)
        long = rng.uniform(0.4, 1.3) * radius * (1 + abs(math.sin(turn)))
        for step in range(int(long)):
            x = round(AT[0] + math.cos(turn) * (radius + step) * 0.9)
            y = round(AT[1] + math.sin(turn) * (radius + step))
            if 0 <= x < wide and 0 <= y < high:
                image.putpixel((x, y), (*(middle if step < long / 2 else dark), 255))
    for _ in range(rays):  # single pellets
        x, y = round(rng.gauss(AT[0] - 3, radius)), round(rng.gauss(AT[1], radius * 1.3))
        if 0 <= x < wide - 1 and 0 <= y < high - 1 and math.hypot(x - AT[0], y - AT[1]) > radius:
            image.putpixel((x, y), (8, 9, 12, 255))
            image.putpixel((x + 1, y + 1), (*pale, 255))


for name, inks in KINDS.items():
    whole = Image.open(f"art/{name}.png").convert("RGBA")
    first = whole.copy()
    shoot(first, inks, 6, 8, 3)
    first.save(f"art/{name}_hit.png")
    last = whole.copy()
    shoot(last, inks, 11, 16, 8)
    last.save(f"art/{name}_shot.png")
