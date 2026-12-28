# The camping chair, straight from the front like all other furniture.   python3 chair.py
import os
from PIL import Image, ImageDraw
W, H = 42, 67
i = Image.new('RGBA', (W, H)); d = ImageDraw.Draw(i)
box = lambda x0, y0, x1, y1, c: d.rectangle([x0, y0, x1 - 1, y1 - 1], fill='#' + c)
for k in range(24):  # the crossed legs below the seat
    x = 5 + round(k * 28 / 23)
    box(x, 42 + k, x + 3, 43 + k, '4a525b'); box(W - x - 3, 42 + k, W - x, 43 + k, '59636d')
for x in (3, W - 7):  # posts from the floor to the top of the back
    box(x, 0, x + 4, H - 2, '59636d'); box(x, 0, x + 1, H - 2, '7f8a94'); box(x + 3, 0, x + 4, H - 2, '3d454e')
    box(x - 1, H - 2, x + 5, H, '23272e'); box(x, 0, x + 4, 2, '23272e')
box(5, 3, W - 5, 25, '4a6140'); box(5, 3, W - 5, 4, '64805a'); box(5, 24, W - 5, 25, '34452d')  # the back
for x in (5, W - 7):
    box(x, 4, x + 2, 24, '3d5135')
box(1, 38, W - 1, 44, '56704a'); box(1, 38, W - 1, 39, '6f8c63'); box(1, 43, W - 1, 44, '34452d')  # the seat, seen on its edge
box(0, 30, 9, 33, '3d454e'); box(W - 9, 30, W, 33, '3d454e'); box(0, 30, 9, 31, '6b7580'); box(W - 9, 30, W, 31, '6b7580')  # arm rests
i.save(os.path.dirname(os.path.abspath(__file__)) + '/../../art/chair.png')
