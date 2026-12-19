"""D, the streets the player chose, beside the two looked at before it: `d-beside-c.png` and `d-beside-0.png`.

Run from the repository root:
`uv run python docs/evidence/golden-pelican-a-van-fills-its-sidewalk-2026-12-19/beside.py`.
Both are cut from the pictures of this folder, the same corner of the crossing at the same size.
"""

from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

HERE = Path(__file__).parent
SIZE = (1280, 912)  # what D and the earlier pictures both hold, from the same corner
PAPER, INK, GAP, HEAD = "#f2efe8", "#1c1b1a", 20, 52
EARLIER = {"c": ((20, 1092), "C: cars stretched, tiles square"), "0": ((20, 66), "0: as planned")}
TITLE = "D: what you chose, tiles less deep"


def main() -> None:
    font = ImageFont.load_default(34)
    chosen = Image.open(HERE / "d-chosen.png").convert("RGB").crop((0, 0, *SIZE))
    looked_at = Image.open(HERE / "0-and-c.png").convert("RGB")
    for name, ((left, top), title) in EARLIER.items():
        made = Image.new("RGB", (2 * SIZE[0] + 3 * GAP, SIZE[1] + HEAD + GAP), PAPER)
        pen = ImageDraw.Draw(made)
        before = looked_at.crop((left, top, left + SIZE[0], top + SIZE[1]))
        for at, (picture, words) in enumerate(((before, title), (chosen, TITLE))):
            x = GAP + at * (SIZE[0] + GAP)
            pen.text((x, 8), words, INK, font)
            made.paste(picture, (x, HEAD))
        made.save(HERE / f"d-beside-{name}.png", optimize=True)


if __name__ == "__main__":
    main()
