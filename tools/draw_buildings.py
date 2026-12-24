"""The buildings, drawn by hand pixel by pixel like the people, the animals and the trees (the owner:
the painted ones didn't fit): one pixel = one game pixel, an even one-pixel line in a very dark shade
of each part's own colour, flat tones, light from the top left, seen mostly from the front with a
little of the top showing, colours no brighter than the island's own ground.

    python tools/draw_buildings.py             -> assets/buildings/... (then godot --import)
    python tools/draw_buildings.py <folder>    -> one plain PNG per building, to look at

A step back shows at a third of its size (BACK); a step up almost whole. Saved at twice the size (the
game draws every building at half: BuildingData.picture_scale), each with its foot where BOXES says.
What glows after dark (<picture>_lit.png) and a door shut for the night (_shut.png) are made here too,
from Pic.glow and Pic.shutter.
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
TEAL = [(112, 156, 148), (86, 130, 126), (62, 100, 102), (48, 80, 86)]
WATER = [(122, 168, 178), (78, 126, 144), (60, 102, 122)]
KELP = [(130, 146, 78), (96, 116, 62), (68, 86, 54)]
MUD = [(132, 106, 84), (106, 84, 68), (80, 62, 54)]
PINK = [(222, 150, 142), (196, 116, 116), (152, 86, 92)]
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

    def __init__(self, w, h, mid=None):
        self.im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
        self.mid = mid          # the column that stands in the middle of its tiles (None: the drawing's)
        self.panes = []         # what glows after dark: (left, top, right, bottom, colours)
        self.shutter = None     # a doorway shut at night: (left, top, right, bottom)

    def glow(self, x0, y0, x1, y1, colours=None):
        self.panes.append((x0, y0, x1, y1, [c[:3] for c in colours or GLASS]))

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


def window(p, x, y, w=8, h=8, sill=WOOD, cross=False, lit=True):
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
    if lit:
        p.glow(x, y, x + w - 1, y + h - 1)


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
    p.glow(10, 18, 27, 37, [GAP])
    for x in (1, 34):
        def peg(d, px):
            d.rectangle((x, 34, x + 1, 39), fill=WOOD[0])
        p.part(peg)
    return p


def house(level=1):
    p = Pic(74, 74, mid=35)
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
    return p


def recycling(level=1):
    p = Pic(68, 62, mid=34)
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
    p.shutter = (27, top + 7, 40, foot)
    if level > 1:
        window(p, 15, top + 6, 8, 7, cross=True, lit=False)
        window(p, 45, top + 6, 8, 7, cross=True, lit=False)
    hip_roof(p, x0, x1, top, 28, 11, 8, (METAL, METAL, TILE)[level - 1], 'tiles' if level == 3 else 'metal')
    sign(p, 25, top - 14, 18, 13, arrows_mark)
    bins = (('blue', 4), ('green', 14), ('yellow', 50)) if level == 1 else (('blue', 4), ('green', 14), ('yellow', 45), ('red', 55))
    for colour, x in bins:
        bin_box(p, x, foot - 9, colour)
    return p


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
    return p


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
    return p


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
    p.glow(a + 1, 27, b - 1, 38)
    hip_roof(p, a, b, 26, 20, 7, 7, RED, 'plain', out=3)

    def mast(d, px):
        d.rectangle((83, 2, 84, 13), fill=METAL[1])
        d.rectangle((79, 5, 88, 5), fill=METAL[1])
        d.rectangle((81, 9, 86, 9), fill=METAL[1])
        d.rectangle((83, 1, 84, 2), fill=RED[0])
    p.part(mast)
    return p


def box_depot():
    p = Pic(72, 56)
    foot, x0, x1, top = 50, 6, 47, 24
    p.shutter = (x0 + 5, top + 3, x1 - 5, foot)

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
    return p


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
    p.glow(14, 20, 29, 44, [GAP])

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
    return p


def lighthouse(out=False):
    """`out`: its lamp's broken (Bram's, until the ranger mends it)."""
    p = Pic(40, 88)

    def footing(d, px):  # a round stone footing, standing flat on the ground
        d.rectangle((4, 77, 35, 83), fill=STONE[1])
        d.line((6, 84, 33, 84), fill=STONE[2])
        d.rectangle((4, 77, 7, 83), fill=STONE[0])
        d.rectangle((32, 77, 35, 83), fill=STONE[2])
        for x in (11, 19, 27):
            d.line((x, 80, x, 81), fill=STONE[2])
        for x in (15, 23, 31):
            d.line((x, 82, x, 83), fill=STONE[2])
        d.line((4, 82, 35, 82), fill=STONE[2])
        d.ellipse((4, 73, 35, 80), fill=STONE[0])  # its top
    p.part(footing)
    half = lambda y: 7 + 4 * (y - 28) / 52

    def tower(d, px):
        for y in range(28, 78):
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
    door(p, 15, 63, 77, 10, WOOD, step=False)
    window(p, 17, 49, 6, 7, RED, lit=out)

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
    if not out:
        p.glow(13, 13, 26, 22, [(214, 184, 110), (232, 210, 142)])
    else:
        def dead(d, px):  # dark, cracked, a board across
            d.rectangle((13, 13, 26, 22), fill=(74, 82, 92))
            for x in (17, 22):
                d.line((x, 13, x, 22), fill=dark(RED[1]))
            d.line([(19, 13), (20, 16), (18, 18), (20, 21)], fill=(168, 176, 180))
            d.line([(24, 15), (26, 18)], fill=(168, 176, 180))
            d.point([(14, 14), (15, 14), (14, 15)], fill=(120, 130, 138))
        p.part(dead, False)

        def board(d, px):
            d.polygon([(11, 20), (27, 14), (28, 16), (12, 22)], fill=WOOD[0])
            d.line((12, 22, 28, 16), fill=WOOD[2])
        p.part(board)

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
    return p


# --- The Kelp Forest ---

def kelp_mark(d, cx, cy):
    """A stem of kelp, a leaf to each side in turn."""
    stamp(d, cx, cy, ('.....k.....',
                      '.....kLLLl.',
                      '.....klll..',
                      '.LLLlk.....',
                      '..lllkLLLLl',
                      '.....kllll.',
                      'LLLLlk.....',
                      '.llllkLLLl.',
                      '.....klll..',
                      '.....k.....'), {'k': KELP[2], 'l': KELP[1], 'L': KELP[0]})


def otter_mark(d, cx, cy):
    """An otter's face: small ears, a pale muzzle, whiskers."""
    stamp(d, cx, cy, ('..oo.....oo..',
                      '..ooooooooo..',
                      '.ooooooooooo.',
                      '.ookoooookoo.',
                      '.oooopkpoooo.',
                      'w.oppkkkppo.w',
                      '.wopppkpppow.',
                      '..opppppppo..',
                      '...ppppppp...'), {'o': (124, 86, 62), 'p': (206, 180, 146), 'k': GAP, 'w': (124, 86, 62)})


def lemon_mark(d, cx, cy):
    y = BINS['yellow']
    stamp(d, cx, cy, ('.....gg.',
                      '..yyyg..',
                      '.yYYyyy.',
                      'yYYyyyyo',
                      '.yyyyyo.',
                      '..yyoo..'), {'y': y[0], 'Y': (232, 208, 128), 'o': y[1], 'g': GREEN[1]})


def frond(d, x, foot, high, lean=1, tones=KELP):
    """One strand of kelp, swaying."""
    for i in range(high):
        q = x + round(math.sin(i / 3.2 + x) * 1.2 * lean)
        d.point((q, foot - i), fill=tones[1])
        if i % 4 == 2:
            d.line((q + 1, foot - i, q + 2, foot - i - 1), fill=tones[0])
        if i % 4 == 0 and i:
            d.line((q - 1, foot - i, q - 2, foot - i - 1), fill=tones[2])


def kelp_platform():
    p = Pic(108, 88, mid=53)
    foot, x0, x1, deck = 82, 5, 101, 54

    def under(d, px):  # between its legs
        d.rectangle((x0 + 3, deck + 14, x1 - 3, foot - 3), fill=dark(WOOD[2]))
    p.part(under)
    for x in (x0 + 1, 34, 67, x1 - 5):
        def leg(d, px):
            d.rectangle((x, deck + 12, x + 4, foot), fill=WOOD[1])
            d.line((x, deck + 12, x, foot), fill=WOOD[0])
            d.line((x + 4, deck + 12, x + 4, foot), fill=WOOD[2])
        p.part(leg)

    def top(d, px):  # the deck: its top, and its front edge
        d.rectangle((x0, deck - 2, x1, deck + 9), fill=WOOD[0])
        for y in (deck + 2, deck + 6):
            d.line((x0, y, x1, y), fill=WOOD[1])
        for i, x in enumerate(range(x0 + 12, x1, 13)):
            d.line((x, deck - 1 + 4 * (i % 3), x, deck + 1 + 4 * (i % 3)), fill=WOOD[1])
        d.rectangle((x0, deck + 10, x1, deck + 14), fill=WOOD[1])
        d.line((x0, deck + 14, x1, deck + 14), fill=WOOD[2])
        for x in range(x0 + 10, x1, 12):
            d.line((x, deck + 10, x, deck + 14), fill=WOOD[2])
    p.part(top)
    # The cabin.
    a, b, t = 10, 58, 34
    wall(p, a, t, b, deck + 3, CREAM, 'plain', posts=False)

    def band(d, px):
        d.rectangle((a, deck - 1, b, deck + 3), fill=TEAL[1])
        d.line((a, deck - 1, b, deck - 1), fill=TEAL[0])
        d.line((a, deck + 3, b, deck + 3), fill=TEAL[2])
    p.part(band, False)
    window(p, 15, t + 6, 9, 9, TEAL)
    window(p, 28, t + 6, 9, 9, TEAL)
    door(p, 43, deck - 14, deck + 3, 10, TEAL, step=False)
    hip_roof(p, a, b, t, 20, 8, 8, TEAL, 'metal')

    def flag(d, px):
        d.rectangle((24, 10, 24, 23), fill=METAL[1])
        d.polygon([(25, 10), (33, 13), (25, 16)], fill=KELP[0])
    p.part(flag)
    # The crane and its little submarine.
    y = BINS['yellow']

    def crane(d, px):
        d.rectangle((70, 18, 73, deck + 3), fill=y[1])
        d.line((70, 18, 70, deck + 3), fill=y[0])
        d.line((73, 18, 73, deck + 3), fill=y[2])
        d.rectangle((67, 14, 95, 17), fill=y[1])
        d.line((67, 14, 95, 14), fill=y[0])
        for i in range(8):
            d.point((74 + i, 25 - i), fill=y[2])
            d.point((74 + i, 26 - i), fill=y[1])
        d.rectangle((67, deck + 1, 76, deck + 4), fill=METAL[2])
    p.part(crane)

    def rope(d, px):
        d.line((89, 18, 89, 29), fill=dark(METAL[2]))
    p.part(rope, False)

    def sub(d, px):
        d.rounded_rectangle((79, 33, 99, 45), 5, fill=y[1])
        d.line((83, 33, 94, 33), fill=y[0])
        d.line((82, 34, 85, 34), fill=y[0])
        d.line((84, 45, 95, 45), fill=y[2])
        d.rectangle((86, 29, 92, 32), fill=y[1])
        d.line((86, 29, 92, 29), fill=y[0])
        d.rectangle((97, 36, 99, 42), fill=y[2])
        d.rectangle((83, 47, 95, 48), fill=METAL[2])
        d.ellipse((81, 35, 90, 43), fill=dark(y[1]))
        d.ellipse((82, 36, 89, 42), fill=GLASS[1])
        d.line((84, 37, 85, 37), fill=GLASS[0])
        d.point((83, 38), fill=GLASS[0])
    p.part(sub)

    def ladder(d, px):
        for x in (54, 61):
            d.rectangle((x, deck + 6, x + 1, foot), fill=METAL[1])
        for q in range(deck + 9, foot, 4):
            d.line((56, q, 60, q), fill=METAL[0])
    p.part(ladder)
    return p


def kelp_centre():
    p = Pic(72, 76, mid=35)
    foot, x0, x1, top = 70, 6, 64, 40
    wall(p, x0, top, x1, foot, SLATE, 'plain', posts=False)

    def base(d, px):
        d.rectangle((x0, foot - 4, x1, foot), fill=STONE[1])
        d.line((x0, foot - 4, x1, foot - 4), fill=STONE[0])
        d.line((x0, foot, x1, foot), fill=STONE[2])
    p.part(base, False)

    def tank(d, px):  # the big window into the kelp
        d.rectangle((10, top + 5, 43, foot - 6), fill=dark(SLATE[2]))
        d.rectangle((11, top + 6, 42, foot - 7), fill=WATER[1])
        d.rectangle((11, foot - 11, 42, foot - 7), fill=WATER[2])
        d.line((11, top + 6, 42, top + 6), fill=WATER[0])
        for x, h in ((15, 15), (20, 11), (25, 16), (36, 14), (40, 10)):
            frond(d, x, foot - 7, h, .8)
        orange = (206, 128, 72)
        d.rectangle((29, top + 11, 32, top + 12), fill=orange)
        d.point([(33, top + 10), (33, top + 13), (30, top + 10)], fill=orange)
        d.point((29, top + 11), fill=GAP)
        d.line((13, top + 9, 15, top + 7), fill=(206, 224, 222))
        d.line((13, top + 11, 17, top + 7), fill=(206, 224, 222))
        d.line((10, foot - 5, 43, foot - 5), fill=SLATE[0])
    p.part(tank, False)
    p.glow(11, top + 6, 42, foot - 7, WATER)
    door(p, 48, foot - 18, foot, 12, TEAL)

    def roof(d, px):  # flat, its top showing
        d.rectangle((x0 - 2, top - 15, x1 + 2, top - 4), fill=TEAL[0])
        d.rectangle((x0 + 1, top - 12, x1 - 1, top - 5), fill=METAL[1])
        d.line((x0 + 1, top - 12, x1 - 1, top - 12), fill=METAL[2])
        d.rectangle((x0 - 2, top - 4, x1 + 2, top + 1), fill=TEAL[1])
        d.line((x0 - 2, top + 1, x1 + 2, top + 1), fill=TEAL[2])
    p.part(roof)
    for x in (29, 41):
        def leg(d, px):
            d.rectangle((x, 24, x + 1, 31), fill=METAL[2])
        p.part(leg)
    sign(p, 25, 11, 21, 14, kelp_mark)
    return p


def otter_habitat():
    p = Pic(72, 76)
    left, right, back, front = 5, 66, 33, 71

    def shore(d, px):  # sand running down into a pool
        d.rectangle((left + 2, back - 3, right - 2, front - 2), fill=SAND[1])
        for x, y in ((12, 33), (25, 32), (40, 34), (57, 33), (61, 40), (9, 41)):
            d.line((x, y, x + 1, y), fill=SAND[2])
        d.polygon([(left + 2, front - 2), (left + 2, 50), (13, 44), (24, 42), (38, 43), (50, 41), (59, 45), (right - 2, 51), (right - 2, front - 2)], fill=WATER[0])
        d.polygon([(left + 2, front - 2), (left + 2, 53), (14, 47), (25, 45), (38, 46), (50, 44), (58, 48), (right - 2, 54), (right - 2, front - 2)], fill=WATER[1])
        for x, y in ((14, 53), (46, 50), (54, 57), (27, 60)):
            d.line((x, y, x + 4, y), fill=WATER[0])
    p.part(shore)
    rail_fence(p, left, right, back, 12, 5)
    for x in (left, right - 3):
        for y in (back + 13, back + 25):
            def post(d, px):
                d.rectangle((x, y - 11, x + 3, y), fill=WOOD[1])
                d.line((x, y - 11, x, y), fill=WOOD[0])
                d.rectangle((x, y - 11, x + 3, y - 10), fill=WOOD[0])
            p.part(post)

    def rock(x, y, w, h):
        def draw(d, px):
            d.rounded_rectangle((x, y, x + w, y + h), 4, fill=STONE[1])
            d.rounded_rectangle((x + 1, y, x + w - 2, y + h // 2), 3, fill=STONE[0])
            d.line((x + 4, y + h, x + w - 3, y + h), fill=STONE[2])
            d.line((x + w // 2, y + h - 3, x + w // 2 + 2, y + h - 2), fill=STONE[2])
        p.part(draw)
    rock(16, 42, 16, 9)     # flat, warm rocks to haul out on
    rock(40, 48, 12, 7)

    def weed(d, px):
        for x, h in ((35, 7), (57, 9), (12, 8)):
            frond(d, x, 62, h, 1)
    p.part(weed, False)
    rail_fence(p, left, right, front, 12, 5)
    sign(p, 26, 5, 20, 14, otter_mark)
    return p


def kelp_site():
    """Out on the water: a marker buoy, a line of floats, and the young kelp growing up to it."""
    p = Pic(40, 42, mid=19)

    def shade(d, px):  # the bed under the water
        for box in ((3, 26, 35, 36), (6, 24, 32, 38)):
            d.ellipse(box, fill=WATER[2])
    p.part(shade, False)

    def kelp(d, px):
        for x, foot, h in ((6, 35, 9), (11, 37, 12), (16, 38, 9), (22, 38, 10), (27, 37, 12), (32, 35, 9)):
            for i in range(h):
                q = x + round(math.sin(i / 2.2 + x) * 1.1)
                d.point((q, foot - i), fill=KELP[2])
                if i % 4 == 1:
                    d.line((q + 1, foot - i, q + 3, foot - i - 1), fill=KELP[0])
                if i % 4 == 3:
                    d.line((q - 1, foot - i, q - 3, foot - i - 1), fill=KELP[1])
    p.part(kelp, False)

    def line(d, px):
        d.line((3, 25, 35, 25), fill=(196, 176, 134))
    p.part(line, False)
    for x in (2, 8, 28, 34):
        def ball(d, px):
            d.rectangle((x, 23, x + 3, 26), fill=CREAM[0])
            d.line((x, 26, x + 3, 26), fill=CREAM[2])
        p.part(ball)
    orange = [(214, 138, 82), (188, 108, 62), (146, 78, 52)]

    def buoy(d, px):
        d.ellipse((12, 21, 26, 31), fill=orange[1])
        d.chord((12, 21, 26, 31), 20, 160, fill=orange[2])
        d.ellipse((13, 21, 22, 26), fill=orange[0])
        d.polygon([(15, 23), (23, 23), (21, 10), (17, 10)], fill=orange[1])
        d.line((15, 23, 17, 10), fill=orange[0])
        d.line((16, 22, 18, 10), fill=orange[0])
        d.rectangle((16, 15, 22, 17), fill=CREAM[0])
    p.part(buoy)

    def lamp(d, px):
        d.rectangle((17, 6, 21, 8), fill=GOLD)
        d.point((17, 6), fill=(244, 220, 150))
    p.part(lamp)
    return p


def refill_stall():
    p = Pic(76, 60, mid=34)
    foot, x0, x1 = 54, 6, 60

    def back(d, px):
        d.rectangle((x0 + 3, 22, x1 - 3, 42), fill=WOOD[2])
        for y in (27, 32, 37):
            d.line((x0 + 3, y, x1 - 3, y), fill=dark(WOOD[1]))
        d.rectangle((13, 31, 53, 32), fill=WOOD[0])  # a shelf of clean cups
        for i, x in enumerate(range(15, 52, 5)):
            d.rectangle((x, 28, x + 2, 30), fill=(BOARD, GLASS[0], CREAM[0])[i % 3])
    p.part(back)
    p.glow(x0 + 3, 25, x1 - 3, 37, [WOOD[2]])
    for x in (x0, x1 - 3):
        def post(d, px):
            d.rectangle((x, 20, x + 3, foot), fill=WOOD[1])
            d.line((x, 20, x, foot), fill=WOOD[0])
        p.part(post)

    def counter(d, px):
        d.rectangle((x0 - 2, 39, x1 + 2, 43), fill=WOOD[0])
        d.line((x0 - 2, 41, x1 + 2, 41), fill=(172, 126, 88))
        d.rectangle((x0, 44, x1, foot), fill=WOOD[1])
        for x in range(x0 + 7, x1, 8):
            d.line((x, 44, x, foot), fill=WOOD[2])
        d.line((x0, 44, x1, 44), fill=WOOD[2])
    p.part(counter)

    def jug(x, colours):
        def draw(d, px):
            d.rectangle((x, 32, x + 6, 41), fill=GLASS[0])
            d.rectangle((x + 1, 35, x + 5, 40), fill=colours[0])
            d.line((x + 1, 35, x + 5, 35), fill=colours[1])
            d.line((x + 5, 36, x + 5, 40), fill=colours[2])
            d.rectangle((x + 1, 30, x + 5, 31), fill=WOOD[0])
            d.rectangle((x + 3, 42, x + 3, 42), fill=METAL[1])
        p.part(draw)
    jug(14, BINS['yellow'])
    jug(27, [(196, 116, 100), (214, 148, 124), (160, 84, 78)])
    jug(40, [(150, 168, 96), (178, 192, 128), (116, 136, 76)])

    def cups(d, px):
        for x in (23, 36, 50):
            d.rectangle((x, 38, x + 1, 40), fill=CREAM[0])
    p.part(cups)
    # The awning: its top sloping back, stripes down the front.
    y = BINS['yellow']
    stripes = [(y[1], CREAM[0]), (y[0], (222, 216, 200)), (y[2], CREAM[1])]

    def awning(d, px):
        n = 8
        for i in range(n):
            a, b = x0 - 4 + (x1 - x0 + 8) * i / n, x0 - 4 + (x1 - x0 + 8) * (i + 1) / n
            c, e = x0 + 4 + (x1 - x0 - 8) * i / n, x0 + 4 + (x1 - x0 - 8) * (i + 1) / n
            d.polygon([(c, 9), (e, 9), (b, 20), (a, 20)], fill=stripes[0][i % 2])
            d.line((round(c), 9, round(e), 9), fill=stripes[1][i % 2])
            d.rectangle((round(a), 21, round(b) - (i < n - 1), 24), fill=stripes[2][i % 2])
            d.point([(round(a), 24), (round(b) - 1, 24)], fill=(0, 0, 0, 0))
    p.part(awning)
    sign(p, 25, 2, 18, 12, lemon_mark)
    crate(p, 63, foot - 8, 10, 9, 3)

    def lemons(d, px):
        for x in (64, 67, 70):
            d.ellipse((x, 42, x + 2, 44), fill=y[0])
    p.part(lemons)
    return p


OLD_WOOD = [(146, 116, 90), (120, 94, 76), (92, 72, 62)]
NEW_WOOD = [(182, 136, 94), (152, 108, 76), (112, 78, 58)]
ROPE = [(206, 186, 144), (160, 140, 106)]


def under_water(p, points, how=.62):
    """What's sunk shows through the water: its own colour, fading into the sea's."""
    px = p.im.load()
    for x, y in points:
        if 0 <= x < p.im.width and 0 <= y < p.im.height and px[x, y][3]:
            c = px[x, y]
            px[x, y] = tuple(round(c[i] * (1 - how) + WATER[2][i] * how) for i in range(3)) + (215,)


def walkway(p, x0, x1, top, bottom, boards, legs):
    """A walkway of boards side by side, seen a little from above: `boards` is for each one its tones, how
    far it has sunk and whether its end's broken (None: gone); `legs` the posts' x and top."""
    for x, y in legs:
        def leg(d, px):
            d.rectangle((x, y, x + 3, bottom + 10), fill=WOOD[1])
            d.line((x, y, x, bottom + 10), fill=WOOD[0])
            d.line((x + 3, y, x + 3, bottom + 10), fill=WOOD[2])
        p.part(leg)
    for n, one in enumerate(boards):
        if not one:
            continue
        tones, down, broken = one
        x, a, b = x0 + n * 6, top + down + (3 if broken else 0), bottom + down

        def board(d, px):
            d.rectangle((x, a, x + 4, b), fill=tones[0])
            d.line((x + 4, a, x + 4, b), fill=tones[1])
            d.line((x + 1, a + 7 + n % 3, x + 1, a + 11 + n % 3), fill=tones[1])
            d.point([(x + 1, a + 2), (x + 1, b - 2)], fill=tones[2])
            if broken:
                d.point([(x, a), (x + 1, a), (x + 3, a), (x + 3, a + 1)], fill=(0, 0, 0, 0))
            d.rectangle((x, b + 1, x + 4, b + 3), fill=tones[1])
            d.line((x, b + 3, x + 4, b + 3), fill=tones[2])
        p.part(board)


def back_posts(p, xs, top, bottom):
    """The posts on a walkway's far side: drawn before its boards, so they stand behind it."""
    for x in xs:
        def post(d, px):
            d.rectangle((x, top, x + 3, bottom), fill=WOOD[1])
            d.line((x, top, x, bottom), fill=WOOD[0])
            d.line((x, top, x + 3, top), fill=NEW_WOOD[0])
        p.part(post)


def old_jetty(mended=False):
    """Nobody's mended it for years: boards gone, one hanging, posts at all angles. Or mended."""
    p = Pic(80, 48)
    if mended:
        back_posts(p, (4, 40, 71), 2, 12)

        def line(d, px):
            for a, b in ((8, 39), (44, 70)):
                for x in range(a, b + 1):
                    px[x, 4 + round(2 * math.sin(math.pi * (x - a) / (b - a)))] = ROPE[0] + (255,)
        p.part(line)
        walkway(p, 5, 76, 8, 32, [(NEW_WOOD if n in (0, 1, 3, 5, 8, 10) else OLD_WOOD, 0, False) for n in range(12)],
                [(4, 16), (24, 16), (46, 16), (68, 16)])
        return p
    gone, half = (0, 1, 5, 10), (3, 8)
    walkway(p, 5, 76, 8, 32, [None if n in gone else ((OLD_WOOD[0], OLD_WOOD[1], OLD_WOOD[2]), (2 if n in half else 0), n in half)
                              for n in range(12)], [(4, 11), (24, 20), (46, 20), (68, 22)])

    def hanging(d, px):  # one end still nailed on
        d.polygon([(36, 22), (40, 23), (37, 38), (33, 37)], fill=OLD_WOOD[1])
        d.line((36, 22, 33, 37), fill=OLD_WOOD[0])
    p.part(hanging)

    def rope(d, px):
        d.rectangle((3, 14, 8, 16), fill=ROPE[0])
        d.line((3, 16, 8, 16), fill=ROPE[1])
    p.part(rope)

    def moss(d, px):
        over(p.im.load(), KELP[1], [(5, 38), (6, 39), (7, 38), (25, 38), (47, 39), (69, 38), (70, 39), (18, 10), (19, 9), (18, 11), (30, 12), (54, 26), (53, 27), (54, 28), (60, 9)])
    p.part(moss, False)
    return p


# --- What the ranger can mend (data/repairs/): broken and mended on the same canvas ---

def well():
    """Over the back of the little pond: two posts, a cross beam with its pulley, and a little roof. The
    bucket (its own picture) hangs from the pulley."""
    p = Pic(56, 66)
    for x in (7, 45):
        def post(d, px):
            d.rectangle((x, 20, x + 3, 61), fill=WOOD[1])
            d.line((x, 20, x, 61), fill=WOOD[0])
            d.line((x + 3, 20, x + 3, 61), fill=WOOD[2])
            d.rectangle((x - 1, 59, x + 4, 62), fill=STONE[1])
            d.line((x - 1, 59, x + 4, 59), fill=STONE[0])
        p.part(post)
    for a, b in (((11, 34), (16, 28)), ((44, 34), (39, 28))):
        def brace(d, px):
            d.line((*a, *b), fill=WOOD[1], width=2)
        p.part(brace)

    def beam(d, px):
        d.rectangle((4, 25, 51, 28), fill=WOOD[1])
        d.line((4, 25, 51, 25), fill=NEW_WOOD[0])
        d.line((4, 28, 51, 28), fill=WOOD[2])
    p.part(beam)

    def pulley(d, px):
        d.ellipse((24, 27, 31, 34), fill=METAL[1])
        d.arc((24, 27, 31, 34), 150, 280, fill=METAL[0])
        d.rectangle((27, 30, 28, 31), fill=dark(METAL[2]))
    p.part(pulley)
    hip_roof(p, 6, 49, 19, 14, 9, 8, STRAW, 'thatch', out=3)
    return p


def bucket():
    p = Pic(14, 14)

    def pail(d, px):
        d.polygon([(2, 5), (11, 5), (10, 12), (3, 12)], fill=NEW_WOOD[1])
        d.line((3, 6, 4, 12), fill=NEW_WOOD[0])
        d.line((10, 6, 9, 12), fill=NEW_WOOD[2])
        d.line((3, 9, 10, 9), fill=METAL[2])
        d.line((2, 5, 11, 5), fill=WATER[0])
    p.part(pail)

    def handle(d, px):
        d.arc((3, 1, 10, 9), 180, 360, fill=METAL[2])
    p.part(handle, False)
    return p


def boardwalk(mended=False):
    """Over the inlet by Rosa's boat, from bank to bank: sunk in the middle, or up again on new posts."""
    p = Pic(80, 54)
    legs = [(4, 14), (24, 14), (50, 14), (71, 14)]
    if mended:
        back_posts(p, (4, 24, 50, 71), 2, 12)
        walkway(p, 5, 76, 8, 32, [(NEW_WOOD if n in (3, 4, 5, 6, 7, 9) else OLD_WOOD, 0, False) for n in range(12)], legs)
        return p
    sunk = [0, 1, 3, 5, 7, 9, 9, 8, 6, None, 2, 0]
    walkway(p, 5, 76, 8, 32, [None if d is None else (OLD_WOOD, d, n == 8) for n, d in enumerate(sunk)], [(4, 8), (71, 8)])
    under_water(p, [(x, y) for x in range(80) for y in range(54)
                    if abs(x - 41) + 2 * ((x * 7 + y * 3) % 5 == 0) < 24 - max(0, 14 - y) * .7], .5)

    def lost(d, px):  # a leaning post
        d.polygon([(60, 6), (63, 5), (66, 22), (63, 22)], fill=OLD_WOOD[1])
        d.line((60, 6, 63, 22), fill=OLD_WOOD[0])
    p.part(lost)

    def moss(d, px):
        over(p.im.load(), KELP[1], [(6, 10), (7, 11), (12, 28), (13, 27), (72, 30), (73, 29), (61, 16), (62, 17), (62, 18)])
    p.part(moss, False)
    return p


def dive_raft(mended=False):
    """Leilani's pontoon by the bright coral: boards on two long floats, a diver's flag (white, blue
    swallowtail). All of it in the water: nothing below 50 (the sand starts at 54)."""
    p = Pic(76, 62)

    def pontoon(points):  # a long float, its light along the top
        def draw(d, px):
            (a, b), (c, e) = points
            for x, y in line_of((a, b), (c, e)):
                near = min(x - a, c - x)
                cut = 2 if near < 1 else 1 if near < 3 else 0
                d.line((x, y + cut, x, y + 6 - cut), fill=METAL[1])
                d.point((x, y + cut), fill=METAL[0])
                d.line((x, y + 5 - cut, x, y + 6 - cut), fill=METAL[2])
        p.part(draw)
    if mended:
        def ripples(d, px):
            d.line((0, 47, 2, 47), fill=WATER[0])
            d.line((73, 46, 75, 46), fill=WATER[0])
        p.part(ripples, False)
        back_posts(p, (5, 26, 47, 68), 9, 20)

        def rope(d, px):
            for a, b in ((9, 25), (30, 46), (51, 67)):
                for x in range(a, b + 1):
                    px[x, 11 + round(2 * math.sin(math.pi * (x - a) / (b - a)))] = ROPE[0] + (255,)
        p.part(rope)

        def pole(d, px):
            d.rectangle((15, 1, 16, 20), fill=WOOD[1])
        p.part(pole)

        def flag(d, px):
            d.rectangle((17, 2, 22, 9), fill=CREAM[0])
            d.polygon([(23, 2), (31, 2), (28, 5), (31, 9), (23, 9)], fill=BINS['blue'][0])
            d.line((23, 9, 30, 9), fill=BINS['blue'][1])
        p.part(flag)
        pontoon(((4, 42), (72, 42)))
        walkway(p, 6, 70, 17, 38, [(NEW_WOOD if n in (1, 2, 5, 6, 9) else OLD_WOOD, 0, False) for n in range(11)], [])
        return p
    pontoon(((3, 9), (27, 12)))  # one float has come off
    under_water(p, [(x, y) for x in range(32) for y in range(12, 22)], .5)
    pontoon(((36, 43), (71, 37)))
    down = [12, 11, 10, None, 7, 6, 5, 4, None, 1, 0]
    walkway(p, 6, 70, 13, 32, [None if d is None else (OLD_WOOD, d, n in (4, 9)) for n, d in enumerate(down)], [])
    under_water(p, [(x, y) for x in range(40) for y in range(22, 62) if x + (y * 5 % 4) < 34], .55)

    def stump(d, px):  # what's left of its flagpole
        d.polygon([(60, 5), (62, 4), (64, 16), (62, 16)], fill=WOOD[1])
    p.part(stump)
    return p


def weather_mast(mended=False, turn=0):
    """Erik's: a pole with a wind vane and four cups that go round (`turn`, 0-3), or blown over."""
    p = Pic(50, 72)
    if mended:
        def ropes(d, px):
            for x in (6, 43):
                d.line((24, 34, x, 66), fill=ROPE[1])
        p.part(ropes, False)
        for x in (4, 41):
            def peg(d, px):
                d.rectangle((x, 64, x + 3, 67), fill=WOOD[1])
            p.part(peg)

        def box(d, px):
            d.rectangle((18, 44, 31, 56), fill=CREAM[0])
            d.line((31, 44, 31, 56), fill=CREAM[2])
            for y in (47, 50, 53):
                d.line((20, y, 29, y), fill=CREAM[2])

        def pole(d, px):
            d.rectangle((23, 14, 26, 67), fill=NEW_WOOD[1])
            d.line((23, 14, 23, 67), fill=NEW_WOOD[0])
            d.line((26, 14, 26, 67), fill=NEW_WOOD[2])
            d.rectangle((20, 66, 29, 68), fill=STONE[1])
        p.part(pole)
        p.part(box)

        def vane(d, px):
            d.rectangle((11, 24, 38, 25), fill=METAL[1])
            d.polygon([(8, 24), (13, 21), (13, 28)], fill=METAL[2])
            d.polygon([(34, 23), (37, 20), (42, 20), (39, 24), (42, 29), (37, 29), (34, 26)], fill=METAL[1])
            d.line((37, 20, 42, 20), fill=METAL[0])
        p.part(vane)

        def arms(d, px):
            for a in range(4):
                x = 24.5 + 11 * math.cos(math.pi / 2 * a + math.pi / 8 * turn)
                y = 12 + 4 * math.sin(math.pi / 2 * a + math.pi / 8 * turn)
                d.line((24.5, 12, x, y), fill=METAL[2])
        p.part(arms)
        for a in sorted(range(4), key=lambda a: math.sin(math.pi / 2 * a + math.pi / 8 * turn)):
            def cup(d, px):
                x = round(24.5 + 11 * math.cos(math.pi / 2 * a + math.pi / 8 * turn))
                y = round(12 + 4 * math.sin(math.pi / 2 * a + math.pi / 8 * turn))
                d.ellipse((x - 2, y - 2, x + 2, y + 2), fill=RED[1])
                d.point([(x - 1, y - 1), (x, y - 1)], fill=RED[0])
            p.part(cup)
        return p

    def stump(d, px):
        d.polygon([(22, 54), (24, 51), (25, 54), (27, 52), (27, 67), (22, 67)], fill=OLD_WOOD[1])
        d.line((22, 54, 22, 67), fill=OLD_WOOD[0])
        d.rectangle((20, 66, 29, 68), fill=STONE[1])
    p.part(stump)

    def pole(d, px):  # down on the ice
        d.polygon([(26, 60), (47, 48), (48, 51), (28, 63)], fill=OLD_WOOD[1])
        d.line((26, 60, 47, 48), fill=OLD_WOOD[0])
    p.part(pole)

    def box(d, px):
        d.polygon([(4, 57), (14, 54), (17, 64), (7, 67)], fill=CREAM[1])
        for k in (.3, .6):
            d.line((*mix((4, 57), (7, 67), k), *mix((14, 54), (17, 64), k)), fill=CREAM[2])
    p.part(box)

    def vane(d, px):
        d.polygon([(38, 59), (41, 56), (46, 57), (43, 60), (45, 65), (40, 64)], fill=METAL[1])
        d.line((41, 56, 46, 57), fill=METAL[0])
    p.part(vane)
    for x, y in ((13, 49), (35, 67)):
        def cup(d, px):
            d.ellipse((x - 2, y - 2, x + 2, y + 2), fill=RED[1])
            d.point((x - 1, y - 1), fill=RED[0])
        p.part(cup)

    def rope(d, px):
        for a, b in (((24, 58), (17, 69)), ((17, 69), (9, 70)), ((30, 64), (33, 70))):
            d.line((*a, *b), fill=ROPE[1])
    p.part(rope, False)
    return p


def hut():
    p = Pic(60, 62)
    foot, x0, x1, top = 56, 13, 46, 34
    wall(p, x0, top, x1, foot, WOOD, 'planks')
    door(p, 24, foot - 17, foot, 11, WOOD, step=False)
    p.shutter = None
    window(p, 38 - 1, foot - 15, 6, 7)

    def float_ball(d, px):  # a net float on a string
        d.line((19, top + 5, 19, top + 9), fill=(196, 176, 134))
        d.ellipse((17, top + 9, 21, top + 13), fill=(206, 128, 72))
        d.point((18, top + 10), fill=(230, 170, 116))
    p.part(float_ball)
    hip_roof(p, x0, x1, top, 24, 15, 14, STRAW, 'thatch', out=5)

    def barrel(d, px):
        d.rectangle((48, foot - 9, 55, foot), fill=WOOD[1])
        d.ellipse((48, foot - 12, 55, foot - 8), fill=WOOD[0])
        d.ellipse((49, foot - 11, 54, foot - 9), fill=WATER[1])
        d.line((48, foot - 6, 55, foot - 6), fill=METAL[2])
        d.line((48, foot - 2, 55, foot - 2), fill=METAL[2])
        d.line((55, foot - 7, 55, foot), fill=WOOD[2])
    p.part(barrel)
    return p


# --- The Mangrove Coast ---

def crab_mark(d, cx, cy):
    stamp(d, cx, cy, ('oo.......oo',
                      'o.o.k.k.o.o',
                      '.oo.o.o.oo.',
                      '..ooooooo..',
                      '..oOOOOOo..',
                      '.o.OOOOO.o.',
                      'o..o...o..o'), {'o': RED[0], 'O': RED[1], 'k': GAP})


def flamingo_mark(d, cx, cy):
    stamp(d, cx, cy, ('..pp.....',
                      '.pkpp....',
                      'k..pp....',
                      '...pp....',
                      '..pp.....',
                      '..ppPPPp.',
                      '..pPPPPPP',
                      '...PPPP..',
                      '....d....',
                      '....d....'), {'p': PINK[0], 'P': PINK[1], 'd': PINK[2], 'k': GAP})


def croc_mark(d, cx, cy):
    stamp(d, cx, cy, ('.........gg...',
                      '..g.g.g.gkgg..',
                      '.gggggggggggG.',
                      'gGGGGGGGGGGGGG',
                      '..GwGwGwGwGwG.',
                      '...ggggggggg..'), {'g': GREEN[1], 'G': GREEN[2], 'w': CREAM[0], 'k': GOLD})


def drop_mark(d, cx, cy):
    """A drop of water over two waves."""
    stamp(d, cx, cy, ('.....b.....',
                      '....bbb....',
                      '...bLbbb...',
                      '...bLbbb...',
                      '....bbb....',
                      '...........',
                      '.ww...ww...',
                      'w..www..www',
                      '...........'), {'b': WATER[1], 'L': WATER[0], 'w': WATER[2]})


def basket_mark(d, cx, cy):
    stamp(d, cx, cy, ('...sss...',
                      '..s...s..',
                      '..s...s..',
                      'SsSsSsSsS',
                      '.sSsSsSs.',
                      '.SsSsSsS.',
                      '..SsSsS..'), {'s': STRAW[0], 'S': STRAW[2]})


def stilts(p, xs, y0, y1, tones=WOOD):
    for x in xs:
        def leg(d, px):
            d.rectangle((x, y0, x + 3, y1), fill=tones[1])
            d.line((x, y0, x, y1), fill=tones[0])
            d.line((x + 3, y0, x + 3, y1), fill=tones[2])
        p.part(leg)


def deck(p, x0, x1, y, deep=5, thick=3, every=9):
    """A plank floor: its top showing `deep` rows, then its front edge."""
    def draw(d, px):
        d.rectangle((x0, y, x1, y + deep - 1), fill=WOOD[0])
        for i, x in enumerate(range(x0 + 6, x1, every)):
            d.line((x, y + i % 2 * 2, x, y + 1 + i % 2 * 2), fill=WOOD[1])
        d.rectangle((x0, y + deep, x1, y + deep + thick - 1), fill=WOOD[1])
        d.line((x0, y + deep + thick - 1, x1, y + deep + thick - 1), fill=WOOD[2])
    p.part(draw)


def eco_lodge():
    p = Pic(76, 66, mid=36)
    x0, x1, top, floor, foot = 10, 58, 30, 47, 61

    def under(d, px):
        d.rectangle((x0 - 1, floor + 7, x1 + 1, foot - 3), fill=dark(WOOD[2]))
    p.part(under)
    stilts(p, (5, 22, 43, 60), floor + 6, foot)
    deck(p, 3, 65, floor)
    wall(p, x0, top, x1, floor + 1, WOOD)
    window(p, 16, top + 5, 9, 8)
    window(p, 44, top + 5, 9, 8)
    door(p, 29, top + 3, floor + 1, 11, step=False)

    def steps(d, px):
        for i, y in enumerate(range(floor + 6, foot, 4)):
            d.rectangle((29 - i, y, 39 + i, y + 1), fill=WOOD[0])
            d.rectangle((29 - i, y + 2, 39 + i, y + 3), fill=WOOD[2])
    p.part(steps)
    for a, b in ((3, 26), (42, 65)):  # the veranda's rail
        def rail(d, px):
            d.rectangle((a, floor - 6, b, floor - 5), fill=WOOD[0])
            for x in range(a, b + 1, 5):
                d.rectangle((x, floor - 4, x, floor + 3), fill=WOOD[1])
        p.part(rail, True)
    hip_roof(p, x0, x1, top, 28, 15, 15, STRAW, 'thatch', out=6)
    sign(p, 26, 7, 15, 15, flamingo_mark)
    return p


def waterworks():
    p = Pic(108, 88, mid=52)
    x0, x1, top, floor, foot = 8, 72, 40, 62, 83

    def under(d, px):
        d.rectangle((x0 + 1, floor + 8, x1 + 2, foot - 4), fill=dark(WOOD[2]))
    p.part(under)
    stilts(p, (5, 28, 51, 74), floor + 7, foot)
    deck(p, 3, 79, floor, 6, 4)
    wall(p, x0, top, x1, floor + 2, BRICK, 'boards')
    window(p, 14, top + 8, 9, 9, WOOD)
    window(p, 28, top + 8, 9, 9, WOOD)
    door(p, 50, top + 4, floor + 2, 12, WOOD, step=False)
    hip_roof(p, x0, x1, top, 28, 13, 11, STRAW, 'thatch', out=4)
    sign(p, 30, 12, 17, 14, drop_mark)

    # The water wheel, its trough and axle.
    cx, cy, rad = 90, 64, 15

    def trough(d, px):
        d.rectangle((75, 42, 97, 45), fill=WOOD[1])
        d.line((75, 42, 97, 42), fill=WATER[0])
        d.line((75, 43, 97, 43), fill=WATER[1])
    p.part(trough)

    def spokes(d, px):
        for i in range(8):
            a = math.pi * i / 4
            d.line((cx, cy, round(cx + (rad - 1) * math.cos(a)), round(cy + (rad - 1) * math.sin(a))), fill=WOOD[1], width=2)
    p.part(spokes)

    def rim(d, px):
        d.ellipse((cx - rad, cy - rad, cx + rad, cy + rad), outline=WOOD[1], width=3)
        d.arc((cx - rad, cy - rad, cx + rad, cy + rad), 180, 300, fill=WOOD[0], width=1)
        d.arc((cx - rad, cy - rad, cx + rad, cy + rad), 10, 110, fill=WOOD[2], width=1)
    p.part(rim)
    for i in range(12):
        def paddle(d, px):
            a = math.pi * (i + .5) / 6
            x, y = round(cx + rad * math.cos(a)), round(cy + rad * math.sin(a))
            d.rectangle((x - 1, y - 1, x + 1, y + 1), fill=WOOD[0])
        p.part(paddle)

    def hub(d, px):
        d.ellipse((cx - 3, cy - 3, cx + 3, cy + 3), fill=METAL[1])
        d.point((cx - 1, cy - 1), fill=METAL[0])
    p.part(hub)

    def splash(d, px):
        d.rectangle((97, 44, 99, 58), fill=WATER[0])
        d.line((98, 45, 98, 58), fill=(196, 216, 216))
        d.rectangle((77, 80, 103, 83), fill=WATER[1])
        for x in (80, 88, 96):
            d.line((x, 80, x + 4, 80), fill=WATER[0])
    p.part(splash, False)
    return p


def water_gate(closed=False):
    """Two posts, a beam, and a plank gate between them: up, or down in the water."""
    p = Pic(36, 40, mid=18)
    a, b, foot = 4, 28, 35
    y = 21 if closed else 8

    def rails(d, px):  # the ropes it hangs on
        for x in (12, 23):
            d.line((x, 6, x, y), fill=(196, 176, 134))
    p.part(rails, False)

    def panel(d, px):
        d.rectangle((a + 4, y, b - 1, y + 12), fill=WOOD[1])
        for q in range(y + 3, y + 12, 4):
            d.line((a + 4, q, b - 1, q), fill=WOOD[2])
        d.line((a + 4, y, b - 1, y), fill=WOOD[0])
        for x in (11, 23):
            d.rectangle((x, y, x + 1, y + 12), fill=METAL[2])
    p.part(panel)
    if closed:
        def lap(d, px):  # the water held back behind it
            for x in (9, 17):
                d.line((x, foot - 1, x + 5, foot - 1), fill=WATER[0])
        p.part(lap, False)
    for x in (a, b):
        def post(d, px):
            d.rectangle((x, 6, x + 4, foot), fill=WOOD[1])
            d.line((x, 6, x, foot), fill=WOOD[0])
            d.line((x + 4, 6, x + 4, foot), fill=WOOD[2])
            d.rectangle((x, foot - 5, x + 4, foot - 3), fill=KELP[1])
        p.part(post)

    def beam(d, px):
        d.rectangle((2, 2, 34, 4), fill=WOOD[0])
        d.rectangle((2, 5, 34, 8), fill=WOOD[1])
        d.line((2, 8, 34, 8), fill=WOOD[2])
    p.part(beam)

    def wheel(d, px):  # the wheel that winds it
        d.ellipse((14, 1, 22, 9), outline=METAL[1], width=2)
        d.point((18, 5), fill=METAL[1])
        d.line((16, 5, 20, 5), fill=METAL[1])
        d.line((18, 3, 18, 7), fill=METAL[1])
    p.part(wheel)
    return p


def crab_habitat():
    p = Pic(38, 38, mid=18)

    def mud(d, px):
        d.rounded_rectangle((4, 9, 32, 31), 3, fill=MUD[1])
        d.line((6, 9, 30, 9), fill=MUD[2])
        for x, y in ((8, 13), (20, 12), (27, 16), (10, 26), (24, 27), (16, 22)):
            d.line((x, y, x + 2, y), fill=MUD[2])
            d.point((x + 1, y - 1), fill=MUD[0])
    p.part(mud)
    for x, y in ((12, 17), (25, 22), (15, 27)):  # burrows, the dug mud piled round them
        def burrow(d, px):
            d.ellipse((x - 4, y - 2, x + 4, y + 3), fill=MUD[0])
            d.ellipse((x - 2, y - 1, x + 2, y + 1), fill=GAP)
        p.part(burrow, False)

    def crab(d, px):  # one looking out
        stamp(d, 25, 20, ('o.....o', 'oo.k.ko', '.ooooo.', '.oOOOo.'), {'o': RED[0], 'O': RED[1], 'k': GAP})
    p.part(crab, False)
    for (x, y, w, h) in ((2, 6, 32, 3), (2, 30, 32, 4)):  # logs round it
        def log(d, px):
            d.rounded_rectangle((x, y, x + w, y + h), 1, fill=WOOD[1])
            d.line((x + 1, y, x + w - 1, y), fill=WOOD[0])
            d.line((x + 1, y + h, x + w - 1, y + h), fill=WOOD[2])
        p.part(log)
    for x in (2, 31):
        def log(d, px):
            d.rectangle((x, 8, x + 3, 32), fill=WOOD[1])
            d.line((x, 8, x, 32), fill=WOOD[0])
            d.rectangle((x, 6, x + 3, 8), fill=WOOD[0])
        p.part(log)
    return p


def croc_zone():
    """In the water: a sign on a post, and a log a crocodile would like."""
    p = Pic(40, 42, mid=19)

    def rings(d, px):
        d.line((10, 37, 28, 37), fill=WATER[0])
        d.line((3, 35, 8, 35), fill=WATER[0])
        d.line((30, 35, 36, 35), fill=WATER[0])
    p.part(rings, False)

    def log(d, px):
        d.rounded_rectangle((4, 29, 33, 34), 2, fill=WOOD[1])
        d.line((6, 29, 31, 29), fill=WOOD[0])
        d.line((6, 34, 31, 34), fill=WOOD[2])
        d.line((9, 31, 14, 31), fill=WOOD[2])
        d.line((22, 32, 27, 32), fill=WOOD[2])
        d.ellipse((30, 29, 34, 34), fill=(176, 136, 98))
        d.point((32, 31), fill=WOOD[2])
        d.rectangle((10, 28, 13, 29), fill=KELP[1])
    p.part(log)

    def post(d, px):
        d.rectangle((18, 16, 20, 30), fill=WOOD[1])
        d.line((18, 16, 18, 30), fill=WOOD[0])
    p.part(post)
    sign(p, 9, 4, 20, 13, croc_mark)
    return p


def weaving():
    p = Pic(76, 60, mid=33)
    foot, x0, x1, top = 54, 8, 46, 30
    wall(p, x0, top, x1, foot, STRAW, 'plain', posts=True)

    def weave(d, px):  # its walls are woven too
        for y in range(top + 3, foot + 1):
            for x in range(x0 + 3, x1 - 2):
                k = (x + (y // 3) * 3) % 6
                d.point((x, y), fill=STRAW[1] if k < 3 else STRAW[2])
                if y % 3 == 2:
                    d.point((x, y), fill=STRAW[2] if k < 3 else STRAW[3])
    p.part(weave, False)
    window(p, 14, top + 7, 8, 8)
    door(p, 28, foot - 18, foot, 11, WOOD, step=False)
    hip_roof(p, x0, x1, top, 24, 13, 11, STRAW, 'thatch', out=4)
    sign(p, 18, 9, 18, 13, basket_mark)

    def rack(d, px):  # palm strips hung up to dry
        d.rectangle((52, 27, 71, 28), fill=WOOD[0])
        for x in (52, 70):
            d.rectangle((x, 29, x + 1, foot - 1), fill=WOOD[1])
    p.part(rack)

    def strips(d, px):
        for i, (x, h) in enumerate(((55, 11), (58, 13), (61, 10), (64, 12), (67, 11))):
            t = (KELP[0], STRAW[0], KELP[1], KELP[0], STRAW[1])[i]
            d.rectangle((x, 29, x + 1, 29 + h), fill=t)
            d.point((x + 1, 29 + h), fill=(0, 0, 0, 0))
    p.part(strips)

    def basket(x, y, w, h):
        def draw(d, px):
            d.arc((x + 1, y - 6, x + w - 2, y + 4), 180, 360, fill=STRAW[2])
            d.rectangle((x, y, x + w - 1, y + h - 1), fill=STRAW[1])
            for j in range(h):
                for i in range(w):
                    if (i // 2 + j // 2) % 2:
                        d.point((x + i, y + j), fill=STRAW[2])
            d.line((x, y, x + w - 1, y), fill=STRAW[0])
        p.part(draw)
    basket(51, foot - 7, 10, 8)
    basket(62, foot - 6, 9, 7)
    return p


# --- The Tropical Reef ---

CORAL = [(208, 136, 120), (178, 100, 94), (138, 72, 78)]
PLUM = [(176, 130, 168), (142, 98, 140), (106, 70, 110)]
LAGOON = [(106, 148, 166), (80, 120, 142), (58, 92, 116), (46, 74, 98)]
WEED = [(118, 154, 92), (86, 124, 76), (58, 92, 64)]


def coral_mark(d, cx, cy):
    stamp(d, cx, cy, ('..c...c....',
                      '..c.c.C..c.',
                      'c.C.C.C.cC.',
                      'cC.cC.C.C..',
                      '.CcCCcCcC..',
                      '..CCCCCC...',
                      '...oCCo....',
                      '...oCCo....',
                      '..ooooooo..'), {'c': CORAL[0], 'C': CORAL[1], 'o': CORAL[2]})


def shark_mark(d, cx, cy):
    """A fin, cutting through the water."""
    stamp(d, cx, cy, ('......ss.....',
                      '....sSSs.....',
                      '...sSSS......',
                      '..sSSSS......',
                      '.sSSSSSs.....',
                      'wwSSSSSSww...',
                      '..ww...wwwww.'), {'s': SLATE[1], 'S': SLATE[2], 'w': WATER[1]})


def bottle_mark(d, cx, cy):
    stamp(d, cx, cy, ('...kk...',
                      '...gg...',
                      '...gg...',
                      '..gGGd..',
                      '..gwwd..',
                      '..gwwd..',
                      '..gwwd..',
                      '..gGGd..'), {'k': WOOD[2], 'g': GLASS[1], 'G': GLASS[0], 'w': (196, 216, 214), 'd': GLASS[2]})


def washer_mark(d, cx, cy):
    """A washing machine's round window, and a drop of clean water."""
    stamp(d, cx, cy, ('.mmmmmmm..',
                      '.mddmmkm..',
                      '.mmmmmmm..',
                      '.mmgGgmm.w',
                      '.mgGggdmww',
                      '.mggggdmWW',
                      '.mmgddmmWW',
                      '.mmmmmmm..'), {'m': METAL[0], 'd': METAL[2], 'k': RED[0], 'g': GLASS[1], 'G': GLASS[0], 'w': WATER[1], 'W': WATER[2]})


def branch(d, x, foot, high, tones, wide=3):
    """A little branching coral."""
    d.line((x, foot, x, foot - high), fill=tones[1])
    d.line((x + 1, foot, x + 1, foot - high + 2), fill=tones[2])
    for k in range(1, wide + 1):
        side = 1 if k % 2 else -1
        y = foot - round(high * k / (wide + 1.5))
        d.line((x, y, x + 2 * side, y - 1), fill=tones[1])
        d.line((x + 2 * side, y - 1, x + 2 * side, y - 3), fill=tones[0])
    d.point((x, foot - high), fill=tones[0])


def coral_lab():
    """Long and low, with a big tank of growing coral behind glass."""
    p = Pic(104, 80, mid=50)
    foot, x0, x1, top = 74, 6, 94, 46
    wall(p, x0, top, x1, foot, CREAM, 'plain', posts=False)

    def base(d, px):
        d.rectangle((x0, foot - 5, x1, foot), fill=CORAL[2])
        d.line((x0, foot - 5, x1, foot - 5), fill=CORAL[1])
        d.line((x0, foot, x1, foot), fill=dark(CORAL[2]))
    p.part(base, False)

    def tank(d, px):
        d.rectangle((11, top + 5, 52, foot - 7), fill=dark(SLATE[2]))
        d.rectangle((12, top + 6, 51, foot - 8), fill=WATER[1])
        d.line((12, top + 6, 51, top + 6), fill=WATER[0])
        d.rectangle((12, foot - 10, 51, foot - 8), fill=SAND[1])
        d.line((12, foot - 10, 51, foot - 10), fill=SAND[0])
        for x, h, t in ((17, 8, CORAL), (24, 5, PLUM), (31, 9, CORAL), (39, 6, BINS['yellow']), (46, 8, PLUM)):
            branch(d, x, foot - 11, h, t)
        for x, y in ((27, 54), (36, 57)):  # two small fish
            d.line((x, y, x + 2, y), fill=BINS['yellow'][0])
            d.point((x - 1, y), fill=BINS['yellow'][1])
        d.line((48, top + 9, 50, top + 7), fill=(176, 206, 208))
        d.line((11, foot - 6, 52, foot - 6), fill=SLATE[0])
    p.part(tank, False)
    p.glow(12, top + 6, 51, foot - 8, WATER)
    door(p, 57, foot - 19, foot, 12, TEAL)
    window(p, 75, top + 7, 13, 9, CORAL)

    def roof(d, px):  # flat, its top showing
        d.rectangle((x0 - 3, top - 16, x1 + 3, top - 4), fill=CORAL[0])
        d.rectangle((x0, top - 13, x1, top - 5), fill=METAL[1])
        d.line((x0, top - 13, x1, top - 13), fill=METAL[2])
        d.rectangle((x0 - 3, top - 4, x1 + 3, top + 1), fill=CORAL[1])
        d.line((x0 - 3, top + 1, x1 + 3, top + 1), fill=CORAL[2])
    p.part(roof)

    def panels(d, px):  # sun panels, tilted to the light
        for x in (62, 77):
            d.polygon([(x + 2, 26), (x + 13, 26), (x + 11, 36), (x, 36)], fill=LAGOON[2])
            d.line((x + 2, 26, x + 13, 26), fill=LAGOON[0])
            d.line((x + 1, 31, x + 12, 31), fill=LAGOON[1])
            d.line((x + 7, 26, x + 6, 36), fill=LAGOON[1])
    p.part(panels)
    for x in (24, 38):
        def leg(d, px):
            d.rectangle((x, 22, x + 1, 34), fill=METAL[2])
        p.part(leg)
    sign(p, 21, 10, 21, 15, coral_mark)
    return p


def coral_site():
    """Out on the water: a float, and under it a frame hung with bits of growing coral."""
    p = Pic(42, 44, mid=20)

    def shade(d, px):
        for box in ((3, 24, 37, 39), (6, 22, 34, 41)):
            d.ellipse(box, fill=WATER[2])
    p.part(shade, False)

    def frame(d, px):  # the pole and its arms, seen through the water
        pole = (176, 192, 190)
        d.line((20, 20, 20, 39), fill=pole)
        for y, r in ((26, 12), (32, 14), (38, 10)):
            d.line((20 - r, y, 20 + r, y), fill=pole)
    p.part(frame, False)

    def pieces(d, px):
        for y, xs in ((27, (9, 14, 26, 31)), (33, (7, 12, 17, 24, 29, 33)), (39, (12, 17, 24, 28))):
            for i, x in enumerate(xs):
                t = (CORAL, PLUM, BINS['yellow'])[(i + y) % 3]
                d.rectangle((x, y, x + 1, y + 2), fill=t[1])
                d.point((x, y), fill=t[0])
                d.point((x - 1 + 3 * (i % 2), y + 1), fill=t[0])
    p.part(pieces, False)

    def ripple(d, px):
        d.line((9, 21, 14, 21), fill=WATER[0])
        d.line((27, 21, 32, 21), fill=WATER[0])
    p.part(ripple, False)

    def buoy(d, px):
        d.ellipse((13, 13, 27, 22), fill=CORAL[1])
        d.chord((13, 13, 27, 22), 20, 160, fill=CORAL[2])
        d.ellipse((14, 13, 23, 18), fill=CORAL[0])
        d.rectangle((13, 17, 27, 18), fill=CREAM[0])
        d.rectangle((19, 5, 21, 13), fill=CREAM[1])
        d.line((19, 5, 19, 13), fill=CREAM[0])
    p.part(buoy)

    def lamp(d, px):
        d.rectangle((18, 2, 22, 4), fill=GOLD)
        d.point((18, 2), fill=(244, 220, 150))
    p.part(lamp)
    return p


def diving_centre():
    p = Pic(78, 68, mid=35)
    foot, x0, x1, top = 62, 7, 58, 36
    wall(p, x0, top, x1, foot, CREAM, 'planks')
    window(p, 13, top + 7, 9, 9, LAGOON)
    door(p, 27, foot - 18, foot, 12, LAGOON)

    def suits(d, px):  # wetsuits hung out to dry
        d.line((42, top + 6, 56, top + 6), fill=WOOD[2])
        for x, t in ((43, LAGOON), (50, PLUM)):
            d.rectangle((x, top + 7, x + 4, top + 13), fill=t[2])
            d.line((x, top + 7, x, top + 11), fill=t[1])
            d.rectangle((x, top + 14, x + 1, top + 18), fill=t[2])
            d.rectangle((x + 3, top + 14, x + 4, top + 18), fill=t[2])
            d.point((x + 2, top + 7), fill=GAP)
    p.part(suits, False)
    hip_roof(p, x0, x1, top, 26, 13, 11, LAGOON, 'tiles', out=4)

    def pole(d, px):  # the divers' flag
        d.rectangle((63, 9, 64, foot), fill=METAL[1])
        d.line((63, 9, 63, foot), fill=METAL[0])
    p.part(pole)

    def flag(d, px):
        d.rectangle((66, 9, 76, 17), fill=RED[1])
        d.line((66, 9, 76, 9), fill=RED[0])
        for i in range(11):
            d.line((66 + i, 9 + round(i * .8), 66 + i, min(17, 10 + round(i * .8))), fill=CREAM[0])
    p.part(flag)
    y = BINS['yellow']
    for x, t in ((60, y), (67, y)):
        def cylinder(d, px):  # air for the divers
            d.rectangle((x, foot - 13, x + 5, foot), fill=t[1])
            d.line((x, foot - 12, x, foot), fill=t[0])
            d.line((x + 5, foot - 12, x + 5, foot), fill=t[2])
            d.rectangle((x + 1, foot - 14, x + 4, foot - 14), fill=t[0])
            d.rectangle((x + 2, foot - 16, x + 3, foot - 15), fill=METAL[1])
            d.rectangle((x, foot - 4, x + 5, foot), fill=GAP)
        p.part(cylinder)

    def fish(d, cx, cy):  # a parrotfish
        stamp(d, cx, cy, ('...ggggg....',
                          '.gGGGGGGg..p',
                          'pGkGGGGGGgpp',
                          'ppGGPGGPGGp.',
                          '.gGGGGGGg.pp',
                          '...gPPg....p'), {'g': TEAL[0], 'G': TEAL[1], 'k': GAP, 'p': CORAL[0], 'P': CORAL[1]})
    sign(p, 23, 9, 19, 13, fish)
    return p


def glassworks():
    p = Pic(80, 74, mid=36)
    foot, x0, x1, top = 68, 6, 54, 40

    def chimney(d, px):
        x, y = 39, 6
        d.rectangle((x, y + 4, x + 10, top - 6), fill=BRICK[1])
        for r, q in enumerate(range(y + 4, top - 6, 4)):
            d.line((x, q + 3, x + 10, q + 3), fill=BRICK[2])
            d.line((x + (3 if r % 2 else 7), q, x + (3 if r % 2 else 7), q + 2), fill=BRICK[2])
        d.line((x, y + 4, x, top - 6), fill=BRICK[0])
        d.rectangle((x - 1, y, x + 11, y + 3), fill=STONE[1])
        d.line((x - 1, y, x + 11, y), fill=STONE[0])
        d.line((x + 2, y, x + 8, y), fill=GAP)
    wall(p, x0, top, x1, foot, BRICK, 'bricks', posts=False)

    def furnace(d, px):  # its arched mouth
        d.pieslice((14, top + 4, 40, foot + 12), 180, 360, fill=STONE[1])
        d.rectangle((14, top + 18, 40, foot), fill=STONE[1])
        for a, b in ((15, top + 14), (17, top + 9), (22, top + 5), (31, top + 5), (37, top + 9), (39, top + 14)):
            d.point((a, b), fill=STONE[0])
        d.line((14, foot - 4, 40, foot - 4), fill=STONE[2])
    p.part(furnace)

    def mouth(d, px):
        d.pieslice((18, top + 8, 36, foot + 8), 180, 360, fill=GAP)
        d.rectangle((18, top + 18, 36, foot - 5), fill=GAP)
        d.rectangle((20, foot - 8, 34, foot - 5), fill=RED[1])
        d.rectangle((21, foot - 10, 33, foot - 7), fill=(206, 116, 44))
        d.rectangle((23, foot - 12, 31, foot - 7), fill=(224, 150, 66))
        d.rectangle((25, foot - 11, 29, foot - 7), fill=(240, 196, 110))
    p.part(mouth, False)
    p.glow(18, top + 8, 36, foot - 5, [(240, 196, 110), (224, 150, 66), (206, 116, 44), RED[1]])
    window(p, 44, top + 8, 7, 8, BRICK)
    hip_roof(p, x0, x1, top, 28, 11, 10, TILE, 'tiles')
    p.part(chimney)
    sign(p, 17, top - 21, 16, 14, bottle_mark)

    def bench(d, px):
        d.rectangle((57, foot - 11, 76, foot - 9), fill=WOOD[0])
        d.rectangle((57, foot - 8, 76, foot - 7), fill=WOOD[1])
        for x in (58, 73):
            d.rectangle((x, foot - 6, x + 2, foot), fill=WOOD[1])
            d.line((x + 2, foot - 6, x + 2, foot), fill=WOOD[2])
    p.part(bench)
    for x, t, h in ((58, GLASS, 9), (64, WEED, 7), (70, GLASS, 8)):
        def bottle(d, px):
            y = foot - 12
            d.rectangle((x, y - h + 4, x + 4, y), fill=t[1])
            d.line((x, y - h + 4, x, y), fill=t[0])
            d.line((x + 1, y - h + 5, x + 1, y - 2), fill=(206, 224, 222))
            d.rectangle((x + 1, y - h, x + 3, y - h + 3), fill=t[1])
            d.point((x + 1, y - h), fill=t[0])
        p.part(bottle)
    return p


def seagrass_area():
    """A square of shallows roped off, its grass waving under the water."""
    p = Pic(68, 60, mid=33)
    x0, x1, y0, y1 = 5, 61, 15, 53

    def bed(d, px):
        d.rounded_rectangle((x0 + 2, y0 + 2, x1 - 2, y1 - 1), 5, fill=(106, 154, 160))
        for x, y in ((14, 24), (40, 22), (24, 36), (50, 40), (12, 46), (38, 48)):
            d.line((x, y, x + 4, y), fill=(130, 172, 172))
    p.part(bed, False)

    def grass(d, px):
        for row, (y, n) in enumerate(((29, 9), (39, 10), (50, 9))):
            for i in range(n):
                x = x0 + 5 + i * 5 + (row % 2) * 3
                h = 8 + (i * 5 + row * 3) % 5
                for k in range(h):
                    q = x + round(math.sin(k / 2.8 + i + row) * 1.2)
                    d.point((q, y - k), fill=WEED[2] if k < 2 else WEED[1])
                    d.point((q + 1, y - k), fill=WEED[1] if k < h - 2 else WEED[0])
                    if k % 5 == 3:
                        d.point((q + 2, y - k - 1), fill=WEED[0])
    p.part(grass, False)

    def horse(d, px):  # and who it's for
        stamp(d, 34, 35, ('..yy.',
                          '.yYyy',
                          'yykY.',
                          '..Yy.',
                          '..Yyo',
                          '..Yyo',
                          '..yo.',
                          '...o.',
                          '.o.o.',
                          '.ooo.'), {'y': GOLD, 'Y': (206, 160, 84), 'k': GAP, 'o': (166, 116, 66)})
    p.part(horse)

    def ropes(d, px):
        rope = ROPE[0]
        for a, b, c, e in ((x0 + 2, y0, x1 - 2, y0), (x0 + 2, y1, x1 - 2, y1), (x0, y0, x0, y1), (x1, y0, x1, y1)):
            d.line((a, b, c, e), fill=rope)
    p.part(ropes, False)
    for x, y in ((19, y0), (33, y0), (47, y0), (19, y1), (33, y1), (47, y1), (x0, 34), (x1, 34)):
        def small(d, px):
            d.rectangle((x - 1, y - 1, x + 1, y + 1), fill=CREAM[0])
            d.line((x - 1, y + 1, x + 1, y + 1), fill=CREAM[2])
        p.part(small)
    t = BINS['yellow']
    for x, y in ((x0, y0), (x1, y0), (x0, y1), (x1, y1)):
        def float_(d, px):  # a post with a cap, on a float
            d.ellipse((x - 4, y - 2, x + 4, y + 4), fill=t[1])
            d.chord((x - 4, y - 2, x + 4, y + 4), 20, 160, fill=t[2])
            d.line((x - 2, y - 2, x + 1, y - 2), fill=t[0])
            d.rectangle((x - 1, y - 9, x + 1, y), fill=CREAM[0])
            d.line((x + 1, y - 9, x + 1, y), fill=CREAM[2])
            d.rectangle((x - 1, y - 7, x + 1, y - 6), fill=t[1])
        p.part(float_)
    return p


def shark_zone():
    """In deep water: a sign standing on a float."""
    p = Pic(40, 44, mid=19)

    def rings(d, px):
        d.line((9, 39, 29, 39), fill=WATER[0])
        d.line((3, 37, 7, 37), fill=WATER[0])
        d.line((31, 37, 36, 37), fill=WATER[0])
    p.part(rings, False)

    def buoy(d, px):
        d.ellipse((7, 27, 31, 37), fill=RED[1])
        d.chord((7, 27, 31, 37), 15, 165, fill=RED[2])
        d.ellipse((9, 27, 27, 32), fill=RED[0])
        d.rectangle((7, 31, 31, 32), fill=CREAM[0])
    p.part(buoy)

    def post(d, px):
        d.rectangle((18, 17, 20, 29), fill=METAL[1])
        d.line((18, 17, 18, 29), fill=METAL[0])
    p.part(post)
    sign(p, 8, 5, 22, 13, shark_mark)
    return p


def water_works_clams():
    """A walled basin of clear shallow water with three beds for the clams, and the pump house behind."""
    p = Pic(74, 68, mid=36)
    # (ReefEcosystem.CLAM_BEDS: 19 left, 0 and 15 right of the middle, 14 to 16 below it; the foot's 23 below)
    foot = 62
    middle = foot - 23
    x0, x1, back = 5, 67, middle - 1

    def basin(d, px):  # its rim, seen from a little above
        d.rounded_rectangle((x0, back, x1, foot), 3, fill=STONE[1])
        d.rounded_rectangle((x0, back, x1, foot - 4), 3, fill=STONE[0])
        d.line((x0 + 2, foot, x1 - 2, foot), fill=STONE[2])
        for x in range(x0 + 7, x1 - 2, 10):
            d.line((x, foot - 3, x, foot - 1), fill=STONE[2])
        d.rectangle((x0 + 4, back + 4, x1 - 4, foot - 7), fill=dark(STONE[2]))
        d.rectangle((x0 + 5, back + 5, x1 - 5, foot - 7), fill=(112, 164, 176))
        d.rectangle((x0 + 5, back + 5, x1 - 5, back + 6), fill=WATER[1])
        for x, y in ((14, back + 8), (44, back + 8), (28, foot - 9), (56, foot - 9)):
            d.line((x, y, x + 4, y), fill=(150, 192, 196))
        for bx, by in ((-19, 14), (0, 16), (15, 15)):  # sand for each clam to sit in
            cx, cy = p.mid + bx, middle + by - 1
            d.ellipse((cx - 7, cy - 4, cx + 7, cy + 3), fill=SAND[1])
            d.ellipse((cx - 6, cy - 4, cx + 5, cy + 1), fill=SAND[0])
    p.part(basin)

    # The pump house.
    wall(p, 8, 20, 32, back + 1, CREAM, 'plain', posts=False)
    window(p, 12, 25, 7, 7, TEAL)
    door(p, 21, back - 13, back + 1, 9, TEAL, step=False)
    hip_roof(p, 8, 32, 20, 16, 8, 7, TEAL, 'metal')

    def tank(d, px):  # the clean water, in glass
        d.rectangle((43, 14, 60, back + 1), fill=METAL[1])
        d.rectangle((45, 16, 58, back - 3), fill=GLASS[0])
        d.rectangle((45, 21, 58, back - 3), fill=WATER[0])
        d.line((45, 21, 58, 21), fill=(206, 224, 222))
        d.line((47, 18, 47, back - 6), fill=(206, 224, 222))
        d.rectangle((57, 22, 58, back - 3), fill=WATER[1])
        d.rectangle((42, 11, 61, 14), fill=METAL[0])
        d.line((42, 14, 61, 14), fill=METAL[2])
        d.rectangle((43, back - 2, 60, back + 1), fill=METAL[2])
    p.part(tank)

    def pipe(d, px):  # from the basin, up and over into it
        d.rectangle((35, 7, 37, back + 5), fill=TEAL[1])
        d.line((35, 7, 35, back + 5), fill=TEAL[0])
        d.rectangle((35, 5, 52, 7), fill=TEAL[1])
        d.line((35, 5, 52, 5), fill=TEAL[0])
        d.rectangle((50, 5, 52, 10), fill=TEAL[1])
        d.rectangle((34, 26, 38, 28), fill=TEAL[2])
    p.part(pipe)
    return p


def filter_workshop():
    p = Pic(80, 66, mid=36)
    foot, x0, x1, top = 60, 6, 58, 34
    wall(p, x0, top, x1, foot, WEED, 'boards')

    def shop(d, px):  # its wide front, a washing machine being fitted inside
        d.rectangle((11, top + 6, 36, foot), fill=dark(WOOD[1]))
        d.rectangle((12, top + 7, 35, foot), fill=(74, 64, 68))
        d.line((11, top + 5, 36, top + 5), fill=WOOD[0])
    p.part(shop, False)
    p.glow(12, top + 7, 35, foot - 1, [(74, 64, 68)])

    def washer(d, px):
        d.rectangle((16, foot - 15, 30, foot - 1), fill=METAL[0])
        d.rectangle((16, foot - 15, 30, foot - 12), fill=METAL[1])
        d.line((30, foot - 15, 30, foot - 1), fill=METAL[2])
        d.point((18, foot - 14), fill=RED[0])
        d.point((20, foot - 14), fill=GREEN[1])
        d.ellipse((18, foot - 11, 27, foot - 2), fill=METAL[2])
        d.ellipse((19, foot - 10, 26, foot - 3), fill=GLASS[1])
        d.line((20, foot - 8, 22, foot - 10), fill=GLASS[0])
        d.line((21, foot - 5, 25, foot - 6), fill=CORAL[0])
    p.part(washer)
    door(p, 42, foot - 18, foot, 11, WOOD)
    hip_roof(p, x0, x1, top, 26, 11, 9, SLATE, 'metal')

    def drum(d, px):  # a filter, as big as a barrel: its mesh full of caught threads
        d.rectangle((62, foot - 17, 75, foot), fill=METAL[1])
        d.ellipse((62, foot - 20, 75, foot - 14), fill=METAL[0])
        d.ellipse((64, foot - 19, 73, foot - 15), fill=METAL[2])
        d.rectangle((64, foot - 12, 73, foot - 4), fill=CREAM[0])
        for y in range(foot - 11, foot - 4, 2):
            d.line((64, y, 73, y), fill=CREAM[2])
        for x, y, c in ((66, foot - 10, CORAL[1]), (70, foot - 8, LAGOON[1]), (67, foot - 6, PLUM[1])):
            d.line((x, y, x + 2, y + 1), fill=c)
        d.line((62, foot, 75, foot), fill=METAL[3])
        d.line((62, foot - 16, 62, foot - 1), fill=METAL[0])
    p.part(drum)
    sign(p, 23, 7, 18, 13, washer_mark)
    return p


# --- The Deep Sea ---

NAVY = [(92, 118, 146), (68, 92, 122), (48, 68, 96), (38, 54, 78)]
ORANGE = [(206, 138, 92), (178, 108, 70), (136, 78, 56)]
SNOW = [(224, 230, 232), (198, 208, 216), (164, 178, 194), (134, 150, 172)]


def whale_mark(d, cx, cy):
    """A sperm whale's tail, going down."""
    stamp(d, cx, cy, ('.nn.......nn.',
                      'nNNnn...nnNNn',
                      '.nNNNn.nNNNn.',
                      '..nNNNNNNNn..',
                      '....nNNNn....',
                      '.....NNN.....',
                      '.....NNN.....',
                      'wwww.NNN.wwww',
                      '..wwwwwwwww..'), {'n': SLATE[1], 'N': SLATE[2], 'w': WATER[1]})


def net_mark(d, cx, cy):
    stamp(d, cx, cy, ('ooooooooooo',
                      'n.n.n.n.n.n',
                      '.n.n.n.n.n.',
                      'n.n.n.n.n.n',
                      '.n.n.n.n.n.',
                      '..n.n.n.n..',
                      '...n.n.n...',
                      '....n.n....'), {'o': ORANGE[1], 'n': GREEN[2]})


def float_ring(p, y, tones, x0=8, x1=30):
    """The rings on the water round something floating, and its float."""
    def rings(d, px):
        d.line((x0 + 3, y + 3, x1 - 3, y + 3), fill=WATER[0])
        d.line((x0 - 5, y + 1, x0 - 1, y + 1), fill=WATER[0])
        d.line((x1 + 1, y + 1, x1 + 5, y + 1), fill=WATER[0])
    p.part(rings, False)

    def body(d, px):
        d.ellipse((x0, y - 9, x1, y + 1), fill=tones[1])
        d.chord((x0, y - 9, x1, y + 1), 15, 165, fill=tones[2])
        d.ellipse((x0 + 2, y - 9, x1 - 4, y - 4), fill=tones[0])
    p.part(body)


def deep_camera(baited=False):
    """A winch on a float; its cable goes down to a camera with a lamp."""
    p = Pic(46, 48, mid=19)

    def deep(d, px):  # the lamp's light in the dark water
        d.ellipse((5, 27, 33, 45), fill=(62, 96, 112))
        d.ellipse((9, 32, 29, 44), fill=(96, 132, 134))
    p.part(deep, False)
    y = BINS['yellow']

    def cable(d, px):
        d.line((19, 24, 19, 34), fill=dark(METAL[2]))
    p.part(cable, False)

    def camera(d, px):
        d.rectangle((13, 34, 25, 42), fill=METAL[2])
        d.line((13, 34, 25, 34), fill=METAL[0])
        d.ellipse((15, 35, 21, 41), fill=GAP)
        d.ellipse((16, 36, 20, 40), fill=GLASS[2])
        d.point((17, 37), fill=GLASS[0])
        d.rectangle((23, 36, 24, 39), fill=(240, 220, 150))
    p.part(camera)
    if baited:
        def bait(d, px):  # a tin of bait held out in front
            d.rectangle((26, 39, 31, 39), fill=METAL[1])
            d.rectangle((32, 34, 38, 42), fill=RED[1])
            d.line((32, 34, 38, 34), fill=RED[0])
            for q in (36, 38, 40):
                d.line((33, q, 37, q), fill=RED[3])
        p.part(bait)

    def raft(d, px):
        d.rectangle((6, 16, 32, 21), fill=y[0])
        d.line((6, 18, 32, 18), fill=y[1])
        d.rectangle((6, 22, 32, 25), fill=y[1])
        d.line((6, 25, 32, 25), fill=y[2])
        for x in (12, 26):
            d.line((x, 22, x, 25), fill=y[2])
    p.part(raft)

    def winch(d, px):
        d.rectangle((11, 6, 12, 18), fill=METAL[1])
        d.rectangle((26, 6, 27, 18), fill=METAL[1])
        d.rectangle((13, 8, 25, 16), fill=NAVY[1])
        for x in range(14, 25, 2):
            d.line((x, 8, x, 16), fill=NAVY[2])
        d.line((13, 8, 25, 8), fill=NAVY[0])
    p.part(winch)

    def light(d, px):
        d.rectangle((18, 2, 20, 6), fill=ORANGE[0])
        d.point((18, 2), fill=GOLD)
    p.part(light)
    return p


def hydrophone():
    """A quiet buoy with an aerial; far under it an ear, listening."""
    p = Pic(40, 48, mid=19)

    def under(d, px):
        d.ellipse((7, 24, 31, 44), fill=(66, 108, 126))
        d.line((19, 26, 19, 36), fill=dark(METAL[2]))
        for r in (6, 9):
            for a, b in ((200, 340), (20, 160)):
                d.arc((19 - r, 38 - r // 2 - 1, 19 + r, 38 + r // 2 + 1), a, b, fill=(140, 180, 186))
    p.part(under, False)

    def ear(d, px):
        d.rounded_rectangle((17, 35, 21, 42), 2, fill=METAL[1])
        d.line((17, 36, 17, 41), fill=METAL[0])
        d.line((17, 39, 21, 39), fill=METAL[3])
    p.part(ear)
    float_ring(p, 27, ORANGE)

    def tower(d, px):
        d.polygon([(14, 21), (24, 21), (21, 9), (17, 9)], fill=ORANGE[1])
        d.line((14, 21, 17, 9), fill=ORANGE[0])
        d.line((15, 21, 18, 9), fill=ORANGE[0])
        d.rectangle((15, 15, 22, 17), fill=NAVY[1])
        d.line((15, 15, 22, 15), fill=NAVY[0])
    p.part(tower)

    def aerial(d, px):
        d.rectangle((19, 2, 19, 8), fill=METAL[0])
        d.rectangle((17, 4, 21, 4), fill=METAL[0])
        d.point((19, 1), fill=RED[0])
    p.part(aerial)
    return p


def deep_sanctuary():
    p = Pic(40, 46, mid=19)
    float_ring(p, 39, NAVY)

    def band(d, px):
        d.line((9, 35, 29, 35), fill=CREAM[0])

    p.part(band, False)

    def post(d, px):
        d.rectangle((18, 19, 20, 32), fill=METAL[1])
        d.line((18, 19, 18, 32), fill=METAL[0])
    p.part(post)
    sign(p, 9, 5, 20, 15, whale_mark)
    return p


def porthole(p, cx, cy, r, colours=GLASS, frame=METAL):
    def ring(d, px):
        d.ellipse((cx - r, cy - r, cx + r, cy + r), fill=frame[1])
        d.arc((cx - r, cy - r, cx + r, cy + r), 160, 290, fill=frame[0])
        d.ellipse((cx - r + 2, cy - r + 2, cx + r - 2, cy + r - 2), fill=colours[1])
        d.chord((cx - r + 2, cy - r + 2, cx + r - 2, cy + r - 2), 30, 150, fill=colours[2])
        d.point((cx - r + 4, cy - 1), fill=colours[0])
        d.line((cx - r + 4, cy - 2, cx - r + 6, cy - r + 4), fill=colours[0])
    p.part(ring)
    p.glow(cx - r + 2, cy - r + 2, cx + r - 2, cy + r - 2, colours)


def deep_centre():
    """Dark boards like a hull, and one big round window: what the submarine sees."""
    p = Pic(74, 70, mid=36)
    foot, x0, x1, top = 64, 6, 66, 37
    wall(p, x0, top, x1, foot, NAVY, 'boards', foot=4, posts=False)
    porthole(p, 21, foot - 14, 9, WATER, BINS['yellow'])

    def seen(d, px):  # an anglerfish, its little lamp
        d.rectangle((20, foot - 13, 23, foot - 11), fill=NAVY[3])
        d.point([(24, foot - 12), (25, foot - 13), (25, foot - 11)], fill=NAVY[3])
        d.point((18, foot - 16), fill=(240, 224, 150))
        d.point([(19, foot - 15), (20, foot - 14)], fill=NAVY[3])
    p.part(seen, False)
    door(p, 37, foot - 18, foot, 11, BINS['yellow'])
    porthole(p, 57, foot - 14, 5)

    def roof(d, px):
        d.rectangle((x0 - 2, top - 14, x1 + 2, top - 4), fill=NAVY[0])
        d.rectangle((x0 + 1, top - 11, x1 - 1, top - 5), fill=METAL[2])
        d.line((x0 + 1, top - 11, x1 - 1, top - 11), fill=METAL[3])
        d.rectangle((x0 - 2, top - 4, x1 + 2, top + 1), fill=BINS['yellow'][1])
        d.line((x0 - 2, top - 4, x1 + 2, top - 4), fill=BINS['yellow'][0])
        d.line((x0 - 2, top + 1, x1 + 2, top + 1), fill=BINS['yellow'][2])
    p.part(roof)
    for x in (28, 40):
        def leg(d, px):
            d.rectangle((x, 20, x + 1, 30), fill=METAL[2])
        p.part(leg)
    sign(p, 23, 6, 23, 15, whale_mark)

    def scope(d, px):  # a periscope for the children
        d.rectangle((56, 14, 59, 29), fill=METAL[1])
        d.line((56, 14, 56, 29), fill=METAL[0])
        d.rectangle((52, 12, 59, 16), fill=METAL[1])
        d.line((52, 12, 59, 12), fill=METAL[0])
        d.rectangle((52, 13, 53, 15), fill=GLASS[1])
    p.part(scope)
    return p


def deep_outpost():
    """A steel platform on tall legs, its submarine afloat between them."""
    p = Pic(96, 104, mid=47)
    foot, x0, x1, deck = 98, 6, 88, 54
    y = BINS['yellow']
    for x in (x0 + 20, x1 - 24):  # the legs further back
        def far(d, px):
            d.rectangle((x, deck + 10, x + 3, foot - 8), fill=NAVY[3])
        p.part(far)

    def brace(d, px):
        for a, b in ((x0 + 5, x0 + 21), (x1 - 21, x1 - 5)):
            d.line((a, deck + 12, b, foot - 14), fill=NAVY[2], width=2)
            d.line((b, deck + 12, a, foot - 14), fill=NAVY[2], width=2)
    p.part(brace)

    def sea(d, px):
        d.ellipse((24, foot - 13, 72, foot - 1), fill=WATER[2])
        for a, b, c in ((20, foot - 8, 27), (68, foot - 6, 76), (40, foot, 54)):
            d.line((a, b, c, b), fill=WATER[0])
    p.part(sea, False)

    def cable(d, px):
        d.line((47, deck + 10, 47, 74), fill=dark(METAL[2]))
    p.part(cable, False)

    def sub(d, px):
        d.rounded_rectangle((32, 77, 62, 92), 7, fill=y[1])
        d.line((38, 77, 56, 77), fill=y[0])
        d.line((35, 79, 39, 79), fill=y[0])
        d.line((38, 92, 56, 92), fill=y[2])
        d.rectangle((41, 72, 53, 76), fill=y[1])
        d.line((41, 72, 53, 72), fill=y[0])
        d.rectangle((60, 81, 64, 88), fill=y[2])
        d.ellipse((34, 79, 45, 90), fill=dark(y[1]))
        d.ellipse((35, 80, 44, 89), fill=GLASS[1])
        d.line((37, 82, 38, 81), fill=GLASS[0])
        d.point((37, 83), fill=GLASS[0])
        for x in (50, 56):
            d.ellipse((x, 82, x + 3, 85), fill=GLASS[2])
    p.part(sub)

    def wash(d, px):  # it sits in the water
        d.rectangle((30, 91, 65, 94), fill=WATER[2])
        d.line((31, 91, 40, 91), fill=WATER[0])
        d.line((50, 91, 63, 91), fill=WATER[0])
    p.part(wash, False)
    for x in (x0 + 1, x1 - 6):
        def leg(d, px):
            d.rectangle((x, deck + 10, x + 5, foot), fill=NAVY[1])
            d.line((x, deck + 10, x, foot), fill=NAVY[0])
            d.line((x + 5, deck + 10, x + 5, foot), fill=NAVY[2])
            for q in (deck + 18, deck + 30):
                d.rectangle((x, q, x + 5, q + 2), fill=NAVY[2])
        p.part(leg)

    def top(d, px):
        d.rectangle((x0 - 1, deck - 2, x1 + 1, deck + 6), fill=METAL[1])
        d.line((x0 - 1, deck - 2, x1 + 1, deck - 2), fill=METAL[0])
        for x in range(x0 + 6, x1, 9):
            d.line((x, deck - 1, x, deck + 6), fill=METAL[2])
        d.rectangle((x0 - 1, deck + 7, x1 + 1, deck + 11), fill=NAVY[1])
        d.line((x0 - 1, deck + 7, x1 + 1, deck + 7), fill=NAVY[0])
        d.line((x0 - 1, deck + 11, x1 + 1, deck + 11), fill=NAVY[2])
    p.part(top)
    # The control room.
    a, b, t = 12, 54, 31
    wall(p, a, t, b, deck + 3, CREAM, 'plain', posts=False)

    def band(d, px):
        d.rectangle((a, deck - 2, b, deck + 3), fill=NAVY[1])
        d.line((a, deck - 2, b, deck - 2), fill=NAVY[0])
        d.line((a, deck + 3, b, deck + 3), fill=NAVY[2])
    p.part(band, False)
    porthole(p, 21, t + 10, 5)
    porthole(p, 33, t + 10, 5)
    door(p, 41, deck - 15, deck + 3, 10, BINS['yellow'], step=False)

    def roof(d, px):
        d.rectangle((a - 2, t - 11, b + 2, t - 3), fill=NAVY[0])
        d.rectangle((a + 1, t - 9, b - 1, t - 4), fill=METAL[2])
        d.rectangle((a - 2, t - 3, b + 2, t + 1), fill=NAVY[1])
        d.line((a - 2, t + 1, b + 2, t + 1), fill=NAVY[2])
    p.part(roof)

    def mast(d, px):
        d.rectangle((19, 5, 20, 25), fill=METAL[1])
        d.line((15, 10, 24, 10), fill=METAL[1])
        d.line((16, 14, 23, 14), fill=METAL[1])
        d.point([(19, 4), (20, 4)], fill=RED[0])
    p.part(mast)

    def dish(d, px):
        d.rectangle((41, 19, 42, 25), fill=METAL[2])
        d.ellipse((35, 9, 47, 20), fill=METAL[1])
        d.ellipse((36, 10, 44, 17), fill=METAL[0])
        d.line((41, 14, 46, 9), fill=METAL[3])
    p.part(dish)

    def crane(d, px):
        d.rectangle((74, 20, 78, deck + 3), fill=y[1])
        d.line((74, 20, 74, deck + 3), fill=y[0])
        d.line((78, 20, 78, deck + 3), fill=y[2])
        d.rectangle((58, 16, 82, 20), fill=y[1])
        d.line((58, 16, 82, 16), fill=y[0])
        for i in range(9):
            d.point([(73 - i, 29 - i), (73 - i, 30 - i)], fill=y[2])
        d.rectangle((71, deck, 81, deck + 4), fill=METAL[2])
    p.part(crane)

    def hook(d, px):
        d.line((61, 21, 61, 33), fill=dark(METAL[2]))
        d.rectangle((60, 34, 62, 35), fill=METAL[1])
        d.point([(62, 36), (62, 37), (61, 38), (60, 37)], fill=METAL[1])
    p.part(hook, False)
    return p


def net_return():
    p = Pic(80, 66, mid=36)
    foot, x0, x1, top = 60, 6, 52, 33
    wall(p, x0, top, x1, foot, NAVY, 'planks')
    p.shutter = (12, top + 7, 32, foot - 10)  # (nobody's there at night: shut, no light; the owner)

    def shop(d, px):  # open in front: coils of new, marked net on the shelf
        d.rectangle((11, top + 6, 33, foot - 9), fill=dark(NAVY[2]))
        d.rectangle((12, top + 7, 32, foot - 10), fill=(66, 60, 70))
        for x, t in ((13, GREEN), (20, ORANGE), (27, TEAL)):
            d.ellipse((x, foot - 16, x + 5, foot - 11), fill=t[1])
            d.ellipse((x + 2, foot - 14, x + 3, foot - 13), fill=t[2])
            d.line((x + 1, foot - 16, x + 3, foot - 16), fill=t[0])
        d.rectangle((9, foot - 9, 35, foot - 7), fill=WOOD[0])
        d.rectangle((11, foot - 6, 33, foot), fill=WOOD[1])
        for x in range(16, 33, 6):
            d.line((x, foot - 6, x, foot), fill=WOOD[2])
    p.part(shop, False)
    door(p, 38, foot - 18, foot, 10, WOOD)
    hip_roof(p, x0, x1, top, 26, 11, 9, NAVY, 'metal')

    def bin_(d, px):  # the big bin the old nets go in
        g = GREEN
        d.rectangle((57, foot - 15, 75, foot), fill=METAL[1])
        d.line((57, foot - 15, 57, foot), fill=METAL[0])
        d.line((75, foot - 15, 75, foot), fill=METAL[2])
        d.rectangle((57, foot - 2, 75, foot), fill=METAL[2])
        for x in range(60, 74, 4):
            d.line((x, foot - 12, x, foot - 4), fill=METAL[2])
        d.rectangle((56, foot - 17, 76, foot - 15), fill=METAL[0])

    def heap(d, px):
        d.pieslice((58, foot - 30, 74, foot - 6), 180, 360, fill=GREEN[2])
        for i in range(-3, 6):
            over(px, GREEN[0], line_of((57 + i * 4, foot - 16), (63 + i * 4, foot - 30)))
            over(px, GREEN[1], line_of((63 + i * 4, foot - 16), (57 + i * 4, foot - 30)))
    p.part(heap)

    def floats(d, px):
        for x, y in ((60, foot - 22), (66, foot - 28), (71, foot - 21)):
            d.ellipse((x, y, x + 3, y + 3), fill=ORANGE[1])
            d.point((x + 1, y), fill=ORANGE[0])
    p.part(floats)
    p.part(bin_)
    sign(p, 20, 7, 18, 13, net_mark)
    return p


def dive_control():
    """A narrow tower on the shore, its glass room looking out over the dark water."""
    p = Pic(50, 88, mid=24)
    foot, x0, x1 = 84, 12, 36
    wall(p, x0, 40, x1, foot, CREAM, 'plain', foot=6, posts=False)

    def bands(d, px):
        for y in (52, 53, 54, 55):
            d.line((x0, y, x1, y), fill=NAVY[1] if y > 52 else NAVY[0])
    p.part(bands, False)
    door(p, 19, foot - 18, foot, 11, NAVY)
    porthole(p, 24, 49, 5)

    def floor(d, px):  # the balcony round the glass room
        d.rectangle((5, 34, 43, 38), fill=METAL[1])
        d.line((5, 34, 43, 34), fill=METAL[0])
        d.rectangle((5, 39, 43, 41), fill=NAVY[1])
        d.line((5, 41, 43, 41), fill=NAVY[2])
    p.part(floor)

    def glass(d, px):
        d.rectangle((9, 21, 39, 34), fill=NAVY[1])
        d.line((9, 21, 9, 34), fill=NAVY[0])
        d.rectangle((11, 23, 37, 31), fill=GLASS[1])
        d.rectangle((11, 30, 37, 31), fill=GLASS[2])
        d.line((11, 23, 37, 23), fill=GLASS[2])
        for x in (19, 28):
            d.line((x, 23, x, 31), fill=NAVY[2])
        for x in (13, 21, 30):
            d.line((x, 27, x + 2, 25), fill=GLASS[0])
    p.part(glass)
    p.glow(11, 23, 37, 31)

    def roof(d, px):
        d.polygon([(6, 21), (12, 13), (36, 13), (42, 21)], fill=NAVY[1])
        d.polygon([(6, 21), (12, 13), (15, 13), (11, 21)], fill=NAVY[0])
        d.polygon([(42, 21), (36, 13), (33, 13), (38, 21)], fill=NAVY[2])
        d.line((12, 13, 36, 13), fill=NAVY[0])
        d.rectangle((6, 20, 42, 21), fill=NAVY[2])
    p.part(roof)

    def aerial(d, px):
        d.rectangle((16, 3, 17, 13), fill=METAL[1])
        d.line((13, 6, 20, 6), fill=METAL[1])
        d.line((14, 9, 19, 9), fill=METAL[1])
        d.point([(16, 2), (17, 2)], fill=RED[0])
    p.part(aerial)

    def lamp(d, px):
        d.rectangle((29, 8, 33, 13), fill=METAL[2])
        d.rectangle((30, 9, 32, 11), fill=GOLD)
    p.part(lamp)
    return p


# --- The Polar Ocean ---

def seal_mark(d, cx, cy):
    """A ringed seal's face: big dark eyes, whiskers."""
    stamp(d, cx, cy, ('...ggggggg...',
                      '..ggGGGGGgg..',
                      '.gGGGGGGGGGg.',
                      '.gGkkGGGkkGg.',
                      '.gGkkGGGkkGg.',
                      '.gGGGkkkGGGg.',
                      'w.gppkkkppg.w',
                      '.wgpppkpppgw.',
                      '...ppppppp...'), {'g': SLATE[1], 'G': SLATE[0], 'p': CREAM[1], 'k': GAP, 'w': SLATE[2]})


def paw_mark(d, cx, cy):
    stamp(d, cx, cy, ('...kk.kk...',
                      '.k.kk.kk.k.',
                      'kk.......kk',
                      'k..kkkkk..k',
                      '..kkkkkkk..',
                      '..kkkkkkk..',
                      '...kkkkk...'), {'k': SLATE[3]})


def tern_mark(d, cx, cy):
    """An Arctic tern: a black cap, a red bill, a long forked tail."""
    stamp(d, cx, cy, ('ss..........',
                      '.sss....kk..',
                      '..ssssskkkk.',
                      '...sssswwrrr',
                      't.sswwwww...',
                      '.ttwwww.....',
                      't...........'), {'s': METAL[2], 'k': GAP, 'w': METAL[0], 'r': RED[0], 't': METAL[2]})


def polar_station():
    """On legs above the snow: white walls, an orange band, a mast and a dish."""
    p = Pic(80, 82, mid=38)
    foot, x0, x1, top, floor = 76, 6, 70, 34, 63

    def under(d, px):
        d.rectangle((x0 + 2, floor + 4, x1 - 2, foot - 4), fill=dark(SLATE[2]))
    p.part(under)
    for x in (x0 + 2, 33, x1 - 5):
        def leg(d, px):
            d.rectangle((x, floor + 3, x + 3, foot), fill=METAL[1])
            d.line((x, floor + 3, x, foot), fill=METAL[0])
            d.line((x + 3, floor + 3, x + 3, foot), fill=METAL[2])
            d.rectangle((x - 1, foot - 1, x + 4, foot), fill=METAL[2])
        p.part(leg)
    wall(p, x0, top, x1, floor, CREAM, 'plain', posts=False)

    def band(d, px):
        d.rectangle((x0, floor - 9, x1, floor - 5), fill=ORANGE[1])
        d.line((x0, floor - 9, x1, floor - 9), fill=ORANGE[0])
        d.line((x0, floor - 5, x1, floor - 5), fill=ORANGE[2])
        d.rectangle((x0, floor - 1, x1, floor), fill=METAL[2])
        for x in (26, 48):
            d.line((x, top + 3, x, floor - 10), fill=CREAM[2])
    p.part(band, False)
    window(p, 11, top + 7, 11, 8, ORANGE)
    window(p, 30, top + 7, 11, 8, ORANGE)
    door(p, 52, floor - 18, floor, 12, ORANGE, step=False)

    def steps(d, px):
        for i in range(4):
            d.rectangle((50, floor + 2 + i * 3, 65, floor + 3 + i * 3), fill=METAL[0])
            d.line((50, floor + 4 + i * 3, 65, floor + 4 + i * 3), fill=METAL[2])
    p.part(steps)

    def roof(d, px):  # rounded over, snow lying on it
        d.rounded_rectangle((x0 - 2, top - 14, x1 + 2, top + 1), 4, fill=ORANGE[1])
        d.rectangle((x0 - 2, top - 3, x1 + 2, top + 1), fill=ORANGE[1])
        d.line((x0 - 2, top + 1, x1 + 2, top + 1), fill=ORANGE[2])
        d.rounded_rectangle((x0, top - 14, x1, top - 5), 3, fill=SNOW[1])
        d.line((x0 + 3, top - 14, x1 - 3, top - 14), fill=SNOW[0])
        for x, w in ((x0 + 6, 9), (30, 6), (52, 10)):  # it hangs over the edge here and there
            d.rectangle((x, top - 5, x + w, top - 3), fill=SNOW[1])
            d.line((x + 1, top - 2, x + w - 1, top - 2), fill=SNOW[2])
    p.part(roof)

    def mast(d, px):
        d.rectangle((15, 5, 16, 25), fill=METAL[1])
        d.line((12, 8, 19, 8), fill=METAL[1])
        d.rectangle((11, 6, 12, 8), fill=RED[1])
        d.rectangle((19, 6, 20, 8), fill=RED[1])
        d.line((13, 14, 18, 14), fill=METAL[1])
    p.part(mast)

    def dish(d, px):
        d.rectangle((58, 19, 60, 26), fill=METAL[2])
        d.ellipse((50, 6, 66, 21), fill=METAL[1])
        d.ellipse((51, 7, 62, 17), fill=METAL[0])
        d.line((58, 13, 65, 6), fill=METAL[3])
        d.point((65, 6), fill=RED[0])
    p.part(dish)
    return p


def polar_centre():
    """A long rounded hut, dug in against the wind, with a big window on the ice."""
    p = Pic(76, 66, mid=37)
    foot, x0, x1, top = 60, 5, 69, 36

    def hut_(d, px):  # its rounded roof comes right down over the sides
        d.rounded_rectangle((x0, 18, x1, foot + 12), 14, fill=ORANGE[1])
        d.rectangle((x0, foot + 1, x1, foot + 13), fill=(0, 0, 0, 0))
        d.rounded_rectangle((x0 + 1, 18, x1 - 1, 40), 13, fill=ORANGE[0])
        d.rounded_rectangle((x0 + 1, 24, x1 - 1, 60), 13, fill=ORANGE[1])
        d.rectangle((x0 + 1, 48, x1 - 1, foot), fill=ORANGE[1])
        for x in range(x0 + 11, x1 - 5, 11):
            d.line((x, 19, x, foot), fill=ORANGE[2])
        d.line((x1, 32, x1, foot), fill=ORANGE[2])
    p.part(hut_)

    def snow(d, px):
        d.polygon([(x0 + 8, 23), (x0 + 13, 18), (x1 - 13, 18), (x1 - 8, 23), (x1 - 16, 25), (x1 - 23, 23), (x1 - 31, 26), (x0 + 28, 24), (x0 + 19, 27)], fill=SNOW[1])
        d.line((x0 + 13, 18, x1 - 13, 18), fill=SNOW[0])
    p.part(snow, False)

    def front(d, px):
        d.rectangle((13, top, 61, foot), fill=CREAM[1])
        d.line((13, top, 61, top), fill=CREAM[2])
        d.line((13, top + 1, 13, foot), fill=CREAM[0])
        d.rectangle((13, foot - 2, 61, foot), fill=STONE[2])
    p.part(front)

    def pane(d, px):
        d.rectangle((17, top + 5, 38, foot - 6), fill=dark(ORANGE[1]))
        d.rectangle((18, top + 6, 37, foot - 7), fill=GLASS[1])
        d.rectangle((18, foot - 9, 37, foot - 7), fill=GLASS[2])
        d.line((27, top + 6, 27, foot - 7), fill=dark(ORANGE[1]))
        for x in (20, 30):
            d.line((x, top + 10, x + 3, top + 7), fill=GLASS[0])
        d.line((17, foot - 5, 38, foot - 5), fill=ORANGE[0])
    p.part(pane, False)
    p.glow(18, top + 6, 37, foot - 7)
    door(p, 45, foot - 18, foot, 12, NAVY)
    sign(p, 27, 5, 21, 14, seal_mark)

    def drift(d, px):  # snow blown up against it
        d.pieslice((-3, foot - 9, 14, foot + 9), 180, 360, fill=SNOW[1])
        d.pieslice((60, foot - 7, 75, foot + 7), 180, 360, fill=SNOW[1])
        d.arc((-3, foot - 9, 14, foot + 9), 200, 300, fill=SNOW[0])
        d.arc((60, foot - 7, 75, foot + 7), 200, 300, fill=SNOW[0])
        d.rectangle((0, foot + 1, 75, foot + 5), fill=(0, 0, 0, 0))
    p.part(drift)
    return p


def lair(p, x0, x1, y0, foot, hole=True):
    """A mound of packed snow; its way in, in shadow."""
    def mound(d, px):
        w = x1 - x0
        d.polygon([(x0, foot), (x0, foot - 5), (x0 + w * .12, y0 + 7), (x0 + w * .3, y0 + 1), (x0 + w * .55, y0), (x0 + w * .8, y0 + 4),
                   (x1 - 1, foot - 7), (x1, foot)], fill=SNOW[1])
        d.polygon([(x0 + w * .16, y0 + 8), (x0 + w * .32, y0 + 1), (x0 + w * .56, y0), (x0 + w * .7, y0 + 3), (x0 + w * .4, y0 + 6)], fill=SNOW[0])
        d.polygon([(x1 - w * .2, y0 + 7), (x1 - 1, foot - 7), (x1, foot), (x1 - w * .3, foot)], fill=SNOW[2])
        d.line((x0, foot, x1, foot), fill=SNOW[2])
        for a, b in ((.2, .55), (.62, .38)):
            d.line((x0 + w * a, y0 + (foot - y0) * b, x0 + w * a + 3, y0 + (foot - y0) * b), fill=SNOW[2])
    p.part(mound)
    if hole:
        def way_in(d, px):
            c = (x0 + x1) // 2
            d.pieslice((c - 6, foot - 10, c + 6, foot + 8), 180, 360, fill=NAVY[3])
            d.arc((c - 7, foot - 11, c + 7, foot + 9), 190, 350, fill=SNOW[3])
            d.rectangle((c - 8, foot + 1, c + 8, foot + 9), fill=(0, 0, 0, 0))
        p.part(way_in, False)


def seal_zone(level=1):
    p = Pic(56, 50, mid=27)
    foot = 44
    if level > 1:  # a fence of planks to break the wind
        def fence(d, px):
            for i in range(3 + 2 * (level == 3)):
                x = 6 + i * 5
                d.rectangle((x, 18 + i % 2, x + 3, 36), fill=WOOD[1])
                d.line((x, 18 + i % 2, x, 36), fill=WOOD[0])
            d.rectangle((5, 23, 10 + 5 * (2 + 2 * (level == 3)), 24), fill=WOOD[2])
        p.part(fence)
    if level == 3:
        lair(p, 7, 27, 24, 40, hole=False)
    if level == 1:
        lair(p, 10, 40, 24, foot)
    else:
        lair(p, 8 if level == 2 else 16, 42 if level == 2 else 46, 22, foot)

    def water(d, px):  # a breathing hole in the ice
        x = 1 if level == 1 else 0
        d.ellipse((x, foot - 5, x + 9, foot), fill=WATER[2])
        d.arc((x, foot - 5, x + 9, foot), 180, 350, fill=SNOW[3])
        d.line((x + 3, foot - 2, x + 6, foot - 2), fill=WATER[0])
    p.part(water)

    def post(d, px):
        d.rectangle((44, 18, 46, foot - 1), fill=WOOD[1])
        d.line((44, 18, 44, foot - 1), fill=WOOD[0])
    p.part(post)
    sign(p, 35, 6, 19, 13, seal_mark)
    return p


def den_area():
    """A hollow among the rocks, snow lying over it, and a sign asking for quiet."""
    p = Pic(54, 48, mid=25)
    foot = 43

    def rocks(d, px):
        d.polygon([(4, foot), (4, 32), (9, 23), (17, 18), (28, 17), (36, 22), (41, 32), (41, foot)], fill=STONE[1])
        d.polygon([(4, 32), (9, 23), (17, 18), (22, 24), (12, 30), (7, foot - 6)], fill=STONE[0])
        d.polygon([(36, 22), (41, 32), (41, foot), (33, foot), (34, 31)], fill=STONE[2])
        d.line((14, 33, 11, foot - 2), fill=STONE[2])
        d.line((4, foot, 41, foot), fill=STONE[2])
    p.part(rocks)

    def cave(d, px):
        d.pieslice((13, 26, 32, foot + 16), 180, 360, fill=GAP)
        d.rectangle((12, foot + 1, 33, foot + 17), fill=(0, 0, 0, 0))
    p.part(cave, False)

    def snow(d, px):
        d.polygon([(8, 25), (16, 18), (28, 16), (36, 21), (38, 26), (33, 24), (29, 26), (24, 22), (18, 25), (13, 24), (10, 28)], fill=SNOW[1])
        d.line((16, 18, 28, 16), fill=SNOW[0])
        d.line((11, 23, 16, 18), fill=SNOW[0])
    p.part(snow)

    def post(d, px):
        d.rectangle((43, 18, 45, foot), fill=WOOD[1])
        d.line((43, 18, 43, foot), fill=WOOD[0])
    p.part(post)
    sign(p, 35, 6, 17, 12, paw_mark)
    return p


def tern_area():
    """Bare stones, two scrapes with eggs in them, and a sign."""
    p = Pic(48, 44, mid=22)
    foot = 38

    def ground(d, px):
        d.ellipse((3, 21, 41, foot + 1), fill=STONE[2])
        d.ellipse((4, 21, 38, foot - 2), fill=STONE[1])
        for x, y in ((9, 26), (30, 25), (21, 24), (34, 31), (13, 34)):
            d.rectangle((x, y, x + 1, y), fill=STONE[0])
    p.part(ground)

    def nest(cx, cy, eggs):
        def draw(d, px):
            d.ellipse((cx - 7, cy - 3, cx + 7, cy + 4), fill=STONE[0])
            d.ellipse((cx - 5, cy - 2, cx + 5, cy + 3), fill=MUD[2])
            for i in range(8):
                a = math.pi * i / 4 + .3
                d.point((round(cx + 6 * math.cos(a)), round(cy + 3 * math.sin(a))), fill=STONE[2])
            for i in range(eggs):
                x = cx - 1 + (i - (eggs - 1) / 2) * 4
                d.ellipse((x, cy - 2, x + 2, cy + 1), fill=SAND[0])
                d.point((x + 1, cy), fill=MUD[1])
        p.part(draw, False)
    nest(14, 30, 2)
    nest(29, 33, 1)

    def post(d, px):
        d.rectangle((35, 15, 37, 29), fill=WOOD[1])
        d.line((35, 15, 35, 29), fill=WOOD[0])
    p.part(post)
    sign(p, 26, 4, 19, 12, tern_mark)
    return p


def core_drill():
    """Three legs over a hole in the old ice; the cores it has brought up lie in their rack."""
    p = Pic(56, 62, mid=26)
    foot = 56

    def hole(d, px):
        d.ellipse((15, foot - 8, 37, foot), fill=SNOW[2])
        d.ellipse((20, foot - 6, 32, foot - 2), fill=NAVY[2])
    p.part(hole)

    def far_leg(d, px):
        d.line((26, 8, 26, foot - 10), fill=METAL[2], width=2)
    p.part(far_leg)

    def drill(d, px):
        d.rectangle((24, 24, 28, foot - 5), fill=METAL[0])
        for y in range(28, foot - 5, 4):
            d.line((24, y + 1, 28, y - 1), fill=METAL[2])
        d.rectangle((21, 18, 31, 27), fill=ORANGE[1])
        d.line((21, 18, 31, 18), fill=ORANGE[0])
        d.line((21, 27, 31, 27), fill=ORANGE[2])
        d.rectangle((24, 21, 28, 24), fill=METAL[2])
    p.part(drill)
    for a, b in ((26, 10), (27, 43)):
        def leg(d, px):
            for x, y in line_of((a, 7), (b, foot - 1)):
                d.rectangle((x - 1, y, x + 1, y), fill=METAL[1])
                d.point((x - 1, y), fill=METAL[0])
        p.part(leg)

    def cap(d, px):
        d.rectangle((23, 4, 30, 9), fill=METAL[1])
        d.line((23, 4, 30, 4), fill=METAL[0])
        d.rectangle((26, 1, 27, 3), fill=RED[0])
    p.part(cap)

    def rack(d, px):  # layer on layer of old ice
        d.rectangle((38, foot - 14, 54, foot), fill=WOOD[1])
        d.line((38, foot - 14, 54, foot - 14), fill=WOOD[0])
        for y in (foot - 11, foot - 7, foot - 3):
            d.rectangle((40, y - 1, 52, y + 1), fill=SNOW[0])
            for x, c in ((42, 1), (45, 2), (47, 1), (50, 2)):
                d.line((x, y - 1, x, y + 1), fill=(WATER[0], WATER[1])[c - 1])
    p.part(rack)
    return p


HOME = {'tent': tent, 'house': house, 'house_2': lambda: house(2), 'house_3': lambda: house(3),
        'recycling_centre': recycling, 'recycling_centre_2': lambda: recycling(2), 'recycling_centre_3': lambda: recycling(3),
        'turtle_sanctuary/turtle_protection_area': turtle_area, 'turtle_sanctuary/turtle_protection_area_2': lambda: turtle_area(2),
        'turtle_sanctuary/turtle_protection_area_3': lambda: turtle_area(3), 'dolphin_viewing_area': dolphin_area,
        'marine_rescue_station': rescue_station, 'source/box_return_depot': box_depot,
        'people/field_camp': field_camp, 'people/lighthouse': lighthouse}
KELP_FOREST = {'kelp_research_platform/kelp_research_platform': kelp_platform, 'kelp_discovery_centre/kelp_discovery_centre': kelp_centre,
               'kelp_restoration_site/kelp_restoration_site': kelp_site, 'otter_habitat/otter_habitat': otter_habitat,
               'source/refill_bar': refill_stall, 'people/hut': hut}
MANGROVE = {'eco_lodge/eco_lodge': eco_lodge, 'waterworks_station/waterworks_station': waterworks,
            'water_gate/water_gate_open': water_gate, 'water_gate/water_gate_closed': lambda: water_gate(True),
            'crab_habitat/crab_habitat': crab_habitat, 'crocodile_zone/crocodile_zone': croc_zone,
            'source/weaving_workshop': weaving}
MENDING = {'people/lighthouse_out': lambda: lighthouse(True), 'mending/bucket': bucket,
           **{'mending/%s%s' % (n, '' if ok else '_broken'): (lambda f=f, ok=ok: f(ok)) for n, f in
              (('jetty', old_jetty), ('boardwalk', boardwalk), ('dive_raft', dive_raft)) for ok in (False, True)},
           'mending/well': well,
           'mending/weather_mast_broken': weather_mast, **{'mending/weather_mast_%d' % i: (lambda i=i: weather_mast(True, i)) for i in range(4)}}
REEF = {'reef/coral_restoration_lab': coral_lab, 'reef/coral_restoration_site': coral_site, 'reef/reef_diving_centre': diving_centre,
        'reef/glassworks': glassworks, 'reef/seagrass_protection_area': seagrass_area, 'reef/shark_protection_zone': shark_zone,
        'reef/water_treatment_facility': water_works_clams, 'source/filter_workshop': filter_workshop}
DEEP_SEA = {'deep/deep_camera': deep_camera, 'deep/deep_camera_baited': lambda: deep_camera(True), 'deep/hydrophone_buoy': hydrophone,
            'deep/deep_sanctuary': deep_sanctuary, 'deep/deep_discovery_centre': deep_centre, 'deep/deep_ocean_outpost': deep_outpost,
            'source/net_return_point': net_return, 'people/dive_control': dive_control}
POLAR = {'polar/polar_research_station': polar_station, 'polar/polar_research_centre': polar_centre, 'polar/seal_pupping_zone': seal_zone,
         'polar/seal_pupping_zone_2': lambda: seal_zone(2), 'polar/seal_pupping_zone_3': lambda: seal_zone(3), 'polar/quiet_den_area': den_area,
         'polar/tern_nesting_area': tern_area, 'polar/ice_core_drill': core_drill}
ALL = {**HOME, **KELP_FOREST, **MANGROVE, **MENDING, **REEF, **DEEP_SEA, **POLAR}

# How far below the middle of its tiles each one's foot is, in game pixels (31: two tiles deep, less
# a little ground in front). People's places stand on their picture's bottom edge instead.
FEET = {'tent': 17, 'house': 22, 'house_2': 22, 'house_3': 22, 'dolphin_viewing_area': 29, 'source/box_return_depot': 21,
        'kelp_discovery_centre/kelp_discovery_centre': 27, 'kelp_restoration_site/kelp_restoration_site': 14, 'source/refill_bar': 21,
        'crab_habitat/crab_habitat': 15, 'crocodile_zone/crocodile_zone': 14, 'eco_lodge/eco_lodge': 24, 'source/weaving_workshop': 21,
        'water_gate/water_gate_open': 14, 'water_gate/water_gate_closed': 14, 'reef/coral_restoration_site': 15,
        'reef/reef_diving_centre': 23, 'reef/glassworks': 23, 'reef/seagrass_protection_area': 29, 'reef/shark_protection_zone': 15,
        'reef/water_treatment_facility': 23, 'source/filter_workshop': 23, 'deep/deep_camera': 15, 'deep/deep_camera_baited': 15,
        'deep/hydrophone_buoy': 15, 'deep/deep_sanctuary': 15, 'deep/deep_discovery_centre': 18, 'deep/deep_ocean_outpost': 29,
        'source/net_return_point': 21, 'polar/polar_research_station': 26, 'polar/polar_research_centre': 18, 'polar/seal_pupping_zone': 14,
        'polar/seal_pupping_zone_2': 14, 'polar/seal_pupping_zone_3': 14, 'polar/quiet_den_area': 14, 'polar/tern_nesting_area': 14,
        'polar/ice_core_drill': 15}
DEEP = 31


def redrawn(path):
    """Whether this picture is drawn here now: the older tools that cut pictures leave it alone."""
    return path.replace('\\', '/').split('assets/buildings/')[-1].rsplit('.', 1)[0] in ALL


# --- Saving ---

LIGHTS = [(206, 116, 44), (240, 160, 66), (255, 203, 105), (255, 236, 168)]
GLOW = (255, 170, 84)
TANK = [(50, 106, 136), (76, 146, 168), (122, 190, 198), (184, 228, 222)]  # (a big fish tank glows blue)
TANK_GLOW = (110, 190, 200)


def lum(c):
    return .3 * c[0] + .59 * c[1] + .11 * c[2]


def lit(pic):
    """Only what glows: its panes in warm tones (the lighter the glass, the lighter), and a soft edge."""
    px, out, on = pic.im.load(), Image.new('RGBA', pic.im.size, (0, 0, 0, 0)), {}
    for x0, y0, x1, y1, colours in pic.panes:
        for y in range(y0, y1 + 1):
            for x in range(x0, x1 + 1):
                if px[x, y][3] and px[x, y][:3] in colours:
                    if len(colours) == 1:  # an opening: brightest low in its middle, a lamp on the floor
                        far = math.hypot((x - (x0 + x1) / 2) / (x1 - x0) * 2.4, (y - y1 + 5) / (y1 - y0) * 1.8)
                        tone = 3 if far < .22 else 2 if far < .5 else 1 if far < .85 else 0
                    else:
                        tone = 3 - sorted(colours, key=lum, reverse=True).index(px[x, y][:3])
                    on[x, y] = (TANK if colours[0] == WATER[0] else LIGHTS)[tone] + (255,)
    for y in range(out.height):
        for x in range(out.width):
            if (x, y) in on:
                out.putpixel((x, y), on[x, y])
            elif px[x, y][3]:
                near = min((abs(x - a) + abs(y - b) for a in range(x - 3, x + 4) for b in range(y - 3, y + 4) if (a, b) in on), default=9)
                if near <= 3:
                    out.putpixel((x, y), (TANK_GLOW if all(c[:3] in TANK for c in on.values()) else GLOW) + ({1: 100, 2: 60, 3: 30}[near],))
    return out


def shut(pic):
    out = Image.new('RGBA', pic.im.size, (0, 0, 0, 0))
    d, (x0, y0, x1, y1) = ImageDraw.Draw(out), pic.shutter
    d.rectangle((x0, y0, x1, y1), fill=METAL[2])
    for y in range(y0, y1, 3):
        d.line((x0, y, x1, y), fill=METAL[1])
        d.line((x0, y + 2, x1, y + 2), fill=METAL[3])
    d.line((x0, y1, x1, y1), fill=dark(METAL[2]))
    d.rectangle(((x0 + x1) // 2 - 1, y1 - 3, (x0 + x1) // 2 + 2, y1 - 3), fill=dark(METAL[2]))
    return out


def save(name, pic, folder):
    """At twice the size, its foot and middle where they belong."""
    if name.startswith('mending/'):  # (the whole canvas: broken and mended line up)
        pic.im.resize((pic.im.width * 2, pic.im.height * 2), 0).save(os.path.join(folder, name + '.png'))
        return 0, 0
    left, top, right, bottom = pic.im.getbbox()
    mid = pic.mid if pic.mid is not None else (left + right) / 2
    wide = math.ceil(max(mid - left, right - mid)) + 1
    place = name.startswith('people/')
    foot = FEET.get(name, DEEP)
    tall = bottom - top + 4 if place else 2 * max(foot, bottom - top - foot) + 2
    at = (round(wide - mid) * 2, (tall - 3 - bottom if place else tall // 2 + foot - bottom) * 2)
    for kind, im in (('', pic.im), ('_lit', lit(pic) if pic.panes else None), ('_shut', shut(pic) if pic.shutter else None)):
        if im:
            out = Image.new('RGBA', (wide * 4, tall * 2), (0, 0, 0, 0))
            out.alpha_composite(im.crop(im.getbbox()).resize([2 * v for v in (im.getbbox()[2] - im.getbbox()[0], im.getbbox()[3] - im.getbbox()[1])], 0),
                                (at[0] + im.getbbox()[0] * 2, at[1] + im.getbbox()[1] * 2))
            out.save(os.path.join(folder, name + kind + '.png'))
    return at


if __name__ == '__main__':
    if len(sys.argv) > 1:
        for name, draw in ALL.items():
            draw().im.save(os.path.join(sys.argv[1], os.path.basename(name) + '.png'))
    else:
        for name, draw in ALL.items():
            pic = draw()
            at = save(name, pic, os.path.join(os.path.dirname(__file__), '..', 'assets', 'buildings'))
            print(name, 'x + %d, y + %d' % at)  # (to work out a door or a lamp: 2 x the drawing's pixel, plus this)
