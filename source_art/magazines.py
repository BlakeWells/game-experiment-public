"""Magazines and rounds seen close up, for scripts/magazine_work.gd. Writes art/close/. Run from the project's folder.

The magazine is cut open: its middle is see-through, so that what is in it shows behind it. CURVE is the same there."""
from PIL import Image

DARK, BODY, LIGHT, EDGE = (38, 41, 47, 255), (58, 62, 70, 255), (82, 88, 98, 255), (104, 111, 122, 255)
TALL = 72


def curve(y, bend):
    return round(bend * (y / TALL) ** 2)


def magazine(name, wide, bend, holes):
    im = Image.new("RGBA", (wide + bend, TALL + 4), (0, 0, 0, 0))
    px = im.load()
    for y in range(TALL):
        left = bend - curve(y, bend)
        for x in range(wide):
            inside = 4 <= x < wide - 4 and 3 <= y < TALL - 5
            if inside:
                continue
            c = BODY
            if x == 0:
                c = LIGHT
            elif x == wide - 1 or x == 4 - 1 and 3 <= y < TALL - 5:
                c = DARK
            if y == TALL - 5:
                c = LIGHT
            if y < 3:  # the lips hold only the back half
                if x < wide * 0.42:
                    continue
                c = EDGE if y == 0 else BODY
            px[left + x, y] = c
        if y in holes:
            px[left + wide - 3, y] = EDGE
            px[left + wide - 2, y] = EDGE
    for y in range(4):  # the floor plate
        for x in range(-1 if bend else 0, wide):
            px[max(x, 0) if not bend else max(x, 0), TALL + y] = EDGE if y == 0 else DARK if y == 3 else BODY
    im.save("art/close/%s.png" % name)


def cartridge(name, long, tall, tip, blunt, bows):
    """It points to the left."""
    brass = [(222, 186, 108, 255), (196, 153, 74, 255), (150, 110, 50, 255)]
    lead = [(196, 128, 92, 255), (164, 96, 66, 255), (120, 68, 48, 255)]
    im = Image.new("RGBA", (long, tall), (0, 0, 0, 0))
    px = im.load()
    for y in range(tall):
        tone = 0 if y == 1 else 2 if y >= tall - 2 else 1
        off = abs(y - (tall - 1) / 2) / ((tall - 1) / 2)
        for x in range(long):
            if x < tip:
                if x < round(tip * blunt * off ** bows):
                    continue
                px[x, y] = lead[tone]
            elif x in (long - 3,):  # the groove
                px[x, y] = brass[2] if 0 < y < tall - 1 else (0, 0, 0, 0)
            else:
                px[x, y] = brass[tone]
    im.save("art/close/%s.png" % name)


magazine("magazine_p12", 36, 0, range(12, 66, 10))
magazine("magazine_mp5", 34, 12, ())
cartridge("round_45", 26, 8, 8, 0.9, 3.4)
cartridge("round_9mm", 24, 6, 9, 0.85, 3.0)
