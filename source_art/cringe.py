"""Adds the five pictures of holding the arms over the head ("cringe") to every sheet in art/clothes, as a 16th row.

    python3 source_art/cringe.py [game folder]

Nothing is generated. The arms and the upper body come from the climbing pictures and the legs from leaning down
over a tap, put together the same way on every sheet, so whatever is worn fits by itself. It can run as often as needed, also
on a new sheet with 15 rows: it only ever writes its own row.
"""
import os
import sys

from PIL import Image

W, H, COLUMNS, ROW = 100, 140, 12, 15
# Everything that hangs from the hips down. All other sheets move with the upper body.
BELOW = ["legs", "feet", "slacks", "jeans", "cargo", "sweatpants", "scrub_trousers", "overalls",
         "flight_trousers", "flight_boots", "sneakers", "boots", "dress", "slippers", "felt_shoes"]
# These sit on the head and duck a little further than the shoulders, in behind the arms.
HEAD = ["head", "hair_black", "beard_1", "beard_2", "beard_3", "n95", "gas_mask", "face_mask", "rag_mask", "sewn_mask", "bandana",
        "open_1", "open_2", "open_3", "open_4"]
# Small remains of the raised knees on the sheets of upper bodies, which would hang in the air here.
KNEES = (50, 56, W, H)
# Legs from, arms from, how far the upper body goes right and down, how far it leans, and how far the head ducks.
POSES = [
    (150, 175, (8, 14), -0.08, (0, 0)),   # the arms fly up
    (150, 176, (9, 15), 0.00, (4, 2)),    # in front of the face
    (150, 176, (10, 17), 0.14, (7, 5)),   # and down
    (153, 176, (10, 19), 0.24, (8, 6)),   # as small as it gets
    (150, 175, (10, 16), 0.10, (3, 3)),   # looking out again
]
HIPS = 66    # in the climbing pictures
ARMS = 47    # from this column on they are in front of the face
ELBOWS = 52  # and above this row


def cell(sheet, number):
    x, y = number % COLUMNS * W, number // COLUMNS * H
    return sheet.crop((x, y, x + W, y + H))


def lean(picture, by, slant):
    """Moves a picture. Whole rows go sideways, so every pixel stays a pixel."""
    out = Image.new("RGBA", (W, H))
    for y in range(H):
        if 0 <= y + by[1] < H:
            out.paste(picture.crop((0, y, W, y + 1)), (by[0] + round((HIPS - y) * slant), y + by[1]))
    return out


def arms(folder, of, number):
    """Where the arms are in front of the face, whatever sleeves they are in."""
    found = Image.new("L", (W, H))
    for name in ("torso", "jacket"):
        found.paste(255, (0, 0), cell(Image.open(f"{folder}/{of}{name}.png").convert("RGBA"), number).getchannel("A"))
    found.paste(0, (0, 0, ARMS, H))
    found.paste(0, (0, ELBOWS, W, H))
    return found


def main(game):
    folder = os.path.join(game, "art/clothes")
    for file in sorted(os.listdir(folder)):
        if not file.endswith(".png") or file.startswith(("icon_", "floor_")):
            continue
        name = file[:-4]
        of = "w_" if name.startswith("w_") else ""
        name = name.removeprefix("w_")
        old = Image.open(f"{folder}/{file}").convert("RGBA")
        sheet = Image.new("RGBA", (W * COLUMNS, H * (ROW + 1)))
        sheet.paste(old.crop((0, 0, W * COLUMNS, H * ROW)))
        for i, (legs, body, by, slant, ducks) in enumerate(POSES):
            if name in BELOW:
                picture = cell(old, legs)
            elif name in HEAD:
                picture = lean(cell(old, body), (by[0] + ducks[0], by[1] + ducks[1]), slant)
                cover = Image.new("RGBA", (W, H))
                cover.putalpha(arms(folder, of, body))
                picture.paste((0, 0, 0, 0), (0, 0), lean(cover, by, slant).getchannel("A"))
            else:
                picture = cell(old, body)
                if name not in ("bag", "trek_pack"):
                    picture.paste((0, 0, 0, 0), KNEES)
                picture = lean(picture, by, slant)
            sheet.paste(picture, (i * W, ROW * H))
        sheet.save(f"{folder}/{file}")


if __name__ == "__main__":
    main(sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), ".."))
