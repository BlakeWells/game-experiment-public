"""Makes everything the game uses of the police shotgun from the pictures and sounds that the designer sent.

    python3 source_art/shotgun/make.py [game folder]

Pictures: art/shotgun.png (four pictures 68 x 24: the pump in front, on its way, back, and a shell), and the ones for the
bag and the floor. The gun is two thirds of the size in the pack, which goes with the other guns, and lighter: in there it
is nearly black. In the hands and on the floor it has the black outline of the people (the designer, 28 Dec), around the same gun as
before, and `detailed` gives its flat greys light and shade; the picture for the bag has none, as nothing would show of it there. Sounds: the shot, the pump after it, making it ready, and a shell going in.
"""
import os
import subprocess
import sys
import wave

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "..", "..")
CELL = (150, 50)
BOX = (15, 9, 114, 42)  # the gun in it
FRAME = (68, 24)
LINE = (11, 12, 16, 255)
PUMP_AT = (31, 27, 22)  # where the pump begins in each of the three pictures
PUMP_LONG = 19
# Greys of the pack: a groove, in the shade, the body, turned to the light, and the upper edge.
STEEL = (18, 34, 54, 84, 132)
PAINT = (15, 27, 39, 57, 94)
RUBBER = (12, 20, 30, 45, 66)
PUMP = (0, 12, 13)  # in front, on its way, back
RATE = 32000
# From which file, seconds of it, and how loud the loudest moment gets.
SOUNDS = {"shotgun_shot": ("shot", 0.03, 1.75, 0.97), "shotgun_pump": ("cycle", 3.34, 3.94, 0.75),
          "shotgun_cock": ("cock", 0.03, 0.6, 0.75), "shotgun_shell": ("cock", 0.06, 0.26, 0.45)}


def lighter(image):
    """Dark greys up to those of the MP5, light ones hardly."""
    pixels = np.array(image).astype(float)
    pixels[..., :3] = np.clip(pixels[..., :3] * 1.25 + 17.0, 0, 255)
    return Image.fromarray(pixels.astype(np.uint8))


def smaller(image):
    """Each square of three half pixels becomes its most common colour, so that edges stay hard."""
    twice = image.resize((image.width * 2, image.height * 2), Image.NEAREST)
    out = Image.new("RGBA", (twice.width // 3, twice.height // 3))
    for y in range(out.height):
        for x in range(out.width):
            all_ = [twice.getpixel((x * 3 + i, y * 3 + j)) for i in range(3) for j in range(3)]
            solid = [c for c in all_ if c[3] > 127]
            if len(solid) >= 5:
                out.putpixel((x, y), max(solid, key=lambda c: (solid.count(c), sum(c[:3]))))
    return out


def tone(x, y, top, low, pump, edge):
    """What a square of the gun is made of, and how much light it gets. `top` and `low`: where the gun begins and ends there."""
    is_pump = pump <= x < pump + PUMP_LONG and y >= 5
    is_grip = y >= 10 and x < 9
    if is_pump: # ribs across, rounded
        rib = (x - pump) % 3
        return RUBBER, 0 if rib == 2 or y == low else (4 if y == 5 else 3 if y == 6 else 2 if y == 7 else 1) - rib % 2
    if is_grip: # rough, with a lighter back
        return RUBBER, 3 if edge == "left" else 1 if edge == "right" or y == low else 1 if (x + y) % 2 else 2
    if 9 <= x < 20 and y >= 9: # around the trigger
        return STEEL, 3
    if x >= 50: # the barrel above, the tube below it
        return STEEL, 4 if y == top else 1 if y == low else 2
    if x >= pump + PUMP_LONG and y >= 5: # the tube, bare behind the pump
        return STEEL, 3 if y == 5 else 1 if y == low else 2
    if 29 <= x < 50 and y == 4: # holes in the heat shield
        return PAINT, 0 if x % 3 else 2
    if 18 <= x < 25 and y in (5, 6): # where the shells come out
        return STEEL, (4 if y == 5 else 3) if 18 < x < 24 else 0
    if x == 9 and 4 <= y < 9 or 9 < x < 18 and y == 7 or 26 == x and y > 4: # seams
        return PAINT, 0
    if (x, y) in ((6, 6), (12, 8), (21, 8)): # pins
        return PAINT, 4
    return PAINT, 4 if y == top else 3 if y == top + 1 else 1 if y >= low - 1 else 2


def detailed(image, pump):
    """The same shape, square for square."""
    solid = lambda x, y: 0 <= x < image.width and 0 <= y < image.height and image.getpixel((x, y))[3] > 0
    out = Image.new("RGBA", image.size)
    for y in range(image.height):
        for x in range(image.width):
            if not solid(x, y):
                continue
            top = low = y
            while solid(x, top - 1):
                top -= 1
            while solid(x, low + 1):
                low += 1
            of, number = tone(x, y, top, low, pump, "left" if not solid(x - 1, y) else "right" if not solid(x + 1, y) else "")
            out.putpixel((x, y), (of[number],) * 3 + (255,))
    return out


def outlined(image):
    """One more square on every side, and black wherever the gun ends."""
    wide = Image.new("RGBA", (image.width + 2, image.height + 2))
    wide.paste(image, (1, 1))
    out = wide.copy()
    for y in range(out.height):
        for x in range(out.width):
            beside = [(x + i, y + j) for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1)) if 0 <= x + i < out.width and 0 <= y + j < out.height]
            if wide.getpixel((x, y))[3] == 0 and any(wide.getpixel(at)[3] for at in beside):
                out.putpixel((x, y), LINE)
    return out


def gun(which):
    top = PUMP[which] * CELL[1]
    cell = Image.open(f"{HERE}/sheet.png").convert("RGBA").crop((BOX[0], top + BOX[1], BOX[2], top + BOX[3]))
    return detailed(smaller(lighter(cell.transpose(Image.FLIP_LEFT_RIGHT))), PUMP_AT[which])


def shell(scale=1):
    """Not in the pack: red with a brass end, lying with that end to the left."""
    rows = ["bBrrrr", "bBRRRr", "bBrrrd"]
    ink = {"b": "8a6a34", "B": "c99c4e", "r": "93302a", "R": "b4473c", "d": "6f2420"}
    out = Image.new("RGBA", (6, 3))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            out.putpixel((x, y), tuple(bytes.fromhex(ink[c])) + (255,))
    return out.resize((6 * scale, 3 * scale), Image.NEAREST)


def pictures():
    art = f"{GAME}/art"
    sheet = Image.new("RGBA", (FRAME[0] * 4, FRAME[1]))
    for i in range(len(PUMP)):
        sheet.paste(outlined(gun(i)), (i * FRAME[0], 0))
    sheet.paste(shell(), (3 * FRAME[0], 0))
    sheet.save(f"{art}/shotgun.png")
    lies = gun(0)
    lies = lies.crop(lies.getbbox())
    outlined(lies).save(f"{art}/clothes/floor_shotgun.png")
    small = np.array(lies.resize((42, round(lies.height * 42 / lies.width)), Image.BOX))
    small[..., 3] = np.where(small[..., 3] > 110, 255, 0)
    Image.fromarray(small).save(f"{art}/clothes/icon_shotgun.png")
    upright = shell(3).rotate(90, expand=True)
    icon = Image.new("RGBA", (29, 21))
    for i in range(3):
        icon.paste(upright, (i * 10, (3, 0, 2)[i]))
    icon.save(f"{art}/clothes/icon_shells_12.png")
    floor = Image.new("RGBA", (14, 6))
    for at in ((0, 3), (7, 3), (4, 0)):
        floor.paste(shell(), at)
    floor.save(f"{art}/clothes/floor_shells_12.png")
    print("gun", lies.size)


def sounds():
    for name, (file, start, end, peak) in SOUNDS.items():
        raw = subprocess.run(["ffmpeg", "-v", "error", "-i", f"{HERE}/{file}.mp3", "-ac", "1", "-ar", str(RATE), "-f", "f32le", "-"], capture_output=True, check=True).stdout
        cut = np.frombuffer(raw, np.float32)[int(start * RATE):int(end * RATE)].copy()
        fade = min(len(cut) // 3, int(0.12 * RATE))
        cut[-fade:] *= np.linspace(1, 0, fade)
        cut[:64] *= np.linspace(0, 1, 64)
        cut *= peak / np.abs(cut).max()
        with wave.open(f"{GAME}/audio/{name}.wav", "wb") as out:
            out.setnchannels(1)
            out.setsampwidth(2)
            out.setframerate(RATE)
            out.writeframes((cut * 32767).astype("<i2").tobytes())
        print(name, [int(100 * np.abs(cut[i:i + 640]).max()) for i in range(0, len(cut), 640)][:32])


if __name__ == "__main__":
    pictures()
    sounds()
