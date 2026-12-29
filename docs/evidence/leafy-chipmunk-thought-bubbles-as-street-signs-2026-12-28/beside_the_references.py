"""Lays every official sign beside the sign of the set that has its symbol, at one height, for the reviewer.

Run at the repository's root: `uv run python <this folder>/beside_the_references.py REFERENCES RAW`. REFERENCES holds each
sign's picture as Wikimedia Commons gives it, 250 px wide, named as its file in `symbols.py` with .png after it; RAW what
`tools/svg-preview.sh --out RAW --scale 8 --png art/ui/*.svg` writes of the set's drawings.
"""
import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont
from symbols import SYMBOLS

sys.path.insert(0, "tools")
from evidence_picture import save_still  # noqa: E402

PAIRS = {
    "exclamation mark": ("edge_sign_lines", "edge_sign_solid"), "fire truck": ("edge_plate_fire_truck",), "runner": ("edge_plate_robber",),
    "dog": ("thought_dog", "thought_dog_loose"), "children": ("thought_kids",), "bicycle": ("thought_bicycle",), "truck": ("thought_van",),
    "crash": ("thought_crash",), "head with ear defenders": ("thought_people", "thought_people_b"), "crossing": ("thought_crossing",),
    "walker, one arm forward": ("thought_crossing",), "stroller": ("thought_crossing",), "walker": ("thought_door",), "tree": ("thought_park",),
    "house": ("thought_home",), "arrow": ("thought_go",), "turn": ("thought_turn",), "question mark": ("thought_look",), "no entry": ("thought_shut",),
}
OTHER = {"no entry": "Zeichen_267_-_Verbot_der_Einfahrt_StVO_1970.svg"}
SIDE, GAP, LINE, COLUMNS = 180, 10, 26, 4
references, raw = Path(sys.argv[1]), Path(sys.argv[2])
cells = []
for name, ours in PAIRS.items():
    file = OTHER[name] if name in OTHER else SYMBOLS[name][0]
    looks = [references / f"{file}.png", *[raw / f"{our}@8x.png" for our in ours]]
    cell = Image.new("RGB", (3 * (SIDE + GAP) + GAP, SIDE + LINE + 2 * GAP), "#e4dfd3")
    for i, look in enumerate(looks):
        picture = Image.open(look).convert("RGBA")
        k = SIDE / max(picture.size)
        picture = picture.resize((round(picture.width * k), round(picture.height * k)), Image.Resampling.LANCZOS)
        cell.paste(picture, (GAP + i * (SIDE + GAP) + (SIDE - picture.width) // 2, GAP + (SIDE - picture.height) // 2), picture)
    text = f"{name}: {file.removesuffix('.svg').replace('_', ' ')}"
    ImageDraw.Draw(cell).text((GAP, SIDE + 2 * GAP - 2), text if len(text) < 62 else f"{text[:60]}...", fill="#1b1920",
                              font=ImageFont.truetype("game/fonts/open-sans/OpenSans-SemiBold.ttf", 17))
    cells.append(cell)
width, height = cells[0].size
sheet = Image.new("RGB", (COLUMNS * (width + GAP) - GAP, -(-len(cells) // COLUMNS) * (height + GAP) - GAP), "white")
for i, cell in enumerate(cells):
    sheet.paste(cell, (i % COLUMNS * (width + GAP), i // COLUMNS * (height + GAP)))
save_still(sheet, Path(__file__).parent / "for-the-reviewer-beside-the-references.webp")
