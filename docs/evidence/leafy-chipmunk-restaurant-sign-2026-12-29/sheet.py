"""Writes the two sheets beside this file: the restaurant's sign beside its reference, large, in the cloud at a phone's
size and blurred, with the blue version that the game does not use; and each thing that changes its sign, before and now.

Run at the repository's root: `uv run python <this folder>/sheet.py Aiga_restaurant.svg`, the reference as Wikimedia
Commons gives it, after `sign.py`. The clouds are laid by the set's `compose.py` and painted by `tools/svg-preview.sh`; the
small and the blurred picture are `tools/glance_sheet.py`'s.
"""
import subprocess
import sys
import tempfile
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).resolve().parent
sys.path[:0] = [str(HERE.parent / "leafy-chipmunk-thought-bubbles-as-street-signs-2026-12-28"), "tools"]

import compose  # noqa: E402
from evidence_picture import save_still  # noqa: E402
from glance_sheet import PHONE, blurred, small  # noqa: E402

# One world px is 13/12 of a CSS px on a phone PHONE px high; the pictures are painted at 3 px per CSS px.
CSS = 13 / 12
FINE = 3 * CSS
GROUND, INK, PAPER = "#8a8a8a", "#1b1920", "#e4dfd3"
FONT = "game/fonts/open-sans/OpenSans-SemiBold.ttf"
set_sign = compose.sign


def sign(name):
    """`compose.sign`, with the blue version read from beside this file."""
    if name != "restaurant_blue":
        return set_sign(name)
    ui, compose.UI = compose.UI, HERE
    try:
        return set_sign(name)
    finally:
        compose.UI = ui


def paint(work, svgs, scale):
    out = work / f"at-{scale:g}"
    subprocess.run(["tools/svg-preview.sh", "--out", out, "--scale", f"{scale:g}", *svgs], check=True)
    return {svg.stem: Image.open(out / f"{svg.stem}@{scale:g}x.png").convert("RGBA") for svg in svgs}


def on_paper(picture, ground=GROUND):
    cell = Image.new("RGBA", picture.size, ground)
    cell.alpha_composite(picture)
    return cell.convert("RGB")


def lay(rows, title, path):
    """`rows`: a label and its cells, each a caption and a picture."""
    font = ImageFont.truetype(FONT, 20)
    pad = 24
    widths = [max(max(row[1][i][1].width, round(font.getlength(row[1][i][0]))) for row in rows) for i in range(len(rows[0][1]))]
    heights = [max(cell[1].height for cell in cells) + 2 * 30 for _, cells in rows]
    width = max(sum(widths) + pad * (len(widths) + 1), round(font.getlength(title)) + 2 * pad,
                *[round(font.getlength(label)) + 2 * pad for label, _ in rows])
    sheet = Image.new("RGB", (width, sum(heights) + pad * (len(rows) + 1) + 30), PAPER)
    draw = ImageDraw.Draw(sheet)
    draw.text((pad, 10), title, fill=INK, font=font)
    y = pad + 30
    for (label, cells), height in zip(rows, heights, strict=True):
        draw.text((pad, y), label, fill=INK, font=font)
        x = pad
        for (caption, picture), column in zip(cells, widths, strict=True):
            draw.text((x, y + 28), caption, fill=INK, font=font)
            sheet.paste(picture, (x, y + 60))
            x += column + pad
        y += height + pad
    save_still(sheet, path)


def main():
    with tempfile.TemporaryDirectory() as folder:
        work = Path(folder)
        compose.sign = sign
        clouds = {}
        for name in ("restaurant", "restaurant_blue", "leaf_blower", "loud", "shouting"):
            clouds[name] = work / f"{name}.svg"
            clouds[name].write_text(compose.bubble([name, "go"]))
        # The protest is not a thing she crosses for: its sign stands alone, with no arrow.
        for name in ("leaf_blower", "shouting"):
            clouds[f"{name}_alone"] = work / f"{name}_alone.svg"
            clouds[f"{name}_alone"].write_text(compose.bubble([name]))
        large = paint(work, list(clouds.values()), 4)
        fine = paint(work, list(clouds.values()), FINE)
        alone = paint(work, [Path("art/ui/thought_restaurant.svg"), HERE / "thought_restaurant_blue.svg"], 4)
        reference = Path(sys.argv[1]).resolve()
        reference_look = paint(work, [reference], 0.4)[reference.stem]

        def phone(name):
            """As a phone 390 CSS px high shows it, one pixel to a CSS px, on the gray of a street."""
            picture = on_paper(fine[name])
            return picture.resize((round(picture.width / 3), round(picture.height / 3)), Image.Resampling.BOX)

        def twice(picture):
            return picture.resize((picture.width * 2, picture.height * 2), Image.Resampling.NEAREST)

        def glance(name, how):
            return how(on_paper(fine[name]), 3.0)

        def row(label, name):
            key = f"thought_{name}"
            return label, [
                ("the reference", on_paper(reference_look, "white")),
                ("the sign", on_paper(alone[key], "white")),
                ("in the cloud", on_paper(large[name])),
                ("phone", phone(name)),
                ("phone, x2", twice(phone(name))),
                ("smallest phone", glance(name, small)),
                ("blurred", glance(name, blurred)),
            ]

        lay([row("In the game: a red rim, a thing to keep away from", "restaurant"),
             row("Not in the game: white on the blue of a good place", "restaurant_blue")],
            f"A restaurant's sign, beside its reference (AIGA symbol sign \"restaurant\"); phone {PHONE} CSS px high",
            HERE / "beside-the-reference.webp")
        changes = [("The restaurant's tables", "leaf_blower", "restaurant"), ("The man with the leaf blower", "loud", "leaf_blower"),
                   ("The protest", "leaf_blower_alone", "shouting_alone")]
        lay([(label, [("before", on_paper(large[before])), ("now", on_paper(large[now])),
                      ("before, phone x2", twice(phone(before))), ("now, phone x2", twice(phone(now)))])
             for label, before, now in changes],
            "What each thing shows, before and now", HERE / "before-and-now.webp")


if __name__ == "__main__":
    main()
