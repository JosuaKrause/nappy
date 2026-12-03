"""The crosswalk glyph review sheet (brisk-squirrel, inbox #1952): each picture laid in the thought
bubble's frame the way ThoughtBubble lays it: one fit for the whole picture, never above 1, into
the paper's middle 34x20 alone (a move arrow lies on its middle at its own size) or 28x20 with a
sign beside it in a seat 14 wide two pixels off; a picture too wide for a fit of 0.4 is cut to its
middle.

usage: python -I sheet.py RENDERS SPEC.json OUT.png

RENDERS holds <name>@1x.png and <name>@8x.png for every picture SPEC names (tools/svg-preview.sh
--scale 1 --scale 8; pram_side and pram_front from the illustrated PNGs, the README's command). Each bubble is shown twice: as on screen at the game's zoom of 2, emulated
the way the game draws it (the 1x raster, the bake's scale, scaled bilinearly), and at 4x from the
8x raster so the drawing itself can be read. A layer is [name, x, y] in the picture's own pixels,
or [name, x, y, part_x, part_y, part_w, part_h] for part of a tile, as HintPictures lays the
street's tiles.
"""
import json
import sys
from PIL import Image, ImageDraw, ImageFont

RENDERS, SPEC, OUT = sys.argv[1], sys.argv[2], sys.argv[3]
spec = json.load(open(SPEC))
PAPER_CENTRE = (33.0, 18.0)
ALONE, BESIDE = (34.0, 20.0), (28.0, 20.0)
SEAT, GAP, LEAST = 14.0, 2.0, 0.4
FONT = ImageFont.load_default(size=15)
SMALL = ImageFont.load_default(size=13)
BIG = ImageFont.load_default(size=22)
_cache = {}


def raster(name, k):
    key = (name, k)
    if key not in _cache:
        _cache[key] = Image.open(f"{RENDERS}/{name}@{k}x.png").convert("RGBA")
    return _cache[key]


def picture(item, k):
    w, h = item["size"]
    pic = Image.new("RGBA", (round(w * k), round(h * k)), (0, 0, 0, 0))
    for layer in item["layers"]:
        name, x, y = layer[0], layer[1], layer[2]
        img = raster(name, k)
        if len(layer) == 7:
            px, py, pw, ph = layer[3:]
            img = img.crop((round(px * k), round(py * k), round((px + pw) * k), round((py + ph) * k)))
        pic.alpha_composite(img, (round(x * k), round(y * k)))
    return pic


def fit(size, box):
    return min(1.0, min(box[1] / size[1], max(box[0] / size[0], LEAST)))


def bubble(item, z, hi):
    k = 8 if hi else 1
    resample = Image.LANCZOS if hi else Image.BILINEAR
    cell = Image.new("RGBA", (66 * z, 46 * z), (0, 0, 0, 0))
    cell.alpha_composite(raster("thought_bubble", k).resize((66 * z, 46 * z), resample))
    size = item["size"]
    sign, mode = item.get("sign"), item.get("mode", "beside")
    box = ALONE if sign is None or mode == "on" else BESIDE
    f = fit(size, box)
    kept = min(size[0], box[0] / f)
    x0 = (size[0] - kept) / 2
    pic = picture(item, k).crop((round(x0 * k), 0, round((x0 + kept) * k), round(size[1] * k)))
    pw, ph = kept * f, size[1] * f
    pic = pic.resize((max(1, round(pw * z)), max(1, round(ph * z))), resample)
    cx, cy = PAPER_CENTRE
    seat_mid = cx
    px = cx - pw / 2
    if sign is not None and mode != "on":
        left = cx - (pw + GAP + SEAT) / 2
        if item.get("left"):
            px, seat_mid = left + SEAT + GAP, left + SEAT / 2
        else:
            px, seat_mid = left, left + pw + GAP + SEAT / 2
    cell.alpha_composite(pic, (round(px * z), round((cy - ph / 2) * z)))
    if sign is not None:
        s = raster(sign, k).rotate(-90 * item.get("turns", 0), expand=True)
        sw, sh = s.size[0] / k, s.size[1] / k
        s = s.resize((round(sw * z), round(sh * z)), resample)
        cell.alpha_composite(s, (round((seat_mid - sw / 2) * z), round((cy - sh / 2) * z)))
    return cell


COL = 66 * 4 + 24
LEFT = spec.get("left", 250)
ROW = 46 * 2 + 8 + 46 * 4 + 44
rows = spec["rows"]
width = LEFT + COL * max(len(r["items"]) for r in rows) + 8
height = 58 + ROW * len(rows)
sheet = Image.new("RGBA", (width, height), (58, 58, 64, 255))
d = ImageDraw.Draw(sheet)
d.text((10, 8), spec["title"], fill=(255, 255, 255, 255), font=BIG)
d.text((10, 36), "each bubble: above, as on screen at the game's zoom of 2; below, at 4x",
       fill=(205, 205, 205, 255), font=SMALL)
y = 58
for row in rows:
    d.text((10, y + 8), row["name"], fill=(255, 226, 140, 255), font=BIG if row.get("letter") else FONT)
    for i, line in enumerate(row.get("words", [])):
        d.text((10, y + 40 + i * 18), line, fill=(230, 230, 230, 255), font=SMALL)
    x = LEFT
    for item in row["items"]:
        small = bubble(item, 2, False)
        sheet.alpha_composite(small, (x + (COL - 24 - small.size[0]) // 2, y))
        sheet.alpha_composite(bubble(item, 4, True), (x, y + 46 * 2 + 8))
        d.text((x + 6, y + 46 * 2 + 8 + 46 * 4 + 4), item["label"], fill=(255, 255, 255, 255), font=FONT)
        x += COL
    y += ROW
sheet.convert("RGB").save(OUT, optimize=True)
print(OUT, sheet.size)
