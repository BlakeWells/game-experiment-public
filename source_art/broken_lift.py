"""The elevator of floor 20, which is broken for good: the shaft, the two forced doors in front of it with police tape and a
sign, and the dead display. Run from the root of the project. The doors are bent out of art/lift_door_l.png and _r.png."""
import math

from PIL import Image, ImageDraw

W, H = 90, 130
SIDE = 10  # what the tape sticks to, left and right of the opening
GLYPHS = {
    "A": "010101111101101", "B": "110101110101110", "C": "111100100100111", "D": "110101101101110", "E": "111100110100111",
    "I": "111010010010111", "K": "101101110101101", "L": "100100100100111", "N": "110101101101101", "O": "111101101101111",
    "P": "111101111100100", "R": "110101110101101", "S": "111100111001111", "T": "111010010010010", "U": "101101101101111",
}


def px(text, alpha=255):
    return tuple(int(text[i:i + 2], 16) for i in (0, 2, 4)) + (alpha,)


def tone(color, by):
    return tuple(max(0, min(255, int(c * by))) for c in color[:3]) + (color[3],)


def write(im, x, y, text, color, drop=lambda along: 0):
    for i, letter in enumerate(text):
        for bit, on in enumerate(GLYPHS.get(letter, "0" * 15)):
            if on == "1":
                at = x + i * 4 + bit % 3
                im.putpixel((at, y + bit // 3 + drop(x + i * 4 + 1)), color)


def shaft():
    """Bare concrete, the two rails, one of them bent, and the torn hoist cable. It gets darker further down."""
    im = Image.new("RGBA", (W, H), px("121416"))
    d = ImageDraw.Draw(im)
    for y in range(8, H, 23):
        d.line((0, y, W, y), fill=px("1d2023"))
        for x in range((y * 7) % 30, W, 30):
            d.line((x, y, x, y + 22), fill=px("171a1c"))
    for y in range(H):
        for x in (33, 55 + (round(6 * math.exp(-((y - 74) / 16) ** 2)))):
            d.line((x, y, x + 2, y), fill=px("33383d"))
            im.putpixel((x, y), px("50575e"))
    for y in range(0, 41):  # the hoist cable, frayed at the end
        for x in (43, 46):
            im.putpixel((x, y), px("4a4540" if (y + x) % 3 else "6b645b"))
    for x, y in ((42, 41), (41, 42), (41, 43), (43, 42), (44, 43), (46, 41), (47, 42), (48, 43), (48, 44), (45, 42)):
        im.putpixel((x, y), px("6b645b"))
    for y in range(80, H):
        for x in range(W):
            im.putpixel((x, y), tone(im.getpixel((x, y)), 1.0 - 0.6 * (y - 80) / (H - 80)))
    return im


def door(which):
    """Row by row: how far this door is pushed aside, and how much light its bent metal catches."""
    old = Image.open(f"art/lift_door_{which}.png").convert("RGBA")
    out = Image.new("RGBA", (W, H))
    left = which == "l"
    for y in range(H):
        if left:  # hangs from one hook, so it leans
            off = round(9 + 9 * y / H + 4 * math.exp(-((y - 101) / 9) ** 2))
            slope = math.exp(-((y - 93) / 6) ** 2) * 0.35 - math.exp(-((y - 108) / 6) ** 2) * 0.35
        else:  # kicked in at the height of a hip
            off = round(8 + 15 * math.exp(-((y - 72) / 17) ** 2) + 3 * y / H)
            slope = math.exp(-((y - 58) / 9) ** 2) * -0.4 + math.exp(-((y - 86) / 9) ** 2) * 0.4
        for x in range(45):
            at = x - off if left else x + off
            if not 0 <= at < 45:
                continue
            edge = 44 - x if left else x  # from the edge that stands open
            near = max(0.0, 1.0 - edge / 26)
            color = tone(old.getpixel((min(x, 42) if left else x, 60)), 0.94 + round(slope * near / 0.1) * 0.1)
            if edge == 0:
                color = px("c4c9cb")
            elif edge == 1:
                color = px("4c545c")
            out.putpixel((at + (0 if left else 45), y), color)
    d = ImageDraw.Draw(out)
    if left:
        for x, y, long in ((11, 66, 13), (14, 70, 15), (18, 73, 11)):  # something had long fingers
            for i in range(long):
                d.point((x + i // 3, y + i), fill=px("3a4149"))
                d.point((x + i // 3 + 1, y + i), fill=px("bcc2c4"))
        d.rectangle((0, 0, 35, 2), fill=px("0e1012"))  # it has dropped off its rail
        d.line((4, 0, 4, 5), fill=px("6c747b"))
    else:
        for a, b in (((66, 62), (74, 70)), ((66, 82), (75, 73)), ((74, 71), (84, 74))):  # creases round the dent
            d.line(a + b, fill=px("59616a"))
            d.line((a[0], a[1] + 1, b[0], b[1] + 1), fill=px("b7bdc0"))
        for x, y, r in ((78, 34, 3), (83, 101, 4)):
            d.ellipse((x - r, y - r, x + r, y + r), fill=px("7d868e"))
            d.arc((x - r, y - r, x + r, y + r), 20, 170, fill=px("b9bfc2"))
            d.arc((x - r, y - r, x + r, y + r), 200, 350, fill=px("5a636c"))
    return out


def tape(im, x0, y0, x1, y1, sag, text, start):
    """Yellow police tape, 9 high, that hangs through a little."""
    def drop(x):
        part = (x - x0) / (x1 - x0)
        return round((y1 - y0) * part + sag * 4 * part * (1 - part))
    for x in range(x0, x1 + 1):
        y = y0 + drop(x)
        for i in range(9):
            im.putpixel((x, y + i), px("a87a1c") if i == 8 else (px("f0cb55") if i == 0 else px("dba92f")))
    write(im, start, y0 + 2, text, px("1d1a16"), drop)
    for x in (x0, x1):  # what holds it
        y = y0 + drop(x)
        for i in range(-1, 10):
            for j in (0, 1, 2):
                im.putpixel((x + (j if x == x0 else -j), y + i), px("b9bcb4") if j < 2 else px("8d918b"))


def sign():
    """A piece of cardboard, written by hand, that hangs a little crooked."""
    im = Image.new("RGBA", (31, 31))

    def drop(x):
        return 3 - x // 9
    for x in range(31):
        for y in range(27):
            color = "c6a473" if y == 0 else "5f4a31" if y == 26 else "846642" if x == 30 else "a07e53" if x % 6 == 3 else "a9865a"
            if x + y > 52 and y < 26:
                color = "6f5638"
            im.putpixel((x, y + drop(x)), px(color))
    write(im, 4, 3, "BROKEN", px("8c1f1a"), drop)
    for x in range(3, 28):
        im.putpixel((x, 9 + drop(x)), px("8c1f1a"))
    write(im, 4, 12, "DO NOT", px("231d19"), drop)
    write(im, 6, 19, "OPEN", px("231d19"), drop)
    return im


def tapes(torn):
    """Both tapes across the doors, or what hangs down on either side once something has come through."""
    im = Image.new("RGBA", (W + SIDE * 2, H))
    if not torn:
        tape(im, 1, 22, W + SIDE * 2 - 2, 14, 5, "POLICE LINE  DO NOT CROSS", 6)
        tape(im, 1, 88, W + SIDE * 2 - 2, 96, 4, "POLICE LINE  DO NOT CROSS", 6)
        return im
    for x0, y0, long, away in ((4, 22, 37, 1), (105, 14, 52, -1), (4, 88, 30, 1), (105, 96, 24, -1)):
        for i in range(long):
            x = x0 + away * round(6 * (1 - math.exp(-i / 7)) + 1.5 * math.sin(i * 0.22))
            folded = math.sin(i * 0.31 + x0) > 0.45  # one sees the back of it there
            for j in range(9):
                if i > long - 4 and (j * 5 + i * 3) % 7 < 3:
                    continue
                color = "a87a1c" if folded or j == 8 else "f0cb55" if j == 0 else "dba92f"
                if not folded and i % 5 in (1, 2) and 2 < j < 7 and i % 3:
                    color = "1d1a16"
                im.putpixel((x + j if away > 0 else x - j, y0 + i), px(color))
        for i in range(-1, 10):
            for j in (0, 1, 2):
                im.putpixel(((1 + j) if away > 0 else (W + SIDE * 2 - 2 - j), y0 + i), px("b9bcb4") if j < 2 else px("8d918b"))
    return im


def hung_sign():
    im = Image.new("RGBA", (31, 48))
    d = ImageDraw.Draw(im)
    for x, y in ((4, 0), (22, 0)):  # by two bits of string
        d.line((x, y, x + 1, 19), fill=px("d8d6c8"))
    im.alpha_composite(sign(), (0, 14))
    return im


def hands():
    """Its fingers come round the edge of a door, from the dark on the right: four pictures side by side."""
    wide, high = 26, 34
    im = Image.new("RGBA", (wide * 4, high))
    dark, shade, pale, light = px("17171a"), px("6f6f66"), px("a3a396"), px("c6c5b6")
    fingers = ((3, 15, -2), (10, 21, -1), (17, 20, 1), (24, 14, 4))  # how far down each begins, how long, how far it leans
    for step, share in enumerate((0.3, 0.62, 0.85, 1.0)):
        one = Image.new("RGBA", (wide, high))
        for y, long, leans in fingers:
            reach = round(long * share)
            spots = []
            for i in range(reach):
                part = i / long
                bow = -2.2 * math.sin(part * math.pi)  # bent at the knuckles
                spots.append((wide - 1 - i, round(y + bow + leans * part)))
            for x, at in spots:
                for j in (-1, 3):
                    if 0 <= at + j < high and one.getpixel((x, at + j))[3] == 0:
                        one.putpixel((x, at + j), dark)
            for n, (x, at) in enumerate(spots):
                knuckle = abs(n - long * 0.38) < 1.6 or abs(n - long * 0.7) < 1.2
                for j, color in enumerate((light if knuckle else pale, pale, shade)):
                    one.putpixel((x, at + j), color)
            if spots:  # the nail
                x, at = spots[-1]
                for i in (1, 2, 3):
                    if x - i >= 0:
                        one.putpixel((x - i, at + 1), px("3a3530"))
                        if i < 3:
                            one.putpixel((x - i, at), dark)
        im.alpha_composite(one, (step * wide, 0))
    return im


def display():
    """Dead glass with a crack, and one corner knocked out."""
    im = Image.new("RGBA", (36, 11), px("0b0c0e"))
    d = ImageDraw.Draw(im)
    d.rectangle((0, 0, 35, 10), outline=px("3b4148"))
    for a, b in (((13, 5), (6, 1)), ((13, 5), (4, 8)), ((13, 5), (15, 9)), ((13, 5), (22, 2)), ((13, 5), (30, 7)), ((22, 5), (25, 9)), ((22, 3), (28, 1))):
        d.line(a + b, fill=px("6f7981"))
    d.rectangle((12, 4, 14, 6), fill=px("9aa4ab"))
    d.polygon(((30, 10), (35, 10), (35, 5)), fill=px("000000"))
    d.line((32, 9, 34, 10), fill=px("8f3a32"))
    return im


shaft().save("art/broken_lift_shaft.png")
door("l").save("art/broken_lift_left.png")
door("r").save("art/broken_lift_right.png")
tapes(False).save("art/broken_lift_tape.png")
tapes(True).save("art/broken_lift_torn.png")
hung_sign().save("art/broken_lift_sign.png")
hands().save("art/broken_lift_hands.png")
display().save("art/broken_lift_display.png")
