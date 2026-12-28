"""Draws the motion sensor and the tripod camera: in the bag, on the floor, and set up. Also the picture of the program
Devices on the computers. Run it from the folder of the game: python3 source_art/gadgets.py"""
from pathlib import Path

from PIL import Image

ART = Path(__file__).parent.parent / "art"
INK = {
    "w": "#d2d0ca", "g": "#b0b1b0", "m": "#808589", "d": "#565b61", "k": "#45494f", "b": "#292c31", "x": "#16181c",
    "t": "#4a8a8c", "r": "#c4694f", "l": "#e6e3dc", "o": "#d99a4a",
}


def picture(rows):
    wide = max(len(row) for row in rows)
    image = Image.new("RGBA", (wide, len(rows)))
    for y, row in enumerate(rows):
        for x, letter in enumerate(row):
            if letter in INK:
                image.putpixel((x, y), tuple(bytes.fromhex(INK[letter][1:])) + (255,))
    return image


def box(image, x, y, wide, tall, letter):
    image.paste(tuple(bytes.fromhex(INK[letter][1:])) + (255,), (x, y, x + wide, y + tall))


def line(image, a, b, letter, thick=1):
    steps = max(abs(b[0] - a[0]), abs(b[1] - a[1]))
    for i in range(steps + 1):
        x, y = (round(p + (q - p) * i / steps) for p, q in zip(a, b))
        box(image, x, y, thick, 1, letter)


SENSOR = picture([
    ".wwwwww.",
    "wwwwwwwg",
    "wwwwwwwg",
    "wllllllg",
    "wlgllglg",
    "wllllllg",
    "wlgllglg",
    "gllllllg",
    ".gggggg.",
    "..mmmm..",
])

SENSOR_ICON = picture([
    "...wwwwwwwwwwwwwwww...",
    "..wwwwwwwwwwwwwwwwwg..",
    ".wwwwwwwwwwwwwwwwwwgg.",
    ".wwwwwwwwwwwwwwwwwwgg.",
    ".wwwwwwwwwrrwwwwwwwgg.",
    ".wwwwwwwwwrrwwwwwwwgg.",
    ".wwwwwwwwwwwwwwwwwwgg.",
    ".wggggggggggggggggwgg.",
    ".wgllllllllllllllmwgg.",
    ".wgllglllglllglllmwgg.",
    ".wgllglllglllglllmwgg.",
    ".wgllllllllllllllmwgg.",
    ".wggggggggggggggmmwgg.",
    ".wgllllllllllllllmwgg.",
    ".wgllglllglllglllmwgg.",
    ".wgllglllglllglllmwgg.",
    ".wgllllllllllllllmwgg.",
    ".wggggggggggggggmmwgg.",
    ".wgllllllllllllllmwgg.",
    ".wgllglllglllglllmwgg.",
    ".wgllllllllllllllmwgg.",
    ".wwmmmmmmmmmmmmmmwwgg.",
    ".wwwwwwwwwwwwwwwwwwgg.",
    "..gggggggggggggggggg..",
    "...gggggggggggggggg...",
    "......mmmmmmmmmm......",
    "......mddddddddm......",
])

# The camera itself, seen from the side. It looks to the right.
CAMERA = picture([
    "....mmmmmm........",
    "...m......m.......",
    "..kkkkkkkkkkkk....",
    ".kwwwwwwwwwwwwkkk.",
    "kbwwwwwwwwwwwwdbbx",
    "kbggggggggggggdbtx",
    "kbddddddddddddkbtx",
    "kbkkkkkkkkkkkkkbbx",
    ".kbbbbbbbbbbbbbbx.",
    ".....xxxxxxx......",
])


def set_up():
    image = Image.new("RGBA", (40, 96))
    image.alpha_composite(CAMERA, (13, 0))
    middle = 20
    box(image, middle - 2, 10, 5, 3, "k")
    line(image, (middle + 2, 12), (middle - 11, 18), "d")  # the handle
    box(image, middle - 1, 13, 3, 60, "d")  # the column
    box(image, middle - 1, 13, 1, 60, "m")
    box(image, middle - 3, 32, 7, 5, "b")  # where the legs meet
    box(image, middle - 3, 32, 7, 1, "k")
    for foot, letter in ((middle, "b"), (2, "k"), (36, "k")):
        line(image, (middle - 1 if foot != 36 else middle + 1, 37), (foot, 93), letter, 2)
        if foot != middle:
            line(image, (middle, 60), (middle + (foot - middle) // 2, 66), "k")
        box(image, foot - 1, 93, 4, 2, "x")
    return image


def folded():
    image = Image.new("RGBA", (20, 54))
    image.alpha_composite(CAMERA, (1, 0))
    box(image, 7, 10, 6, 3, "k")
    for x, letter in ((5, "k"), (8, "d"), (12, "k")):
        box(image, x, 13, 3, 38, letter)
        box(image, x, 13, 1, 38, "m" if letter == "d" else "d")
        box(image, x, 51, 3, 2, "x")
    box(image, 4, 26, 12, 3, "b")
    box(image, 4, 40, 12, 2, "b")
    return image


def lying():
    image = Image.new("RGBA", (48, 11))
    small = CAMERA.crop((0, 2, 18, 10))
    image.alpha_composite(small, (0, 2))
    for y, letter in ((4, "d"), (6, "k"), (8, "b")):
        box(image, 17, y, 30, 2, letter)
        box(image, 46, y, 2, 2, "x")
    box(image, 24, 4, 2, 6, "x")
    box(image, 38, 4, 2, 6, "x")
    return image


# A sensor on a wall, and what it sends.
PROGRAM = picture([
    "...tt..........tt...",
    "..tt............tt..",
    ".tt..tt......tt..tt.",
    ".tt.tt........tt.tt.",
    ".tt.tt..llll..tt.tt.",
    ".tt.tt.llllll.tt.tt.",
    ".tt.tt.llrrll.tt.tt.",
    ".tt..ttllrrlltt..tt.",
    "..tt...llllll...tt..",
    "...tt..mmmmmm..tt...",
    ".......lgllgl.......",
    ".......llllll.......",
    ".......lgllgl.......",
    ".......llllll.......",
    ".......lgllgl.......",
    ".......gggggg.......",
    "........mmmm........",
])


def main():
    (ART / "gadgets").mkdir(exist_ok=True)
    clothes = ART / "clothes"
    SENSOR.save(ART / "gadgets/motion_sensor.png")
    SENSOR.save(clothes / "floor_motion_sensor.png")
    SENSOR_ICON.save(clothes / "icon_motion_sensor.png")
    standing = set_up()
    standing.save(ART / "gadgets/tripod_camera.png")
    standing.transpose(Image.Transpose.FLIP_LEFT_RIGHT).save(ART / "gadgets/tripod_camera_left.png")
    folded().save(clothes / "icon_tripod_camera.png")
    lying().save(clothes / "floor_tripod_camera.png")
    icons = Image.open(ART / "desk_icons.png").convert("RGBA")
    wider = Image.new("RGBA", (240, 20))
    wider.paste(icons.crop((0, 0, 220, 20)), (0, 0))
    wider.paste(PROGRAM, (220, 1))
    wider.save(ART / "desk_icons.png")


main()
