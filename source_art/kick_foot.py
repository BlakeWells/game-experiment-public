"""The leg of a kick at a door is stretched out so far in picture 166 that its foot was cut off by the edge of the cell.
This makes the shin a little shorter, as if the leg came towards us, and puts the foot of the next picture there, turned.

Run it after new trousers, shoes or legs were made, and after source_art/builds.py: python3 source_art/kick_foot.py
Sheets where it is done already stay as they are."""
import glob
import os

from PIL import Image

WIDE, TALL, COLUMNS = 100, 140, 12
KICK, NEXT = 166, 167
SHIN = (78, 9)  # from this column on, so many are taken out
ENDS = 96  # beyond this the ankle got wider, which was the foot
BAND = (55, 95)
ANKLE, ANKLE_NEXT = (88, 79), (88, 97)
TURN = 27
FOOT_FROM = 80
FOOT = (84, 84, 100, 114)


def corner(cell):
    return cell % COLUMNS * WIDE, cell // COLUMNS * TALL


def main():
    here = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "art", "clothes")
    for path in sorted(glob.glob(os.path.join(here, "*.png"))):
        name = os.path.basename(path)
        sheet = Image.open(path)
        if name.startswith(("icon_", "floor_")) or sheet.width != WIDE * COLUMNS or sheet.height < corner(NEXT)[1] + TALL:
            continue
        sheet = sheet.convert("RGBA")
        x, y = corner(KICK)
        kick = sheet.crop((x, y, x + WIDE, y + TALL))
        shin = kick.crop((SHIN[0], BAND[0], WIDE, BAND[1]))
        if shin.getbbox():
            if shin.getbbox()[2] < shin.width:
                continue  # done
            kick.paste((0, 0, 0, 0), (SHIN[0], BAND[0], WIDE, BAND[1]))
            kick.paste(shin.crop((SHIN[1], 0, ENDS - SHIN[0], shin.height)), (SHIN[0], BAND[0]))
        else:
            nx, ny = corner(NEXT)
            foot = Image.new("RGBA", (WIDE, TALL))
            foot.paste(sheet.crop((nx + FOOT[0], ny + FOOT[1], nx + FOOT[2], ny + FOOT[3])), FOOT[:2])
            if not foot.getbbox():
                continue
            big = foot.resize((WIDE * 8, TALL * 8), Image.NEAREST)
            big = big.rotate(TURN, Image.NEAREST, center=(ANKLE_NEXT[0] * 8 + 4, ANKLE_NEXT[1] * 8 + 4),
                             translate=((ANKLE[0] - ANKLE_NEXT[0]) * 8, (ANKLE[1] - ANKLE_NEXT[1]) * 8))
            kick.alpha_composite(big.resize((WIDE, TALL), Image.NEAREST))
        sheet.paste(kick, (x, y))
        sheet.save(path)
        print(name)


main()
