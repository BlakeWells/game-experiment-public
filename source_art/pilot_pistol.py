"""Puts the P12 into the hand of the pilot in art/soldier_pilot.png, where she held a revolver: aiming, shooting, and a
reload with magazines. Only pictures 30 to 50 are touched, all others stay as they are.

    python3 source_art/pilot_pistol.py [game folder]

It needs the sheet with the revolver. On a sheet that has the P12 already it does nothing. When somebody else redraws other
pictures of the old sheet, run it on theirs.
"""
import os
import sys

from PIL import Image, ImageChops, ImageDraw

W, H, COLUMNS = 128, 140, 12
GRIP = (9, 12)          # in art/p12.png, as in scripts/pistol.gd
LEVEL = [31, 32, 33, 34, 35, 36, 37, 50]
# Where the grip is in picture 31; the others follow by how far their old barrel was moved.
HAND = (90, 39)
# Her other arm in picture 39, and where it goes in each picture of the reload: right, down, and with a magazine or not.
ARM = [(62, 48), (67, 47), (72, 46), (74, 41), (78, 38), (85, 38), (85, 50), (76, 53), (70, 58), (62, 59)]
RELOAD = {39: (-9, 3, False), 40: (-4, 7, True), 41: (-7, 11, True), 42: (-8, 13, False), 43: (-5, 10, True),
          44: (-7, 6, True), 45: (-9, 3, False), 46: (-9, 2, False), 47: (-2, 1, False), 48: (0, 0, False)}
# The old gun in 39, held up in front of her chest, and how the new one stands there.
UP = [(58, 34), (61, 28), (65, 21), (71, 21), (71, 28), (67, 36), (67, 44), (62, 44)]


def spot(number):
    return number % COLUMNS * W, number // COLUMNS * H


def cell(sheet, number):
    x, y = spot(number)
    return sheet.crop((x, y, x + W, y + H))


def held(gun, at, turn):
    """A picture with only the gun in it, turned around its grip. It is turned large, so that edges stay clean."""
    big = Image.new("RGBA", (W * 6, H * 6))
    big.paste(gun.resize((gun.width * 6, gun.height * 6), Image.NEAREST), ((at[0] - GRIP[0]) * 6, (at[1] - GRIP[1]) * 6))
    big = big.rotate(turn, Image.NEAREST, center=(at[0] * 6 + 3, at[1] * 6 + 3))
    return big.resize((W, H), Image.NEAREST)


def without(picture, shape):
    out = picture.copy()
    ImageDraw.Draw(out).polygon(shape, fill=(0, 0, 0, 0))
    return out


def only(picture, shape):
    mask = Image.new("L", (W, H))
    ImageDraw.Draw(mask).polygon(shape, fill=255)
    out = Image.new("RGBA", (W, H))
    out.paste(picture, (0, 0), ImageChops.multiply(mask, picture.getchannel("A").point(lambda a: 255 * (a > 0))))
    return out


def barrel_end(picture):
    box = picture.crop((98, 26, W, 35)).getbbox()
    return box[2] + 98, box[1] + 26


def level(picture, gun, by, turn=0):
    hand = picture.crop((83, 34, 104, 48))
    ink = hand.load()
    for y in range(hand.height):       # the glove without the trigger guard and the wooden grip
        for x in range(hand.width):
            r, g, b, a = ink[x, y]
            if a and (max(r, g, b) > 60 and (x > 8 or y < 3) or r > g * 1.6 and r < 130 and y < 5):
                ink[x, y] = (0, 0, 0, 0)
    out = picture.copy()
    out.paste((0, 0, 0, 0), (84, 20, W, 36))
    out.paste((0, 0, 0, 0), (98, 34, W, 46))
    out.alpha_composite(held(gun, (HAND[0] + by[0], HAND[1] + by[1]), turn))
    out.alpha_composite(hand, (83, 34))
    return out


def main(game):
    path = os.path.join(game, "art/soldier_pilot.png")
    sheet = Image.open(path).convert("RGBA")
    if barrel_end(cell(sheet, 31))[1] > 30 or cell(sheet, 31).getbbox()[2] < 112:
        print("She has the P12 already.")
        return
    parts = Image.open(os.path.join(game, "art/p12.png")).convert("RGBA")
    gun = parts.crop((0, 0, 32, 22))
    magazine = parts.crop((96, 0, 101, 10))
    done = {}
    first = barrel_end(cell(sheet, 31))
    for number in LEVEL:
        old = cell(sheet, number)
        end = barrel_end(old)
        by = (end[0] - first[0], end[1] - first[1]) if number != 37 else (0, 0)
        shot = parts.crop((64, 0, 96, 22)) if number == 34 else parts.crop((32, 0, 64, 22)) if number == 35 else gun
        done[number] = level(old, shot, by, 7 if number == 34 else 3 if number == 35 else 0)
    # On its way up, and coming down again after the reload.
    for number, clear, at, turn in ((30, (62, 30, W, 43), (60, 40), 8), (49, (80, 20, W, 34), (87, 40), 4)):
        out = cell(sheet, number)
        for y in range(24, 40) if number == 49 else []:   # the wooden grip
            for x in range(73, 86):
                r, g, b, a = out.getpixel((x, y))
                if a and (y < 31 or r > g * 1.5 and r < 140):
                    out.putpixel((x, y), (0, 0, 0, 0))
        hand = out.crop((76, 34, 96, 48)) if number == 49 else None
        out.paste((0, 0, 0, 0), clear)
        out.alpha_composite(held(gun, at, turn))
        if hand:
            out.alpha_composite(hand, (76, 34))
        done[number] = out
    out = without(cell(sheet, 38), [(64, 33), (76, 21), (86, 21), (86, 30), (76, 38), (77, 42), (70, 38)])
    out.alpha_composite(held(gun, (67, 42), 42))
    done[38] = out
    base = cell(sheet, 39)
    arm = only(base, ARM)
    body = without(without(base, ARM), UP)
    fist = only(base, [(54, 38), (63, 39), (65, 46), (60, 49), (54, 48)])
    for number, (right, down, carries) in RELOAD.items():
        out = body.copy()
        out.alpha_composite(held(gun, (60, 42), 52))
        out.alpha_composite(fist)
        if carries:
            out.alpha_composite(magazine, (76 + right, 34 + down))
        moved = Image.new("RGBA", (W, H))
        moved.paste(arm, (right, down))
        out.alpha_composite(moved)
        done[number] = out
    for number, picture in done.items():
        sheet.paste(picture, spot(number))
    sheet.save(path)


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
