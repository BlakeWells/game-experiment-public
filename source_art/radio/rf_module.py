"""The RF power module: a black block on a metal plate with two ears, a pale label and five pins. Writes both item pictures."""
import os
from PIL import Image

ART = os.path.join(os.path.dirname(__file__), '..', '..', 'art', 'clothes')
C = {'.': None, 'p': '8b939c', 'P': 'aab2ba', 'd': '5c646e', 'h': '2b3038', 'k': '1f242b', 'K': '3a414b', 'l': 'c9bf9d', 'r': 'a8402f', 'g': 'd9ad55', 'G': 'a87f35', 'x': '14181d'}
W = 36


def rgba(key):
    return (0, 0, 0, 0) if C[key] is None else tuple(int(C[key][i:i + 2], 16) for i in (0, 2, 4)) + (255,)


def row(inside, ears):
    middle = 'k' * 26 if inside is None else inside
    return (ears + middle + ears[::-1])


big = ['.....' + 'K' * 26 + '.....']
for y in range(11):
    line = list('k' * 26)
    if 2 <= y <= 6:
        line[3:19] = 'l' * 16
        if y == 3:
            line[5:10] = 'r' * 5
        if y in (3, 5):
            for x in range(11, 18, 2):
                line[x] = 'h'
    if y == 10:
        line = list('x' * 26)
    ears = {4: 'ppppp', 5: 'pxxPp', 6: 'pxxPp', 7: 'pPPPp', 8: 'ddddd'}.get(y, '.....')
    big.append(row(''.join(line), ears))
big.append('PPPPP' + 'P' * 26 + 'PPPPP')
big.append('p' * W)
big.append('d' * W)
for y in range(8):
    line = ['.'] * W
    for x in (8, 12, 17, 22, 27):
        line[x] = 'g'
        line[x + 1] = 'G'
    big.append(''.join(line))
small = ['..KKKKKKKKK..', '..kkllrlkkk..', 'pPkkllllkkkPp', 'ddddddddddddd', '...g.g.g.g...']

for name, lines in (('icon', big), ('floor', small)):
    picture = Image.new('RGBA', (len(lines[0]), len(lines)))
    for y, line in enumerate(lines):
        assert len(line) == len(lines[0]), (name, y, len(line))
        for x, key in enumerate(line):
            picture.putpixel((x, y), rgba(key))
    picture.save(os.path.join(ART, f'{name}_rf_module.png'))
