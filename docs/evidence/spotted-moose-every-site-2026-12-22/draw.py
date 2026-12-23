"""Draw every fixture of a city from the lines tests/probes/spotted_moose_sites.gd prints.

uv run python draw.py PROBE_OUTPUT TITLE OUT.png
"""

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

SCALE = 0.4
MARGIN = 60
LEGEND = 430

GROUND = {
    "BUILDING": "#c9c2b8", "SIDEWALK": "#f3efe8", "ROAD": "#a9adb3", "CROSSING": "#bfc3c9", "PARK": "#b9d6a3",
    "FOREST": "#98bf86", "QUIET_SQUARE": "#dde3c2", "COURTYARD": "#cfe0b5", "SQUARE": "#e9dcc4", "ALLEY": "#ddd0dd",
    "PLAYGROUND": "#d9d79a", "HOME": "#ff7fb0", "SPOILED": "#b9a58c",
}
BLOCKS = {"COMMERCIAL": "#d9c49a", "CIVIC": "#aebfd6"}
# kind: (what it is called, color, shape, half its size in the picture)
KINDS = {
    "HYDRANT": ("hydrant with its two posts", "#d01818", "circle", 6),
    "MAILBOX": ("mailbox", "#0a3fd0", "square", 6),
    "RELAY_BOX": ("relay mailbox (no slot)", "#00a0a0", "square", 6),
    "NEWS_BOXES": ("three newspaper boxes", "#e07800", "diamond", 7),
    "BIKE_STAND": ("bicycle stand, empty", "#8a2be2", "triangle", 6),
    "BICYCLE": ("bicycle stand with a bicycle", "#e000c0", "triangle", 7),
    "BIN": ("litter bin", "#111111", "circle", 4),
    "STREET_LAMP": ("lamp at a crossing (in the game)", "#8c7a00", "plus", 5),
    "SIDE_LAMP": ("lamp along a side", "#c9a800", "plus", 5),
    "WALK_LIGHT": ("light for people on foot", "#008a2e", "cross", 4),
    "TRAFFIC_LIGHT": ("traffic light (in the game)", "#5a5a5a", "cross", 4),
    "STREET_TREE": ("street tree (in the game)", "#2f7d32", "ring", 6),
}


def mark(draw: ImageDraw.ImageDraw, kind: str, x: float, y: float) -> None:
    """Put the mark of a kind with its middle at a place of the picture."""
    _, color, shape, r = KINDS[kind]
    if shape == "circle":
        draw.ellipse((x - r, y - r, x + r, y + r), fill=color, outline="white")
    elif shape == "ring":
        draw.ellipse((x - r, y - r, x + r, y + r), outline=color, width=3)
    elif shape == "square":
        draw.rectangle((x - r, y - r, x + r, y + r), fill=color, outline="white")
    elif shape == "diamond":
        draw.polygon([(x, y - r), (x + r, y), (x, y + r), (x - r, y)], fill=color, outline="white")
    elif shape == "triangle":
        draw.polygon([(x, y - r), (x + r, y + r), (x - r, y + r)], fill=color, outline="white")
    elif shape == "plus":
        draw.line((x - r, y, x + r, y), fill=color, width=3)
        draw.line((x, y - r, x, y + r), fill=color, width=3)
    else:
        draw.line((x - r, y - r, x + r, y + r), fill=color, width=2)
        draw.line((x - r, y + r, x + r, y - r), fill=color, width=2)


def main() -> None:
    """Read the probe's lines and write the picture."""
    source, title, out = sys.argv[1:4]
    lines = [line.split() for line in Path(source).read_text().splitlines()]
    first = {words[0]: words[1] for words in lines if len(words) == 2 and words[0] in ("COLS", "ROWS", "TYPES")}
    cols = [float(v) for v in first["COLS"].split(",")]
    rows = [float(v) for v in first["ROWS"].split(",")]
    types = first["TYPES"].split(",")
    tiles = {int(words[1]): words[2] for words in lines if words[:1] == ["TILES"]}
    size = (int(cols[-1] * SCALE) + 2 * MARGIN + LEGEND, int(rows[-1] * SCALE) + 2 * MARGIN)
    picture = Image.new("RGB", size, "white")
    draw = ImageDraw.Draw(picture)
    purposes = [words[3] for words in lines if words[:1] == ["BLOCKS"]]
    blocks_across = max(int(words[1]) for words in lines if words[:1] == ["BLOCKS"]) + 1

    def at(x: float, y: float) -> tuple[float, float]:
        return x * SCALE + MARGIN, y * SCALE + MARGIN

    streets = [[types[ord(c) - 97] for c in tiles[y]] for y in range(len(tiles))]
    for y, row in enumerate(streets):
        for x, kind in enumerate(row):
            draw.rectangle((*at(cols[x], rows[y]), *at(cols[x + 1], rows[y + 1])), fill=GROUND[kind])
    periods = next(words for words in lines if words[:1] == ["PERIOD"])
    up, across, wide, high = (float(v) for v in periods[1:5])
    for index, purpose in enumerate(purposes):
        if purpose in BLOCKS:
            bx, by = index % blocks_across, index // blocks_across
            left, top = bx * up + (up - wide), by * across + (across - high)
            draw.rectangle((*at(left, top), *at(left + wide, top + high)), fill=BLOCKS[purpose])
    counts = dict.fromkeys(KINDS, 0)
    order = list(KINDS)[::-1]
    for words in sorted((w for w in lines if w[:1] == ["AT"]), key=lambda w: order.index(w[1])):
        x, y, w, h = (float(v) for v in words[2:6])
        counts[words[1]] += 1
        mark(draw, words[1], *at(x + w / 2, y + h / 2))
    font = ImageFont.load_default(18)
    draw.text((MARGIN, 18), title, fill="black", font=ImageFont.load_default(24))
    x = size[0] - LEGEND
    y = MARGIN
    for kind, (name, *_rest) in KINDS.items():
        mark(draw, kind, x, y + 11)
        draw.text((x + 18, y), f"{counts[kind]:3d}  {name}", fill="black", font=font)
        y += 30
    y += 20
    for color, name in ((BLOCKS["COMMERCIAL"], "block of shops"), (BLOCKS["CIVIC"], "civic block"),
                        (GROUND["PARK"], "park"), (GROUND["ALLEY"], "alley or archway"), (GROUND["HOME"], "her door")):
        draw.rectangle((x - 8, y + 3, x + 8, y + 19), fill=color, outline="black")
        draw.text((x + 18, y), name, fill="black", font=font)
        y += 30
    picture.quantize(128).save(out, optimize=True)


if __name__ == "__main__":
    main()
