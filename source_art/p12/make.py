"""Makes everything the game uses of the P12 from the pictures and sounds that the designer sent.

    python3 source_art/p12/make.py [game folder]

Pictures: art/p12.png (the gun in the hand: three pictures 32 x 22, slide shut, on its way and back, then its magazine),
and the ones for the bag and the floor. Sounds: the shot, and the reload cut into the magazine coming out, going in, and
the slide, so that each can be heard at the moment the hands do it.
"""
import os
import subprocess
import sys
import wave

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "..", "..")
FRAME = (32, 22)
BRIGHTER = 0.82   # the lamps in the game add a good deal of light
RATE = 32000
# Seconds of the recording, and how loud the loudest moment gets.
SOUNDS = {"p12_shot": ("gunshot", 0.02, 1.7, 0.97), "p12_silenced": ("silenced", 0.03, 0.62, 0.9), "p12_out": ("reload", 0.12, 0.32, 0.5),
          "p12_in": ("reload", 0.53, 0.72, 0.8), "p12_slide": ("reload", 0.79, 1.2, 0.85)}


def picture(number):
    """One picture of the sheet, turned to the right, without the case that flies off."""
    sheet = Image.open(f"{HERE}/sheet.png").convert("RGBA").crop((0, number * 42, 62, number * 42 + 42))
    sheet.paste((0, 0, 0, 0), (0, 0, 62, 8 if number > 5 else 0))
    return sheet.transpose(Image.FLIP_LEFT_RIGHT)


def smaller(image, by=2):
    """Each square becomes its most common colour, light ones first, so that edges stay hard."""
    out = Image.new("RGBA", (image.width // by, image.height // by))
    for y in range(out.height):
        for x in range(out.width):
            all_ = [image.getpixel((x * by + i, y * by + j)) for i in range(by) for j in range(by)]
            solid = [c for c in all_ if c[3] > 127]
            if len(solid) * 2 >= len(all_):
                out.putpixel((x, y), max(solid, key=lambda c: (solid.count(c), sum(c[:3]))))
    return out


def brighter(image, by=BRIGHTER):
    red, green, blue, alpha = image.split()
    return Image.merge("RGBA", [c.point(lambda v: min(255, round(v * by))) for c in (red, green, blue)] + [alpha])


def magazine(scale=1):
    """Not in the pack: drawn after the real one, in the colours of the gun, with a round on top."""
    rows = [".bb..", "bBBb.", "mmmm.", "mlmd.", "mlmd.", "mlmd.", "mlmdd", ".mlmd", ".mlmd", "ddddd"]
    ink = {"b": "8a6a34", "B": "c99c4e", "m": "4a4a50", "l": "77777e", "d": "2c2c31"}
    out = Image.new("RGBA", (5, len(rows)))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c in ink:
                out.putpixel((x, y), tuple(bytes.fromhex(ink[c])) + (255,))
    return out.resize((5 * scale, len(rows) * scale), Image.NEAREST)


def pictures():
    art = f"{GAME}/art"
    sheet = Image.new("RGBA", (FRAME[0] * 4, FRAME[1]))
    for i, number in enumerate((0, 7, 6)):
        sheet.paste(smaller(brighter(picture(number))), (i * FRAME[0], 0))
    sheet.paste(magazine(), (3 * FRAME[0], 0))
    sheet.save(f"{art}/p12.png")
    lies = smaller(brighter(picture(0)))
    for kind in ("icon", "floor"):
        lies.crop(lies.getbbox()).save(f"{art}/clothes/{kind}_p12.png")
    magazine(3).save(f"{art}/clothes/icon_p12_magazine.png")
    magazine().rotate(90, expand=True).save(f"{art}/clothes/floor_p12_magazine.png")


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


if __name__ == "__main__":
    pictures()
    sounds()
