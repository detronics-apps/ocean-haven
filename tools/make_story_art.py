"""Draws the pictures the story scenes need that the game doesn't have (placeholders until the
owner draws his own): Bram's trawler the Hook, her net with its tag, the desk, Mum's notebook, the
letter and the sea chart. Pixel art at the story stage's own size (480 x 300), into
assets/ui/story/. Re-run after changing anything here:
    python tools/make_story_art.py
"""
import math
import os
import random

from PIL import Image, ImageDraw

HERE = os.path.dirname(os.path.abspath(__file__))
OUT = os.path.join(HERE, '..', 'assets', 'ui', 'story')
LOGO = os.path.join(HERE, '..', 'assets', 'ui', 'clues', 'hook_logo.png')
LINE = (24, 18, 26, 255)
CLEAR = (0, 0, 0, 0)


def canvas(w, h, fill=CLEAR):
    im = Image.new('RGBA', (w, h), fill)
    return im, ImageDraw.Draw(im)


def shade(colour, by):
    return tuple(max(0, min(255, round(c * by))) for c in colour[:3]) + (255,)


def outline(im, colour=LINE):
    """A one-pixel dark line round everything drawn."""
    px = im.load()
    out = im.copy()
    to = out.load()
    for y in range(im.height):
        for x in range(im.width):
            if px[x, y][3]:
                continue
            for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)):
                if 0 <= x + dx < im.width and 0 <= y + dy < im.height and px[x + dx, y + dy][3] > 200:
                    to[x, y] = colour
                    break
    return out


def hook(size):
    logo = Image.open(LOGO).convert('RGBA')
    box = logo.getbbox()
    logo = logo.crop(box)
    k = size / max(logo.size)
    return logo.resize((max(1, round(logo.width * k)), max(1, round(logo.height * k))), Image.LANCZOS)


def trawler():
    """The Hook, seen from the side, bow to the right: a working boat with forty years on her."""
    rng = random.Random(7)
    im, d = canvas(230, 170)
    hull, red, white, rust = (44, 74, 92, 255), (140, 46, 40, 255), (222, 214, 196, 255), (150, 82, 44, 255)
    # hull: high bow, low working deck, square stern
    top = [(14, 96), (22, 92), (120, 92), (136, 84), (168, 78), (214, 62)]
    d.polygon(top + [(206, 92), (194, 122), (182, 134), (34, 134), (22, 122)], fill=hull)
    d.polygon([(26, 122), (194, 122), (182, 134), (34, 134)], fill=red)
    d.polygon([(26, 122), (194, 122), (192, 125), (28, 125)], fill=shade(red, 1.25))
    # light along the top strake, shade under it
    for i in range(len(top) - 1):
        d.line([top[i], top[i + 1]], fill=shade(white, 0.92), width=3)
        d.line([(top[i][0], top[i][1] + 5), (top[i + 1][0], top[i + 1][1] + 5)], fill=shade(hull, 1.35))
    for y in (104, 112):
        d.line([(24, y), (198 - (y - 104) // 2, y - 4)], fill=shade(hull, 0.8))
    # rust weeping from the scuppers, and rivets
    for x in (40, 63, 88, 112, 150, 176):
        n = rng.randint(6, 16)
        for i in range(n):
            if rng.random() < 0.85:
                d.point((x + rng.choice((0, 0, 1)), 101 + i), fill=shade(rust, 1.0 - i * 0.02))
        d.rectangle([x - 2, 98, x + 2, 100], fill=shade(hull, 0.55))
    for x in range(30, 196, 7):
        d.point((x, 117), fill=shade(hull, 1.4))
    # tyres along the side
    for x in (52, 100):
        d.ellipse([x - 6, 104, x + 6, 116], fill=(34, 32, 38, 255))
        d.ellipse([x - 3, 107, x + 3, 113], fill=shade(hull, 0.7))
        d.line([(x, 96), (x, 104)], fill=(180, 160, 110, 255))
    # wheelhouse
    d.rectangle([128, 44, 166, 84], fill=white)
    d.rectangle([128, 44, 134, 84], fill=shade(white, 0.78))
    d.rectangle([122, 38, 172, 45], fill=shade(red, 1.1))
    d.rectangle([122, 43, 172, 45], fill=shade(red, 0.7))
    for x in (139, 150, 160):
        d.rectangle([x - 1, 51, x + 7, 62], fill=LINE)
        d.rectangle([x, 52, x + 6, 61], fill=(255, 214, 120, 255))
        d.line([(x, 52), (x + 6, 52)], fill=(255, 240, 190, 255))
    d.rectangle([137, 68, 146, 84], fill=shade(hull, 0.9))
    d.point((144, 76), fill=(240, 200, 90, 255))
    d.ellipse([152, 68, 162, 78], fill=(226, 104, 48, 255))  # a lifebelt
    d.ellipse([155, 71, 159, 75], fill=white)
    for y in range(66, 84, 3):  # paint coming off
        if rng.random() < 0.7:
            d.point((129 + rng.randint(0, 5), y), fill=rust)
    # funnel, mast and its lamp
    d.rectangle([112, 58, 122, 90], fill=shade(hull, 0.75))
    d.rectangle([112, 62, 122, 66], fill=(230, 180, 60, 255))
    d.rectangle([146, 6, 149, 38], fill=shade(rust, 0.8))
    d.line([(135, 16), (160, 16)], fill=shade(rust, 0.8), width=2)
    d.rectangle([145, 9, 150, 13], fill=(255, 236, 170, 255))
    d.line([(149, 8), (213, 62)], fill=(110, 104, 100, 255))
    d.line([(146, 8), (34, 52)], fill=(110, 104, 100, 255))
    # the gantry at the stern, with the net drum
    d.line([(26, 92), (32, 48)], fill=(196, 150, 60, 255), width=4)
    d.line([(48, 92), (42, 48)], fill=(196, 150, 60, 255), width=4)
    d.line([(29, 49), (45, 49)], fill=(196, 150, 60, 255), width=4)
    d.line([(28, 72), (46, 72)], fill=(150, 110, 44, 255), width=2)
    d.ellipse([56, 74, 80, 94], fill=(92, 98, 110, 255))
    d.ellipse([59, 77, 77, 91], fill=(58, 128, 140, 255))
    for a in range(0, 360, 30):
        d.line([(68, 84), (68 + 8 * math.cos(math.radians(a)), 84 + 6 * math.sin(math.radians(a)))], fill=(40, 92, 104, 255))
    d.ellipse([65, 81, 71, 87], fill=(120, 126, 138, 255))
    # crates and floats on the deck
    d.rectangle([88, 80, 104, 92], fill=(158, 112, 62, 255))
    d.line([(88, 84), (104, 84)], fill=(112, 76, 40, 255))
    d.line([(88, 88), (104, 88)], fill=(112, 76, 40, 255))
    for x, y in ((84, 89), (107, 88), (52, 89)):
        d.ellipse([x - 3, y - 3, x + 3, y + 3], fill=(232, 120, 44, 255))
        d.point((x - 1, y - 1), fill=(255, 190, 130, 255))
    # rail to the bow
    for x, y in ((172, 66), (184, 62), (196, 58), (208, 53)):
        d.line([(x, y), (x, y + 12)], fill=(186, 180, 170, 255))
    d.line([(168, 68), (212, 52)], fill=(214, 208, 196, 255))
    # her mark on the bow
    mark = hook(24)
    tinted = Image.new('RGBA', mark.size, (236, 228, 206, 255))
    im.paste(tinted, (180, 86), mark.getchannel('A').point(lambda a: 255 if a > 110 else 0))
    return outline(im)


def net():
    """The net: torn mesh, orange floats along its top rope, and the tag."""
    rng = random.Random(3)
    w, h = 130, 104
    im, d = canvas(w, h)
    rope, mesh, dark = (120, 206, 220, 255), (72, 150, 172, 255), (40, 96, 118, 255)

    def at(u, v):
        """A point of the net: `u` along the rope, `v` down the mesh (0..1), hanging in folds."""
        x = 12 + u * 104 + math.sin(v * 3.4 + u * 5.0) * 6 * v
        y = 18 + math.sin(u * math.pi) * 14 + v * (44 + 16 * math.sin(u * 7.0)) + math.sin(u * 13.0) * 2
        return x, y
    holes = ((0.32, 0.55, 0.15), (0.72, 0.35, 0.12), (0.55, 0.92, 0.16))
    torn = lambda u, v: any((u - a) ** 2 + (v - b) ** 2 < r * r for a, b, r in holes)
    n, m = 17, 8
    for i in range(n + 1):
        for j in range(m):
            for side in (-1, 1):
                if not 0 <= i + side * 0.5 <= n:
                    continue
                a, b = (i / n, j / m), ((i + side * 0.5) / n, (j + 0.5) / m)
                c = (i / n, (j + 1) / m)
                if torn(*b):
                    continue
                d.line([at(*a), at(*b)], fill=mesh if (i + j) % 3 else dark)
                d.line([at(*b), at(*c)], fill=dark if (i + j) % 3 else mesh)
    line = [at(i / 40, 0) for i in range(41)]
    d.line(line, fill=dark, width=4)
    d.line(line, fill=rope, width=2)
    for i in range(1, 10):
        x, y = at(i / 10, 0)
        if i in (4, 8):
            continue  # (two floats gone)
        d.ellipse([x - 4, y - 5, x + 4, y + 3], fill=(226, 104, 40, 255))
        d.point((x - 2, y - 3), fill=(255, 196, 140, 255))
        d.line([(x - 3, y + 2), (x + 3, y + 2)], fill=(160, 62, 26, 255))
    for i in range(3, 9):  # frayed ends
        x, y = at(i / 10, 1)
        d.line([(x, y), (x + rng.randint(-4, 4), y + rng.randint(5, 12))], fill=dark)
    # the tag, on a cord
    x, y = at(0.4, 0)
    d.line([(x, y), (x - 6, y + 30)], fill=(210, 190, 140, 255))
    d.polygon([(x - 18, y + 30), (x + 6, y + 27), (x + 9, y + 54), (x - 15, y + 57)], fill=(226, 200, 140, 255))
    d.line([(x - 15, y + 56), (x + 9, y + 53)], fill=(168, 138, 84, 255), width=2)
    d.ellipse([x - 8, y + 30, x - 4, y + 34], fill=(70, 50, 34, 255))
    mark = hook(15)
    im.paste(Image.new('RGBA', mark.size, (84, 58, 36, 255)), (round(x) - 12, round(y) + 36),
             mark.getchannel('A').point(lambda a: 255 if a > 110 else 0))
    return outline(im, (14, 26, 38, 255))


def desk():
    """A wooden table by lamplight, with the things of someone who works outdoors."""
    rng = random.Random(11)
    im, d = canvas(480, 300, (104, 70, 44, 255))
    y = 0
    while y < 300:
        h = rng.choice((34, 40, 46))
        base = shade((112, 76, 48), rng.uniform(0.9, 1.08))
        d.rectangle([0, y, 480, y + h], fill=base)
        for _ in range(26):  # the grain
            x, yy, n = rng.randint(-40, 470), y + rng.randint(3, h - 3), rng.randint(20, 90)
            d.line([(x, yy), (x + n, yy + rng.choice((0, 0, 1)))], fill=shade(base, rng.choice((0.88, 0.93, 1.07))))
        if rng.random() < 0.8:  # a knot
            x, yy = rng.randint(20, 460), y + h // 2
            for r in (7, 5, 3):
                d.ellipse([x - r * 2, yy - r, x + r * 2, yy + r], outline=shade(base, 0.6 + r * 0.04))
        d.line([(0, y), (480, y)], fill=shade(base, 0.55), width=2)
        d.line([(0, y + 2), (480, y + 2)], fill=shade(base, 1.15))
        y += h
    # a mug of tea and the ring it left
    d.ellipse([424, 36, 470, 76], outline=(84, 54, 34, 255), width=2)
    d.ellipse([414, 14, 466, 60], fill=LINE)
    d.ellipse([416, 16, 464, 58], fill=(206, 78, 62, 255))
    d.ellipse([421, 20, 459, 53], fill=(236, 226, 206, 255))
    d.ellipse([424, 23, 456, 51], fill=(126, 72, 36, 255))
    d.arc([428, 26, 452, 46], 190, 280, fill=(176, 112, 62, 255), width=2)
    d.arc([452, 26, 478, 50], 270, 100, fill=LINE, width=7)
    d.arc([453, 27, 476, 49], 270, 100, fill=(206, 78, 62, 255), width=4)
    # shells and a bit of sea glass
    for x, yy, c in ((30, 262, (236, 176, 160)), (52, 276, (246, 226, 190)), (18, 284, (120, 196, 176))):
        d.ellipse([x - 8, yy - 6, x + 8, yy + 6], fill=LINE)
        d.ellipse([x - 7, yy - 5, x + 7, yy + 5], fill=c + (255,))
        for a in (-4, 0, 4):
            d.line([(x + a, yy - 4), (x, yy + 4)], fill=shade(c, 0.78))
    return im


def notebook():
    """Mum's notebook, open: years of salt and sand, and a turtle in crayon by a six-year-old."""
    rng = random.Random(5)
    im, d = canvas(400, 272)
    d.rectangle([6, 8, 394, 266], fill=(74, 44, 34, 255))
    d.rectangle([6, 8, 394, 12], fill=(110, 68, 50, 255))
    for i, c in enumerate(((206, 196, 170), (220, 210, 184), (240, 232, 208))):
        d.rectangle([12 + i * 2, 12 + i, 388 - i * 2, 260 - i * 2], fill=c + (255,))
    d.rectangle([197, 14, 203, 256], fill=(206, 194, 164, 255))
    d.line([(200, 14), (200, 256)], fill=(150, 134, 106, 255))
    for x0, x1 in ((20, 194), (208, 380)):
        for y in range(46, 254, 22):
            d.line([(x0, y), (x1, y)], fill=(176, 198, 206, 255))
    d.line([(44, 16), (44, 254)], fill=(222, 156, 148, 255))
    for _ in range(420):  # foxing
        x, y = rng.randint(18, 382), rng.randint(16, 252)
        d.point((x, y), fill=shade((224, 212, 180), rng.uniform(0.9, 1.0)))
    d.ellipse([330, 208, 374, 246], outline=(206, 178, 134, 255), width=2)  # a tea ring
    # the crayon turtle, stuck in with tape
    d.polygon([(262, 24), (366, 30), (362, 108), (258, 102)], fill=(252, 250, 244, 255), outline=(190, 180, 160, 255))
    d.polygon([(300, 18), (326, 20), (325, 32), (299, 30)], fill=(236, 218, 150, 200))
    g, dk = (76, 156, 92, 255), (40, 104, 64, 255)
    d.ellipse([288, 48, 336, 86], fill=g, outline=dk, width=2)
    d.ellipse([334, 58, 350, 74], fill=g, outline=dk, width=2)
    d.point((345, 64), fill=LINE)
    d.arc([338, 60, 350, 72], 20, 120, fill=LINE)
    for a, b in (((292, 52), (278, 42)), ((326, 50), (334, 38)), ((292, 82), (280, 94)), ((326, 84), (336, 96))):
        d.line([a, b], fill=dk, width=6)
        d.line([a, b], fill=g, width=3)
    for a, b in (((300, 50), (308, 84)), ((316, 48), (318, 86)), ((290, 66), (334, 68))):
        d.line([a, b], fill=dk)
    d.line([(268, 98), (356, 103)], fill=(96, 160, 220, 255), width=2)
    return im


def letter():
    """A sheet of writing paper, folded once, with a pair of boots drawn at the bottom."""
    im, d = canvas(270, 284)
    d.polygon([(10, 12), (258, 6), (264, 274), (16, 280)], fill=(60, 40, 28, 90))
    d.polygon([(6, 8), (254, 2), (260, 270), (12, 276)], fill=(250, 246, 232, 255), outline=(198, 186, 156, 255))
    d.line([(8, 142), (257, 136)], fill=(224, 216, 194, 255), width=2)
    d.line([(8, 144), (257, 138)], fill=(255, 253, 244, 255))
    ink = (54, 74, 118, 255)
    for x in (196, 222):  # the boots
        d.line([(x, 226), (x, 246)], fill=ink, width=2)
        d.line([(x + 11, 225), (x + 11, 238)], fill=ink, width=2)
        d.line([(x, 226), (x + 11, 225)], fill=ink, width=2)
        d.arc([x + 6, 236, x + 22, 252], 200, 360, fill=ink, width=2)
        d.line([(x, 246), (x + 22, 245)], fill=ink, width=3)
        for y in (231, 236):
            d.line([(x + 3, y), (x + 8, y)], fill=ink)
    return im


def pencil():
    im, d = canvas(90, 14)
    d.rectangle([14, 3, 76, 10], fill=(232, 178, 60, 255))
    d.line([(14, 5), (76, 5)], fill=(250, 214, 120, 255))
    d.line([(14, 10), (76, 10)], fill=(176, 122, 34, 255))
    d.polygon([(14, 3), (14, 10), (2, 7)], fill=(236, 206, 160, 255))
    d.polygon([(6, 5), (6, 8), (2, 7)], fill=(50, 50, 60, 255))
    d.rectangle([74, 3, 78, 10], fill=(170, 176, 186, 255))
    d.rectangle([79, 3, 86, 10], fill=(226, 120, 120, 255))
    return outline(im)


def chart():
    """An old sea chart: soundings, a compass rose, the creases of many foldings."""
    rng = random.Random(21)
    im, d = canvas(480, 300, (196, 206, 188, 255))
    for _ in range(2600):
        x, y = rng.randint(0, 479), rng.randint(0, 299)
        d.point((x, y), fill=shade((196, 206, 188), rng.uniform(0.94, 1.05)))
    for x in range(0, 480, 60):
        d.line([(x, 0), (x, 300)], fill=(170, 184, 172, 255))
    for y in range(0, 300, 60):
        d.line([(0, y), (480, y)], fill=(170, 184, 172, 255))
    for k in range(5):  # depth lines
        pts = [(x, 30 + k * 58 + 14 * math.sin(x / 47 + k * 1.9) + 7 * math.sin(x / 19 + k)) for x in range(0, 484, 4)]
        d.line(pts, fill=(158, 178, 176, 255))
    for x, w in ((160, 3), (320, 3)):
        d.line([(x, 0), (x, 300)], fill=(178, 186, 166, 255), width=w)
        d.line([(x + 2, 0), (x + 2, 300)], fill=(212, 220, 202, 255))
    d.line([(0, 150), (480, 150)], fill=(178, 186, 166, 255), width=3)
    cx, cy = 434, 252  # the compass rose
    for i in range(8):
        a = math.radians(i * 45 - 90)
        r = 30 if i % 2 == 0 else 17
        tip = (cx + r * math.cos(a), cy + r * math.sin(a))
        for s, c in ((0.35, (92, 82, 70, 255)), (-0.35, (226, 220, 200, 255))):
            d.polygon([(cx, cy), (cx + 8 * math.cos(a + s), cy + 8 * math.sin(a + s)), tip], fill=c, outline=(80, 72, 62, 255))
    d.ellipse([cx - 4, cy - 4, cx + 4, cy + 4], fill=(180, 62, 50, 255), outline=(80, 72, 62, 255))
    d.rectangle([3, 3, 476, 296], outline=(120, 128, 116, 255))
    d.rectangle([7, 7, 472, 292], outline=(120, 128, 116, 255))
    return im


def main():
    os.makedirs(OUT, exist_ok=True)
    for name, draw in (('trawler', trawler), ('net', net), ('desk', desk), ('notebook', notebook),
                       ('letter', letter), ('pencil', pencil), ('chart', chart)):
        im = draw()
        im.save(os.path.join(OUT, name + '.png'), optimize=True)
        print(name, im.size)


if __name__ == '__main__':
    main()
