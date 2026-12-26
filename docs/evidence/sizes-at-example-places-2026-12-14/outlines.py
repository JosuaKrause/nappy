"""Shows the ground that vehicles and she stand on, as outlines, with the width that is left beside a truck.

    uv run python outlines.py --houses DIR --out DIR

Run from the repository root. The streets are the choices A, N and Q of `places.py`. A vehicle's outline is its model's
length and width near the ground, as the camera sees them; hers is the body the game gives her, 28 wide, with the
stroller's ahead of it.
"""

import argparse
import importlib.util
from pathlib import Path

from PIL import Image, ImageDraw

FOLDER = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("places", FOLDER / "places.py")
places = importlib.util.module_from_spec(spec)
spec.loader.exec_module(places)
base, kit, police, TILE, ZOOM = places.base, places.kit, places.police, places.TILE, places.ZOOM

CHOICES = ("today", "N", "Q")
BLOCKS, MOVES, HERS = "#ff5a4a", "#ffd84a", "#6fe0ff"
HER_BODY, STROLLER_BODY = 14.0, 8.0  # `Tuning.PLAYER_BODY_RADIUS`, `Stroller.PRAM_BODY_RADIUS`
IN_FROM_THE_CURB = 8.0  # where a truck of real size has to stand to shut the sidewalk of a street that runs across


def ground(one, spot, way):
    """The ground a vehicle stands on, as the camera sees it."""
    its = {side: base.MEASURES[one.name][side] * one.size for side in ("front", "rear", "left", "right")}
    x, y = spot
    if way in ("east", "west"):
        ahead, behind = (its["front"], its["rear"])[:: 1 if way == "east" else -1]
        return x - behind, y - its["left"] * base.DOWN, x + ahead, y + its["right"] * base.DOWN
    up, down = (its["front"], its["rear"])[:: 1 if way == "north" else -1]
    return x - its["left"], y - up * base.DOWN, x + its["right"], y + down * base.DOWN


class Street(base.Street):
    """A street that remembers where everything stands."""

    def __init__(self, scene, widths):
        super().__init__(scene, widths)
        self.plain, self.grounds, self.her = scene.copy(), [], None

    def vehicle(self, one, at, way, paint=None):
        super().vehicle(one, at, way, paint)
        self.grounds.append((ground(one, at, way), BLOCKS if one.name != "car" else MOVES))

    def parent(self, at, way):
        super().parent(at, way)
        self.her = at, places.AHEAD[way]

    def outlined(self):
        """The scene faded into the bare street, and the outlines on it."""
        made = Image.blend(self.plain, self.scene, 0.3).convert("RGB")
        pen = ImageDraw.Draw(made)
        for box, color in self.grounds:
            pen.rectangle([round(v * ZOOM) for v in box], outline=color, width=4)
        (x, y), (right, down) = self.her
        ahead = (x + HER_BODY * (right > 0) - HER_BODY * (right < 0), y + HER_BODY * (down > 0) - HER_BODY * (down < 0))
        for (cx, cy), radius in (((x, y), HER_BODY), (ahead, STROLLER_BODY)):
            pen.ellipse(
                [round(v * ZOOM) for v in (cx - radius, cy - radius, cx + radius, cy + radius)], outline=HERS, width=4
            )
        return made


def measure(pen, start, end, words):
    """A double arrow between two spots on one line and how many pixels it is long."""
    (x, y), (u, v) = ((round(a * ZOOM), round(b * ZOOM)) for a, b in (start, end))
    pen.line((x, y, u, v), fill="white", width=3)
    for at, way in (((x, y), 1), ((u, v), -1)):
        across = 7 if x == u else 0
        tips = [(at[0] - across, at[1] + way * 9), (at[0] + across, at[1] + way * 9)]
        if not across:
            tips = [(at[0] + way * 9, at[1] - 7), (at[0] + way * 9, at[1] + 7)]
        for tip in tips:
            pen.line((*at, *tip), fill="white", width=3)
    middle = ((x + u) // 2 + (14 if x == u else 0), (y + v) // 2 - (0 if x == u else 22))
    font = kit.writer(26, "white")
    box = pen.textbbox(middle, words, font=kit.ImageFont.load_default(26), anchor="lm" if x == u else "mm")
    pen.rectangle((box[0] - 6, box[1] - 4, box[2] + 6, box[3] + 4), fill="#2a272c")
    font(pen, middle, words, "lm" if x == u else "mm")


def scene_across(models, houses, street, size):
    """The delivery truck on the upper sidewalk, the parent before it, and two cars that pass each other."""
    base.OFF_THE_CURB = 4.0 if street == "today" else IN_FROM_THE_CURB
    widths = places.Widths(*places.STREETS[street][:2])
    plain = places.across(houses, widths, 9, doors=(1,))
    made = Street(plain.scene, widths)
    truck, car = (base.Vehicle(models, size, name) for name in ("delivery_truck", "car"))
    made.truck = base.parked_there(made, truck, "north", 150, "west")
    made.parent((40, widths.house + HER_BODY), "east")
    base.drives(made, car, 0, 216, "west", police.GREEN)
    base.drives(made, car, 1, 130, "east", police.BROWN)
    made.walks((60, widths.far_curb + 30), "east", 1, places.OTHER_COAT)
    made.walks((236, widths.far_curb + 40), "west", 5)
    made.drawn()
    return made


def scene_up(models, houses, street, size):
    """The delivery truck at the curb of a street that runs up, the parent coming up to it, and two cars that pass."""
    base.OFF_THE_CURB = 4.0
    widths = base.Widths(*places.widths_up(street))
    plain = base.upward(houses, widths, 9)
    made = Street(plain.scene, widths)
    truck, car = (base.Vehicle(models, size, name) for name in ("delivery_truck", "car"))
    made.truck = base.parked_there(made, truck, "east", 130, "north")
    made.parent((widths.far_house - HER_BODY, 250), "north")
    base.drives(made, car, 0, 110, "south", police.GREY)
    base.drives(made, car, 1, 150, "north", police.BROWN)
    made.walks((widths.house + 22, 200), "north", 5)
    made.drawn()
    return made


def up_sheet(models, houses):
    """Today's street running up beside the one of N and Q, and under each the ground that counts."""
    made = [places.drawn(scene_up, models, houses, street, size) for street, size in (("today", "1.00"), ("Q", "1.90"))]
    gap, head = 16, 80
    page = Image.new(
        "RGB", (2 * sum(one.scene.width for one in made) + 5 * gap, made[0].scene.height + head), kit.PAPER
    )
    pen = ImageDraw.Draw(page)
    x = gap
    for one, letter, words in zip(
        made, ("A", "N, Q"), (("Vehicles as today", "Street as today"), UP_WORDS), strict=True
    ):
        picture = one.outlined()
        drawing = ImageDraw.Draw(picture)
        (_left, top, right, _low), _color = one.grounds[0]
        y = top + 12
        measure(drawing, (right, y), (one.widths.far_house, y), f"{one.widths.far_house - right:.0f} left")
        hx, hy = one.her[0]
        measure(drawing, (hx - HER_BODY, hy + 22), (hx + HER_BODY, hy + 22), "28")
        kit.writer(52)(pen, (x, 10), letter)
        kit.writer(27)(pen, (x + 46 + 76 * (letter != "A"), 8), words[0])
        kit.writer(19, kit.SOFT)(pen, (x + 46 + 76 * (letter != "A"), 46), words[1])
        for shown in (one.scene.convert("RGB"), picture):
            page.paste(shown, (x, head))
            x += shown.width + gap
    return page


UP_WORDS = ("A street running up", "Real-size vehicles; road for two cars and the yellow line")


def sheet(models, houses):
    """The three choices side by side, and under each the ground that counts."""
    made = [
        places.drawn(scene_across, models, houses, street, "1.00" if street == "today" else "1.90")
        for street in CHOICES
    ]
    gap, head, between = 16, 80, 46
    wide, high = made[0].scene.width, max(one.scene.height for one in made)
    outlines = []
    for one in made:
        picture = one.outlined()
        pen, (left, top, _right, low) = ImageDraw.Draw(picture), one.grounds[0][0]
        measure(pen, (left + 14, one.widths.house), (left + 14, top), f"{top - one.widths.house:.0f} left")
        x, y = one.her[0]
        measure(pen, (x + 34, y - HER_BODY), (x + 34, y + HER_BODY), "28")
        if one.widths.curb - low > 6:
            kit.writer(22, "white")(pen, (round((left + 14) * ZOOM), round(one.widths.curb * ZOOM) - 8), "8", "mm")
        outlines.append(picture.crop((0, (one.widths.house - 6) * ZOOM, wide, (one.widths.far_house + 4) * ZOOM)))
    low = max(picture.height for picture in outlines)
    page = Image.new("RGB", (3 * wide + 4 * gap, head + high + between + low + gap), kit.PAPER)
    pen = ImageDraw.Draw(page)
    for n, (street, one, picture) in enumerate(zip(CHOICES, made, outlines, strict=True)):
        x = gap + n * (wide + gap)
        words = places.STREETS[street][2:] if street != "today" else ("Vehicles as today", "Street as today")
        kit.writer(52)(pen, (x, 10), "A" if street == "today" else street)
        kit.writer(27)(pen, (x + 46, 8), words[0])
        kit.writer(19, kit.SOFT)(pen, (x + 46, 46), words[1])
        page.paste(one.scene.convert("RGB"), (x, head))
        page.paste(picture, (x, head + high + between))
    words = "What stands on the ground: the truck red, the cars yellow, she blue. She needs 28 to walk past the truck."
    kit.writer(24)(pen, (gap, head + high + between // 2), words, "lm")
    return page


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--models", type=Path, default=base.FOLDER / "models", help="the vehicles at their sizes")
    parser.add_argument("--houses", type=Path, required=True, help="the building tiles at 1x")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    kit.keep(sheet(options.models, options.houses), options.out / "footprints-across.png")
    kit.keep(up_sheet(options.models, options.houses), options.out / "footprints-up.png")


if __name__ == "__main__":
    main()
