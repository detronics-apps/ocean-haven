"""Pictures for fishing (Fishing): the fish and the old things that come up, the float, and the little
fish and water bottle on the corner of their bars (SupplyBar). Same look as the characters: flat
tones, one near-black line. Re-run: python tools/make_fishing_art.py"""
import math
import os
from PIL import Image, ImageDraw

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'assets')
LINE = (26, 18, 26, 255)


def canvas(w, h):
    im = Image.new('RGBA', (w, h), (0, 0, 0, 0))
    return im, ImageDraw.Draw(im)


def save(im, path):
    out, a = im.copy(), im.load()
    b, (w, h) = out.load(), im.size
    for y in range(h):
        for x in range(w):
            if a[x, y][3] == 0 and any(0 <= x + i < w and 0 <= y + j < h and a[x + i, y + j][3]
                                       for i, j in ((1, 0), (-1, 0), (0, 1), (0, -1))):
                b[x, y] = LINE
    path = os.path.join(ROOT, path)
    os.makedirs(os.path.dirname(path), exist_ok=True)
    out.save(path)


def fish(name, back, side, belly, fin, length, tall, fork, stripes=False, bars=(), eye=2, spots=None):
    w, h = length + 12, tall + 12
    im, d = canvas(w, h)
    mid = h // 2
    tail = 9
    d.polygon([(tail, mid), (2, mid - fork), (5, mid), (2, mid + fork)], fill=fin)
    d.polygon([(w * .42, mid - tall / 2 + 1), (w * .5, 2), (w * .6, mid - tall / 2 + 1)], fill=fin)
    d.polygon([(w * .36, mid + tall / 2 - 2), (w * .34, h - 3), (w * .48, mid + tall / 2 - 1)], fill=fin)
    px = im.load()
    for x in range(tail - 2, w - 2):
        t = (x - tail + 2) / (w - tail)
        half = tall / 2 * math.sin(math.pi * min(1, t ** .8)) ** .6 if 0 < t < 1 else 0
        for y in range(h):
            f = (y - mid) / max(half, .1)
            if abs(f) <= 1:
                c = back if f < -.3 else (side if f < .35 else belly)
                if stripes and -.25 < f < .5 and (y - mid) % 3 == 0:
                    c = tuple(round(v * .84) for v in side)
                px[x, y] = c + (255,)
    for x0, wide, reach, tone in bars:  # bars down its side
        for x in range(round(w * x0), round(w * x0) + wide):
            for y in range(1, h):
                if px[x, y][3] and tail < x and px[x, y][:3] != fin and (y - mid) < tall * reach:
                    px[x, y] = tone + (255,)
    for x0, y0 in spots or ():
        d.rectangle((w * x0, mid + y0, w * x0 + 1, mid + y0 + 1), fill=(244, 178, 150))
    d.line((w * .55, mid + 2, w * .64, mid + 3), fill=fin)
    d.rectangle((w - 7 - eye, mid - 1 - eye, w - 8, mid - 2), fill=LINE)
    d.point((w - 7 - eye, mid - 1 - eye), fill=(255, 255, 255))
    d.arc((w - 18, mid - tall // 2 + 1, w - 11, mid + tall // 2 - 2), 290, 70, fill=tuple(round(v * .72) for v in side))
    save(im, 'items/fishing/%s.png' % name)


def old_things():
    im, d = canvas(24, 24)  # a cork float with the hook mark burned into it
    d.ellipse((3, 5, 20, 19), fill=(168, 116, 70)); d.ellipse((3, 5, 19, 16), fill=(202, 150, 96))
    d.ellipse((6, 7, 12, 10), fill=(226, 180, 124))
    d.arc((9, 9, 15, 16), 0, 200, fill=(84, 50, 34), width=2); d.line((15, 8, 15, 12), fill=(84, 50, 34), width=2)
    d.line((3, 3, 5, 6), fill=(96, 140, 110), width=2)
    save(im, 'items/fishing/net_float.png')
    im, d = canvas(30, 26)  # a road sign for boats, off its post
    d.rectangle((13, 14, 16, 24), fill=(112, 78, 58)); d.line((13, 14, 13, 24), fill=(146, 104, 74))
    d.rectangle((2, 2, 27, 15), fill=(158, 112, 76)); d.line((2, 2, 27, 2), fill=(190, 144, 100)); d.line((2, 15, 27, 15), fill=(120, 82, 60))
    d.line((2, 8, 9, 8), fill=(134, 94, 66)); d.line((21, 11, 27, 11), fill=(134, 94, 66))
    fur, pale, eye = (104, 68, 50), (232, 222, 198), (36, 26, 30)  # an otter's face, painted on
    d.rectangle((6, 4, 23, 13), fill=(222, 212, 184))
    d.ellipse((9, 4, 20, 14), fill=fur); d.point([(8, 7), (8, 8), (21, 7), (21, 8)], fill=fur)
    d.rectangle((11, 9, 18, 12), fill=pale); d.rectangle((12, 13, 17, 13), fill=pale)
    d.point([(12, 7), (17, 7)], fill=eye); d.rectangle((14, 9, 15, 9), fill=eye); d.point([(14, 10), (15, 10)], fill=eye); d.point([(13, 12), (16, 12)], fill=(150, 116, 96))
    d.point([(9, 10), (8, 11), (20, 10), (21, 11)], fill=eye)
    save(im, 'items/fishing/otter_sign.png')

    im, d = canvas(28, 22)  # the handle of a basket, a bit of the weave still on it
    straw, light, deep = (190, 150, 92), (218, 182, 122), (142, 106, 66)
    d.arc((4, 2, 23, 30), 180, 360, fill=straw, width=4); d.arc((5, 2, 22, 30), 190, 280, fill=light, width=1)
    for x, y in ((5, 10), (7, 6), (11, 3), (16, 3), (20, 6), (22, 10)):
        d.line((x, y, x + 1, y + 1), fill=deep)
    for y in range(13, 20):
        for x in list(range(2, 9)) + list(range(18, 26)):
            if y < 18 or (x * 7 + y) % 3:
                d.point((x, y), fill=light if (x // 2 + y // 2) % 2 else deep if (x + y) % 4 == 0 else straw)
    save(im, 'items/fishing/basket_handle.png')

    im, d = canvas(34, 18)  # a bottle on its side, a rolled letter in it
    glass, shine, deep = (142, 190, 180), (206, 230, 222), (100, 152, 146)
    d.rounded_rectangle((2, 3, 22, 14), 3, fill=glass); d.polygon([(21, 4), (26, 7), (26, 10), (21, 13)], fill=glass); d.rectangle((25, 7, 28, 10), fill=glass)
    d.line((4, 13, 21, 13), fill=deep); d.line((5, 4, 19, 4), fill=shine)
    d.rectangle((6, 6, 18, 11), fill=(236, 224, 190)); d.line((6, 11, 18, 11), fill=(196, 178, 138)); d.rectangle((17, 6, 18, 11), fill=(212, 196, 156))
    d.line((8, 8, 14, 8), fill=(140, 116, 92)); d.line((8, 9, 11, 9), fill=(168, 144, 116))
    d.rectangle((29, 7, 31, 10), fill=(178, 126, 82)); d.line((29, 7, 31, 7), fill=(206, 158, 108))
    save(im, 'items/fishing/bottle_letter.png')

    im, d = canvas(24, 24)  # a brass tag, its letters worn to nothing, a bit of net on it
    d.line((3, 20, 8, 12), fill=(96, 140, 110), width=2); d.line((8, 12, 4, 6), fill=(96, 140, 110), width=2)
    d.rounded_rectangle((7, 5, 21, 18), 3, fill=(176, 146, 84)); d.line((9, 5, 19, 5), fill=(216, 190, 122)); d.line((9, 18, 19, 18), fill=(130, 102, 60))
    d.rectangle((9, 10, 10, 11), fill=LINE); d.line((13, 9, 14, 9), fill=(152, 122, 70)); d.point([(17, 9), (13, 13), (16, 13), (18, 14)], fill=(152, 122, 70))
    d.rectangle((18, 15, 20, 16), fill=(120, 150, 126))
    save(im, 'items/fishing/blank_tag.png')

    im, d = canvas(24, 26)  # a red mitten coming apart in threads
    red, light, deep = (186, 86, 78), (212, 120, 104), (144, 62, 62)
    d.rounded_rectangle((8, 2, 19, 17), 5, fill=red); d.rounded_rectangle((3, 8, 10, 14), 3, fill=red); d.line((10, 4, 10, 13), fill=light); d.line((18, 6, 18, 16), fill=deep)
    d.rectangle((8, 16, 19, 19), fill=(226, 218, 200)); d.line((8, 19, 19, 19), fill=(186, 176, 164))
    for x, y in ((12, 6), (15, 9), (13, 12), (16, 13)):
        d.point((x, y), fill=light)
    for x, y, long in ((9, 20, 3), (12, 20, 5), (15, 20, 2), (18, 20, 4)):  # the threads
        for k in range(long):
            d.point((x + (k // 2) % 2, y + k), fill=(226, 218, 200) if x % 2 else light)
    d.point([(5, 15), (4, 16), (4, 17)], fill=red)
    save(im, 'items/fishing/fleece_mitten.png')

    im, d = canvas(24, 24)  # a little bag of coins
    cloth, light, deep = (166, 124, 84), (194, 152, 108), (124, 88, 62)
    d.ellipse((3, 8, 20, 21), fill=cloth); d.ellipse((5, 9, 13, 16), fill=light); d.arc((3, 8, 20, 21), 20, 100, fill=deep, width=2)
    d.polygon([(8, 9), (6, 3), (11, 5), (16, 3), (15, 9)], fill=cloth); d.line((7, 4, 9, 8), fill=light)
    d.rectangle((7, 8, 16, 9), fill=(206, 84, 72))
    for x, y in ((15, 18), (18, 20)):
        d.ellipse((x - 2, y - 2, x + 2, y + 1), fill=(236, 192, 88)); d.point((x - 1, y - 1), fill=(255, 232, 150))
    save(im, 'items/fishing/coin_bag.png')


def small_ones():
    im, d = canvas(20, 14)  # food
    d.ellipse((6, 2, 17, 11), fill=(222, 128, 70)); d.ellipse((6, 2, 17, 8), fill=(255, 190, 116))
    d.polygon([(8, 6), (2, 2), (2, 11)], fill=(222, 128, 70)); d.rectangle((14, 5, 14, 6), fill=LINE)
    save(im, 'ui/fishing/food.png')
    im, d = canvas(11, 18)  # clean water
    d.rectangle((4, 1, 6, 2), fill=(240, 244, 248)); d.rectangle((4, 3, 6, 5), fill=(150, 208, 244))
    d.rounded_rectangle((2, 5, 8, 16), 2, fill=(78, 164, 232)); d.rectangle((3, 7, 3, 13), fill=(212, 240, 255))
    save(im, 'ui/fishing/water.png')
    im, d = canvas(10, 14)  # the float on the line
    d.ellipse((1, 4, 8, 12), fill=(244, 238, 226)); d.pieslice((1, 4, 8, 12), 180, 360, fill=(214, 64, 52))
    d.line((4, 1, 4, 4), fill=(120, 80, 50)); d.point((3, 6), fill=(255, 170, 150))
    save(im, 'ui/fishing/float.png')


if __name__ == '__main__':
    fish('striped_mullet', (86, 104, 112), (168, 184, 184), (232, 234, 222), (112, 126, 128), 34, 12, 6, True)
    fish('milkfish', (74, 112, 126), (190, 208, 210), (240, 242, 234), (98, 128, 138), 36, 13, 9)
    bar = lambda c, r, xs, wide=2: [(x, wide, r, c) for x in xs]
    fish('barred_surfperch', (122, 118, 92), (194, 188, 156), (232, 228, 206), (150, 132, 98), 28, 17, 6, bars=bar((146, 112, 70), .3, (.34, .45, .56, .67)))
    fish('sheepshead', (118, 122, 126), (188, 192, 190), (226, 228, 222), (92, 94, 102), 30, 18, 6, bars=bar((66, 66, 76), .4, (.3, .4, .5, .6, .7)))
    fish('bigeye_scad', (72, 116, 138), (182, 206, 212), (238, 242, 238), (206, 186, 112), 32, 12, 7, eye=3)
    fish('atlantic_mackerel', (46, 112, 112), (176, 200, 200), (240, 242, 236), (96, 124, 128), 36, 11, 7, bars=bar((28, 62, 74), -.18, (.28, .35, .42, .49, .56, .63, .7), 1))
    fish('arctic_char', (78, 100, 92), (176, 126, 104), (222, 120, 84), (196, 96, 70), 34, 13, 5, spots=((.34, -2), (.44, 0), (.52, -3), (.6, -1), (.68, -3), (.4, 1)))
    old_things()
    small_ones()
