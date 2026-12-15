"""Shows the game's whole screen while she walks along a street that runs across, with the camera on her and moved.

    uv run python screens.py --houses DIR --out DIR

Run from the repository root. A, N, K and L are the choices of `places.py`, which stands everything in the street. A
screen is 640 by 360 of the game's pixels, each two on the screen. The camera looks 46 pixels ahead of her the way she
walks (`Stroller.CAMERA_LOOK_AHEAD`), as in the game. A white outline is the place of something the game draws over the
street, and stands there only where it covers a sidewalk.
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

VIEW, AHEAD = (640, 360), 46
BESIDE = 7 * TILE  # how much of the blocks there is to either side of the street
# What lies over the street, in the game's pixels: the day's bars and the two rings of a phone, `scenes/ui/hud.tscn` and
# `TouchControls`.
BARS = (9, 294, 149, 351)
RINGS = ((120, 240), (520, 240))
RING = 31


class Street:
    """One street at one choice, with her on the upper sidewalk or the lower one."""

    def __init__(self, models, houses, street, lower=False):
        size = "1.00" if street == "today" else "1.90"
        self.widths = places.Widths(*places.STREETS[street][:2], BESIDE)
        self.widths.whole += BESIDE - TILE
        self.her = self.widths.far_curb if lower else self.widths.house
        self.her += self.widths.sidewalk / 2
        self.scene = places.drawn(self.made, models, houses, street, size)

    def made(self, models, houses, _street, size):
        widths, columns = self.widths, VIEW[0] // TILE
        made = base.Street(base.paved(widths.bands("sn", "sn"), VIEW[0], True), widths)
        for row in range(BESIDE // TILE):
            for x in range(0, VIEW[0], TILE):
                for y in (row * TILE, widths.far_house + row * TILE):
                    kit.stand(made.scene, base.house_tile(houses, "roof", base.ROOFS), (x, y), (0, 0))
        places.house_row(made, houses, columns, doors=(2, 7, 13, 18))
        for x in range(0, VIEW[0], TILE):
            kit.stand(made.scene, base.house_tile(houses, "roof_edge_n"), (x, widths.far_house), (0, 0))
        truck, ice, car = (base.Vehicle(models, size, name) for name in ("delivery_truck", "ice_cream_van", "car"))
        base.parked_there(made, truck, "north", 452, "west")
        spot = base.parked_there(made, ice, "south", 520, "east")
        made.stands((spot[0] - 8 * ice.size, spot[1] + ice.near("east") + 5), "north")
        base.drives(made, car, 0, 330, "west", police.GREEN)
        base.drives(made, car, 0, 70, "west", police.GREY)
        base.drives(made, car, 1, 250, "east", police.BROWN)
        made.parent((VIEW[0] / 2 - AHEAD, self.her), "east")
        made.walks((150, widths.house + 24), "west", 5)
        made.walks((590, widths.house + 30), "west", 1, places.OTHER_COAT)
        made.walks((380, widths.far_curb + 34), "west", 2, places.OTHER_COAT)
        made.walks((120, widths.far_curb + 40), "east", 1)
        return made.drawn()

    def screen(self, moved):
        """The view with the camera on her, or on the middle of the street."""
        widths = self.widths
        top = round((widths.middle if moved else self.her) - VIEW[1] / 2)
        made = self.scene.crop((0, top * ZOOM, VIEW[0] * ZOOM, (top + VIEW[1]) * ZOOM)).convert("RGB")
        walks = [(a - top, a - top + widths.sidewalk) for a in (widths.house, widths.far_curb)]
        pen = ImageDraw.Draw(made)
        over = [(BARS, pen.rectangle)]
        over += [((x - RING, y - RING, x + RING, y + RING), pen.ellipse) for x, y in RINGS]
        for box, outline in over:
            if any(box[1] < low and box[3] > high for high, low in walks):
                outline([v * ZOOM for v in box], outline="white", width=3)
        hidden = sum(max(0, -high) + max(0, low - VIEW[1]) for high, low in walks)
        return made, hidden


SHARES = ((0.01, "both sidewalks whole"), (0.25, "a fifth"), (0.5, "almost half"), (1.0, "almost two thirds"))


def sheet(models, houses):
    """A alone, then N, K and L with the camera on her at the left and moved at the right, then K from below."""
    gap, head, side = 16, 52, VIEW[0] * ZOOM
    rows = [("today", False), ("N", False), ("K", False), ("L", False), ("K", True)]
    page = Image.new("RGB", (2 * side + 3 * gap, len(rows) * (VIEW[1] * ZOOM + head) + gap), kit.PAPER)
    pen = ImageDraw.Draw(page)
    for row, (street, lower) in enumerate(rows):
        shown = Street(models, houses, street, lower)
        letter = "A" if street == "today" else street
        for column, moved in enumerate((False, True)):
            x, y = gap + column * (side + gap), row * (VIEW[1] * ZOOM + head)
            if street == "today" and moved:
                for line, words in enumerate(NOTE):
                    kit.writer(34, kit.SOFT)(pen, (x + 40, y + head + 40 + 50 * line), words)
                continue
            made, hidden = shown.screen(moved)
            share = next(words for most, words in SHARES if hidden / shown.widths.sidewalk <= most)
            words = share if hidden < 1 else f"{share} of the other sidewalk is off the screen"
            print(letter, "moved" if moved else "on her", "lower" if lower else "upper", "off the screen:", hidden)
            kit.writer(44)(pen, (x, y + 26), letter, "lm")
            camera = "Camera toward the middle of the street" if moved else "Camera on her, as today"
            if lower:
                camera = "She is below, camera toward the middle" if moved else "She is below, camera on her"
            kit.writer(30)(pen, (x + 46, y + 26), f"{camera}: {words}", "lm")
            page.paste(made, (x, y + head))
    return page


NOTE = (
    "A is the game today.",
    "N, K and L have real-size vehicles and a road for two cars",
    "and the yellow line. Their sidewalks:",
    "N as today, K 25% wider, L one and a half times as wide.",
    "",
    "White outlines: where the day's bars are drawn and, on a phone,",
    "the two rings for the thumbs.",
)


def q_sheet(models, houses):
    """Q with the camera as today, she on either sidewalk; N with the camera on her and moved."""
    gap, head, side = 16, 52, VIEW[0] * ZOOM
    cells = (
        ("Q", False, False, "Q  Camera on her, as today"),
        ("Q", True, False, "Q  She is below, camera on her"),
        ("N", False, False, "N  Camera on her, as today"),
        ("N", False, True, "N  Camera toward the middle of the street"),
    )
    page = Image.new("RGB", (2 * side + 3 * gap, 2 * (VIEW[1] * ZOOM + head) + gap), kit.PAPER)
    pen = ImageDraw.Draw(page)
    for n, (street, lower, moved, words) in enumerate(cells):
        shown = Street(models, houses, street, lower)
        made, hidden = shown.screen(moved)
        share = next(said for most, said in SHARES if hidden / shown.widths.sidewalk <= most)
        said = share if hidden < 1 else f"{share} of the other sidewalk is off the screen"
        print(words, "off the screen:", hidden)
        x, y = gap + (n % 2) * (side + gap), (n // 2) * (VIEW[1] * ZOOM + head)
        kit.writer(30)(pen, (x, y + 26), f"{words}: {said}", "lm")
        page.paste(made, (x, y + head))
    return page


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--models", type=Path, default=base.FOLDER / "models", help="the vehicles at their sizes")
    parser.add_argument("--houses", type=Path, required=True, help="the building tiles at 1x")
    parser.add_argument("--out", type=Path, required=True, help="the folder the picture goes to")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    kit.keep(sheet(options.models, options.houses), options.out / "whole-screen.png")
    kit.keep(q_sheet(options.models, options.houses), options.out / "whole-screen-q.png")


if __name__ == "__main__":
    main()
