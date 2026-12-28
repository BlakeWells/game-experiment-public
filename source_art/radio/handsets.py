"""The hand radios of the police and of the soldiers, for the bag and for the floor: art/clothes/icon_* and floor_*.
Drawn pixel by pixel, in the colours of the pocket radio. Run it from the project folder."""
from PIL import Image, ImageDraw

DARK = "#1c1f26"
KINDS = {
    "police_radio": dict(body="#33383f", light="#4b525b", glass="#8fb7c4", mark="#3f62a8", key="#a83a32"),
    "army_radio": dict(body="#4a5140", light="#6a725a", glass="#c9b377", mark="#8a8f7c", key="#c07a3a"),
}


def icon(of):
    im = Image.new("RGBA", (18, 40))
    d = ImageDraw.Draw(im)
    d.rectangle((3, 0, 6, 14), fill=DARK)  # aerial
    d.rectangle((4, 1, 4, 13), fill=of["light"])
    d.rectangle((10, 9, 14, 14), fill=DARK)  # the knob
    d.rectangle((11, 10, 12, 13), fill=of["light"])
    d.rectangle((1, 13, 17, 39), fill=DARK)
    d.rectangle((2, 14, 16, 38), fill=of["body"])
    d.rectangle((2, 14, 16, 14), fill=of["light"])
    d.rectangle((2, 15, 2, 38), fill=of["light"])
    d.rectangle((0, 19, 1, 25), fill=of["key"])  # what one holds down to talk
    d.rectangle((4, 17, 14, 22), fill=DARK)
    d.rectangle((5, 18, 13, 21), fill=of["glass"])
    for x in (6, 8, 11):  # the frequency
        d.rectangle((x, 19, x, 20), fill=DARK)
    for y in range(25, 34, 2):
        for x in range(5, 14, 2):
            d.point((x, y), fill=DARK)
    d.rectangle((4, 35, 14, 36), fill=of["mark"])
    return im


def floor(of):
    im = Image.new("RGBA", (5, 11))
    d = ImageDraw.Draw(im)
    d.rectangle((1, 0, 1, 3), fill=of["light"])
    d.rectangle((0, 4, 4, 10), fill=of["body"])
    d.rectangle((0, 4, 4, 4), fill=of["light"])
    d.rectangle((1, 5, 3, 6), fill=of["glass"])
    d.rectangle((1, 8, 3, 9), fill=DARK)
    return im


for name, of in KINDS.items():
    icon(of).save("art/clothes/icon_%s.png" % name)
    floor(of).save("art/clothes/floor_%s.png" % name)
