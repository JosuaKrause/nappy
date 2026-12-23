"""One sheet of the event vehicles' pictures at the game's size, side on, beside her: what the game draws today above
the picture at real size that now stands in its pages. `--ends` draws the delivery van's front and the burnt-out cars'
ends the same way.

The pictures are cut from the baked atlas pages, so `tools/bake-atlases.sh` has run first.

    uv run python <this file> --out sheet.png
"""

import argparse
import json
from collections.abc import Sequence
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
BAKED = ROOT / "assets" / "atlases" / "baked"
NEW = "illustrated/event-vehicles/"
GROUND = (168, 164, 156, 255)
INK = (24, 24, 24, 255)
# Each column: what it is called, today's pictures laid over one another (none where the game has no such vehicle), the
# new ones laid over one another, each with where its corner lies on the first, and the width of a gap after it.
Layer = tuple[str, int, int]
Column = tuple[str, Sequence[str], Sequence[Layer]]


def new(*names: str) -> list[Layer]:
    return [(NEW + name, 0, 0) for name in names]


BANDS: tuple[tuple[Column, ...], ...] = (
    (
        ("unmarked van", ("unmarked_van_wheels", "unmarked_van"), new("unmarked_van_east_wheels", "unmarked_van_east")),
        ("army truck", ("army_truck_wheels", "army_truck"), new("army_truck_east_wheels", "army_truck_east")),
        ("riot van", ("riot_van_wheels", "riot_van"), new("riot_van_east")),
        ("delivery van", ("delivery_van",), new("delivery_van_east")),
        ("boxy truck", (), new("boxy_truck_east")),
        ("mail truck", (), new("mail_truck_east")),
    ),
    (
        ("moving van", ("moving_van",), new("moving_van_east")),
        (
            "ice cream truck",
            ("ice_cream_van",),
            [*new("ice_cream_truck_east"), (NEW + "ice_cream_truck_east_seller_still", 39, 49)],
        ),
        (
            "sewer repair van",
            ("repair_van_sewer",),
            [*new("repair_van_east"), (NEW + "repair_van_east_worker_top", 16, 57)],
        ),
        ("its cones", (), new("repair_van_cones_east")),
        ("backing truck", ("lorry_wheels", "lorry"), new("backing_truck_east")),
    ),
    (
        ("burnt-out car, shut", ("burnt_out_car",), new("burnt_out_car_shut_east")),
        ("hood up", (), new("burnt_out_car_hood_east")),
        ("trunk open", (), new("burnt_out_car_trunk_west")),
        ("rusted", (), new("burnt_out_car_rusted_west")),
    ),
)

# What the side view leaves out and no word of the player's is found on: the plain delivery van's front, and each
# burnt-out car's end, seen heading down the screen (hood, rusted) or up it (shut, trunk).
ENDS: tuple[tuple[Column, ...], ...] = (
    (
        ("delivery van, front", ("delivery_van_front",), new("delivery_van_south")),
        ("shut, rear", ("burnt_out_car_vertical",), new("burnt_out_car_shut_north")),
        ("hood up, front", (), new("burnt_out_car_hood_south")),
        ("trunk open, rear", (), new("burnt_out_car_trunk_north")),
        ("rusted, front", (), new("burnt_out_car_rusted_south")),
    ),
)


class Pages:
    """The pictures of the baked atlas pages, by region name."""

    def __init__(self) -> None:
        self._regions = json.loads((BAKED / "regions.json").read_text(encoding="utf-8"))["regions"]
        self._open: dict[str, Image.Image] = {}

    def picture(self, name: str) -> Image.Image:
        region = self._regions[name]
        group = region["group"]
        if group not in self._open:
            self._open[group] = Image.open(BAKED / f"{group}.png").convert("RGBA")
        x, y, wide, high = region["rect"]
        return self._open[group].crop((x, y, x + wide, y + high))


def laid(pages: Pages, layers: Sequence[Layer]) -> Image.Image | None:
    """Layers over one another, each centred on the first's middle and stood on its bottom row unless it names a
    corner of its own."""
    if not layers:
        return None
    pictures = [(pages.picture(name), x, y) for name, x, y in layers]
    wide = max(picture.width for picture, _, _ in pictures)
    high = max(picture.height for picture, _, _ in pictures)
    made = Image.new("RGBA", (wide, high))
    for picture, x, y in pictures:
        corner = (x, y) if (x or y) else ((wide - picture.width) // 2, high - picture.height)
        made.alpha_composite(picture, corner)
    return made


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the picture to write")
    parser.add_argument("--ends", action="store_true", help="the van's front and the wrecks' ends, not the sides")
    options = parser.parse_args()
    pages = Pages()
    font = ImageFont.load_default(size=12)
    her = Image.new("RGBA", (52, 48))
    her.alpha_composite(pages.picture("illustrated/mother/stand_east"), (0, 1))
    stroller = pages.picture("illustrated/stroller/east")
    her.alpha_composite(stroller, (18, 48 - stroller.height))
    bands = []
    for columns in ENDS if options.ends else BANDS:
        made = []
        for label, today, real in columns:
            old = laid(pages, [("events/" + name, 0, 0) for name in today])
            now = laid(pages, real)
            assert now is not None
            wide = max(now.width, old.width if old else 0, int(font.getlength(label))) + 14
            made.append((label, old, now, wide))
        old_high = max([her.height] + [old.height for _, old, _, _ in made if old])
        new_high = max([her.height] + [now.height for _, _, now, _ in made])
        left = 100
        band = Image.new("RGBA", (left + sum(wide for _, _, _, wide in made), old_high + new_high + 40), GROUND)
        draw = ImageDraw.Draw(band)
        old_floor, new_floor = old_high + 8, old_high + new_high + 18
        for word, floor in (("today", old_floor), ("real size", new_floor)):
            band.alpha_composite(her, (40, floor - her.height))
            draw.text((4, floor - 14), word if word == "today" else "new", INK, font)
        x = left
        for label, old, now, wide in made:
            if old:
                band.alpha_composite(old, (x, old_floor - old.height))
            band.alpha_composite(now, (x, new_floor - now.height))
            draw.text((x, new_floor + 4), label, INK, font)
            x += wide
        bands.append(band)
    sheet = Image.new("RGBA", (max(band.width for band in bands), sum(band.height + 6 for band in bands)), INK)
    top = 0
    for band in bands:
        sheet.paste(Image.new("RGBA", (sheet.width, band.height), GROUND), (0, top))
        sheet.alpha_composite(band, (0, top))
        top += band.height + 6
    sheet.convert("RGB").save(options.out, optimize=True)
    print(options.out.name, sheet.size)


if __name__ == "__main__":
    main()
