"""Puts the captures of `in_the_game.gd` (`CLIP=boom`) together: a street running up beside one running across, as a sheet of the boom shut, half
up and up, as a clip at the game's own pace, 50 ms a picture, and with `--photos` as a sheet beside the player's photographs.

    uv run python boom_in_the_game.py --up "DIR/checkpoint_gate-3-up-4" --across "DIR/checkpoint_gate-3-across-3" --photos docs/reference --out DIR
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROUND = {"up": (470, 100, 950, 660), "across": (540, 0, 1020, 560)}  # the part of a capture round the whole boom
NEAR = {"up": (480, 190, 930, 600), "across": (570, 0, 1020, 410)}  # and nearer, with the counterweight and its booth in the middle
FOOT = {"up": (710, 400, 870, 560), "across": (705, 130, 865, 290)}  # and the counterweight alone
SHOWN = ((3, "shut"), (5, "half up"), (12, "up"))
PICTURES, GAP, HEAD = 32, 8, 26
DARK, LIGHT = (38, 36, 42), (236, 232, 224)


def enlarged(picture, times):
    return picture.resize((picture.width * times, picture.height * times), Image.Resampling.NEAREST)


def beside_the_photographs(kept, photos, out):
    """A photograph and what the game draws of the same, a row for each: the boom down, up, and its pivot."""
    font = ImageFont.load_default(18)
    rows = []
    for name, way in (("closed-between-booths-01", "up"), ("open-arm-01", "across")):
        rows.append((name, [(f"{says}, a street running {way}", kept[way][n].crop(NEAR[way])) for n, says in SHOWN]))
    feet = [("up", 0), ("up", 1), ("up", 2), ("across", 0), ("across", 2)]
    rows.append(("open-pivot-01", [(f"{SHOWN[k][1]}, running {way}", enlarged(kept[way][SHOWN[k][0]].crop(FOOT[way]), 3)) for way, k in feet]))
    laid = []
    for name, pictures in rows:
        high = pictures[0][1].height
        photo = Image.open(photos / f"boom-gate-{name}.jpg").convert("RGB")
        laid.append([("the photograph", photo.resize((round(photo.width * high / photo.height), high), Image.Resampling.LANCZOS)), *pictures])
    sheet = Image.new("RGB", (max(sum(p.width + GAP for _s, p in row) for row in laid), sum(row[0][1].height + HEAD for row in laid)), DARK)
    draw, y = ImageDraw.Draw(sheet), 0
    for row in laid:
        x = 0
        for says, picture in row:
            draw.text((x + 6, y + 3), says, LIGHT, font)
            sheet.paste(picture, (x, y + HEAD))
            x += picture.width + GAP
        y += row[0][1].height + HEAD
    sheet.save(out / "boom-beside-its-photographs.webp", quality=88, method=6)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for way in ROUND:
        parser.add_argument(f"--{way}", required=True, help="the captures' name before `-boom-NN.png`")
    parser.add_argument("--photos", type=Path, help="the folder of the photographs, for the sheet beside them")
    parser.add_argument("--out", type=Path, required=True)
    options = parser.parse_args()
    kept = {way: [Image.open(f"{getattr(options, way)}-boom-{n:02d}.png").convert("RGB") for n in range(PICTURES)] for way in ROUND}
    wide, high = ROUND["up"][2] - ROUND["up"][0], ROUND["up"][3] - ROUND["up"][1]
    sheet = Image.new("RGB", (3 * (wide + GAP) - GAP, 2 * (high + HEAD)), DARK)
    draw, font = ImageDraw.Draw(sheet), ImageFont.load_default(16)
    for row, (way, pictures) in enumerate(kept.items()):
        for k, (n, says) in enumerate(SHOWN):
            at = (k * (wide + GAP), row * (high + HEAD))
            draw.text((at[0] + 6, at[1] + 3), f"{says}, a street running {way}", LIGHT, font)
            sheet.paste(pictures[n].crop(ROUND[way]), (at[0], at[1] + HEAD))
    sheet.save(options.out / "boom-shut-half-up.webp", quality=88, method=6)
    clip = []
    for one, other in zip(kept["up"], kept["across"], strict=True):
        pair = [enlarged(picture.crop(NEAR[way]), 2) for way, picture in (("up", one), ("across", other))]
        both = Image.new("RGB", (2 * pair[0].width + GAP, pair[0].height), DARK)
        both.paste(pair[0], (0, 0))
        both.paste(pair[1], (pair[0].width + GAP, 0))
        clip.append(both)
    clip[0].save(options.out / "boom-goes-up-and-down.webp", save_all=True, append_images=clip[1:], duration=50, loop=0, quality=80, method=4)
    if options.photos:
        beside_the_photographs(kept, options.photos, options.out)
    for name in ("boom-shut-half-up.webp", "boom-goes-up-and-down.webp", "boom-beside-its-photographs.webp"):
        if (options.out / name).exists():
            print(name, f"{(options.out / name).stat().st_size / 1000:.0f} KB")


if __name__ == "__main__":
    main()
