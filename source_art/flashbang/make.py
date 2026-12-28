"""Cuts the flashbang out of sheet.png and makes its two sounds. Run it from the main folder: python3 source_art/flashbang/make.py"""
import subprocess
from PIL import Image

HERE = "source_art/flashbang/"
CELL = 16
COLUMN = 3  # frag, sting ball, incendiary, flashbang, tear gas, smoke, two EMP
WITH_PIN, THROWN = 1, 2  # rows


def cut(row):
    left, top = COLUMN * CELL, row * CELL
    one = Image.open(HERE + "sheet.png").convert("RGBA").crop((left, top, left + CELL, top + CELL))
    return one.crop(one.getbbox())


whole = cut(WITH_PIN)
whole.resize((whole.width * 3, whole.height * 3), Image.NEAREST).save("art/clothes/icon_flashbang.png")
whole.transpose(Image.ROTATE_90).save("art/clothes/floor_flashbang.png")  # the lever on top
cut(THROWN).transpose(Image.ROTATE_90).save("art/clothes/flies_flashbang.png")

# The bang has to come at once, so what is before it goes: `begins` in seconds.
for name, file, begins in [("near", "flashbang", 0.015), ("far", "flashbang_far", 0.375)]:
    subprocess.run(["ffmpeg", "-loglevel", "error", "-y", "-i", HERE + name + ".mp3", "-af",
        "pan=mono|c0=0.5*c0+0.5*c1,atrim=start=%s,asetpts=PTS-STARTPTS,afade=t=in:d=0.004" % begins,
        "-map_metadata", "-1", "-fflags", "+bitexact", "-c:a", "pcm_s16le", "audio/%s.wav" % file], check=True)
