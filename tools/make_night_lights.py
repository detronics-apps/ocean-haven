"""Draws the buildings' lit windows (HouseLights): for each picture below, <picture>_lit.png beside it,
the same size, with only the light in it (and _shut.png, a door shut for the night): warm panes (window bars and frames stay dark in front of
them) and a soft glow on the wall round them. Also the hand lantern the ranger and people carry.
A new or reworked picture: put its windows here (in the picture's own pixels) and re-run
    python3 tools/make_night_lights.py      (then godot --headless --path . --import)
Each window: (left, top, right, bottom, which pixels): "blue" the glass, "dark" an opening or the
gaps between bars, "pale" light glass, "clear" see-through or anything, "fire" what's already glowing.
"""
from pathlib import Path

from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent / "assets"
B = "buildings/"
WINDOWS = {
    B + "tent": [(25, 44, 43, 69, "dark")],
    B + "house": [(23, 61, 36, 74, "blue"), (62, 61, 76, 74, "blue")],
    B + "house_2": [(24, 61, 37, 74, "blue"), (63, 61, 76, 74, "blue")],
    B + "house_3": [(21, 60, 34, 73, "pale"), (62, 60, 76, 73, "pale")],
    B + "marine_rescue_station": [(32, 69, 49, 85, "blue"), (57, 69, 74, 85, "blue"), (110, 69, 127, 85, "blue"),
                                  (142, 40, 160, 55, "blue")],
    B + "kelp_research_platform/kelp_research_platform": [(38, 54, 55, 72, "blue"), (63, 54, 81, 72, "blue")],
    B + "kelp_discovery_centre/kelp_discovery_centre": [(20, 61, 78, 95, "blue"), (88, 74, 105, 83, "blue")],
    B + "waterworks_station/waterworks_station": [(45, 76, 62, 90, "dark"), (71, 76, 88, 90, "dark")],
    B + "eco_lodge/eco_lodge": [(28, 49, 46, 61, "dark"), (82, 49, 100, 61, "dark")],
    B + "reef/coral_restoration_lab": [(30, 62, 58, 83, "blue"), (71, 62, 100, 83, "blue"), (146, 62, 170, 83, "blue"),
                                       (116, 81, 134, 94, "blue")],
    B + "reef/reef_diving_centre": [(16, 46, 33, 61, "blue"), (61, 48, 79, 61, "blue")],
    B + "reef/glassworks": [(33, 70, 55, 86, "fire")],
    B + "reef/water_treatment_facility": [(28, 23, 42, 36, "blue")],
    B + "deep/deep_ocean_outpost": [(32, 38, 41, 45, "clear"), (44, 38, 53, 45, "clear"), (57, 38, 65, 45, "clear")],
    B + "deep/deep_discovery_centre": [(36, 51, 52, 57, "clear"), (80, 50, 99, 57, "clear")],
    B + "polar/polar_research_station": [(32, 57, 45, 66, "pale"), (57, 57, 70, 66, "pale"), (94, 62, 102, 68, "clear")],
    B + "polar/polar_research_centre": [(32, 27, 46, 35, "clear"), (32, 61, 50, 70, "clear"), (85, 43, 92, 75, "blue"),
                                        (95, 43, 103, 75, "blue")],
    B + "source/filter_workshop": [(26, 59, 46, 80, "blue")],
    B + "source/refill_bar": [(24, 43, 43, 63, "pale"), (44, 42, 68, 56, "pale"), (69, 43, 88, 56, "pale")],
    B + "source/weaving_workshop": [(24, 61, 40, 78, "pale")],
    B + "people/hut": [(48, 80, 54, 87, "clear")],
    B + "people/field_camp": [(34, 52, 56, 86, "dark")],
    B + "people/dive_control": [(24, 66, 77, 78, "blue"), (30, 105, 41, 118, "blue"), (58, 105, 69, 118, "blue")],
    B + "people/lighthouse": [(23, 21, 36, 33, "clear")],  # (its lamp, on from dusk to dawn)
}
# Doors shut for the night (<picture>_shut.png; the owner: a whole doorway lit up looks odd, and
# nobody's at the recycling centre): (left, top, right, bottom, shutter or planks, only the dark
# opening and not what stands in it).
DOORS = {
    B + "recycling_centre": (56, 84, 77, 118, "shutter", True),
    B + "recycling_centre_2": (53, 84, 74, 118, "shutter", True),
    B + "recycling_centre_3": (53, 84, 74, 118, "shutter", True),
    B + "source/box_return_depot": (24, 50, 79, 91, "shutter", False),
    B + "source/weaving_workshop": (45, 77, 61, 90, "planks", True),
    B + "people/hut": (42, 72, 60, 105, "planks", True),
}
SHUTTER = [(142, 150, 158), (118, 126, 136), (104, 112, 122), (62, 68, 78)]
PLANKS = [(150, 104, 60), (128, 86, 48), (112, 74, 42), (58, 36, 24)]
LINE = (30, 22, 26)
# Darkest to brightest, a few flat tones as everywhere else.
TONES = [(206, 116, 44), (240, 160, 66), (255, 203, 105), (255, 236, 168)]
GLOW = (255, 170, 84)


def lum(p):
    return 0.3 * p[0] + 0.59 * p[1] + 0.11 * p[2]


def wanted(p, kind):
    r, g, b, a = p
    if kind == "clear":
        return True
    if a < 128:
        return False
    return {"blue": b > r + 8 and lum(p) > 40, "dark": lum(p) < 62, "pale": lum(p) > 120, "fire": r > 140 and r > b + 50}[kind]


def light(name):
    picture = Image.open(ROOT / (name + ".png")).convert("RGBA")
    px = picture.load()
    mask = Image.new("L", picture.size, 0)
    out = Image.new("RGBA", picture.size, (0, 0, 0, 0))
    m, o = mask.load(), out.load()
    for left, top, right, bottom, kind in WINDOWS[name]:
        spots = [(x, y) for y in range(top, bottom) for x in range(left, right) if wanted(px[x, y], kind)]
        assert spots, (name, left, top, kind)
        lums = sorted(lum(px[s]) for s in spots)
        low, high = lums[0], max(lums[-1], lums[0] + 1)
        for x, y in spots:
            if kind in ("dark", "clear"):  # (brightest in the middle, low down: a lamp on a table)
                dx = (x + 0.5 - (left + right) / 2) / max(right - left, 1) * 2
                dy = (y + 0.5 - (top + (bottom - top) * 0.62)) / max(bottom - top, 1) * 2
                t = 1.0 - min(1.0, (dx * dx + dy * dy) ** 0.5) * 0.85
            else:
                t = 0.35 + 0.65 * (lum(px[x, y]) - low) / (high - low)
            o[x, y] = TONES[min(3, int(t * 4))] + (255,)
            m[x, y] = 255
    glow = mask.filter(ImageFilter.GaussianBlur(5)).load()
    for y in range(picture.size[1]):
        for x in range(picture.size[0]):
            if not m[x, y] and px[x, y][3] > 128:
                a = min(120, int(glow[x, y] * 1.1)) // 20 * 20  # (in steps: pixel art)
                if a and not (name in DOORS and DOORS[name][0] <= x < DOORS[name][2]):
                    o[x, y] = GLOW + (a,)
    out.save(ROOT / (name + "_lit.png"))


def shut(name):
    picture = Image.open(ROOT / (name + ".png")).convert("RGBA")
    px = picture.load()
    left, top, right, bottom, kind, dark_only = DOORS[name]
    out = Image.new("RGBA", picture.size, (0, 0, 0, 0))
    spots = {(x, y) for y in range(top, bottom) for x in range(left, right)
             if px[x, y][3] > 128 and (not dark_only or lum(px[x, y]) < 45)}
    for x, y in spots:
        edge = any((x + dx, y + dy) not in spots for dx, dy in ((1, 0), (-1, 0), (0, 1), (0, -1)))
        colour = SHUTTER[(y - top) % 4] if kind == "shutter" else PLANKS[3 if (x - left) % 5 == 4 else (x - left) % 5 // 2]
        if kind == "planks" and y - top in (5, 6, bottom - top - 7, bottom - top - 8) and not edge:
            colour = PLANKS[0]
        out.putpixel((x, y), (LINE if edge else colour) + (255,))
    if kind == "shutter":  # its handle
        middle = (left + right) // 2
        for x in range(middle - 3, middle + 4):
            for y in (bottom - 7, bottom - 6):
                out.putpixel((x, y), LINE + (255,))
    for l, t, rr, b, _ in WINDOWS.get(name, []):  # a small window in the door: its frame and glass
        if left <= l and rr <= right:
            for x in range(l - 1, rr + 1):
                for y in range(t - 1, b + 1):
                    out.putpixel((x, y), (LINE if x < l or x >= rr or y < t or y >= b else (70, 84, 104)) + (255,))
    out.save(ROOT / (name + "_shut.png"))


def lantern():
    """A storm lantern, 7 x 11 game pixels, at twice the pixels."""
    rows = ["....kkkkkk....", "...k......k...", "..k........k..", "..k........k..", "...kkkkkkkk...", "...kmmMMmmk...",
            "..kkkkkkkkkk..", "..kaabbbbaak..", "..kabccccbak..", "..kabccccbak..", "..kabcwwcbak..", "..kabcwwcbak..",
            "..kabccccbak..", "..kabccccbak..", "..kaabbbbaak..", "..kkkkkkkkkk..", ".kmmmMMMMmmmk.", ".kkkkkkkkkkkk."]
    colours = {"k": (38, 28, 30), "m": (120, 78, 48), "M": (168, 116, 70), "a": TONES[1], "b": TONES[2], "c": TONES[3], "w": (255, 250, 222)}
    out = Image.new("RGBA", (14, len(rows)), (0, 0, 0, 0))
    for y, row in enumerate(rows):
        for x, c in enumerate(row):
            if c in colours:
                out.putpixel((x, y), colours[c] + (255,))
    out.save(ROOT / "items/hand_lantern.png")


if __name__ == "__main__":
    for each in WINDOWS:
        light(each)
    for each in DOORS:
        shut(each)
    lantern()
    print(len(WINDOWS), "lit pictures")
