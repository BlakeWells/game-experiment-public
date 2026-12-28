"""The switch of a hallway, whole and broken, and the two tool boxes. Run from the root of the project.
The box and its door come from art/junction_box_empty.png, everything else is drawn here."""
from PIL import Image, ImageDraw

INK = (24, 22, 28, 255)


def px(text):
    return tuple(int(text[i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def switch(broken):
    im = Image.open("art/junction_box_empty.png").convert("RGBA")
    d = ImageDraw.Draw(im)
    dark = px("1b1f22")
    d.rectangle((6, 19, 24, 30), fill=dark)
    for x, c, top in ((7, "8f3a32", 26), (10, "3f6078", 28), (21, "8f7a42", 24)):  # up to the block again
        d.line((x, top, x, 37), fill=px(c))
    d.line((7, 26, 9, 26), fill=px("8f3a32"))
    d.line((19, 24, 21, 24), fill=px("8f7a42"))
    d.rectangle((9, 18, 20, 32), fill=px("2d313b"))
    d.line((9, 18, 20, 18), fill=px("4b505c"))
    d.rectangle((13, 20, 16, 30), fill=px("0c0d10"))
    for y in (19, 31):
        d.point(((10, y), (19, y)), fill=px("8b939a"))
    if not broken:
        return im
    soot = px("0c0d10")
    for x, y in ((11, 21), (12, 22), (12, 23), (17, 22), (18, 23), (18, 24), (17, 25), (11, 28), (12, 29), (19, 27), (8, 20), (8, 21), (21, 21), (22, 20), (7, 18), (23, 18)):
        d.point((x, y), fill=soot)
    d.line((17, 18, 19, 22), fill=dark)  # a corner has burst off
    d.line((19, 18, 20, 20), fill=dark)
    d.line((21, 24, 21, 28), fill=dark)  # that wire has come off
    d.line((18, 24, 20, 24), fill=dark)
    d.point(((22, 28), (23, 27)), fill=px("8f7a42"))
    for i in range(7):  # the lever hangs by a corner
        d.line((13 + i * 0.6, 26 + i, 16 + i * 0.6, 26 + i), fill=px("6d2c27"))
    d.line((13, 26, 16, 32), fill=px("94463c"))
    return im


def outlined(im):
    out = im.copy()
    w, h = im.size
    for y in range(h):
        for x in range(w):
            if im.getpixel((x, y))[3] == 0 and any(0 <= x + a < w and 0 <= y + b < h and im.getpixel((x + a, y + b))[3] for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                out.putpixel((x, y), INK)
    return out


def toolbox(w, h, small):
    """Red sheet metal with a tray on top, a grip and two clasps."""
    im = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(im)
    red, light, shade, low, steel, pale = map(px, ("a33a30", "cc5a48", "7d2a26", "571f20", "8b939a", "c3c9cc"))
    top = h * 9 // 20
    lid = h * 5 // 20
    d.polygon(((w // 6, lid), (w - 1 - w // 6, lid), (w - 2, top), (1, top)), fill=red)
    d.line((w // 6, lid, w - 1 - w // 6, lid), fill=light)
    d.rectangle((1, top, w - 2, h - 2), fill=red)
    d.rectangle((1, top + (h - top) // 2, w - 2, h - 2), fill=shade)
    d.line((1, top, w - 2, top), fill=low)
    d.line((1, top + 1, w - 2, top + 1), fill=light)
    d.line((1, h - 2, w - 2, h - 2), fill=low)
    grip = max(1, h // 14)
    d.rectangle((w // 3, 1, w - 1 - w // 3, 1 + grip), fill=steel)
    d.line((w // 3, 1, w - 1 - w // 3, 1), fill=pale)
    for x in (w // 3, w - 1 - w // 3 - grip):
        d.rectangle((x, 1, x + grip, lid), fill=steel)
    for x in (w // 5, w - 1 - w // 5 - grip * 2):
        d.rectangle((x, top - 1, x + grip * 2, top + (2 if small else 5)), fill=steel)
        d.line((x, top - 1, x + grip * 2, top - 1), fill=pale)
    if not small:
        d.rectangle((w // 2 - 7, top + 8, w // 2 + 6, top + 13), fill=pale)  # a worn label
        d.line((w // 2 - 5, top + 10, w // 2 + 2, top + 10), fill=steel)
        for x, y in ((5, h - 8), (6, h - 8), (6, h - 7), (w - 9, top + 6), (w - 8, top + 7), (w - 12, h - 5)):
            d.point((x, y), fill=steel)  # paint has gone
    return outlined(im)


def field_kit(w, h, small):
    """An olive roll of canvas with a strap, and the ends of three tools in it."""
    im = Image.new("RGBA", (w, h))
    d = ImageDraw.Draw(im)
    olive, light, shade, strap, steel, pale, red = map(px, ("66704a", "87916a", "4a5238", "2f3427", "8b939a", "c3c9cc", "a33a30"))
    top = h * 2 // 5
    wide = max(1, w // 14)
    for i, (color, up) in enumerate(((steel, 1), (red, h // 7), (pale, 2))):
        x = w // 4 + i * w // 5
        d.rectangle((x, up, x + wide, top), fill=color)
        if i != 1:
            d.rectangle((x - 1, up, x + wide + 1, up + wide), fill=color)
    d.rectangle((1, top, w - 2, h - 2), fill=olive)
    d.line((2, top, w - 3, top), fill=light)
    d.line((1, top + 1, w - 2, top + 1), fill=light)
    d.rectangle((1, top + (h - top) * 3 // 5, w - 2, h - 2), fill=shade)
    for x in (w // 5, w * 7 // 10):
        d.rectangle((x, top, x + wide, h - 2), fill=strap)
        d.rectangle((x, top + (h - top) // 3, x + wide, top + (h - top) // 3 + (0 if small else 2)), fill=steel)
    for x, y in ((0, 0), (w - 1, 0), (1, h - 2), (w - 2, h - 2), (1, top), (w - 2, top)):
        im.putpixel((x, y), (0, 0, 0, 0))
    return outlined(im)


switch(False).save("art/hall_switch.png")
switch(True).save("art/hall_switch_broken.png")
toolbox(46, 38, False).save("art/clothes/icon_toolbox.png")
toolbox(24, 19, True).save("art/clothes/floor_toolbox.png")
field_kit(40, 34, False).save("art/clothes/icon_field_kit.png")
field_kit(18, 14, True).save("art/clothes/floor_field_kit.png")
