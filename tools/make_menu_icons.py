"""The pictures on the four buttons that are always on screen (assets/ui/menu/, HUD): a toolbox
(Make), an open book (Journal), a map (Map), and the light tile the ranger's own face stands on
(Look). Drawn at the game's own pixels with the near-black line. Re-run: python tools/make_menu_icons.py"""
import os
from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets', 'ui', 'menu')
LINE = (26, 18, 26, 255)
W, H = 26, 22


def canvas():
    im = Image.new('RGBA', (W, H), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def save(im, name):
    out, a = im.copy(), im.load()
    b = out.load()
    for y in range(H):
        for x in range(W):
            if a[x, y][3] == 0 and any(0 <= x + i < W and 0 <= y + j < H and a[x + i, y + j][3]
                                       for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                b[x, y] = LINE
    out.save(os.path.join(OUT, name + '.png'))


def make():
    im, d = canvas()
    d.rectangle((15, 3, 16, 10), fill=(176, 118, 66))  # a hammer ...
    d.line((15, 3, 15, 10), fill=(206, 150, 92))
    d.rectangle((11, 1, 19, 4), fill=(150, 160, 176))
    d.rectangle((11, 1, 19, 2), fill=(202, 210, 222))
    d.rectangle((7, 6, 8, 10), fill=(120, 130, 146))  # ... and a shovel
    d.rectangle((5, 2, 9, 6), fill=(196, 204, 216))
    d.rectangle((8, 3, 9, 6), fill=(158, 168, 184))
    d.point([(5, 2), (9, 2)], fill=(0, 0, 0, 0))
    d.rectangle((3, 10, 22, 20), fill=(196, 66, 54))  # in a red toolbox
    d.rectangle((3, 10, 22, 11), fill=(232, 104, 84))
    d.rectangle((3, 18, 22, 20), fill=(156, 46, 42))
    d.line((3, 13, 22, 13), fill=LINE)
    d.rectangle((11, 12, 14, 16), fill=(244, 204, 92))
    d.rectangle((11, 15, 14, 16), fill=(190, 140, 48))
    save(im, 'make')


def journal():
    im, d = canvas()
    d.rectangle((1, 5, 24, 20), fill=(46, 104, 140))  # the cover, showing round the pages
    d.rectangle((1, 19, 24, 20), fill=(32, 76, 106))
    paper, shade, ink = (246, 236, 208), (220, 204, 168), (150, 126, 96)
    for side in (-1, 1):  # two pages, curving up from the spine
        for i in range(1, 11):
            x = (12 if side < 0 else 13) + side * (i - 1)
            top = 4 if i < 3 else (2 if i < 8 else 3)
            d.line((x, top, x, top + 14), fill=shade if i < 3 else paper)
            d.point((x, top + 14), fill=shade)
    d.line((12, 5, 12, 18), fill=(176, 156, 120))
    d.line((13, 5, 13, 18), fill=(196, 178, 140))
    for y in (6, 9, 12):  # writing on the right
        d.line((16, y, 21 if y < 12 else 19, y), fill=ink)
    d.ellipse((4, 6, 9, 10), fill=(104, 164, 92))  # a turtle drawn on the left
    d.point([(6, 7), (8, 8), (5, 9)], fill=(66, 118, 66))
    d.rectangle((9, 7, 10, 8), fill=(150, 186, 110))
    d.point([(4, 5), (4, 11), (8, 5), (8, 11)], fill=(150, 186, 110))
    d.line((4, 13, 9, 13), fill=ink)
    save(im, 'journal')


def chart():
    im, d = canvas()
    for i, (x, down) in enumerate(((2, 1), (9, 0), (16, 1))):  # three folds
        d.rectangle((x, 2 + down, x + 6, 18 + down), fill=(238, 216, 166) if i != 1 else (218, 192, 140))
    d.ellipse((4, 5, 9, 11), fill=(120, 176, 96))
    d.ellipse((13, 12, 19, 16), fill=(120, 176, 96))
    d.point([(10, 9), (12, 8), (14, 7), (16, 6)], fill=(110, 70, 40))
    d.line((18, 4, 21, 7), fill=(210, 54, 46))
    d.line((21, 4, 18, 7), fill=(210, 54, 46))
    save(im, 'map')


def look():
    """A light tile, so dark hair and a dark hat show on the dark button."""
    im, d = canvas()
    d.rounded_rectangle((1, 1, 24, 20), 4, fill=(122, 176, 186))
    d.rounded_rectangle((1, 1, 24, 9), 4, fill=(150, 200, 206))
    d.rectangle((1, 6, 24, 9), fill=(136, 188, 196))
    save(im, 'look')


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    make(); journal(); chart(); look()
