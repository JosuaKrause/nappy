"""Puts today's car and the rendered car side by side on one street, in all eight directions.

    uv run python sheet.py --svg DIR --renders DIR --out DIR

Run from the repository root. `--svg` holds the SVG parts as `tools/svg-preview.sh --scale 1`
writes them, `--renders` the large pictures `car.py` writes. It writes into `--out` each rendered
view at the game's size and `sheet.png`.
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

TILE = 32
TILES = Path("art/illustrated/svg-transfer/tiles")
TREE = Path("art/illustrated/svg-transfer/props/tree_a.png")

# The direction a car heads in, the view it draws and whether that view is mirrored
# (`CarLook.VIEW_BY_SECTOR`).
DIRECTIONS = [
    [
        ("east", "side", False),
        ("south-east", "front_diagonal", False),
        ("south", "front", False),
        ("south-west", "front_diagonal", True),
    ],
    [
        ("west", "side", True),
        ("north-west", "back_diagonal", True),
        ("north", "back", False),
        ("north-east", "back_diagonal", False),
    ],
]
VIEWS = ["side", "front_diagonal", "front", "back_diagonal", "back"]
HEADING = {
    "side": (1.0, 0.0),
    "front": (0.0, 1.0),
    "back": (0.0, 1.0),
    "front_diagonal": (0.7071, 0.7071),
    "back_diagonal": (0.7071, -0.7071),
}
EMPTY_ROWS = {"side": 0, "front": 2, "back": 2, "front_diagonal": 2, "back_diagonal": 2}

# `Palette.CAR_PAINT` for the car under comparison and its neighbors, `Palette.COATS` for the
# walker, `Palette.SHADOW` for the shadows.
PAINT, OTHER_PAINTS, COAT = "8a6f60", ("5f6b5c", "9a9384"), "6b7a8c"
SHADOW = (0, 0, 0, 56)

# The street, in the game's pixels: one sidewalk, four tiles of road, one sidewalk.
STREET = (320, 6 * TILE)
ROW_FEET = (84, 146)
COLUMNS = (34, 96, 148, 200)


def part(folder, name):
    return Image.open(folder / f"{name}@1x.png").convert("RGBA")


def tinted(picture, code):
    """The picture multiplied by a paint, as the game's `modulate` does."""
    *channels, alpha = picture.split()
    shares = [int(code[i : i + 2], 16) for i in (0, 2, 4)]
    toned = [c.point([v * s // 255 for v in range(256)]) for c, s in zip(channels, shares, strict=True)]
    return Image.merge("RGBA", [*toned, alpha])


def todays_car(folder, view, paint):
    """The tinted body, then the trim, then the wheels, as `CarLook.draw_body()` draws them."""
    car = tinted(part(folder, f"car_{view}_body"), paint)
    car.alpha_composite(part(folder, f"car_{view}_trim"))
    car.alpha_composite(part(folder, f"car_{view}_wheels"))
    return car


def reduced(path, size):
    """The large render at the game's size: each pixel the mean of the block it covers.

    The mean is taken with the colours weighted by their alpha, so the transparent ground lends no
    colour to the car's edge.
    """
    large = Image.open(path).convert("RGBa")
    return large.resize(size, Image.Resampling.BOX).convert("RGBA")


def oval(scene, centre, half):
    """A shadow as the game casts one: a level oval, smooth at its rim."""
    fine = 8
    mask = Image.new("L", (scene.width * fine, scene.height * fine))
    (x, y), (across, down) = centre, half
    ImageDraw.Draw(mask).ellipse(
        [(x - across) * fine, (y - down) * fine, (x + across) * fine, (y + down) * fine], fill=SHADOW[3]
    )
    shadow = Image.new("RGBA", scene.size, SHADOW[:3])
    shadow.putalpha(mask.resize(scene.size, Image.Resampling.BOX))
    scene.alpha_composite(shadow)


def car_shadow(scene, foot, view, mirrored):
    """`GroundShape.paired_shadow_ovals()` for the crowd car: one oval per wheel pair."""
    along_x, along_y = HEADING[view]
    along_x = -along_x if mirrored else along_x
    from_centre, to_side = 11.0, 15.0
    half = (abs(along_y) * to_side + abs(along_x) * from_centre * 0.6, to_side * 0.4)
    for end in (-1.0, 1.0):
        behind = (along_y * from_centre * end - abs(along_y) * from_centre) * 0.6
        oval(scene, (foot[0] + along_x * from_centre * end, foot[1] + behind), half)


def stand(scene, picture, foot, empty=0):
    scene.alpha_composite(picture, (foot[0] - picture.width // 2, foot[1] + empty - picture.height))


def street():
    ground = Image.new("RGBA", STREET)
    rows = ["sidewalk_kerb_s", "road", "road_line_s", "road_line_n", "road", "sidewalk_kerb_n"]
    for row, name in enumerate(rows):
        tile = Image.open(TILES / f"{name}.png").convert("RGBA")
        for x in range(0, STREET[0], TILE):
            ground.paste(tile, (x, row * TILE))
    return ground


def scene(cars, svg):
    """One half of the comparison: the eight directions, and the same neighbors round them."""
    made = street()
    others = [("side", (268, ROW_FEET[0]), OTHER_PAINTS[0]), ("front_diagonal", (264, ROW_FEET[1]), OTHER_PAINTS[1])]
    walker = tinted(part(svg, "walker_front_body"), COAT)
    walker.alpha_composite(part(svg, "walker_front_trim"))
    standing = [(foot, todays_car(svg, view, paint), view, False) for view, foot, paint in others]
    for row, foot_y in zip(DIRECTIONS, ROW_FEET, strict=True):
        for (_name, view, mirrored), x in zip(row, COLUMNS, strict=True):
            car = cars[view]
            if mirrored:
                car = car.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
            standing.append(((x, foot_y), car, view, mirrored))
    for foot, _car, view, mirrored in standing:
        car_shadow(made, foot, view, mirrored)
    tree_foot, walker_foot = (300, 184), (228, 182)
    oval(made, tree_foot, (14.0, 5.6))
    oval(made, walker_foot, (7.0, 2.8))
    for foot, car, view, _mirrored in standing:
        stand(made, car, foot, EMPTY_ROWS[view])
    stand(made, walker, walker_foot)
    stand(made, Image.open(TREE).convert("RGBA"), tree_foot)
    return made


def enlarged(made, times):
    """The scene at `times` its size, pixel for pixel as the game's camera enlarges it, labelled."""
    big = made.resize((made.width * times, made.height * times), Image.Resampling.NEAREST)
    pen = ImageDraw.Draw(big)
    font = ImageFont.load_default(12 if times < 4 else 22)
    labels = [
        (name, x, y)
        for row, y in zip(DIRECTIONS, ROW_FEET, strict=True)
        for (name, _view, _mirrored), x in zip(row, COLUMNS, strict=True)
    ]
    labels += [("neighbor", 268, ROW_FEET[0]), ("neighbor", 264, ROW_FEET[1])]
    for name, x, y in labels:
        pen.text(
            (x * times, (y + 6) * times),
            name,
            font=font,
            fill="#ffffff",
            anchor="mt",
            stroke_width=2,
            stroke_fill="#1c1a1e",
        )
    return big


def sheet(today, rendered):
    """Both halves at the size the game shows on screen, then both enlarged."""
    margin, small, large = 24, 2, 4
    gap = 12
    width = STREET[0] * large + gap + 2 * margin
    head = 128
    small_high, large_high = STREET[1] * small, STREET[1] * large
    page = Image.new("RGB", (width, head + 40 + small_high + 2 * (56 + large_high) + 2 * margin), "#f2efe9")
    pen = ImageDraw.Draw(page)
    title, label, note = (ImageFont.load_default(size) for size in (30, 22, 17))
    pen.text((margin, 14), "One parked car: drawn by hand today, and modelled in Blender", font=title, fill="#1c1a1e")
    pen.text(
        (margin, 54),
        "Every half has the same street, the same paint on the compared car, "
        "and the same neighbors from today's art (two cars, a walker, a tree).",
        font=note,
        fill="#4a464f",
    )
    pen.text(
        (margin, 76),
        "The modelled car is one whole picture in one paint. The game paints the body alone, in one of six colors, and "
        "lifts it over the wheels as a car drives,",
        font=note,
        fill="#4a464f",
    )
    pen.text(
        (margin, 98),
        "so using this more widely would mean rendering the body, the trim (glass and lamps) and the wheels "
        "as separate pictures.",
        font=note,
        fill="#4a464f",
    )
    y, right = head, margin + STREET[0] * small + gap
    pen.text((margin, y + 8), "Today, at the size on screen", font=label, fill="#1c1a1e")
    pen.text((right, y + 8), "Blender, at the size on screen", font=label, fill="#1c1a1e")
    y += 40
    for made, x in ((today, margin), (rendered, right)):
        page.paste(enlarged(made, small).convert("RGB"), (x, y))
    y += small_high + margin // 2
    for made, name in (
        (today, "Today, drawn by hand: enlarged to twice the size on screen"),
        (rendered, "Modelled in Blender: enlarged to twice the size on screen"),
    ):
        pen.text((margin, y + 18), name, font=label, fill="#1c1a1e")
        y += 52
        page.paste(enlarged(made, large).convert("RGB"), (margin, y))
        y += large_high
    return page


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--svg", type=Path, required=True, help="the SVG parts rendered at 1x")
    parser.add_argument("--renders", type=Path, required=True, help="the folder car.py wrote to")
    parser.add_argument("--scale", type=int, default=16, help="the scale car.py rendered at (16)")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    today = {view: todays_car(options.svg, view, PAINT) for view in VIEWS}
    rendered = {}
    for view in VIEWS:
        path = options.renders / f"car_{view}@{options.scale}x.png"
        rendered[view] = reduced(path, today[view].size)
        rendered[view].save(options.out / f"car_{view}.png", optimize=True)
    page = sheet(scene(today, options.svg), scene(rendered, options.svg))
    page.save(options.out / "sheet.png", optimize=True)
    print(f"{options.out / 'sheet.png'}: {page.width}x{page.height}")


if __name__ == "__main__":
    main()
