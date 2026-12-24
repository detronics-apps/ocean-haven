"""The buildings, drawn by hand pixel by pixel like the people, the animals and the trees (the owner:
the painted ones didn't fit): one pixel = one game pixel, an even one-pixel line in a very dark shade
of each part's own colour, flat tones, light from the top left, seen mostly from the front with a
little of the top showing, colours no brighter than the island's own ground.

    python tools/draw_buildings.py <folder>     -> one PNG per building

A step back shows at a third of its size (BACK); a step up almost whole.
"""
import math
import os
import sys

from PIL import Image, ImageDraw

BACK = .36
WOOD = [(158, 112, 76), (128, 88, 62), (96, 66, 50)]
STONE = [(152, 152, 148), (124, 124, 124), (96, 98, 104)]
STRAW = [(186, 158, 102), (166, 136, 80), (140, 110, 66), (118, 90, 56)]
CREAM = [(208, 204, 190), (184, 180, 170), (150, 148, 146)]
RED = [(178, 88, 72), (150, 68, 60), (118, 52, 52), (96, 44, 46)]
SLATE = [(118, 142, 150), (92, 116, 128), (70, 92, 106), (56, 76, 90)]
METAL = [(168, 176, 176), (142, 150, 154), (112, 120, 128), (92, 100, 110)]
TILE = [(178, 122, 86), (152, 98, 70), (120, 76, 58), (98, 62, 50)]
GREEN = [(108, 144, 104), (82, 116, 86), (60, 88, 70)]
CANVAS = [(206, 158, 98), (180, 130, 78), (144, 98, 62)]
BRICK = [(168, 112, 88), (142, 90, 74), (110, 68, 60)]
SAND = [(204, 186, 140), (180, 158, 114), (150, 128, 92)]
GLASS = [(170, 202, 206), (98, 152, 170), (74, 120, 142)]
BOARD = (212, 204, 182)
GAP = (44, 38, 48)
GOLD = (222, 184, 98)
BINS = {'blue': [(92, 132, 170), (68, 102, 142), (50, 76, 110)], 'green': [(104, 148, 96), (76, 116, 78), (56, 86, 62)],
        'yellow': [(206, 172, 90), (174, 140, 70), (134, 104, 56)], 'red': [(178, 88, 72), (146, 66, 60), (110, 50, 50)]}


def dark(c):
    return tuple(round(v * .24 + k) for v, k in zip(c[:3], (6, 4, 8))) + (255,)


def lined(im):
    px, out = im.load(), im.copy()
    to = out.load()
    for y in range(im.height):
        for x in range(im.width):
            if px[x, y][3]:
                continue
            near = [px[x + a, y + b] for a, b in ((1, 0), (-1, 0), (0, 1), (0, -1))
                    if 0 <= x + a < im.width and 0 <= y + b < im.height and px[x + a, y + b][3]]
            if near:
                to[x, y] = dark(min(near, key=sum))
    return out


class Pic:
    """A picture built up part by part, each with its own line round it."""

    def __init__(self, w, h):
        self.im = Image.new('RGBA', (w, h), (0, 0, 0, 0))

    def part(self, draw, line=True):
        layer = Image.new('RGBA', self.im.size, (0, 0, 0, 0))
        draw(ImageDraw.Draw(layer), layer.load())
        self.im.alpha_composite(lined(layer) if line else layer)


def line_of(a, b):
    n = max(abs(round(b[0] - a[0])), abs(round(b[1] - a[1])), 1)
    return [(round(a[0] + (b[0] - a[0]) * i / n), round(a[1] + (b[1] - a[1]) * i / n)) for i in range(n + 1)]


def mix(a, b, t):
    return (a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t)


def over(px, colour, points):
    """Colours only what's already drawn."""
    for x, y in points:
        try:
            if x >= 0 and y >= 0 and px[x, y][3]:
                px[x, y] = tuple(colour[:3]) + (255,)
        except IndexError:
            pass


# --- The pieces buildings are made of ---

def wall(p, x0, y0, x1, y1, tones, kind='boards', foot=0, posts=True):
    """A front wall; `foot` rows of stone along the bottom."""
    def draw(d, px):
        d.rectangle((x0, y0, x1, y1), fill=tones[1])
        if kind == 'boards':
            for y in range(y0 + 4, y1 - foot, 4):
                d.line((x0, y, x1, y), fill=tones[2])
        elif kind == 'planks':
            for x in range(x0 + 5, x1, 5):
                d.line((x, y0, x, y1), fill=tones[2])
        elif kind == 'bricks':
            for r, y in enumerate(range(y0, y1 - foot, 4)):
                d.line((x0, y + 3, x1, y + 3), fill=tones[2])
                for x in range(x0 + (2 if r % 2 else 5), x1, 7):
                    d.line((x, y, x, y + 2), fill=tones[2])
                    d.point((x + 2, y), fill=tones[0])
        elif kind == 'plain':
            d.line((x0, y0, x0, y1), fill=tones[0])
            d.line((x1, y0, x1, y1), fill=tones[2])
        if foot:
            d.rectangle((x0, y1 - foot + 1, x1, y1), fill=STONE[1])
            d.line((x0, y1 - foot + 1, x1, y1 - foot + 1), fill=STONE[0])
            d.line((x0, y1, x1, y1), fill=STONE[2])
            for i, x in enumerate(range(x0 + 3, x1 - 4, 9)):
                d.line((x, y1 - foot + 3 + i % 2, x + 3, y1 - foot + 3 + i % 2), fill=STONE[0])
        if posts:
            for x in (x0, x1 - 2):
                d.rectangle((x, y0, x + 2, y1 - foot), fill=WOOD[0])
                d.line((x + 2, y0, x + 2, y1 - foot), fill=WOOD[2])
        d.rectangle((x0, y0, x1, y0 + 2), fill=tones[2])  # the roof's shadow
    p.part(draw)


def window(p, x, y, w=8, h=8, sill=WOOD, cross=False):
    def draw(d, px):
        d.rectangle((x, y, x + w - 1, y + h - 1), fill=dark(sill[1]))
        d.rectangle((x + 1, y + 1, x + w - 2, y + h - 2), fill=GLASS[1])
        d.line((x + 1, y + h - 2, x + w - 2, y + h - 2), fill=GLASS[2])
        d.line((x + 1, y + 1, x + 3, y + 1), fill=GLASS[0])
        d.point((x + 1, y + 2), fill=GLASS[0])
        if cross:
            d.line((x + w // 2, y + 1, x + w // 2, y + h - 2), fill=dark(sill[1]))
        d.line((x, y + h, x + w - 1, y + h), fill=sill[0])
    p.part(draw, False)


def door(p, x, y0, y1, w=11, tones=((146, 100, 68), (118, 78, 56), (90, 60, 48)), step=True):
    def draw(d, px):
        d.rectangle((x, y0, x + w - 1, y1), fill=dark(tones[1]))
        d.rectangle((x + 1, y0 + 1, x + w - 2, y1), fill=tones[1])
        d.line((x + 1, y0 + 1, x + 1, y1), fill=tones[0])
        d.line((x + w // 2, y0 + 2, x + w // 2, y1), fill=tones[2])
        d.rectangle((x + w - 4, (y0 + y1) // 2, x + w - 4, (y0 + y1) // 2 + 1), fill=GOLD)
    p.part(draw, False)
    if step:
        def draw_step(d, px):
            d.rectangle((x - 1, y1, x + w, y1), fill=STONE[0])
            d.rectangle((x - 1, y1 + 1, x + w, y1 + 3), fill=STONE[1])
        p.part(draw_step)


def hip_roof(p, x0, x1, eave, deep, high, inset, tones, kind, out=3, edge=2):
    """A roof sloping to all four sides over the wall x0..x1: `eave` its front edge's height on the
    picture, `deep` how far back the building goes, `high` how far the ridge is above the eaves."""
    front = [(x0 - out, eave), (x1 + out, eave)]
    back = [(x0 - out + 1, eave - (deep + 2 * out) * BACK), (x1 + out - 1, eave - (deep + 2 * out) * BACK)]
    ridge_y = eave - (deep / 2 + out) * BACK - high
    ridge = [(x0 + inset, ridge_y), (x1 - inset, ridge_y)]
    t = tones if len(tones) > 3 else list(tones) + [tones[2]]

    def draw(d, px):
        r = lambda pts: [(round(a), round(b)) for a, b in pts]
        d.polygon(r([ridge[0], back[0], front[0]]), fill=t[0])
        d.polygon(r([ridge[1], back[1], front[1]]), fill=t[3])
        d.polygon(r([front[0], front[1], ridge[1], ridge[0]]), fill=t[1])
        d.rectangle((round(front[0][0]), eave, round(front[1][0]), eave + edge), fill=t[2])
        if kind in ('thatch', 'tiles'):
            rows = (.34, .68) if kind == 'thatch' else (.25, .5, .75)
            for k in rows:
                a, b = mix(ridge[0], front[0], k), mix(ridge[1], front[1], k)
                for x, y in line_of(a, b):
                    y += 1 if kind == 'thatch' and x % 5 in (1, 2, 3) else 0
                    over(px, t[2], [(x, y)])
                    over(px, t[0], [(x, y + 1)])
                over(px, t[1], line_of(a, mix(ridge[0], back[0], k)))
                over(px, t[2], line_of(b, mix(ridge[1], back[1], k)))
            if kind == 'tiles':
                for i, k in enumerate((0, .25, .5, .75)):
                    a, b = mix(ridge[0], front[0], k), mix(ridge[1], front[1], k)
                    for x in range(round(a[0]) + (2 if i % 2 else 5), round(b[0]) - 1, 6):
                        over(px, t[2], [(x, round(a[1]) + 2), (x, round(a[1]) + 3)])
            else:
                for i, (fx, fy) in enumerate(((.3, .15), (.6, .2), (.2, .5), (.45, .5), (.75, .48), (.12, .82), (.36, .85), (.6, .84), (.86, .82))):
                    x = round(front[0][0] + (front[1][0] - front[0][0]) * fx)
                    y = round(ridge_y + (eave - ridge_y) * fy)
                    over(px, t[2], [(x, y), (x, y + 1)])
                for x in range(round(front[0][0]), round(front[1][0]) + 1, 5):
                    px[x, eave + edge] = (0, 0, 0, 0)
        elif kind == 'metal':
            n = max(4, round((front[1][0] - front[0][0]) / 7))
            for i in range(1, n):
                a, b = mix(front[0], front[1], i / n), mix(ridge[0], ridge[1], i / n)
                over(px, t[2], line_of(a, b))
                over(px, t[0], [(x + 1, y) for x, y in line_of(a, b)])
        over(px, t[0], line_of(*ridge))
        over(px, t[3], line_of(ridge[1], front[1]))
    p.part(draw)


def gable(p, cx, base, half, high, tones, face, deep=0):
    """The pointed front of a roof built out over a door: its two slopes run back `deep`."""
    top, up = base - high, round(deep * BACK)

    def slopes(d, px):
        d.polygon([(cx, top - up), (cx - half - 3, base - up + 2), (cx - half - 3, base + 2), (cx, top)], fill=tones[0])
        d.polygon([(cx, top - up), (cx + half + 3, base - up + 2), (cx + half + 3, base + 2), (cx, top)], fill=tones[2])
    p.part(slopes)

    def front(d, px):
        d.polygon([(cx, top - 1), (cx - half - 3, base + 2), (cx + half + 3, base + 2)], fill=tones[1])
        over(px, tones[0], line_of((cx, top - 1), (cx - half - 3, base + 2)))
        d.polygon([(cx, top + 4), (cx - half + 1, base + 2), (cx + half - 1, base + 2)], fill=face[1])
        for y in range(top + 8, base + 2, 3):
            over(px, face[2], [(x, y) for x in range(cx - half + 1 + base + 2 - y, cx + half - base - 2 + y)])
    p.part(front)


def sign(p, x, y, w, h, picture):
    def draw(d, px):
        d.rectangle((x, y, x + w - 1, y + h - 1), fill=WOOD[1])
        d.rectangle((x + 1, y + 1, x + w - 2, y + h - 2), fill=BOARD)
        picture(d, x + w // 2, y + h // 2)
    p.part(draw)


def stamp(d, cx, cy, rows, tones):
    """A tiny picture for a sign, a letter a tone."""
    for j, row in enumerate(rows):
        for i, c in enumerate(row):
            if c in tones:
                d.point((cx - len(rows[0]) // 2 + i, cy - len(rows) // 2 + j), fill=tones[c])


def turtle_mark(d, cx, cy):
    stamp(d, cx, cy, ('....ooo........',
                      '..oOoooOo...ss.',
                      '.ooOoooOoo.ssks',
                      'oOOOOOOOOOosss.',
                      'dddddddddddss..',
                      '.sssdddsss.....',
                      '.ss.....ss.....'), {'o': GREEN[0], 'O': GREEN[2], 'd': GREEN[2], 's': (150, 158, 96), 'k': GAP})


def dolphin_mark(d, cx, cy):
    d.arc((cx - 6, cy - 2, cx + 6, cy + 8), 190, 340, fill=SLATE[1], width=3)
    d.polygon([(cx - 1, cy - 2), (cx + 1, cy - 4), (cx + 2, cy - 1)], fill=SLATE[2])
    d.polygon([(cx - 6, cy + 1), (cx - 8, cy + 3), (cx - 4, cy + 3)], fill=SLATE[2])
    d.point((cx + 4, cy), fill=dark(SLATE[2]))


def arrows_mark(d, cx, cy):
    """Two arrows chasing each other round."""
    stamp(d, cx, cy, ('...####..#.',
                      '.###..####.',
                      '##.....###.',
                      '#.....####.',
                      '...........',
                      '.####.....#',
                      '.###.....##',
                      '.####..###.',
                      '.#..####...'), {'#': GREEN[1]})


def crate(p, x, y, w=10, h=9, top=3):
    def draw(d, px):
        d.rectangle((x, y - top, x + w - 1, y - 1), fill=WOOD[0])
        d.rectangle((x, y, x + w - 1, y + h - 1), fill=WOOD[1])
        d.line((x, y + 2, x + w - 1, y + 2), fill=WOOD[2])
        d.line((x, y + h - 3, x + w - 1, y + h - 3), fill=WOOD[2])
        for q in (x, x + w - 1):
            d.line((q, y, q, y + h - 1), fill=WOOD[0])
    p.part(draw)


def bin_box(p, x, y, colour, w=9, h=12):
    t = BINS[colour]

    def draw(d, px):
        d.rectangle((x, y - 3, x + w - 1, y - 1), fill=t[0])
        d.rectangle((x + 2, y - 2, x + w - 3, y - 2), fill=GAP)
        d.rectangle((x, y, x + w - 1, y + h - 1), fill=t[1])
        d.line((x + w - 1, y, x + w - 1, y + h - 1), fill=t[2])
        d.line((x, y + h - 1, x + w - 1, y + h - 1), fill=t[2])
        d.rectangle((x + 3, y + 4, x + w - 4, y + 7), fill=BOARD)
    p.part(draw)


def rail_fence(p, x0, x1, y, high, posts, tones=WOOD):
    def rails(d, px):
        for k in (.3, .72):
            q = round(y - high * k)
            d.rectangle((x0, q - 1, x1, q + 1), fill=tones[1])
            d.line((x0, q - 1, x1, q - 1), fill=tones[0])
    p.part(rails)
    for i in range(posts):
        x = round(x0 + (x1 - x0 - 3) * i / (posts - 1))

        def post(d, px):
            d.rectangle((x, y - high, x + 3, y), fill=tones[1])
            d.line((x, y - high, x, y), fill=tones[0])
            d.line((x + 3, y - high + 1, x + 3, y), fill=tones[2])
            d.rectangle((x, y - high, x + 3, y - high + 1), fill=tones[0])
        p.part(post)


# --- The Starting Island ---

def tent():
    p = Pic(38, 42)

    def pole(d, px):
        d.rectangle((18, 3, 18, 12), fill=WOOD[1])
        d.polygon([(19, 3), (26, 5), (19, 8)], fill=BINS['blue'][0])
    p.part(pole)

    def back(d, px):  # the roof running back
        d.polygon([(18, 7), (3, 31), (3, 36), (18, 12)], fill=CANVAS[0])
        d.polygon([(18, 7), (34, 31), (34, 36), (18, 12)], fill=CANVAS[2])
    p.part(back)

    def front(d, px):
        d.polygon([(18, 11), (4, 38), (33, 38)], fill=CANVAS[1])
        d.polygon([(18, 11), (4, 38), (11, 38)], fill=CANVAS[0])
        over(px, CANVAS[2], line_of((18, 12), (28, 38)))
        d.line((4, 38, 33, 38), fill=CANVAS[2])
    p.part(front)

    def way_in(d, px):
        d.polygon([(18, 18), (12, 37), (25, 37)], fill=GAP)
        d.polygon([(18, 18), (10, 37), (13, 37)], fill=CANVAS[2])   # the flaps, folded back
        d.polygon([(18, 18), (27, 37), (24, 37)], fill=CANVAS[2])
        over(px, CANVAS[0], line_of((18, 18), (10, 37)))
    p.part(way_in, False)
    for x in (1, 34):
        def peg(d, px):
            d.rectangle((x, 34, x + 1, 39), fill=WOOD[0])
        p.part(peg)
    return p.im


def house(level=1):
    p = Pic(74, 74)
    foot = 68
    x0, x1 = 14, 56
    top = foot - 22
    if level == 3:  # a room built on at the side
        wall(p, x1 - 2, foot - 16, x1 + 9, foot, WOOD, foot=6)
        window(p, x1 + 2, foot - 13, 6, 6)

        def lean(d, px):
            d.polygon([(x1 - 3, foot - 24), (x1 + 3, foot - 26), (x1 + 12, foot - 17), (x1 - 3, foot - 17)], fill=STRAW[1])
            d.rectangle((x1 - 3, foot - 17, x1 + 12, foot - 15), fill=STRAW[2])
        p.part(lean)
    wall(p, x0, top, x1, foot, WOOD, foot=7)
    window(p, x0 + 6, foot - 17)
    window(p, x1 - 13, foot - 17)
    door(p, 30, foot - 18, foot)

    if level > 1:  # firewood by the wall
        def logs(d, px):
            for i, (x, y) in enumerate(((9, foot - 3), (14, foot - 3), (11, foot - 7))):
                d.ellipse((x, y, x + 4, y + 4), fill=WOOD[2])
                d.ellipse((x + 1, y + 1, x + 3, y + 3), fill=(196, 158, 112))
        p.part(logs)

    def chimney(d, px):
        x, y = x1 - 11, top - (30 if level < 3 else 26)
        d.rectangle((x, y, x + 5, top - 12), fill=STONE[1])
        d.line((x, y, x, top - 12), fill=STONE[0])
        d.line((x + 5, y, x + 5, top - 12), fill=STONE[2])
        d.rectangle((x - 1, y - 2, x + 6, y + 1), fill=STONE[0])
        d.line((x + 1, y - 2, x + 4, y - 2), fill=GAP)
    p.part(chimney)
    hip_roof(p, x0, x1, top, 26, 15, 11, STRAW, 'thatch')
    if level == 2:  # a gable over the door
        gable(p, 35, top - 1, 9, 13, STRAW, WOOD, deep=14)
    if level == 3:  # an upstairs
        up = top - 14
        wall(p, 25, up - 8, 45, up + 2, WOOD, posts=True)
        window(p, 29, up - 5, 6, 6)
        window(p, 36, up - 5, 6, 6)
        hip_roof(p, 25, 45, up - 8, 14, 9, 7, STRAW, 'thatch', out=3)
    return p.im


def recycling(level=1):
    p = Pic(68, 62)
    foot, x0, x1 = 56, 11, 56
    top = foot - 24
    tones, kind = ((GREEN, 'planks'), (BRICK, 'bricks'), (STONE, 'bricks'))[level - 1]
    wall(p, x0, top, x1, foot, tones, kind)

    def way_in(d, px):
        d.rectangle((26, top + 6, 41, foot), fill=dark(WOOD[1]))
        d.rectangle((27, top + 7, 40, foot), fill=GAP)
        d.rectangle((28, foot - 5, 34, foot - 1), fill=(84, 74, 78))   # sacks inside
        d.rectangle((33, foot - 8, 38, foot - 1), fill=(98, 86, 84))
        d.line((26, top + 5, 41, top + 5), fill=WOOD[0])
    p.part(way_in, False)
    if level > 1:
        window(p, 15, top + 6, 8, 7, cross=True)
        window(p, 45, top + 6, 8, 7, cross=True)
    hip_roof(p, x0, x1, top, 28, 11, 8, (METAL, METAL, TILE)[level - 1], 'tiles' if level == 3 else 'metal')
    sign(p, 25, top - 14, 18, 13, arrows_mark)
    bins = (('blue', 4), ('green', 14), ('yellow', 50)) if level == 1 else (('blue', 4), ('green', 14), ('yellow', 45), ('red', 55))
    for colour, x in bins:
        bin_box(p, x, foot - 9, colour)
    return p.im


def turtle_area(level=1):
    p = Pic(68, 72)
    left, right, back, front = 5, 62, 30, 67
    rail_fence(p, left, right, back, 13, 5)
    for x in (left, right - 3):  # the sides, seen end on: posts going back
        def side(d, px):
            d.rectangle((x + 1, back - 6, x + 2, front - 8), fill=WOOD[1])
            d.line((x + 1, back - 6, x + 1, front - 8), fill=WOOD[0])
        p.part(side)
        for y in (back + 12, back + 24):
            def post(d, px):
                d.rectangle((x, y - 11, x + 3, y), fill=WOOD[1])
                d.line((x, y - 11, x, y), fill=WOOD[0])
                d.rectangle((x, y - 11, x + 3, y - 10), fill=WOOD[0])
            p.part(post)

    def mound(cx, cy, rx, ry):
        def draw(d, px):
            d.ellipse((cx - rx, cy - ry + 1, cx + rx, cy + ry + 1), fill=SAND[2])
            d.ellipse((cx - rx, cy - ry, cx + rx, cy + ry - 1), fill=SAND[1])
            d.ellipse((cx - rx + 3, cy - ry + 1, cx + rx - 5, cy + ry - 5), fill=SAND[0])
            for i, (a, b) in enumerate(((-.5, .1), (-.1, .35), (.3, .1), (.55, .4), (-.3, .6), (.1, -.2))):
                over(px, SAND[2], [(round(cx + rx * a), round(cy + ry * b)), (round(cx + rx * a) + 1, round(cy + ry * b))])
        p.part(draw)
    mound(30 if level > 1 else 34, 46, 13, 8)
    if level == 3:
        mound(17, 52, 6, 4)
    if level > 1:  # a palm-leaf shade
        def leg(d, px):
            d.rectangle((50, 36, 51, 54), fill=WOOD[1])
            d.line((50, 36, 50, 54), fill=WOOD[0])
        p.part(leg)

        def leaves(d, px):
            d.polygon([(51, 27), (41, 37), (61, 37)], fill=GREEN[1])
            d.polygon([(51, 27), (41, 37), (47, 37)], fill=GREEN[0])
            for x in range(42, 61, 3):
                d.rectangle((x, 38, x + 1, 39), fill=GREEN[1])
            over(px, GREEN[2], line_of((51, 29), (55, 37)))
        p.part(leaves)
    if level == 3:  # a water trough
        def trough(d, px):
            d.rectangle((9, 34, 22, 36), fill=WOOD[0])
            d.rectangle((10, 35, 21, 36), fill=GLASS[1])
            d.rectangle((9, 37, 22, 40), fill=WOOD[1])
        p.part(trough)
    rail_fence(p, left, right, front, 13, 5)
    sign(p, 23, 5, 22, 13, turtle_mark)
    return p.im


def dolphin_area():
    p = Pic(68, 70)
    for x in (9, 55):  # the back posts
        def post(d, px):
            d.rectangle((x, 20, x + 2, 46), fill=WOOD[2])
        p.part(post)
    rail_fence(p, 9, 57, 46, 11, 5)

    def deck(d, px):  # the deck: its top, and its front edge on short legs
        d.rectangle((4, 46, 63, 57), fill=WOOD[0])
        for y in (49, 53):
            d.line((4, y, 63, y), fill=WOOD[1])
        for i, x in enumerate((16, 31, 47, 23, 40, 55)):
            d.line((x, 47 + 4 * (i // 3), x, 48 + 4 * (i // 3)), fill=WOOD[1])
        d.rectangle((4, 58, 63, 62), fill=WOOD[1])
        d.line((4, 62, 63, 62), fill=WOOD[2])
        for x in range(14, 63, 10):
            d.line((x, 58, x, 62), fill=WOOD[2])
    p.part(deck)
    for x in (6, 57):
        def leg(d, px):
            d.rectangle((x, 63, x + 3, 66), fill=WOOD[2])
        p.part(leg)

    def bench(d, px):
        d.rectangle((14, 43, 29, 45), fill=WOOD[0])
        d.rectangle((14, 46, 29, 47), fill=WOOD[2])
        d.rectangle((16, 48, 17, 51), fill=WOOD[2])
        d.rectangle((26, 48, 27, 51), fill=WOOD[2])
    p.part(bench)

    def scope(d, px):  # the big binoculars everybody wants a turn on
        d.rectangle((44, 42, 45, 54), fill=METAL[2])
        d.line((44, 42, 44, 54), fill=METAL[1])
        d.rectangle((41, 54, 48, 55), fill=METAL[2])
        d.rectangle((39, 35, 50, 41), fill=SLATE[1])
        d.line((39, 35, 50, 35), fill=SLATE[0])
        d.rectangle((40, 37, 43, 40), fill=GLASS[0])
        d.rectangle((46, 37, 49, 40), fill=GLASS[0])
    p.part(scope)
    for x in (4, 60):  # the front posts
        def post(d, px):
            d.rectangle((x, 20, x + 3, 57), fill=WOOD[1])
            d.line((x, 20, x, 57), fill=WOOD[0])
        p.part(post)
    hip_roof(p, 5, 62, 21, 24, 7, 9, STRAW, 'thatch', out=2)
    sign(p, 22, 15, 24, 13, dolphin_mark)
    return p.im


def rescue_station():
    p = Pic(104, 84)
    foot = 78
    # The main building: white, a red band, a flat roof whose top shows.
    x0, x1, top = 6, 71, 48

    def roof(d, px):
        d.rectangle((x0 - 1, top - 14, x1 + 1, top - 4), fill=RED[0])
        d.rectangle((x0 + 2, top - 11, x1 - 2, top - 5), fill=METAL[1])
        d.line((x0 + 2, top - 11, x1 - 2, top - 11), fill=METAL[2])
        d.rectangle((x0 - 1, top - 4, x1 + 1, top + 1), fill=RED[1])
        d.line((x0 - 1, top + 1, x1 + 1, top + 1), fill=RED[2])
    wall(p, x0, top, x1, foot, CREAM, 'plain', posts=False)

    def band(d, px):
        d.rectangle((x0, foot - 6, x1, foot), fill=RED[1])
        d.line((x0, foot - 6, x1, foot - 6), fill=RED[0])
        d.line((x0, foot, x1, foot), fill=RED[2])
    p.part(band, False)
    p.part(roof)

    def dish(d, px):  # a dish on the roof
        d.rectangle((17, 33, 18, 40), fill=METAL[2])
        d.ellipse((11, 25, 22, 34), fill=METAL[1])
        d.ellipse((12, 26, 20, 32), fill=METAL[0])
        d.line((16, 29, 21, 25), fill=METAL[3])
    p.part(dish)
    window(p, 11, top + 7, 9, 9, RED)
    window(p, 58, top + 7, 9, 9, RED)

    def ring(d, px):  # the lifebuoy
        d.ellipse((24, top + 6, 34, top + 16), fill=RED[0])
        for box in ((28, top + 6, 30, top + 8), (28, top + 14, 30, top + 16), (24, top + 10, 26, top + 12), (32, top + 10, 34, top + 12)):
            d.rectangle(box, fill=CREAM[0])
        d.ellipse((27, top + 9, 31, top + 13), fill=CREAM[2])
    p.part(ring)
    door(p, 41, foot - 20, foot, 12, RED)

    # The lookout tower.
    a, b, t = 72, 95, 27
    wall(p, a, t, b, foot, CREAM, 'plain', posts=False)

    def tower_band(d, px):
        d.rectangle((a, foot - 6, b, foot), fill=RED[1])
        d.line((a, foot - 6, b, foot - 6), fill=RED[0])
        d.rectangle((a, 46, b, 48), fill=CREAM[2])
    p.part(tower_band, False)

    def slip(d, px):  # the boat door: half open, a boat's nose inside
        d.rectangle((a + 4, foot - 21, b - 4, foot), fill=dark(METAL[2]))
        d.rectangle((a + 5, foot - 20, b - 5, foot), fill=GAP)
        for y in range(foot - 20, foot - 11, 3):
            d.rectangle((a + 5, y, b - 5, y + 1), fill=METAL[1])
        d.polygon([(a + 8, foot - 6), (b - 8, foot - 6), (b - 10, foot), (a + 10, foot)], fill=BINS['yellow'][1])
        d.line((a + 8, foot - 6, b - 8, foot - 6), fill=BINS['yellow'][0])
    p.part(slip, False)

    def gallery(d, px):
        d.rectangle((a - 3, 40, b + 3, 43), fill=METAL[1])
        d.line((a - 3, 40, b + 3, 40), fill=METAL[0])
        d.line((a - 3, 43, b + 3, 43), fill=METAL[2])
    p.part(gallery)

    def lookout(d, px):
        d.rectangle((a + 1, 26, b - 1, 39), fill=dark(RED[1]))
        d.rectangle((a + 2, 28, b - 2, 37), fill=GLASS[1])
        d.rectangle((a + 2, 35, b - 2, 37), fill=GLASS[2])
        for x in (a + 8, a + 15):
            d.rectangle((x, 28, x, 37), fill=dark(RED[1]))
        for x in (a + 2, a + 9, a + 16):
            d.line((x, 30, x + 2, 28), fill=GLASS[0])
    p.part(lookout, False)
    hip_roof(p, a, b, 26, 20, 7, 7, RED, 'plain', out=3)

    def mast(d, px):
        d.rectangle((83, 2, 84, 13), fill=METAL[1])
        d.rectangle((79, 5, 88, 5), fill=METAL[1])
        d.rectangle((81, 9, 86, 9), fill=METAL[1])
        d.rectangle((83, 1, 84, 2), fill=RED[0])
    p.part(mast)
    return p.im


def box_depot():
    p = Pic(72, 56)
    foot, x0, x1, top = 50, 6, 47, 24

    def inside(d, px):
        d.rectangle((x0, top, x1, foot), fill=SLATE[2])
        d.rectangle((x0 + 4, top, x1 - 4, foot), fill=GAP)
    p.part(inside)
    for x, y in ((12, foot - 8), (22, foot - 8), (32, foot - 8), (17, foot - 18), (27, foot - 18)):
        crate(p, x, y, 9, 8, 2)
    for x in (x0, x1 - 4):
        def post(d, px):
            d.rectangle((x, top, x + 4, foot), fill=SLATE[1])
            d.line((x, top, x, foot), fill=SLATE[0])
        p.part(post)
    hip_roof(p, x0, x1, top, 24, 9, 7, SLATE, 'metal')

    def crate_mark(d, cx, cy):
        d.rectangle((cx - 4, cy - 2, cx + 4, cy + 3), fill=WOOD[1])
        d.line((cx - 4, cy, cx + 4, cy), fill=WOOD[2])
        d.line((cx - 4, cy - 2, cx + 4, cy - 2), fill=WOOD[0])
    sign(p, 18, top - 12, 18, 12, crate_mark)
    crate(p, 53, foot - 9, 13, 10, 4)
    crate(p, 55, foot - 21, 10, 8, 3)
    return p.im


def field_camp():
    p = Pic(68, 50)

    def back(d, px):
        d.polygon([(21, 6), (4, 37), (4, 42), (21, 11)], fill=GREEN[0])
        d.polygon([(21, 6), (39, 37), (39, 42), (21, 11)], fill=GREEN[2])
    p.part(back)

    def front(d, px):
        d.polygon([(21, 10), (5, 44), (38, 44)], fill=GREEN[1])
        d.polygon([(21, 10), (5, 44), (13, 44)], fill=GREEN[0])
        d.line((5, 44, 38, 44), fill=GREEN[2])
    p.part(front)

    def way_in(d, px):
        d.polygon([(21, 20), (14, 44), (29, 44)], fill=GAP)
        d.polygon([(21, 20), (14, 44), (17, 44)], fill=GREEN[0])
        d.polygon([(21, 20), (29, 44), (26, 44)], fill=GREEN[2])
        d.rectangle((19, 41, 24, 43), fill=CANVAS[1])  # a bedroll
    p.part(way_in, False)

    def pole(d, px):
        d.rectangle((20, 2, 21, 9), fill=WOOD[1])
    p.part(pole)
    for x in (45, 61):
        def leg(d, px):
            d.rectangle((x, 34, x + 1, 44), fill=WOOD[2])
        p.part(leg)

    def table(d, px):
        d.rectangle((43, 27, 64, 32), fill=WOOD[0])
        d.rectangle((43, 33, 64, 34), fill=WOOD[1])
        d.polygon([(46, 28), (54, 28), (53, 31), (45, 31)], fill=BOARD)    # her notes
        d.line((47, 29, 51, 29), fill=GLASS[2])
        d.line((47, 30, 50, 30), fill=GLASS[2])
    p.part(table)

    def lamp(d, px):
        d.rectangle((58, 21, 62, 22), fill=METAL[2])
        d.rectangle((58, 23, 62, 27), fill=GOLD)
        d.rectangle((58, 28, 62, 29), fill=METAL[2])
    p.part(lamp)
    return p.im


def lighthouse():
    p = Pic(40, 88)

    def rock(d, px):
        d.ellipse((4, 74, 35, 85), fill=STONE[1])
        d.ellipse((5, 74, 31, 81), fill=STONE[0])
        for x, y in ((9, 81), (16, 83), (25, 82), (30, 79)):
            over(px, STONE[2], [(x, y), (x + 1, y), (x + 2, y)])
    p.part(rock)
    half = lambda y: 7 + 4 * (y - 28) / 52

    def tower(d, px):
        for y in range(28, 80):
            r = half(y)
            band = ((y - 28) // 11) % 2
            t = RED if band else CREAM
            a, b = round(19.5 - r), round(19.5 + r)
            curve = 1 if (y - 28) % 11 == 0 else 0  # (the bands bend round it)
            d.line((a, y, b, y), fill=t[1])
            d.line((a, y, a + 3, y), fill=t[0])
            d.line((b - 3, y, b, y), fill=t[2])
            if curve and y > 28:
                for x in range(a + 4, b - 3):
                    px[x, y] = tuple((CREAM if band else RED)[1]) + (255,)
    p.part(tower)
    door(p, 15, 66, 79, 10, WOOD, step=False)
    window(p, 17, 50, 6, 7, RED)

    def gallery(d, px):
        d.rectangle((8, 24, 31, 28), fill=METAL[2])
        d.line((8, 24, 31, 24), fill=METAL[0])
        d.line((8, 25, 31, 25), fill=METAL[1])
    p.part(gallery)

    def light(d, px):
        d.rectangle((12, 12, 27, 23), fill=dark(RED[1]))
        d.rectangle((13, 13, 26, 22), fill=(214, 184, 110))
        d.rectangle((16, 14, 23, 21), fill=(232, 210, 142))
        for x in (17, 22):
            d.line((x, 13, x, 22), fill=dark(RED[1]))
    p.part(light, False)

    def rail(d, px):
        for x in range(8, 32, 4):
            d.line((x, 20, x, 24), fill=dark(METAL[2]))
        d.line((8, 20, 31, 20), fill=dark(METAL[2]))
    p.part(rail, False)

    def dome(d, px):
        d.pieslice((10, 4, 29, 20), 180, 360, fill=RED[1])
        d.pieslice((10, 4, 22, 20), 180, 270, fill=RED[0])
        d.rectangle((10, 12, 29, 13), fill=RED[2])
        d.rectangle((19, 1, 20, 4), fill=METAL[1])
    p.part(dome)
    return p.im


HOME = {'tent': tent, 'house': house, 'house_2': lambda: house(2), 'house_3': lambda: house(3),
        'recycling_centre': recycling, 'recycling_centre_2': lambda: recycling(2), 'recycling_centre_3': lambda: recycling(3),
        'turtle_protection_area': turtle_area, 'turtle_protection_area_2': lambda: turtle_area(2),
        'turtle_protection_area_3': lambda: turtle_area(3), 'dolphin_viewing_area': dolphin_area,
        'marine_rescue_station': rescue_station, 'box_return_depot': box_depot, 'field_camp': field_camp, 'lighthouse': lighthouse}


if __name__ == '__main__':
    for name, draw in HOME.items():
        draw().save(os.path.join(sys.argv[1], name + '.png'))
