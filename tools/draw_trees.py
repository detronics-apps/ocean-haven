"""The trees and plants, drawn by hand pixel by pixel like the people and animals (the owner: the
old ones, cut from bigger painted pictures, didn't fit): one pixel = one game pixel, an even one-pixel
line in a very dark shade of each part's own colour, three flat tones a part and nothing in between,
light from the top left, seen mostly from the front with a little of the top, colours no brighter
than the island's own ground.

    python tools/draw_trees.py      -> assets/environment/vegetation/*.png

Every picture is CANVAS big with the foot of the trunk at FOOT, so the scenes share one offset.
"""
import math
import os
import random

from PIL import Image, ImageDraw

OUT = os.path.join(os.path.dirname(__file__), '..', 'assets', 'environment', 'vegetation')
CANVAS = (56, 72)
FOOT = (28, 68)

# Light, middle, dark.
BARK = [(168, 124, 86), (134, 94, 66), (98, 68, 50)]
RED_BARK = [(158, 108, 78), (124, 82, 62), (90, 58, 48)]
PALE_BARK = [(196, 188, 170), (166, 156, 142), (128, 118, 110)]
ROOT = [(146, 112, 80), (116, 88, 64), (86, 64, 50)]
PALM = [(118, 158, 88), (84, 128, 74), (60, 98, 62)]
PALM_BACK = [(94, 136, 78), (68, 110, 66), (50, 84, 56)]
PALM_FRONT = [(130, 170, 94), (94, 138, 78), (66, 106, 66)]
SPRUCE = [(104, 146, 104), (74, 116, 90), (52, 88, 74)]
MANGROVE = [(122, 158, 84), (88, 128, 70), (62, 98, 60)]
PISONIA = [(148, 176, 92), (112, 146, 76), (80, 114, 64)]
PINE = [(112, 150, 108), (80, 120, 92), (58, 92, 76)]
WILLOW = [(140, 160, 92), (106, 130, 76), (78, 102, 62)]


def new():
    im = Image.new('RGBA', CANVAS, (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def dark(c):
    return tuple(round(v * .24 + k) for v, k in zip(c[:3], (6, 4, 8))) + (255,)


def lined(im):
    """A full one-pixel line round it, a very dark shade of whatever it goes round."""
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


def trunk(points, bark, rings=0):
    """A trunk through `points` [(x, y, half its width)], round: lit on the left, shaded on the right."""
    im, d = new()
    for (x0, y0, r0), (x1, y1, r1) in zip(points, points[1:]):
        steps = max(1, abs(y1 - y0), abs(x1 - x0)) * 2
        for i in range(int(steps) + 1):
            u = i / steps
            x, y, r = x0 + (x1 - x0) * u, round(y0 + (y1 - y0) * u), r0 + (r1 - r0) * u
            a, b = round(x - r), round(x + r)
            for c in range(a, b + 1):
                k = (c - a) / max(1, b - a)
                d.point((c, y), bark[0] if k < .3 else bark[1] if k < .72 else bark[2])
    if rings:
        px = im.load()
        ys = [y for y in range(im.height) if any(px[x, y][3] for x in range(im.width))]
        for y in ys[rings:-3:rings]:
            row = [x for x in range(im.width) if px[x, y][3]]
            for x in row[1:]:
                px[x, y] = bark[2] + (255,)
    return lined(im)


def crown(lobes, green, marks=0, seed=1):
    """Leaves as a few round clumps [(x, y, rx, ry)], the back ones first: each one lit at the top left,
    a darker edge under it where it lies over the next. `marks`: how many small leaf marks."""
    im, d = new()
    px = im.load()
    for cx, cy, rx, ry in lobes:
        bumps = max(6, round((rx + ry) * .62))
        for y in range(math.floor(cy - ry) - 2, math.ceil(cy + ry) + 3):
            for x in range(math.floor(cx - rx) - 2, math.ceil(cx + rx) + 3):
                if not (0 <= x < im.width and 0 <= y < im.height):
                    continue
                u, v = (x - cx) / rx, (y - cy) / ry
                # a leafy edge: little bumps round it
                bump = .16 * abs(math.sin(math.atan2(v, u) * bumps / 2 + cx)) - .1
                far = math.hypot(u, v) - bump
                if far > 1:
                    # a soft fold where this clump lies over the one behind it
                    if far < 1 + 1.3 / min(rx, ry) and px[x, y][3]:
                        px[x, y] = green[2] + (255,)
                    continue
                light = -u * .5 - v * .9 + bump
                px[x, y] = green[0 if light > .4 else 1 if light > -.45 else 2] + (255,)
    rng = random.Random(seed)
    done = []
    for attempt in range(marks * 40):
        if len(done) >= marks:
            break
        cx, cy, rx, ry = rng.choice(lobes)
        x, y = round(cx + rng.uniform(-.7, .7) * rx), round(cy + rng.uniform(-.7, .7) * ry)
        spots = [(x, y), (x + 1, y + 1), (x + 2, y)]
        if any(not (0 <= a < im.width and 0 <= b < im.height) or not px[a, b][3] for a, b in spots) \
                or any(abs(x - a) < 5 and abs(y - b) < 4 for a, b in done):
            continue
        tone = green.index(px[x, y][:3])
        for a, b in spots:
            px[a, b] = green[min(tone + 1, 2) if tone < 2 else 1] + (255,)
        done.append((x, y))
    return lined(im)


def frond(top, bend, tip, width, green):
    """A palm leaf: an arch from `top` over `bend` to `tip`, notched along its edges, a rib down it."""
    im, d = new()
    n = 44
    mid = [((1 - u) ** 2 * top[0] + 2 * u * (1 - u) * bend[0] + u * u * tip[0],
            (1 - u) ** 2 * top[1] + 2 * u * (1 - u) * bend[1] + u * u * tip[1]) for u in (i / n for i in range(n + 1))]
    one, two = [], []
    for i, (x, y) in enumerate(mid):
        u = i / n
        a, b = mid[max(0, i - 1)], mid[min(n, i + 1)]
        dx, dy = b[0] - a[0], b[1] - a[1]
        length = math.hypot(dx, dy) or 1
        nx, ny = -dy / length, dx / length
        r = width * math.sin(math.pi * min(1, u * .86 + .14)) ** .6 * (1 - .4 * ((u * 4.5) % 1))
        one.append((x + nx * r, y + ny * r))
        two.append((x - nx * r, y - ny * r))
    mx, my = mid[n // 2]
    lit, shade = (one, two) if (one[n // 2][0] - mx) * -.6 + (one[n // 2][1] - my) * -1.4 > 0 else (two, one)
    d.polygon(lit + mid[::-1], fill=green[0])
    d.polygon(shade + mid[::-1], fill=green[1])
    px = im.load()
    for x, y in mid[4:-4]:
        x, y = round(x), round(y)
        if 0 <= x < im.width and 0 <= y < im.height and px[x, y][3]:
            px[x, y] = green[2] + (255,)
    return lined(im)


def stack(*layers):
    im, _ = new()
    for layer in layers:
        im.alpha_composite(layer)
    return im


# --- The palm (Starting Island) ---
def palm():
    top = (29, 21)
    at = lambda x, y: (top[0] + x, top[1] + y)
    leaf = lambda tip, bend, width, green: frond(top, at(*bend), at(*tip), width, green)
    nuts, d = new()
    for x, y in ((-5, 6), (2, 6), (-1, 8)):
        d.rectangle((top[0] + x, top[1] + y, top[0] + x + 2, top[1] + y + 2), fill=BARK[2])
        d.point((top[0] + x, top[1] + y), BARK[0])
    return stack(
        trunk([(29.5, 26, 1.5), (28, 38, 1.8), (26.4, 53, 2.2), (26, 65, 2.6), (26, 68, 3.8)], BARK, 6),
        *[leaf(t, b, 3.6, PALM_BACK) for t, b in (((0, -16), (-1, -9)), ((-14, -13), (-10, -9)), ((14, -13), (10, -9)))],
        *[leaf(t, b, 4, PALM) for t, b in (((-23, 1), (-14, -13)), ((23, 1), (14, -13)), ((-20, 15), (-18, -5)), ((20, 15), (18, -5)))],
        lined(nuts),
        *[leaf(t, b, 3.8, PALM_FRONT) for t, b in (((-12, 20), (-11, -1)), ((12, 20), (11, -1)), ((3, 15), (3, 1)))])


def palm_young():
    top = (29, 41)
    at = lambda x, y: (top[0] + x, top[1] + y)
    leaf = lambda tip, bend, width, green: frond(top, at(*bend), at(*tip), width, green)
    return stack(
        trunk([(29, 43, 1), (27.5, 58, 1.4), (27.5, 66, 1.8), (27.5, 68, 2.6)], BARK, 6),
        *[leaf(t, b, 2.8, PALM_BACK) for t, b in (((0, -12), (-1, -7)), ((-10, -9), (-7, -7)), ((10, -9), (7, -7)))],
        *[leaf(t, b, 3, PALM) for t, b in (((-15, 3), (-9, -9)), ((15, 3), (9, -9)))],
        *[leaf(t, b, 3, PALM_FRONT) for t, b in (((-9, 12), (-9, -2)), ((9, 12), (9, -2)))])


def palm_sapling():
    top = (28, 64)
    at = lambda x, y: (top[0] + x, top[1] + y)
    leaf = lambda tip, bend, width, green: frond(top, at(*bend), at(*tip), width, green)
    nut, d = new()
    d.ellipse((24, 63, 32, 68), fill=BARK[1])
    d.line((25, 66, 31, 66), fill=BARK[2])
    d.line((26, 64, 28, 64), fill=BARK[0])
    return stack(lined(nut), leaf((0, -14), (-1, -7), 2.4, PALM_BACK), leaf((-9, -8), (-5, -9), 2.4, PALM),
                 leaf((9, -8), (5, -9), 2.4, PALM))


# --- The coastal conifer (Kelp Forest): a spruce, its boughs in skirts ---
def skirt(cx, top, bottom, half, green, seed):
    """One round of boughs: a cone's side, its lower edge curved (seen a little from above) in points."""
    im, d = new()
    px = im.load()
    rng = random.Random(seed)
    points = max(3, round(half / 2.6))
    for y in range(top, bottom + 5):
        for x in range(cx - half - 1, cx + half + 2):
            u = (x - cx) / half
            if abs(u) > 1 or not 0 <= x < im.width:
                continue
            hang = bottom + 3.4 * math.sqrt(1 - u * u) - 2.4 + 1.5 * math.cos((u * points) * math.pi)
            start = top + (bottom - top) * abs(u) ** 1.25
            if start <= y <= hang:
                k = (y - start) / max(1, hang - start)
                shadow = 2 if y > hang - 1.6 or (u > .55 and k > .3) else 1
                px[x, y] = green[0 if (k < .42 and u < .35) else shadow] + (255,)
    for i in range(round(half / 3)):  # a few needles
        x, y = cx + rng.randint(-half + 3, half - 3), rng.randint(top + 3, bottom)
        if px[x, y][3] and px[x, y + 1][3]:
            px[x, y] = px[x, y + 1] = green[2] + (255,)
    return lined(im)


def spruce(rounds, foot):
    trunk_ = trunk([(28, 58, foot), (28, 66, foot), (28, 68, foot + 1)], RED_BARK)
    return stack(trunk_, *[skirt(28, t, b, h, SPRUCE, i) for i, (t, b, h) in enumerate(rounds)])


def coastal():
    return spruce([(38, 59, 19), (29, 49, 16), (20, 38, 13), (12, 28, 10), (4, 18, 6)], 2.1)


def coastal_young():
    return spruce([(48, 61, 12), (39, 53, 10), (30, 43, 7)], 1.4)


def coastal_sapling():
    return spruce([(56, 65, 6), (50, 59, 4)], 1)


# --- The red mangrove (Mangrove Coast): a wide crown on arching prop roots ---
def roots(knee, feet):
    im, _ = new()
    for i, (x, y) in enumerate(feet):
        a = (28 + (x - 28) * .15, knee)
        b = (x, knee + (y - knee) * .15)
        leg, d = new()
        n = 24
        for k in range(n + 1):
            u = k / n
            px, py = (1 - u) ** 2 * a[0] + 2 * u * (1 - u) * b[0] + u * u * x, (1 - u) ** 2 * a[1] + 2 * u * (1 - u) * b[1] + u * u * y
            d.rectangle((round(px), round(py), round(px) + 1, round(py) + 1), fill=ROOT[1] if x >= 28 else ROOT[0])
        im.alpha_composite(lined(leg))
    return im


def mangrove():
    return stack(
        roots(49, [(13, 63), (43, 63), (18, 67), (38, 67), (24, 69), (32, 69)]),
        trunk([(28, 36, 1.8), (28, 46, 2), (28, 52, 2.8)], ROOT),
        crown([(28, 22, 11, 7), (17, 26, 9, 7), (39, 26, 9, 7), (11, 33, 7, 6), (45, 33, 7, 6), (28, 29, 10, 7), (20, 36, 9, 6), (36, 36, 9, 6), (28, 39, 8, 5)], MANGROVE, 8, 3))


def mangrove_young():
    return stack(
        roots(58, [(20, 67), (36, 67), (25, 69), (31, 69)]),
        trunk([(28, 50, 1.6), (28, 60, 2)], ROOT),
        crown([(28, 40, 8, 6), (21, 45, 6, 5), (35, 45, 6, 5), (28, 49, 8, 5)], MANGROVE, 3, 5))


def leaf_pair(foot, stem, green, bark):
    """A seedling: a stem and two leaves spreading from its top, one bud between them."""
    im, _ = new()
    s, d = new()
    d.rectangle((28, foot - stem, 29, foot), fill=bark[1])
    d.line((28, foot - stem, 28, foot), fill=bark[0])
    im.alpha_composite(lined(s))
    top = (28.5, foot - stem)
    for side in (-1, 1):
        im.alpha_composite(frond(top, (top[0] + side * 4, top[1] - 6), (top[0] + side * 10, top[1] - 3), 2.8, green))
    return im


def mangrove_sapling():
    return leaf_pair(68, 13, MANGROVE, ROOT)


# --- The pisonia (Tropical Reef): a big round crown on a pale trunk ---
def pisonia():
    return stack(
        trunk([(28, 40, 2.4), (28, 58, 2.6), (28, 65, 3.2), (28, 68, 4.6)], PALE_BARK),
        crown([(28, 13, 11, 8), (17, 20, 9, 8), (39, 20, 9, 8), (11, 31, 8, 8), (45, 31, 8, 8), (28, 33, 10, 8), (28, 24, 11, 8),
               (19, 36, 9, 8), (37, 36, 9, 8), (28, 41, 9, 7)], PISONIA, 9, 7))


def pisonia_young():
    return stack(
        trunk([(28, 52, 1.6), (28, 66, 2), (28, 68, 3)], PALE_BARK),
        crown([(28, 35, 8, 7), (20, 42, 6, 6), (36, 42, 6, 6), (28, 47, 8, 6)], PISONIA, 3, 2))


def pisonia_sapling():
    return leaf_pair(68, 8, PISONIA, PALE_BARK)


# --- The shore pine (Deep Sea): bent by the wind, its needles in flat pads ---
def pine():
    return stack(
        trunk([(32, 32, 1.4), (39, 38, 1.4)], RED_BARK),
        crown([(41, 38, 9, 5)], PINE, 1, 4),
        trunk([(22, 68, 3.2), (24, 60, 2.2), (31, 50, 1.9), (31, 40, 1.7), (27, 30, 1.6), (30, 22, 1.5)], RED_BARK),
        trunk([(29, 50, 1.4), (17, 47, 1.4)], RED_BARK),
        crown([(12, 45, 7, 5), (19, 46, 8, 5)], PINE, 2, 1),
        crown([(18, 27, 9, 5), (39, 25, 9, 5), (28, 28, 9, 5)], PINE, 3, 9),
        crown([(35, 11, 9, 5), (24, 15, 8, 5), (41, 16, 7, 4), (32, 18, 8, 4)], PINE, 3, 6))


def pine_young():
    return stack(
        trunk([(25, 68, 2.4), (28, 59, 1.8), (30, 50, 1.6), (28, 44, 1.5)], RED_BARK),
        crown([(18, 57, 6, 4), (22, 57, 6, 4)], PINE, 1, 1),
        crown([(36, 51, 7, 4)], PINE, 1, 2),
        crown([(24, 42, 7, 5), (31, 41, 9, 6)], PINE, 3, 3))


def pine_sapling():
    return stack(trunk([(28, 64, 1), (28, 68, 1.4)], RED_BARK), crown([(25, 60, 5, 4), (31, 60, 5, 4), (28, 57, 5, 5)], PINE, 1, 2))


# --- The polar willow (Polar Ocean): a mat a few centimetres high, with fluffy catkins ---
def willow(lobes, catkins, seed):
    im = crown(lobes, WILLOW, max(1, len(lobes)), seed)
    top, d = new()
    for x, y in catkins:
        d.rectangle((x, y - 2, x + 1, y), fill=(214, 200, 164))
        d.point((x, y - 2), (232, 222, 194))
    return stack(im, lined(top))


def willow_grown():
    return willow([(28, 60, 9, 5), (17, 63, 8, 4), (39, 63, 8, 4), (28, 64, 13, 4)], [(20, 60), (29, 57), (37, 61)], 3)


def willow_young():
    return willow([(24, 64, 6, 4), (32, 64, 6, 4), (28, 63, 6, 4)], [(28, 61)], 4)


def willow_sapling():
    return willow([(28, 66, 4, 2.6)], [], 2)


# --- Giant kelp, for the Journal (in the sea KelpBed draws its own fronds) ---
KELP = [(142, 168, 82), (104, 136, 66), (74, 102, 54)]


def giant_kelp():
    layers = []
    for x, top, lean, green in ((16, 30, -3, KELP[1:] + KELP[2:]), (40, 26, 4, KELP[1:] + KELP[2:]), (28, 10, 2, KELP)):
        im, d = new()
        last = None
        for step in range(60):
            t = step / 59.0
            y = 68 - (68 - top) * t
            px = x + lean * t + 2.6 * math.sin(t * 7.0 + x)
            d.line((last or (px, y)) + (px, y), fill=green[2], width=2)
            last = (px, y)
            if step % 9 == 5:  # (a blade each side by turns, a float at its foot)
                side = 1 if (step // 9) % 2 else -1
                d.polygon([(px, y), (px + side * 6, y - 5), (px + side * 11, y - 3), (px + side * 6, y + 1)], fill=green[1])
                d.line((px + side * 2, y - 2, px + side * 8, y - 4), fill=green[0])
                d.ellipse((px + side - 1, y - 2, px + side + 1, y), fill=(206, 176, 84))
        layers.append(lined(im))
    return stack(*layers)


# --- The Reef's own (the Journal's Plants tab): a patch of reef-building coral, and turtle grass ---
CORAL_ROCK = [(170, 158, 138), (132, 122, 112), (96, 90, 90)]
STAGHORN = [(226, 160, 142), (196, 118, 112), (148, 82, 90)]
BRAIN = [(204, 178, 104), (168, 140, 80), (124, 100, 66)]
PLATE = [(172, 146, 184), (134, 108, 152), (96, 76, 118)]
SEAGRASS = [(142, 172, 92), (98, 136, 74), (66, 102, 62)]
SEABED = [(222, 202, 152), (196, 172, 124), (160, 136, 98)]


def mound(cx, top, half, bottom, tones):
    """A rounded lump standing on the sea floor: lit from the top left."""
    im, d = new()
    d.ellipse((cx - half, top, cx + half, bottom + (bottom - top) * .7), fill=tones[1])
    px = im.load()
    for y in range(im.height):
        for x in range(im.width):
            if not px[x, y][3]:
                continue
            if y > bottom:
                px[x, y] = (0, 0, 0, 0)
                continue
            u, v = (x - cx) / half, (y - top) / (bottom - top)
            px[x, y] = tones[0 if u + v * 1.5 < .05 else (2 if u + v * .9 > 1.15 else 1)]
    return im


def branch(d, x, y, angle, long, wide, tones):
    """A finger of staghorn coral that forks, pale at its tips."""
    ex, ey = x + math.cos(angle) * long, y - math.sin(angle) * long
    d.line((x, y, ex, ey), fill=tones[1], width=wide)
    d.line((x - wide / 2 + 1, y, ex - wide / 2 + 1, ey), fill=tones[0])
    if long > 6:
        for turn in (.62, -.5):
            branch(d, x + (ex - x) * .72, y + (ey - y) * .72, angle + turn, long * .62, max(2, wide - 1), tones)
    d.point([(round(ex), round(ey)), (round(ex) + 1, round(ey))], fill=(244, 216, 196))


def reef_coral():
    rock = mound(28, 50, 25, 68, CORAL_ROCK)
    plates = []
    for cx, y, half in ((44, 50, 8), (43, 42, 11), (45, 34, 9)):  # plates one over the other, seen a little from above
        im, d = new()
        d.rectangle((cx - 2, y + 2, cx + 1, y + 7), fill=PLATE[2])
        d.ellipse((cx - half, y - 3, cx + half, y + 4), fill=PLATE[2])
        d.ellipse((cx - half, y - 4, cx + half, y + 2), fill=PLATE[1])
        d.ellipse((cx - half + 2, y - 3, cx + half - 5, y), fill=PLATE[0])
        plates.append(lined(im))
    stag, d = new()
    for angle, long in ((2.2, 13), (1.8, 18), (1.35, 19), (.9, 13)):
        branch(d, 23, 54, angle, long, 3, STAGHORN)
    brain = mound(30, 47, 10, 63, BRAIN)
    px = brain.load()
    for y in range(brain.height):  # its winding grooves
        for x in range(brain.width):
            if px[x, y][3] and (y + round(1.6 * math.sin(x * .9))) % 4 == 0:
                px[x, y] = BRAIN[2]
    little = mound(12, 56, 7, 67, [(150, 172, 128), (112, 138, 102), (80, 104, 84)])
    return stack(lined(rock), *plates, lined(stag), lined(brain), lined(little))


def seagrass():
    bed = mound(28, 60, 24, 68, SEABED)
    layers = [lined(bed)]
    rng = random.Random(4)
    blades = [(8 + i * 2.3, 64 + (i % 3), 26 + rng.random() * 24, rng.uniform(-6, 12), i % 3) for i in range(18)]
    for x, y, tall, lean, row in sorted(blades, key=lambda b: b[4]):  # flat ribbons, bending with the water
        im, d = new()
        tones = [SEAGRASS[1:] + SEAGRASS[2:], SEAGRASS, SEAGRASS][row]
        for step in range(int(tall)):
            t = step / tall
            px = round(x + lean * t * t + 1.4 * math.sin(t * 5 + x))
            d.point((px, y - step), fill=tones[0] if step % 7 else tones[1])
            if step < tall - 3:
                d.point((px + 1, y - step), fill=tones[1] if t > .3 else tones[2])
        layers.append(lined(im))
    return stack(*layers)


PICTURES = {
    'palm_tree': (palm, palm_young, palm_sapling),
    'coastal_tree': (coastal, coastal_young, coastal_sapling),
    'mangrove_tree': (mangrove, mangrove_young, mangrove_sapling),
    'pisonia_tree': (pisonia, pisonia_young, pisonia_sapling),
    'shore_pine': (pine, pine_young, pine_sapling),
    'polar_willow': (willow_grown, willow_young, willow_sapling),
}

if __name__ == '__main__':
    import sys
    out = sys.argv[1] if len(sys.argv) > 1 else OUT
    for name, stages in PICTURES.items():
        for draw, end in zip(stages, ('', '_young', '_sapling')):
            draw().save(os.path.join(out, name + end + '.png'))
    kelp = giant_kelp()
    kelp.crop(kelp.getbbox()).save(os.path.join(out, 'giant_kelp.png'))
    for draw, name in ((reef_coral, 'reef_patch'), (seagrass, 'seagrass')):
        picture = draw()
        picture.crop(picture.getbbox()).save(os.path.join(out, '..', 'coral', name + '.png'))
