"""Draws the buildings' lit windows (HouseLights): for each picture below, <picture>_lit.png beside it,
the same size, with only the light in it: warm panes (window bars and frames stay dark in front of
them) and a soft glow on the wall round them. Also the hand lantern the ranger and people carry.
The buildings drawn by draw_buildings.py get theirs there. Another new picture: put its windows here (in the picture's own pixels) and re-run
    python3 tools/make_night_lights.py      (then godot --headless --path . --import)
Each window: (left, top, right, bottom, which pixels): "blue" the glass, "dark" an opening or the
gaps between bars, "pale" light glass, "clear" see-through or anything, "fire" what's already glowing.
"""
from pathlib import Path

from PIL import Image, ImageFilter

ROOT = Path(__file__).resolve().parent.parent / "assets"
B = "buildings/"
WINDOWS = {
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
    B + "people/dive_control": [(24, 66, 77, 78, "blue"), (30, 105, 41, 118, "blue"), (58, 105, 69, 118, "blue")],
}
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
                if a:
                    o[x, y] = GLOW + (a,)
    out.save(ROOT / (name + "_lit.png"))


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
    lantern()
    print(len(WINDOWS), "lit pictures")
