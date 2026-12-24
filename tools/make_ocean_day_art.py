"""Draws the season clock and what Ocean Day needs (placeholders until the owner draws his own):
the clock's dial, star and hand hub (assets/ui/season_clock/), the party's pieces and the lantern
for the rowboat (assets/environment/ocean_day/) and the mail boat (assets/boats/mail_boat.png).
World pieces are drawn at twice the game's pixels (64 a tile) and shown at half size.
Re-run after changing anything here:
    python tools/make_ocean_day_art.py
"""
import math
import os

from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets')
CLOCK = os.path.join(ROOT, 'ui', 'season_clock')
PARTY = os.path.join(ROOT, 'environment', 'ocean_day')
LINE = (24, 18, 26, 255)
CLEAR = (0, 0, 0, 0)
WOOD, WOOD_LIGHT, WOOD_DARK = (150, 104, 66, 255), (184, 134, 88, 255), (104, 70, 46, 255)
FLAGS = [(224, 98, 84, 255), (246, 200, 92, 255), (92, 178, 190, 255), (244, 240, 224, 255), (122, 184, 104, 255)]
GLOW = (255, 214, 128, 255)


def canvas(w, h):
    im = Image.new('RGBA', (w, h), CLEAR)
    return im, ImageDraw.Draw(im)


def shade(c, by):
    return tuple(max(0, min(255, round(v * by))) for v in c[:3]) + (255,)


def outline(im, colour=LINE):
    px, out = im.load(), im.copy()
    to = out.load()
    for y in range(im.height):
        for x in range(im.width):
            if px[x, y][3]:
                continue
            if any(0 <= x + a < im.width and 0 <= y + b < im.height and px[x + a, y + b][3] > 200
                   for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                to[x, y] = colour
    return out


# --- The season clock ---
# The top is the day the ranger landed: 3 days of winter are left, then spring (GameClock.WINTER_LEFT).
YEAR, SEASON, WINTER_LEFT = 60, 15, 3
# (the owner: green spring, red summer, yellow autumn, blue winter)
SEASONS = {'spring': (142, 200, 104), 'summer': (222, 92, 74), 'autumn': (246, 202, 90), 'winter': (112, 172, 226)}


def season_at(turn):
    day = (turn * YEAR - WINTER_LEFT) % YEAR
    return list(SEASONS)[int(day // SEASON)]


def icons(d, at, name):
    x, y = at
    if name == 'spring':  # a blossom
        for a, b in ((0, -2), (2, 0), (0, 2), (-2, 0)):
            d.rectangle((x + a - 1, y + b - 1, x + a, y + b), fill=(250, 176, 200, 255))
        d.rectangle((x - 1, y - 1, x, y), fill=(250, 226, 110, 255))
    elif name == 'summer':  # the sun
        for a, b in ((0, -4), (0, 3), (-4, 0), (3, 0), (-3, -3), (2, -3), (-3, 2), (2, 2)):
            d.point((x + a, y + b), fill=(255, 210, 96, 255))
        d.rectangle((x - 2, y - 2, x + 1, y + 1), fill=(255, 210, 96, 255))
        d.rectangle((x - 1, y - 1, x, y), fill=(255, 244, 190, 255))
    elif name == 'autumn':  # a leaf
        d.polygon([(x - 3, y + 2), (x - 2, y - 2), (x + 3, y - 3), (x + 2, y + 1)], fill=(196, 92, 40, 255))
        d.line((x - 4, y + 3, x + 2, y - 2), fill=(110, 40, 26, 255))
    else:  # a snowflake
        c = (255, 255, 255, 255)
        d.line((x - 3, y, x + 3, y), fill=c)
        d.line((x, y - 3, x, y + 3), fill=c)
        for a in (-2, 2):
            for b in (-2, 2):
                d.point((x + a, y + b), fill=c)


def dial():
    """The year as a ring of four seasons, its middle open: the day's sky is drawn behind it
    (scripts/ui/season_clock.gd: RING and HOLE are the same there)."""
    size, middle, radius, hole = 85, 42, 41, 25
    im, d = canvas(size, size)
    px = im.load()
    for y in range(size):
        for x in range(size):
            dx, dy = x - middle, y - middle
            far = math.hypot(dx, dy)
            if far > radius or far < hole:
                continue
            turn = (math.atan2(dx, -dy) / math.tau) % 1.0
            c = SEASONS[season_at(turn)]
            by = 1.0 if far < 36 else 0.86  # a darker ring at the edge
            if far > 38.8:
                c, by = (92, 62, 44), (1.3 if dx + dy < 0 else 1.0)  # the wooden rim
            elif far < hole + 1.6:
                c, by = (92, 62, 44), (1.0 if dx + dy < 0 else 1.3)
            px[x, y] = shade(c, by)
    for i, name in enumerate(SEASONS):
        a = (WINTER_LEFT + SEASON * i) / YEAR * math.tau  # a thin line between two seasons
        for r in range(27, 39):
            px[round(middle + math.sin(a) * r), round(middle - math.cos(a) * r)] = (92, 62, 44, 255)
        mid = a + SEASON / 2 / YEAR * math.tau
        icons(d, (round(middle + math.sin(mid) * 32.5), round(middle - math.cos(mid) * 32.5)), name)
    outline(im).save(os.path.join(CLOCK, 'dial.png'))


def sun_and_moon():
    im, d = canvas(15, 15)
    d.ellipse((2, 2, 12, 12), fill=(255, 214, 92, 255))
    d.ellipse((3, 3, 9, 9), fill=(255, 238, 158, 255))
    outline(im, (150, 92, 36, 255)).save(os.path.join(CLOCK, 'sun.png'))
    im, d = canvas(15, 15)
    d.ellipse((2, 2, 12, 12), fill=(236, 232, 210, 255))
    d.ellipse((6, 1, 14, 9), fill=(0, 0, 0, 0))
    im.save(os.path.join(CLOCK, 'moon.png'))


def coin():
    """The coin beside the funding and over a building with money waiting: gold, with a wave on it."""
    im, d = canvas(20, 20)
    d.ellipse((1, 1, 18, 18), fill=(206, 146, 44, 255))
    d.ellipse((2, 2, 17, 17), fill=(250, 206, 88, 255))
    d.ellipse((4, 4, 15, 15), fill=(232, 176, 62, 255))
    d.arc((2, 2, 17, 17), 170, 280, fill=(255, 240, 176, 255))
    for x, y in ((5, 9), (6, 8), (7, 7), (8, 7), (9, 8), (10, 9), (11, 9), (12, 8), (13, 7), (14, 7),
                 (5, 13), (6, 12), (7, 11), (8, 11), (9, 12), (10, 13), (11, 13), (12, 12), (13, 11), (14, 11)):
        d.point((x, y), fill=(255, 246, 200, 255))
        d.point((x, y + 1), fill=(160, 100, 34, 255))
    outline(im).save(os.path.join(CLOCK, '..', 'coin.png'))


def star():
    im, d = canvas(19, 19)
    points = []
    for i in range(10):
        r = 8.6 if i % 2 == 0 else 3.8
        points.append((9 + math.sin(i * math.pi / 5) * r, 9.6 - math.cos(i * math.pi / 5) * r))
    d.polygon(points, fill=(255, 210, 84, 255))
    d.polygon([(9, 3), (7, 8), (9, 9)], fill=(255, 246, 200, 255))
    outline(im).save(os.path.join(CLOCK, 'star.png'))


# --- The party ---
W, H = 448, 132  # seven tiles of rope between two poles


def rope_y(x):
    t = (x - 20) / (W - 40)
    return 22 + 34 * (1 - (2 * t - 1) ** 2) * (0.75 + 0.25 * math.cos(t * math.tau * 2))


def poles():
    im, d = canvas(W, H)
    for x in (16, W - 22):
        d.rectangle((x, 12, x + 6, H - 3), fill=WOOD)
        d.line((x, 12, x, H - 3), fill=WOOD_LIGHT)
        d.line((x + 6, 12, x + 6, H - 3), fill=WOOD_DARK)
        d.ellipse((x - 2, 5, x + 8, 15), fill=FLAGS[1])
        d.point((x + 1, 8), fill=(255, 246, 200, 255))
        for y in (30, 54, 90):
            d.line((x + 1, y, x + 5, y), fill=WOOD_DARK)
        d.polygon([(x - 5, H - 2), (x + 11, H - 2), (x + 7, H - 9), (x - 1, H - 9)], fill=(196, 172, 128, 255))
    for x in range(20, W - 18):
        y = rope_y(x)
        d.rectangle((x, y, x, y + 1), fill=(214, 190, 140, 255) if x % 6 < 4 else (160, 128, 84, 255))
    outline(im).save(os.path.join(PARTY, 'poles.png'))


def flags():
    im, d = canvas(W, H)
    n = 0
    for x in range(34, W - 40, 22):
        y = rope_y(x + 7) + 2
        c = FLAGS[n % len(FLAGS)]
        d.polygon([(x, y), (x + 14, y), (x + 7, y + 17)], fill=c)
        d.polygon([(x + 9, y), (x + 14, y), (x + 7, y + 17)], fill=shade(c, 0.82))
        d.line((x, y, x + 14, y), fill=shade(c, 1.12))
        n += 1
    outline(im).save(os.path.join(PARTY, 'flags.png'))


def jar(d, x, y, lit, glass=(176, 214, 218, 255)):
    d.line((x + 6, y - 8, x + 6, y), fill=(110, 92, 70, 255))
    d.rectangle((x + 2, y, x + 10, y + 3), fill=(126, 130, 138, 255))
    d.rectangle((x, y + 4, x + 12, y + 18), fill=GLOW if lit else glass)
    d.rectangle((x + 1, y + 5, x + 2, y + 15), fill=(255, 250, 226, 255) if lit else (232, 246, 246, 255))
    if lit:
        d.rectangle((x + 5, y + 9, x + 7, y + 16), fill=(255, 250, 226, 255))
    else:
        d.rectangle((x + 5, y + 12, x + 7, y + 17), fill=(244, 236, 214, 255))
    d.line((x + 12, y + 5, x + 12, y + 18), fill=(222, 150, 66, 255) if lit else (118, 164, 172, 255))


def jars():
    """Lanterns made from the bottles the ranger picked up: unlit by day, lit at night."""
    for lit in (False, True):
        im, d = canvas(W, H)
        for i, x in enumerate(range(48, W - 60, 48)):
            jar(d, x, round(rope_y(x + 6)) + 8, lit, [(176, 214, 218, 255), (150, 206, 170, 255), (206, 196, 224, 255)][i % 3])
        outline(im).save(os.path.join(PARTY, 'jars_lit.png' if lit else 'jars.png'))


def table(laid):
    im, d = canvas(192, 92)
    top, cloth = 26, (238, 232, 214, 255)
    for x in (14, 170):
        d.rectangle((x, 52, x + 7, 88), fill=WOOD_DARK)
    d.rectangle((6, top, 185, top + 22), fill=WOOD_LIGHT)
    for y in (top + 7, top + 15):
        d.line((6, y, 185, y), fill=WOOD)
    d.rectangle((6, top + 23, 185, top + 32), fill=WOOD)
    d.line((6, top + 32, 185, top + 32), fill=WOOD_DARK)
    if laid:
        d.rectangle((6, top, 185, top + 23), fill=cloth)
        d.polygon([(6, top + 24), (185, top + 24)] + [(185 - i * 179 / 12, top + (38 if i % 2 else 33)) for i in range(13)], fill=shade(cloth, 0.88))
        for x in range(12, 184, 16):
            d.rectangle((x, top + 25, x + 5, top + 29), fill=FLAGS[2])
        for i, x in enumerate((20, 40, 60)):  # fish cakes, in leaves
            d.ellipse((x, top + 6, x + 17, top + 17), fill=(86, 146, 78, 255))
            d.ellipse((x + 3, top + 4, x + 14, top + 13), fill=(222, 160, 84, 255))
            d.line((x + 5, top + 6, x + 9, top + 5), fill=(246, 204, 134, 255))
        d.rectangle((92, top - 12, 112, top + 14), fill=(196, 226, 232, 255))  # a jug of lemonade
        d.rectangle((92, top - 4, 112, top + 14), fill=(250, 226, 110, 255))
        d.rectangle((94, top - 10, 96, top + 10), fill=(255, 255, 255, 255))
        d.arc((108, top - 6, 120, top + 8), -90, 90, fill=(150, 190, 200, 255), width=2)
        for x in (122, 132):
            d.rectangle((x, top + 4, x + 6, top + 13), fill=(92, 178, 190, 255))
        d.rectangle((148, top - 6, 176, top + 14), fill=(150, 98, 60, 255))  # a cake with a star
        d.rectangle((148, top - 6, 176, top + 1), fill=(252, 244, 232, 255))
        for x in (151, 158, 165, 172):
            d.rectangle((x, top + 1, x + 2, top + 5), fill=(252, 244, 232, 255))
        d.polygon([(162, top - 18), (165, top - 12), (171, top - 12), (166, top - 8), (168, top - 2), (162, top - 6), (156, top - 2), (158, top - 8), (153, top - 12), (159, top - 12)], fill=(255, 210, 84, 255))
    outline(im).save(os.path.join(PARTY, 'table_laid.png' if laid else 'table.png'))


def bench():
    im, d = canvas(112, 40)
    d.rectangle((6, 10, 105, 19), fill=WOOD_LIGHT)
    d.line((6, 14, 105, 14), fill=WOOD)
    d.rectangle((6, 20, 105, 24), fill=WOOD_DARK)
    for x in (12, 92):
        d.rectangle((x, 24, x + 7, 37), fill=WOOD_DARK)
    d.rectangle((40, 6, 66, 11), fill=FLAGS[0])  # somebody's cushion
    d.line((41, 6, 65, 6), fill=shade(FLAGS[0], 1.2))
    outline(im).save(os.path.join(PARTY, 'bench.png'))


def sheet():
    """Something tall under a sheet. Nobody will say what."""
    im, d = canvas(80, 100)
    cloth = (214, 220, 226, 255)
    d.polygon([(40, 6), (52, 14), (58, 40), (66, 70), (74, 94), (62, 90), (52, 96), (40, 91), (28, 96), (18, 90), (6, 94), (14, 70), (22, 40), (28, 14)], fill=cloth)
    for a, b in (((44, 14), (50, 90)), ((34, 16), (24, 90)), ((40, 30), (38, 88)), ((54, 44), (64, 88))):
        d.line((a, b), fill=shade(cloth, 0.82), width=2)
    d.polygon([(30, 16), (38, 9), (34, 40), (24, 70)], fill=shade(cloth, 1.12))
    d.line((20, 58, 60, 56), fill=(196, 150, 84, 255), width=2)  # tied with string
    d.polygon([(40, 57), (32, 50), (32, 64)], fill=(224, 98, 84, 255))
    d.polygon([(40, 57), (48, 50), (48, 63)], fill=(224, 98, 84, 255))
    outline(im).save(os.path.join(PARTY, 'sheet.png'))


def lantern(name, w, h):
    """The lantern for the ranger's rowboat (on its hook), and big, for the story scene."""
    im, d = canvas(w, h)
    k = w / 20.0
    r = lambda *a: tuple(round(v * k) for v in a)
    brass = (196, 142, 62, 255)
    d.arc(r(6, 0, 13, 8), 180, 360, fill=brass, width=max(1, round(k)))
    d.polygon([r(4, 9), r(7, 5), r(12, 5), r(15, 9)], fill=brass)
    d.rectangle(r(4, 9, 15, 20), fill=GLOW)
    d.rectangle(r(8, 12, 11, 19), fill=(255, 250, 226, 255))
    for x in (4, 15):
        d.line(r(x, 9, x, 20), fill=shade(brass, 0.75), width=max(1, round(k)))
    d.line(r(9.5, 9, 9.5, 11), fill=shade(brass, 0.75), width=max(1, round(k / 2)))
    d.rectangle(r(3, 21, 16, 23), fill=shade(brass, 0.85))
    outline(im).save(os.path.join(PARTY, name))


def mail_boat():
    """A small blue and white launch, seen from the side, with a mail sack and an envelope on her flag."""
    im, d = canvas(92, 64)
    hull, white, red = (52, 104, 150, 255), (240, 236, 222, 255), (206, 72, 60, 255)
    d.polygon([(4, 38), (88, 34), (80, 54), (72, 58), (14, 58), (7, 52)], fill=hull)
    d.polygon([(9, 54), (78, 54), (72, 58), (14, 58)], fill=red)
    d.line((4, 38, 88, 34), fill=white, width=3)
    d.line((8, 44, 82, 41), fill=shade(hull, 1.3))
    d.rectangle((40, 16, 66, 36), fill=white)  # the wheelhouse
    d.rectangle((38, 12, 69, 16), fill=hull)
    d.line((38, 12, 69, 12), fill=shade(hull, 1.35))
    for x in (44, 55):
        d.rectangle((x, 20, x + 7, 28), fill=(140, 200, 220, 255))
        d.line((x, 20, x + 3, 20), fill=(224, 244, 248, 255))
    d.ellipse((14, 24, 34, 40), fill=(190, 158, 108, 255))  # sacks of post
    d.ellipse((24, 26, 40, 40), fill=(170, 138, 92, 255))
    d.line((20, 25, 28, 24), fill=(120, 90, 56, 255), width=2)
    d.line((8, 38, 8, 8), fill=WOOD_DARK, width=2)
    d.rectangle((10, 6, 28, 18), fill=white)  # the flag: an envelope
    d.line((10, 6, 19, 13), fill=red)
    d.line((28, 6, 19, 13), fill=red)
    outline(im).save(os.path.join(ROOT, 'boats', 'mail_boat.png'))


for folder in (CLOCK, PARTY):
    os.makedirs(folder, exist_ok=True)
dial(); star(); sun_and_moon(); coin(); poles(); flags(); jars(); table(False); table(True); bench(); sheet(); mail_boat()
lantern('boat_lantern.png', 20, 26)
lantern('big_lantern.png', 80, 104)
