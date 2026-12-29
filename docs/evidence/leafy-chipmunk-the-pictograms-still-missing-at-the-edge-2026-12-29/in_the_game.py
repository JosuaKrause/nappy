"""Cuts each badge out of the pictures of the running game and lays them on one sheet, and keeps two whole pictures.

Run at the repository's root: `uv run python <this folder>/in_the_game.py PICTURES`. PICTURES holds A, B and C (which three things came)
by `-day` or `-end` by `-phone` or `-desktop`, each a PNG. The README says how they are taken.
"""

import sys
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

sys.path.insert(0, "tools")
from evidence_picture import save_still  # noqa: E402

PICTURES, HERE = Path(sys.argv[1]), Path(__file__).resolve().parent
CAME = {
    "A": ("1  cyclist", "2  charging dog", "3  policeman"),
    "B": ("4  guardsman", "7  army truck", "8  unmarked van"),
    "C": ("9  explosion", "6  masked man", "5  the van's guard"),
}
AT = ((104, 360), (1176, 360), (640, 116))  # where a badge rides from the left, the right and above, in the design box
HIGH = 720  # of the design box, which is 1280 wide


def shot(name):
    """A picture without the black at its two ends."""
    whole = Image.open(PICTURES / f"{name}.png").convert("RGB")
    end = round((whole.width - 1280 * whole.height / HIGH) / 2)
    return whole.crop((end, 0, whole.width - end, whole.height))


def badge(name, at):
    whole = shot(name)
    k, (x, y) = whole.height / HIGH, at
    over, under = (60, 82) if y < 200 else (82, 60)
    return whole.crop([round(place * k) for place in (x - 75, y - over, x + 75, y + under)])


def main():
    font = ImageFont.truetype("game/fonts/open-sans/OpenSans-SemiBold.ttf", 20)
    looks = [(size, light) for size in ("phone", "desktop") for light in ("day", "end")]
    rows = sorted(
        (what, [badge(f"{came}-{light}-{size}", at) for size, light in looks])
        for came, things in CAME.items()
        for what, at in zip(things, AT, strict=True)
    )
    high = max(cut.height for _, cuts in rows for cut in cuts) + 44
    wide = max(sum(cut.width + 6 for cut in cuts) for _, cuts in rows) + 20
    sheet = Image.new("RGB", (2 * wide + 20, -(-len(rows) // 2) * high + 44), "white")
    write_on = ImageDraw.Draw(sheet)
    for n, (what, cuts) in enumerate(rows):
        x, y = 20 + n % 2 * wide, 42 + n // 2 * high
        write_on.text((x, y + high - 42), what, fill="#1b1920", font=font)
        for cut, (size, light) in zip(cuts, looks, strict=True):
            sheet.paste(cut, (x, y))
            if n < 2:
                write_on.text((x, 10), f"{size}, day" if light == "day" else "at its end", fill="#1b1920", font=font)
            x += cut.width + 6
    save_still(sheet, HERE / "in-the-running-game.webp")
    save_still(shot("A-day-phone"), HERE / "a-phone.webp")
    save_still(shot("B-day-desktop"), HERE / "a-desktop.webp")


if __name__ == "__main__":
    main()
