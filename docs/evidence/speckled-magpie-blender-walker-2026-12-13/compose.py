"""Reduces the modelled walker's pictures and shows it walking beside today's.

    uv run python compose.py --svg DIR --renders DIR --out DIR

Run from the repository root.
"""

import argparse
import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

TILE = 32
PAVING = Path("art/illustrated/svg-transfer/tiles/sidewalk.png")
COAT = "6b7a8c"
SHADOW = (0, 0, 0, 56)
GAIT_RATE = 0.09
CANVAS, ANCHOR = (28, 48), (14, 38)
INK, PAPER = "#1c1a1e", "#f2efe9"


def tinted(picture, code):
    *channels, alpha = picture.split()
    shares = [int(code[i : i + 2], 16) for i in (0, 2, 4)]
    toned = [c.point([v * s // 255 for v in range(256)]) for c, s in zip(channels, shares, strict=True)]
    return Image.merge("RGBA", [*toned, alpha])


def reduced(path, size):
    return Image.open(path).convert("RGBa").resize(size, Image.Resampling.BOX).convert("RGBA")


def oval(scene, centre, half):
    fine = 8
    (x, y), (across, down) = centre, half
    mask = Image.new("L", (scene.width * fine, scene.height * fine))
    box = [(x - across) * fine, (y - down) * fine, (x + across) * fine, (y + down) * fine]
    ImageDraw.Draw(mask).ellipse(box, fill=SHADOW[3])
    shadow = Image.new("RGBA", scene.size, SHADOW[:3])
    shadow.putalpha(mask.resize(scene.size, Image.Resampling.BOX))
    scene.alpha_composite(shadow)


def stand(scene, picture, foot, anchor):
    """The picture set down with its anchor on `foot`, cut off at the scene's edges."""
    x, y = round(foot[0]) - anchor[0], round(foot[1]) - anchor[1]
    whole = Image.new("RGBA", scene.size)
    whole.paste(picture, (x, y))
    scene.alpha_composite(whole)


def paving(size):
    ground = Image.new("RGBA", size)
    tile = Image.open(PAVING).convert("RGBA")
    for x in range(0, size[0], TILE):
        for y in range(0, size[1], TILE):
            ground.paste(tile, (x, y))
    return ground


def save_gif(path, frames, ms, figures):
    """One palette for the whole clip, so that nothing but the walkers changes between frames.

    Half of the palette's sample is `figures`, the walkers' own pictures: chosen from the frames
    alone, nearly every color of it would go to the paving.
    """
    middle = frames[len(frames) // 2]
    sheet = Image.new("RGB", (middle.width, middle.height * 2), PAPER)
    sheet.paste(middle, (0, 0))
    x, y, row = 0, middle.height, 0
    while y < sheet.height:
        for figure in figures:
            if x + figure.width > sheet.width:
                x, y = 0, y + row
            sheet.paste(figure, (x, y), figure)
            x, row = x + figure.width, max(row, figure.height)
    palette = sheet.quantize(128, dither=Image.Dither.NONE)
    flat = [frame.quantize(palette=palette, dither=Image.Dither.NONE) for frame in frames]
    flat[0].save(path, save_all=True, append_images=flat[1:], duration=ms, loop=0, optimize=True, disposal=1)
    print(f"{path.name}: {flat[0].width}x{flat[0].height}, {len(flat)} frames, {path.stat().st_size / 1024:.0f} KB")


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--svg", type=Path, required=True)
    parser.add_argument("--renders", type=Path, required=True)
    parser.add_argument("--out", type=Path, required=True)
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    today = []
    for end in ("", "_b"):
        picture = tinted(Image.open(options.svg / f"walker_side_body{end}@1x.png").convert("RGBA"), COAT)
        picture.alpha_composite(Image.open(options.svg / f"walker_side_trim{end}@1x.png").convert("RGBA"))
        today.append(picture)
    walk = []
    for frame in range(8):
        picture = tinted(reduced(options.renders / f"walker_side_body_{frame}@16x.png", CANVAS), COAT)
        picture.alpha_composite(reduced(options.renders / f"walker_side_trim_{frame}@16x.png", CANVAS))
        walk.append(picture)
    cycle = math.pi / GAIT_RATE
    wide, lane = 160, 64
    title, label = ImageFont.load_default(20), ImageFont.load_default(16)
    ground = paving((wide, lane))
    frames = []
    for gone in range(0, wide + 40, 2):
        at = (gone - 20, 50)
        scenes = []
        old, new = ground.copy(), ground.copy()
        oval(old, at, (7.0, 2.8))
        oval(new, at, (7.0, 2.8))
        stand(old, today[1 if math.sin(2 * GAIT_RATE * gone) > 0 else 0], at, (9, 38))
        stand(new, walk[round(gone / cycle * 8) % 8], at, ANCHOR)
        scenes = [("Today: two pictures", old), ("Blender: eight pictures, first look", new)]
        page = Image.new("RGB", (wide * 4 + 32, 40 + 2 * (30 + lane * 4) + 30 + lane * 2 + 16), PAPER)
        pen = ImageDraw.Draw(page)
        pen.text((16, 10), "Walking east, 50 pixels a second", font=title, fill=INK)
        y = 40
        for name, scene in scenes:
            pen.text((16, y + 6), f"{name}, enlarged four times", font=label, fill=INK)
            page.paste(scene.resize((wide * 4, lane * 4), Image.Resampling.NEAREST).convert("RGB"), (16, y + 30))
            y += 30 + lane * 4
        pen.text((16, y + 6), "Today, and Blender, at the size on screen", font=label, fill=INK)
        for x, (_name, scene) in zip((16, 16 + wide * 4 - wide * 2), scenes, strict=True):
            page.paste(scene.resize((wide * 2, lane * 2), Image.Resampling.NEAREST).convert("RGB"), (x, y + 30))
        frames.append(page)
    frames[len(frames) // 2].save(options.out / "first-look-still.png")
    save_gif(options.out / "first-look-side.gif", frames, 40, [*today, *walk])


if __name__ == "__main__":
    main()
