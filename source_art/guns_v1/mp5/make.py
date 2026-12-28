"""Makes what the game uses of the MP5 as something to carry and shoot, from the gun pack and the soldiers' sounds.

    python3 source_art/guns_v1/mp5/make.py [game folder]

Pictures: art/mp5.png (three pictures 62 x 32: the whole gun, without its magazine, and the magazine alone), and the ones
for the bag and the floor. It is as large as the one the soldiers have in their hands, square for square.
Sounds: one shot of it, and the soldiers' reload cut into the magazine coming out, going in, and the bolt.
"""
import os
import sys
import wave

import numpy as np
from PIL import Image

HERE = os.path.dirname(os.path.abspath(__file__))
GAME = sys.argv[1] if len(sys.argv) > 1 else os.path.join(HERE, "..", "..", "..")
FRAME = (62, 32)
CELL = 80
WITHOUT = 8  # in the pictures of the reload: the magazine is far below the gun
GUN_ENDS = 24
# From which sound, seconds of it, and how loud the loudest moment gets.
SOUNDS = {"mp5_shot": ("mp5_single", 0.0, 0.4, 0.9), "mp5_out": ("mp5_reload", 0.0, 0.34, 0.6),
          "mp5_in": ("mp5_reload", 1.08, 1.4, 0.8), "mp5_bolt": ("mp5_reload", 1.72, 2.16, 0.85)}


def pictures():
    whole = Image.open(f"{HERE}/Submachine - MP5A3 [80x48].png").convert("RGBA").crop((0, 0) + FRAME)
    bare = Image.open(f"{HERE}/[RELOAD] Submachine - MP5A3.png").convert("RGBA").crop((WITHOUT * CELL, 0, WITHOUT * CELL + FRAME[0], GUN_ENDS))
    down = whole.getbbox()[1] - bare.getbbox()[1]
    right = whole.getbbox()[0] - bare.getbbox()[0]
    alone = Image.open(f"{HERE}/Details/[EMPTY MAGAZINE] Submachine - MP5A3.png").convert("RGBA").crop((CELL, 0, CELL * 2, 48))
    alone = alone.crop(alone.getbbox())
    sheet = Image.new("RGBA", (FRAME[0] * 3, FRAME[1]))
    sheet.paste(whole, (0, 0))
    sheet.paste(bare, (FRAME[0] + right, down))
    sheet.paste(alone, (FRAME[0] * 2, 0))
    sheet.save(f"{GAME}/art/mp5.png")
    lies = whole.crop(whole.getbbox())
    lies.save(f"{GAME}/art/clothes/floor_mp5.png")
    small = np.array(lies.resize((42, 20), Image.BOX)) # as wide as a spot in the bag
    small[..., 3] = np.where(small[..., 3] > 110, 255, 0)
    Image.fromarray(small).save(f"{GAME}/art/clothes/icon_mp5.png")
    alone.resize((alone.width * 2, alone.height * 2), Image.NEAREST).save(f"{GAME}/art/clothes/icon_mp5_magazine.png")
    alone.rotate(90, expand=True).save(f"{GAME}/art/clothes/floor_mp5_magazine.png")
    # Loose rounds: those of the pistol, thinner and shorter.
    rounds = np.array(Image.open(f"{GAME}/art/clothes/icon_bullets_45.png").convert("RGBA"))
    rounds = np.delete(np.delete(rounds, [4, 14, 24], 1), [14, 15, 16], 0)
    Image.fromarray(rounds).save(f"{GAME}/art/clothes/icon_bullets_9mm.png")
    Image.open(f"{GAME}/art/clothes/floor_bullets_45.png").save(f"{GAME}/art/clothes/floor_bullets_9mm.png")
    print("magazine", alone.size, "gun without it moved by", (right, down))


def sounds():
    for name, (file, start, end, peak) in SOUNDS.items():
        with wave.open(f"{GAME}/audio/{file}.wav") as source:
            rate, channels = source.getframerate(), source.getnchannels()
            all_ = np.frombuffer(source.readframes(-1), "<i2").reshape(-1, channels).mean(1) / 32768
        cut = all_[int(start * rate):int(end * rate)].copy()
        fade = min(len(cut) // 3, int(0.1 * rate))
        cut[-fade:] *= np.linspace(1, 0, fade)
        cut[:32] *= np.linspace(0, 1, 32)
        cut *= peak / np.abs(cut).max()
        with wave.open(f"{GAME}/audio/{name}.wav", "wb") as out:
            out.setnchannels(1)
            out.setsampwidth(2)
            out.setframerate(rate)
            out.writeframes((cut * 32767).astype("<i2").tobytes())


if __name__ == "__main__":
    pictures()
    sounds()
