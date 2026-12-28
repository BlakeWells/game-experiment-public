"""The icon of the message board, the thirteenth in art/desk_icons.png. Can be run again."""
from pathlib import Path

from PIL import Image

ART = Path(__file__).resolve().parent.parent / "art"
INK = {".": (0, 0, 0, 0), "p": (0xE6, 0xE5, 0xDF, 255), "g": (0xAA, 0xB0, 0xB4, 255), "t": (0x4F, 0x8A, 0x8C, 255), "d": (0x34, 0x60, 0x63, 255), "k": (0x3D, 0x43, 0x4C, 255)}
PICTURE = [
    "....................",
    ".tttttttttttt.......",
    "tttttttttttttt......",
    "ttpppppppppptt......",
    "tttttttttttttt......",
    "ttpppppppttttt......",
    "tttttttttttttt......",
    "dtttttttttttppppppp.",
    ".dddttddddpppppppppp",
    "...dtt....pppppppppp",
    "...tt.....ppkkkkkkpp",
    "...t......pppppppppp",
    "..........ppkkkkpppp",
    "..........pppppppppp",
    "..........gppppppppg",
    "...........ggggppgg.",
    "...............gpp..",
    "................gp..",
    ".................g..",
    "....................",
]

icons = Image.open(ART / "desk_icons.png").convert("RGBA").crop((0, 0, 240, 20))
wider = Image.new("RGBA", (260, 20))
wider.paste(icons, (0, 0))
for y, row in enumerate(PICTURE):
    for x, ink in enumerate(row):
        wider.putpixel((240 + x, y), INK[ink])
wider.save(ART / "desk_icons.png")
