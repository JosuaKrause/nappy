"""Puts the whole family beside the parts a front draws today, at the game's size and three times as large.

    uv run python sheet.py --today DIR

DIR has the game's drawings, written by `tools/svg-preview.sh --scale 1`. The pictures of the family are read from
`art/illustrated/house-fronts/`. It writes `the-family.png` and `the-family-large-N.png` beside itself, and
`power-out.png` with `power-out-large.png`: each door and open shop beside itself with its lamps off, by day and in the
color the last night's evening multiplies the city by. The rows are laid on a plain wall; nothing here is a capture of
the game.
"""

import argparse
from pathlib import Path

from PIL import Image, ImageDraw

HERE = Path(__file__).resolve().parent
FAMILY = HERE.parents[2] / "art/illustrated/house-fronts"
WALL, PAPER, INK = (181, 154, 114, 255), (238, 234, 226, 255), (40, 36, 40, 255)
GAP, WIDE, SPLIT = 6, 1180, 330

# `Palette.LIGHT_DUSK` times the last act's `Palette.act_tint()`, as `City.set_daylight()` has it on the last night.
LAST_NIGHT = (0.52 * 0.88, 0.54 * 0.79, 0.74 * 0.75)

GOODS = ("bread", "grocer", "cafe", "pharmacy", "signs")
DARK = ("plant", "cat", "drawn", "flowers", "cooler", "shutters")
LIT = ("lamp", "kitchen", "books", "blind", "flowers", "shutters")
SHEETS = ("leader", "rules", "curfew", "uniform", "wanted", "wanted_crossed")
SIGNS = ("sprout", "two_birds", "closed_eye")
BY_KIND = [f"storefront_{kind}" for kind in "abcd"]
UPPER = [f"window_dark_{room}" for room in DARK] + [f"window_lit_{room}" for room in LIT]


def and_dark(names):
    """Each part with itself beside it as it is with the power out."""
    return [f"{name}{end}" for name in names for end in ("", "_dark")]


HOUSE_DOORS = [f"door_{which}" for which in ("green", "black", "blue", "steel")]
HER_DOORS = [f"her_door_{state}" for state in ("shut", "open", "sealed", "sealed_open")]
OPEN_SHOPS = [f"shop_{g}{end}" for end in ("", "_board") for g in GOODS]
# Each row: its title, today's drawings and the family's parts.
ROWS = (
    ("open shops, each with the power out beside it", BY_KIND, and_dark(OPEN_SHOPS)),
    ("shut, boarded up, burnt", [*(f"{k}_shuttered" for k in BY_KIND), "storefront_burnt"],
     [*(f"shop_{g}_{end}" for end in ("shut", "boarded") for g in GOODS), "shop_burnt"]),
    ("doors, each with the power out beside it, portico", ["entrance_door", "entrance_door_industrial", "entrance_door_burnt", "civic_portico"],
     [*and_dark(HOUSE_DOORS), "door_burnt", "portico", "portico_burnt", "portico_burnt_top"]),
    ("windows of upper floors", ["window_dark", "window_lit", "window_shuttered_dark", "window_shuttered_lit"], UPPER),
    ("the same on a ground floor", [], [f"{name}_bars" for name in UPPER if not name.endswith("_cooler")]),
    ("tall, burnt, boarded, broken, sealed",
     ["window_tall_dark", "window_tall_lit", "window_burnt", "window_tall_burnt", "window_boarded_sealed"],
     [f"window_{which}" for which in ("tall_dark", "tall_lit", "burnt", "burnt_bars", "burnt_top",
                                      "burnt_top_bars", "tall_burnt", "tall_burnt_top",
                                      "boarded", "boarded_bars", "broken", "broken_bars", "sealed")]),
    ("fire escape", ["fire_escape_a", "fire_escape_b", "fire_escape_platform_a", "fire_escape_platform_b"],
     [f"escape_{which}" for which in ("a", "b", "landing_a", "landing_b", "roof")]),
    ("wall and stone", ["wall", "wall_base", "wall_edge_w", "wall_edge_e", "roof_edge_s_burnt", "roof_edge_s_burnt_b"],
     ["bricks", "plinth", "course", "cornice", "plinth_burnt", "course_burnt_a", "course_burnt_b", "cornice_burnt_a",
      "cornice_burnt_b", "pipe", "pipe_on", "pipe_burnt", "pipe_on_burnt", "edge"]),
    ("her front", ["door", "home_door_open", "home_door_sealed", "home_door_sealed_open"],
     ["her_garden_west", "her_steps", "her_garden_east", "her_gardens_shadow",
      *and_dark(HER_DOORS)]),
    ("sheets", [f"poster_{sheet}" for sheet in SHEETS],
     [f"poster_{sheet}{end}" for end in ("", "_torn_a", "_torn_b", "_torn_c") for sheet in SHEETS]),
    ("signs", [f"{sign}_wall_{layer}" for sign in SIGNS for layer in ("fill", "outline")],
     [f"sign_{sign}_{pair}_{on}" for on in ("wall", "shutter", "boards", "paper") for sign in SIGNS
      for pair in range(4)] + [f"sign_small_sprout_{pair}_paper" for pair in range(4)]),
)  # fmt: skip


def laid(names, folder, end, wide):
    """The pictures in rows no wider than `wide`, each on its foot."""
    rows, x = [[]], 0
    for name in names:
        made = Image.open(folder / f"{name}{end}.png").convert("RGBA")
        if name == "her_gardens_shadow":  # white in the game's family, tinted where it is drawn
            made = Image.merge(
                "RGBA", (*(Image.new("L", made.size, 30),) * 3, made.getchannel("A").point(lambda a: a // 3))
            )
        if x + made.width > wide and rows[-1]:
            rows.append([])
            x = 0
        rows[-1].append((x, made))
        x += made.width + GAP
    high = [max((made.height for _x, made in row), default=0) for row in rows]
    sheet = Image.new("RGBA", (wide, max(1, sum(high) + GAP * (len(rows) - 1))), WALL)
    y = 0
    for row, tall in zip(rows, high, strict=True):
        for x, made in row:
            sheet.alpha_composite(made, (x, y + tall - made.height))
        y += tall + GAP
    return sheet


def power_out():
    """Every part that has a light, lit and dark, by day and under it on the last night."""
    day = []
    for names in (HOUSE_DOORS, HER_DOORS, OPEN_SHOPS):
        day.append(laid(and_dark(names), FAMILY, "", 600))
    size = (max(block.width for block in day) + 2 * GAP, sum(block.height + 2 * GAP for block in day))
    whole, y = Image.new("RGBA", size, WALL), GAP
    for block in day:
        whole.alpha_composite(block, (GAP, y))
        y += block.height + 2 * GAP
    whole = whole.convert("RGB")
    night = [
        band.point(lambda v, share=share: round(v * share))
        for band, share in zip(whole.split(), LAST_NIGHT, strict=True)
    ]
    both = Image.new("RGB", (2 * size[0], size[1]))
    both.paste(whole, (0, 0))
    both.paste(Image.merge("RGB", night), (size[0], 0))
    both.save(HERE / "power-out.png", optimize=True)
    both = both.resize((both.width * 2, both.height * 2), Image.Resampling.NEAREST)
    both.save(HERE / "power-out-large.png", optimize=True)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--today", type=Path, required=True, help="the game's drawings at its own size")
    options = parser.parse_args()
    blocks = []
    for title, today, new in ROWS:
        before = laid(today, options.today, "@1x", SPLIT - 2 * GAP)
        after = laid(new, FAMILY, "", 600 if new[0] == "shop_bread" else WIDE - SPLIT - 2 * GAP)
        block = Image.new("RGBA", (WIDE, max(before.height, after.height) + 18 + 2 * GAP), WALL)
        ImageDraw.Draw(block).rectangle((0, 0, WIDE, 16), fill=PAPER)
        ImageDraw.Draw(block).text((GAP, 3), f"{title}: today", fill=INK)
        ImageDraw.Draw(block).text((SPLIT, 3), f"{title}: the family", fill=INK)
        block.alpha_composite(before, (GAP, 18 + GAP))
        block.alpha_composite(after, (SPLIT, 18 + GAP))
        blocks.append(block)

    def stacked(some):
        whole, y = Image.new("RGBA", (WIDE, sum(block.height for block in some)), WALL), 0
        for block in some:
            whole.paste(block, (0, y))
            y += block.height
        return whole.convert("RGB")

    stacked(blocks).save(HERE / "the-family.png", optimize=True)
    for number, some in enumerate((blocks[:2], blocks[2:5], blocks[5:8], blocks[8:]), 1):
        made = stacked(some)
        made = made.resize((made.width * 3, made.height * 3), Image.Resampling.NEAREST)
        made.save(HERE / f"the-family-large-{number}.png", optimize=True)
    power_out()


if __name__ == "__main__":
    main()
