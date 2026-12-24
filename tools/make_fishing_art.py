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


def fish(name, back, side, belly, fin, length, tall, fork, stripes=False):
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
    d.line((w * .55, mid + 2, w * .64, mid + 3), fill=fin)
    d.rectangle((w - 9, mid - 3, w - 8, mid - 2), fill=LINE)
    d.point((w - 9, mid - 3), fill=(255, 255, 255))
    d.arc((w - 18, mid - tall // 2 + 1, w - 11, mid + tall // 2 - 2), 290, 70, fill=tuple(round(v * .72) for v in side))
    save(im, 'items/fishing/%s.png' % name)


def old_things():
    im, d = canvas(24, 24)  # a cork float with the hook mark burned into it
    d.ellipse((3, 5, 20, 19), fill=(168, 116, 70)); d.ellipse((3, 5, 19, 16), fill=(202, 150, 96))
    d.ellipse((6, 7, 12, 10), fill=(226, 180, 124))
    d.arc((9, 9, 15, 16), 0, 200, fill=(84, 50, 34), width=2); d.line((15, 8, 15, 12), fill=(84, 50, 34), width=2)
    d.line((3, 3, 5, 6), fill=(96, 140, 110), width=2)
    save(im, 'items/fishing/net_float.png')
    im, d = canvas(24, 24)  # a brass whistle
    d.ellipse((3, 9, 14, 20), fill=(190, 138, 48)); d.ellipse((3, 9, 13, 18), fill=(236, 192, 84))
    d.rectangle((9, 9, 21, 13), fill=(236, 192, 84)); d.rectangle((9, 12, 21, 13), fill=(190, 138, 48))
    d.rectangle((13, 9, 15, 10), fill=LINE); d.ellipse((6, 12, 10, 16), fill=(150, 100, 36))
    d.ellipse((2, 4, 6, 8), outline=(214, 166, 66)); d.line((5, 10, 7, 10), fill=(255, 236, 168))
    save(im, 'items/fishing/brass_whistle.png')
    im, d = canvas(24, 24)  # a green glass ball in its bit of net
    d.ellipse((3, 3, 20, 20), fill=(62, 138, 118)); d.ellipse((3, 3, 18, 18), fill=(98, 182, 152))
    d.ellipse((6, 5, 11, 9), fill=(206, 244, 226))
    d.arc((-4, 3, 14, 20), 300, 60, fill=(196, 170, 120)); d.arc((9, 3, 27, 20), 120, 240, fill=(196, 170, 120))
    d.line((3, 12, 20, 12), fill=(196, 170, 120))
    save(im, 'items/fishing/glass_float.png')
    im, d = canvas(24, 24)  # a hook carved from shell
    d.arc((5, 6, 18, 21), 350, 200, fill=(232, 214, 196), width=4); d.line((16, 3, 16, 14), fill=(246, 234, 220), width=3)
    d.line((5, 11, 7, 15), fill=(246, 234, 220), width=2); d.line((14, 5, 18, 5), fill=(170, 60, 50)); d.line((14, 7, 18, 7), fill=(170, 60, 50))
    save(im, 'items/fishing/shell_hook.png')
    im, d = canvas(28, 24)  # a flat stone with a fish scratched into it
    d.polygon([(4, 7), (10, 3), (21, 3), (25, 9), (23, 19), (14, 21), (5, 18)], fill=(118, 114, 116))
    d.polygon([(4, 7), (10, 3), (21, 3), (25, 9), (22, 16), (13, 18), (5, 15)], fill=(156, 150, 146))
    cut = (84, 78, 84)
    d.arc((8, 5, 19, 13), 180, 360, fill=cut); d.arc((8, 5, 19, 13), 0, 180, fill=cut)
    d.line((8, 9, 6, 7), fill=cut); d.line((8, 9, 6, 11), fill=cut); d.point((16, 8), fill=cut)
    d.line((10, 15, 13, 15), fill=cut); d.line((15, 15, 19, 15), fill=cut)
    save(im, 'items/fishing/carved_stone.png')
    im, d = canvas(24, 24)  # only weed
    for x, lean in ((8, -3), (12, 1), (16, 3)):
        for y in range(3, 21):
            d.rectangle((x + round(math.sin(y * .7 + x) * 1.4) + lean * (20 - y) // 20, y, x + 2 + round(math.sin(y * .7 + x) * 1.4) + lean * (20 - y) // 20, y),
                        fill=(92, 138, 74) if x != 12 else (118, 164, 88))
    save(im, 'items/fishing/pond_weed.png')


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
    old_things()
    small_ones()
