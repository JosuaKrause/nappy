"""Lays the street's fixtures out in the game's own pixels, and writes the table of their feet.

    uv run python sheets.py [--out DIR]

Run from the repository root, after `tools/bake-atlases.sh`. It reads the 63 pictures of
`art/illustrated/street-fixtures/`, `parts.json` of the three folders they were rendered in, one walker
of `art/illustrated/crowd-walkers/`, the sidewalk tile of `art/illustrated/svg-transfer/tiles/`, and today's
traffic light from the baked `street_kit` page (`assets/atlases/baked/`), where the game draws it from.

Writes `fixtures.png` (every picture standing on sidewalk tiles, a walker beside each kind), `signals.png`
(today's traffic light beside the new one and the light for people on foot), `shadows.png` (each kind with its long
shadow on the sidewalk beside a walker with hers, as the game lays them: black at `Palette.SHADOW`'s 0.22 times the
shadow picture's coverage, under the figures, the shadow's ground point on the figure's) and `table.md` (each picture's
size, foot, ground, height and shadow, the table the later steps copy). Pictures are enlarged three times in hard
pixels.
"""

import argparse
import json
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont

ROOT = Path(__file__).resolve().parents[3]
FIXTURES = ROOT / "art/illustrated/street-fixtures"
EVIDENCE = ROOT / "docs/evidence"
PARTS = [
    EVIDENCE / "sandy-penguin-the-streets-furniture-2026-12-19/renders/parts.json",
    EVIDENCE / "sandy-penguin-mailbox-and-hydrants-2026-12-19/renders/parts.json",
    EVIDENCE / "spotted-stork-the-bin-filling-2026-12-20/renders/parts.json",
]
WALKER = ROOT / "art/illustrated/crowd-walkers/walker_side_body_stand.png"
WALKER_TRIM = ROOT / "art/illustrated/crowd-walkers/walker_side_trim_stand.png"
WALKER_GROUND = (13, 35)  # the ground point of a walker's 26 by 42 canvas
COAT = (0x6B, 0x7A, 0x8C)  # the first of `Palette.COATS`
TILE = ROOT / "art/illustrated/svg-transfer/tiles/sidewalk.png"
BAKED = ROOT / "assets/atlases/baked"
SHADOWS = ROOT / "art/illustrated/long-shadows"
SHADOW_ALPHA = 0.22  # `Palette.SHADOW`
SCALE = 3
WAYS = ["south", "east", "north", "west"]

ROWS = [
    (
        "street_lamp_{south, east, north, west}, each dark and then lit",
        [f"street_lamp_{w}{s}" for s in ("", "_lit") for w in WAYS],
    ),
    (
        "signal_{south, east, west}_{dark, red, amber, green}, signal_north_dark",
        [f"signal_{w}_{s}" for w in ("south", "east", "west") for s in ("dark", "red", "amber", "green")]
        + ["signal_north_dark"],
    ),
    (
        "walk_{south, east, west}_{dark, stop, walk}, walk_north_dark",
        [f"walk_{w}_{s}" for w in ("south", "east", "west") for s in ("dark", "stop", "walk")] + ["walk_north_dark"],
    ),
    ("hydrant_{south, east, north, west}, post", [f"hydrant_{w}" for w in WAYS] + ["post"]),
    ("mailbox_{way}, relay_box_{way}", [f"{k}_{w}" for k in ("mailbox", "relay_box") for w in WAYS]),
    (
        "news_boxes_{way}, bike_stand_across, bike_stand_up, bicycle_{way}",
        [f"news_boxes_{w}" for w in WAYS] + ["bike_stand_across", "bike_stand_up"] + [f"bicycle_{w}" for w in WAYS],
    ),
    (
        "bin_empty, bin_half, bin_full, bin_over_{a, b, c}, bin_trash_{a, b, c}",
        ["bin_empty", "bin_half", "bin_full"] + [f"bin_over_{c}" for c in "abc"] + [f"bin_trash_{c}" for c in "abc"],
    ),
]


def parts() -> dict:
    table: dict = {}
    for path in PARTS:
        table |= json.loads(path.read_text())
    return table


def walker() -> Image.Image:
    """One walker standing, in side view: the body tinted by a coat, the trim over it."""
    body = Image.open(WALKER).convert("RGBA")
    coat = Image.new("RGBA", body.size, (*COAT, 255))
    tinted = ImageChops.multiply(body, coat)
    tinted.putalpha(body.getchannel("A"))
    tinted.alpha_composite(Image.open(WALKER_TRIM).convert("RGBA"))
    return tinted


def stand(canvas: Image.Image, picture: Image.Image, ground: tuple[int, int], at: tuple[int, int]):
    canvas.alpha_composite(picture, (at[0] - ground[0], at[1] - ground[1]))


def sidewalk(width: int, height: int) -> Image.Image:
    tile = Image.open(TILE).convert("RGBA")
    out = Image.new("RGBA", (width, height))
    for x in range(0, width, tile.width):
        for y in range(0, height, tile.height):
            out.paste(tile, (x, y))
    return out


def font(size: int) -> ImageFont.FreeTypeFont | ImageFont.ImageFont:
    return ImageFont.load_default(size)


def fixtures_sheet(table: dict, out: Path) -> None:
    people = walker()
    rows = []
    for title, names in ROWS:
        pictures = {n: Image.open(FIXTURES / f"{n}.png").convert("RGBA") for n in names}
        above = max([table[n]["foot"][1] for n in names] + [WALKER_GROUND[1]])
        below = max([p.height - table[n]["foot"][1] for n, p in pictures.items()] + [people.height - WALKER_GROUND[1]])
        width = 8 + people.width + 8 + sum(p.width + 8 for p in pictures.values())
        strip = sidewalk(width, above + below + 12)
        base = 6 + above
        x = 8 + WALKER_GROUND[0]
        stand(strip, people, WALKER_GROUND, (x, base))
        x += people.width - WALKER_GROUND[0] + 8
        for name, picture in pictures.items():
            foot = table[name]["foot"]
            stand(strip, picture, (foot[0], foot[1]), (x + foot[0], base))
            x += picture.width + 8
        rows.append((title, strip.resize((strip.width * SCALE, strip.height * SCALE), Image.NEAREST)))
    label = 22
    width = max(r.width for _t, r in rows)
    sheet = Image.new("RGBA", (width, sum(r.height + label for _t, r in rows)), (24, 24, 28, 255))
    draw = ImageDraw.Draw(sheet)
    y = 0
    for title, strip in rows:
        draw.text((6, y + 3), title, fill=(230, 230, 230, 255), font=font(14))
        sheet.alpha_composite(strip, (0, y + label))
        y += label + strip.height
    sheet.convert("RGB").save(out / "fixtures.png", optimize=True)


def shadow_name(name: str) -> str | None:
    """The long shadow a picture casts: a lamp, a light and a bin share one across their states; trash has none."""
    for kind in ("street_lamp", "signal", "walk"):
        if name.startswith(kind + "_"):
            return "_".join(name.split("_")[: 2 + (kind == "street_lamp")])
    if name in ("bin_empty", "bin_half", "bin_full"):
        return "bin"
    if name.startswith("bin_trash"):
        return None
    return name


def shadow_kinds() -> dict:
    return json.loads((SHADOWS / "shadows.json").read_text())


def shadow_kind(name: str) -> str:
    """The kind whose canvas a shadow is on, in `shadows.json`."""
    for kind in (
        "street_lamp",
        "signal",
        "walk",
        "hydrant",
        "mailbox",
        "relay_box",
        "news_boxes",
        "bicycle",
        "bike_stand",
        "bin",
    ):
        if name.startswith(kind):
            return "walk_light" if kind == "walk" else kind
    return name


def cast(strip: Image.Image, name: str, at: tuple[int, int], kinds: dict) -> None:
    """A shadow on the strip with its ground point at `at`, tinted as the game tints it."""
    picture = Image.open(SHADOWS / f"{name}.png").convert("RGBA")
    anchor = kinds["walker" if name.startswith("walker_") else shadow_kind(name)]["anchor"]
    shade = Image.new("RGBA", picture.size, (0, 0, 0, 0))
    shade.putalpha(picture.getchannel("A").point(lambda v: round(v * SHADOW_ALPHA)))
    strip.alpha_composite(shade, (at[0] - anchor[0], at[1] - anchor[1]))


def shown(name: str) -> bool:
    """What the shadows' sheet stands: a lamp dark, a traffic light red, a light for people stopped, a bin of three."""
    if name.startswith("bin_trash"):
        return False
    if name.endswith(("_lit", "_dark", "_amber", "_green", "_walk", "_half")):
        return name in ("signal_north_dark", "walk_north_dark")
    return True


def shadow_below(name: str, kinds: dict) -> int:
    """How far a shadow reaches under the ground point it is laid by, so that a row is as high as its longest needs."""
    shadow = "walker_" if name == "walker_" else shadow_name(name)
    if shadow is None:
        return 0
    kind = kinds["walker" if shadow == "walker_" else shadow_kind(shadow)]
    return kind["canvas"][1] - kind["anchor"][1]


def shadows_sheet(table: dict, out: Path) -> None:
    kinds = shadow_kinds()
    people = walker()
    rows = []
    for title, names in ROWS:
        names = [n for n in names if shown(n)]
        title = ", ".join(names)
        pictures = {n: Image.open(FIXTURES / f"{n}.png").convert("RGBA") for n in names}
        above = max([table[n]["foot"][1] for n in names] + [WALKER_GROUND[1]])
        below = max(
            [p.height - table[n]["foot"][1] for n, p in pictures.items()]
            + [
                people.height - WALKER_GROUND[1],
                *[shadow_below(n, kinds) for n in names],
                shadow_below("walker_", kinds),
            ]
        )
        width = 8 + people.width + 8 + sum(p.width + 24 for p in pictures.values())
        strip = sidewalk(width + 40, above + below + 12)
        base = 6 + above
        x = 8 + WALKER_GROUND[0]
        cast(strip, "walker_south_stand", (x, base), kinds)
        # the ground first, then every shadow, then everybody standing, as the game's layers lie
        figures = [(people, WALKER_GROUND, (x, base))]
        x += people.width - WALKER_GROUND[0] + 8 + 20
        for name, picture in pictures.items():
            foot = tuple(table[name]["foot"])
            if name.startswith("bin_over") and (FIXTURES / f"bin_trash_{name[-1]}.png").exists():
                trash = Image.open(FIXTURES / f"bin_trash_{name[-1]}.png").convert("RGBA")
                strip.alpha_composite(
                    trash,
                    (
                        x + foot[0] - table[f"bin_trash_{name[-1]}"]["foot"][0],
                        base - table[f"bin_trash_{name[-1]}"]["foot"][1],
                    ),
                )
            shadow = shadow_name(name)
            if shadow:
                cast(strip, shadow, (x + foot[0], base), kinds)
            figures.append((picture, foot, (x + foot[0], base)))
            x += picture.width + 24
        for picture, ground, at in figures:
            stand(strip, picture, ground, at)
        rows.append((title, strip.resize((strip.width * SCALE, strip.height * SCALE), Image.NEAREST)))
    label = 22
    width = max(r.width for _t, r in rows)
    sheet = Image.new("RGBA", (width, sum(r.height + label for _t, r in rows)), (24, 24, 28, 255))
    draw = ImageDraw.Draw(sheet)
    y = 0
    for title, strip in rows:
        draw.text((6, y + 3), title, fill=(230, 230, 230, 255), font=font(14))
        sheet.alpha_composite(strip, (0, y + label))
        y += label + strip.height
    sheet.convert("RGB").save(out / "shadows.png", optimize=True)


def baked(name: str) -> Image.Image:
    regions = json.loads((BAKED / "regions.json").read_text())["regions"]
    x, y, w, h = regions[name]["rect"]
    page = Image.open(BAKED / "street_kit.png").convert("RGBA")
    return page.crop((x, y, x + w, y + h))


def signals_sheet(out: Path) -> None:
    """Today's three heads, lit as `TrafficLight` paints them (a 6 by 4 patch, 3 by 2 from the side),
    beside the new head in each of its views and the new light for people on foot."""
    lamp = {"red": (0xE0, 0x4A, 0x3F), "amber": (0xF0, 0xA9, 0x2E), "green": (0x5F, 0xC4, 0x6A)}
    people = walker()
    todays = []
    for state, row in (("red", 0), ("amber", 1), ("green", 2)):
        head = baked("props/signal_head").copy()
        patch = Image.new("RGBA", (6, 4), lamp[state] + (255,))
        head.alpha_composite(patch, ((head.width - 6) // 2, 4 + 6 * row))
        todays.append((f"today, front, {state}", head, (head.width // 2, head.height)))
    todays.append(("today, side", baked("props/signal_head_side"), (8, 42)))
    todays.append(("today, back", baked("props/signal_head_back"), (7, 42)))
    table = parts()
    new = []
    for name in (
        "signal_south_red",
        "signal_south_amber",
        "signal_south_green",
        "signal_east_red",
        "signal_north_dark",
        "signal_south_dark",
        "walk_south_stop",
        "walk_south_walk",
        "walk_east_stop",
        "walk_north_dark",
    ):
        picture = Image.open(FIXTURES / f"{name}.png").convert("RGBA")
        new.append((name, picture, tuple(table[name]["foot"])))
    groups = [("today's traffic light", todays), ("the new ones", new)]
    cell = 70
    height = 126
    width = 8 + people.width + 8 + cell * max(len(g) for _t, g in groups)
    sheet = Image.new("RGBA", (width * SCALE, (height * 2) * SCALE + 80), (24, 24, 28, 255))
    draw = ImageDraw.Draw(sheet)
    y = 0
    for title, group in groups:
        strip = sidewalk(width, height)
        base = height - 24
        stand(strip, people, WALKER_GROUND, (8 + WALKER_GROUND[0], base))
        for i, (_name, picture, ground) in enumerate(group):
            stand(strip, picture, ground, (8 + people.width + 8 + i * (cell // 1) + 20, base))
        big = strip.resize((strip.width * SCALE, strip.height * SCALE), Image.NEAREST)
        draw.text((6, y + 4), title, fill=(230, 230, 230, 255), font=font(15))
        sheet.alpha_composite(big, (0, y + 26))
        for i, (name, _p, _g) in enumerate(group):
            x = (8 + people.width + 8 + i * cell + 20) * SCALE - 30
            draw.text(
                (x, y + 26 + (base + 6) * SCALE),
                name.replace("signal_", "").replace("today, ", ""),
                fill=(240, 240, 240, 255),
                font=font(11),
            )
        y += 26 + big.height
    sheet.crop((0, 0, sheet.width, y + 4)).convert("RGB").save(out / "signals.png", optimize=True)


def shadow_cells(name: str) -> str:
    """The shadow a picture casts, its canvas and the point on it that lies on the ground under the foot."""
    shadow = shadow_name(name)
    if shadow is None:
        return "none | - | -"
    kind = shadow_kinds()[shadow_kind(shadow)]
    return f"`{shadow}` | {kind['canvas'][0]} by {kind['canvas'][1]} | ({kind['anchor'][0]}, {kind['anchor'][1]})"


def table_md(table: dict) -> str:
    lines = [
        "| Picture | Size | Foot (ground point on the picture) | Covers (W, N, E, S from the foot) "
        "| Under her head (same) | High | Shadow | Shadow canvas | Shadow ground point |",
        "|---|---|---|---|---|---|---|---|---|",
    ]
    for _title, names in ROWS:
        for name in names:
            size = Image.open(FIXTURES / f"{name}.png").size
            entry = table[name]
            foot = entry["foot"]
            covers = entry["covers"]
            under = entry.get("under")
            lines.append(
                f"| `{name}` | {size[0]} by {size[1]} | ({foot[0]}, {foot[1]}) | "
                f"{', '.join(f'{v:g}' for v in covers)} | "
                f"{', '.join(f'{v:g}' for v in under) if under else '-'} | {entry['high']:g} | {shadow_cells(name)} |"
            )
    return "\n".join(lines) + "\n"


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawTextHelpFormatter)
    parser.add_argument("--out", type=Path, default=Path(__file__).resolve().parent)
    options = parser.parse_args()
    table = parts()
    options.out.mkdir(parents=True, exist_ok=True)
    fixtures_sheet(table, options.out)
    signals_sheet(options.out)
    shadows_sheet(table, options.out)
    (options.out / "table.md").write_text(table_md(table))


if __name__ == "__main__":
    main()
