"""Cuts the eight graffiti regions out of the baked pages and lays them enlarged (hard pixels, 6x)
on a mid-gray ground, outline in the left of each pair and fill in the right, then both stacked, tinted with one pair (peach in dark teal).

Run from the checkout root after `tools/bake-atlases.sh`:
    uv run python docs/evidence/amber-plover-graffiti-regions-2026-12-14/regions.py
"""

import json
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[3]
OUT = Path(__file__).resolve().parent / "regions.png"
SCALE = 6
NAMES = ["sprout_wall", "two_birds_wall", "closed_eye_wall", "sprout_truck"]

baked = ROOT / "assets/atlases/baked"
regions = json.loads((baked / "regions.json").read_text())["regions"]
pages: dict[str, Image.Image] = {}


def cut(name: str) -> Image.Image:
    info = regions[f"graffiti/{name}"]
    page = pages.setdefault(info["group"], Image.open(baked / f"{info['group']}.png").convert("RGBA"))
    x, y, w, h = info["rect"]
    return page.crop((x, y, x + w, y + h)).resize((w * SCALE, h * SCALE), Image.NEAREST)


OUTLINE, FILL = (0x1F, 0x47, 0x4A), (0xE8, 0x9F, 0x80)  # one of the four pairs, as the game tints


def tint(pic: Image.Image, rgb: tuple[int, int, int]) -> Image.Image:
    r, g, b, a = pic.split()
    scale = lambda c, v: c.point(lambda x: x * v // 255)  # noqa: E731
    return Image.merge("RGBA", (scale(r, rgb[0]), scale(g, rgb[1]), scale(b, rgb[2]), a))


cell_w, cell_h, pad = 32 * SCALE, 30 * SCALE, 12
sheet = Image.new("RGBA", (4 * (2 * cell_w + pad) + pad, 2 * cell_h + 3 * pad + 14), (110, 110, 110, 255))
draw = ImageDraw.Draw(sheet)
for col, base in enumerate(NAMES):
    x0 = pad + col * (2 * cell_w + pad)
    for k, kind in enumerate(("outline", "fill")):
        pic = cut(f"{base}_{kind}")
        sheet.alpha_composite(pic, (x0 + k * cell_w, pad + 14))
    both = Image.alpha_composite(tint(cut(f"{base}_outline"), OUTLINE), tint(cut(f"{base}_fill"), FILL))
    sheet.alpha_composite(both, (x0, 2 * pad + 14 + cell_h))
    draw.text((x0, 2), f"{base}: {regions[f'graffiti/{base}_fill']['group']} page", fill=(255, 255, 255, 255))
sheet.convert("RGB").save(OUT)
print(OUT, sheet.size)
