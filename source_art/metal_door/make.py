"""The metal front door, whole, dented and broken: python3 source_art/metal_door/make.py. As big as art/door.png, with the
reader, the handle and the number plate in the same places, so that it fits every hall and flat."""
from pathlib import Path
from PIL import Image

ART = Path(__file__).resolve().parent.parent.parent / 'art'
W, H = 58, 147
BASE, LIGHT, BRIGHT, SHADE, DARK, BLACK = '#6f7a84', '#87929b', '#a7b1b8', '#58626c', '#3c444d', '#0b0d11'


def rgb(c): return tuple(int(c[i:i + 2], 16) for i in (1, 3, 5)) + (255,)
def rect(im, x, y, w, h, c): im.paste(rgb(c), (x, y, x + w, y + h))
def rivet(im, x, y): rect(im, x, y, 2, 2, SHADE); rect(im, x, y, 1, 1, BRIGHT)


def whole():
    im = Image.new('RGBA', (W, H), rgb(BASE))
    rect(im, 0, 0, W, 2, BRIGHT); rect(im, 0, 0, 1, H, LIGHT); rect(im, W - 2, 0, 2, H, DARK)
    for y in range(6, H - 24, 11): # rivets down both edges
        rivet(im, 3, y); rivet(im, W - 6, y)
    for y, h in ((14, 42), (84, 34)): # two plates, sunk in
        rect(im, 9, y, 38, h, SHADE); rect(im, 10, y + 1, 37, h - 1, LIGHT); rect(im, 10, y + 1, 36, h - 2, BASE)
        for k in range(3): # brushed
            rect(im, 13 + k * 9, y + 6 + k * 8, 14, 1, LIGHT)
    rect(im, 1, 68, W - 3, 1, LIGHT); rect(im, 1, 69, W - 3, 4, SHADE); rect(im, 1, 73, W - 3, 1, DARK) # a band across the middle
    for x in range(5, 42, 9): rivet(im, x, 70)
    rect(im, 0, H - 20, W - 2, 1, BRIGHT); rect(im, 0, H - 19, W - 2, 19, LIGHT); rect(im, 0, H - 2, W - 2, 2, SHADE) # kick plate
    for x in range(4, W - 4, 12): rivet(im, x, H - 16)
    for y in (18, 104): rect(im, 0, y, 2, 12, DARK); rect(im, 0, y, 1, 12, BRIGHT) # hinges
    old = Image.open(ART / 'door.png').convert('RGBA') # its reader and handle
    im.paste(old.crop((44, 62, 57, 87)), (44, 62))
    return im


def dent(im, x, y, r):
    """Pushed in: the upper left edge in shadow, the lower right one in the light, wider than tall."""
    for j in range(-r, r + 1):
        for i in range(-r - 2, r + 3):
            d = ((i * r / (r + 2)) ** 2 + j * j) ** .5
            if d <= r and 0 <= x + i < W - 2 and 2 <= y + j < H and d > r - 1.7 and abs(i + j) > r * .45:
                im.putpixel((x + i, y + j), rgb(SHADE if i + j < 0 else LIGHT))


def dented():
    im = whole()
    for x, y, r in ((22, 40, 7), (33, 52, 5), (18, 92, 6), (31, 100, 8), (36, 28, 4)): dent(im, x, y, r)
    return im


def broken():
    """Bent inwards from the side of the lock, the edge rolled up."""
    im = dented()
    for y in range(24, H):
        deep = int(6 + 30 * min(1, (y - 24) / 46) - 9 * max(0, (y - 104) / 43) + (y * 7 % 5 == 0))
        left = W - deep
        rect(im, left, y, deep, 1, BLACK)
        rect(im, left - 1, y, 1, 1, BRIGHT); rect(im, left - 4, y, 3, 1, SHADE if y % 9 else DARK)
    for y, x in ((40, 33), (70, 20), (97, 22)): # torn strips
        rect(im, x, y, 9, 2, SHADE); rect(im, x, y, 9, 1, LIGHT)
    reader = Image.open(ART / 'door.png').convert('RGBA').crop((45, 63, 53, 80)) # it still hangs there
    im.paste(reader, (45, 63))
    return im


for name, im in (('door_metal', whole()), ('door_metal_dented', dented()), ('door_metal_broken', broken())):
    im.save(ART / f'{name}.png')
