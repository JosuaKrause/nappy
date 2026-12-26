"""Cuts the walkers' pictures into ten small sheets, one for each drawn view and walk: 33 pictures wide, the body above its trim."""

from pathlib import Path

from PIL import Image

HERE = Path(__file__).resolve().parent
ART = HERE.parents[1] / "art" / "illustrated" / "crowd-walkers"
VIEWS = ("side", "front_diagonal", "front", "back_diagonal", "back")
WALKS = ("by_hand", "library")
WIDE, HIGH, FRAMES = 26, 42, 32


def main() -> None:
    out = HERE / "built" / "pictures"
    out.mkdir(parents=True, exist_ok=True)
    for v, view in enumerate(VIEWS):
        for w, walk in enumerate(WALKS):
            sheet = Image.new("RGBA", (WIDE * (FRAMES + 1), HIGH * 2))
            for row, part in enumerate(("body", "trim")):
                for frame in range(FRAMES + 1):
                    name = f"{walk}_{frame}" if frame < FRAMES else "stand"
                    picture = Image.open(ART / f"walker_{view}_{part}_{name}.png").convert("RGBA")
                    sheet.paste(picture, (frame * WIDE, row * HIGH))
            sheet.save(out / f"{v * 2 + w}.png", optimize=True)


if __name__ == "__main__":
    main()
