"""Lays pictograms in the badge of version D, the yellow sign over it, large and as small and blurred as a phone gives them.

Run at the repository's root: `uv run python <this folder>/sheet.py RAW OUT.webp HOW NAME...`. HOW is `large`, the badge large and at a phone's
size, or `small`, the last at a phone's size, in the smallest phone's pixels and blurred. RAW holds what `tools/svg-preview.sh --out RAW
--scale 6 --png art/ui/edge_*.svg` writes, and RAW/before the same of turned-down/edge_*.svg here, asked for as `before/<name>`. A NAME is `<file without edge_>[=<text under it>]`, or `nothing` for an empty place. The badge is that of
game/crates/screens/src/badges.rs, by its numbers, for a thing that comes from the left.
"""

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, "tools")
from evidence_picture import save_still  # noqa: E402
from glance_sheet import GROUNDS, PHONE, blurred, small  # noqa: E402

RAW = Path(sys.argv[1])
# `OUTLINE`, `MARK_LETHAL` and `MARK_COSTLY` in game/crates/base/src/palette.rs.
DARK, LETHAL, COSTLY = "#221f28", "#8f2f38", "#e8b64a"
COSTS = ("fire_truck", "army_truck", "van", "explosion")
FINE = 12  # px of a drawing made here for one px of the design box, which is 720 high
WIDE, HIGH, X, Y = 82, 104, 53, 72  # of a badge with its sign and its pointer, and where its middle is, in the design box


def badge(name):
    """The badge on nothing, FINE px to one of the design box."""
    color = COSTLY if name in COSTS else LETHAL
    on = Image.new("RGBA", (WIDE * FINE, HIGH * FINE))
    draw = ImageDraw.Draw(on)

    def box(r):
        return ((X - r) * FINE, (Y - r) * FINE, (X + r) * FINE, (Y + r) * FINE)

    r = 34 * 0.72
    draw.ellipse(box(r), fill=f"{DARK}{round(0.72 * 255):02x}")
    draw.ellipse(box(r + 1), outline=color, width=2 * FINE)
    pointer = [((X - 34 * 0.95 - u) * FINE, (Y + v) * FINE) for u, v in ((19, 0), (-13.3, 15.2), (-4.75, 0), (-13.3, -15.2))]
    draw.polygon(pointer, fill=color)
    draw.line([*pointer, pointer[0]], fill=DARK, width=round(1.5 * FINE))
    for part, middle, size in ((name, Y, 1.0), ("sign_solid", Y - 48, 0.32)):
        folder, _, file = part.rpartition("/")
        picture = Image.open(RAW / folder / f"edge_{file}@6x.png").convert("RGBA")
        k = size * FINE / 6
        picture = picture.resize((round(picture.width * k), round(picture.height * k)), Image.Resampling.LANCZOS)
        on.alpha_composite(picture, (round(X * FINE - picture.width / 2), round(middle * FINE - picture.height / 2)))
    return on


def looks(name, ground, how):
    """At a phone's size there are three px to a CSS px."""
    whole = Image.new("RGBA", (WIDE * FINE, HIGH * FINE), f"#{ground}")
    whole.alpha_composite(badge(name))
    whole = whole.convert("RGB")
    k = 3 * PHONE / 720
    phone = whole.resize((round(WIDE * k), round(HIGH * k)), Image.Resampling.LANCZOS)
    if how == "large":
        return [whole.resize((round(WIDE * 2), round(HIGH * 2)), Image.Resampling.LANCZOS), phone]
    return [phone, small(phone, 3), blurred(phone, 3)]


def main():
    how = sys.argv[3]
    font = ImageFont.truetype("game/fonts/open-sans/OpenSans-SemiBold.ttf", 25)
    cells = []
    for item in sys.argv[4:]:
        name, _, text = item.partition("=")
        if name == "nothing":
            cells.append(Image.new("RGB", cells[-1].size, "white"))
            continue
        rows = [looks(name, ground, how) for ground in GROUNDS]
        side, high = sum(look.width for look in rows[0]), rows[0][0].height
        across = how == "large"  # the two grounds beside each other, or one over the other
        cell = Image.new("RGB", (2 * side if across else side, (high if across else 2 * high) + 76), "white")
        for i, row in enumerate(rows):
            x, y = (i * side, 0) if across else (0, i * high)
            cell.paste(f"#{GROUNDS[i]}", (x, y, x + side, y + high))
            for look in row:
                cell.paste(look, (x, y + high - look.height))
                x += look.width
        write_on = ImageDraw.Draw(cell)
        write_on.multiline_text((2, cell.height - 74), text.replace("|", "\n"), fill="#1b1920", font=font, spacing=0)
        cells.append(cell)
    columns, gap = 2 if how == "large" else 4, 24
    w, h = cells[0].size
    sheet = Image.new("RGB", (columns * (w + gap) + gap, -(-len(cells) // columns) * (h + gap) + gap), "white")
    for i, cell in enumerate(cells):
        sheet.paste(cell, (gap + i % columns * (w + gap), gap + i // columns * (h + gap)))
    save_still(sheet, Path(sys.argv[2]))


if __name__ == "__main__":
    main()
