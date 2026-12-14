"""Shows the modelled robber with the three corrections beside him as he was, and counts what changed.

    uv run python compose_changes.py --before DIR --now DIR --police DIR --today DIR --out DIR

Run from the repository root. `--before` holds what `robber.py` in the robber's folder of evidence wrote, `--now` what
`changed_robber.py` beside this file wrote, `--police` what `policeman.py` in the policeman's folder wrote, `--today`
the drawings of the robber and the policeman as `tools/svg-preview.sh --scale 1` writes them. The sheets and the clips
are put together by the robber's `compose.py`: at two pixels for each pixel of a picture, the size on screen, and
enlarged from there in hard pixels.

It stops when a pixel changed that should not have. `numbers.json` has what it counted.
"""

import argparse
import functools
import importlib.util
import json
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

HERE = Path(__file__).resolve().parent
spec = importlib.util.spec_from_file_location("robber_compose", HERE.parent / "quiet-puffin-blender-robber-2026-12-14" / "compose.py")
old = importlib.util.module_from_spec(spec)
spec.loader.exec_module(old)
kit, FRAMES, DIRECTIONS = old.kit, old.FRAMES, old.DIRECTIONS

SIZE, FOOT = (64, 64), (32, 52)
HOOD = 17  # the rows of his hood, counted from the top of him; a shoulder that swings up covers its lower edge


def placed(shown):
    """A picture with its foot on one spot, so that two of different canvases can be compared."""
    picture, (x, y) = shown
    sheet = Image.new("RGBA", SIZE)
    sheet.paste(picture, (FOOT[0] - x, FOOT[1] - y))
    return sheet


def changed_pixels(before, now):
    """Where two pictures differ at all in color or alpha, laid on black and on white."""
    parts = []
    for ground in ("#000000", "#ffffff"):
        laid = [Image.alpha_composite(Image.new("RGBA", SIZE, ground), placed(shown)).convert("RGB") for shown in (before, now)]
        parts += ImageChops.difference(*laid).split()
    return functools.reduce(ImageChops.lighter, parts)


def counted(mask):
    return sum(mask.histogram()[1:])


def what_changed(before, now):
    """How many of his pictures differ, by pose or gait and direction, and where in the flight."""
    made = {"pictures": {}, "fleeing": {}}
    for name, views in now.report["anchor"].items():
        frames = FRAMES if name in old.SPEEDS else 1
        each = {d: sum(counted(changed_pixels(before.still(name, view, i), now.still(name, view, i))) > 0 for i in range(frames)) for d, (view, _way) in DIRECTIONS.items() if view in views}
        made["pictures"][name] = {"of": frames * len(each), "changed": sum(each.values())}
        if name != "fleeing":
            if any(each.values()):
                raise SystemExit(f"{name} changed, and only the flight should")
            continue
        for direction, (view, _way) in DIRECTIONS.items():
            rows, most = [], 0
            for i in range(FRAMES):
                off = changed_pixels(before.still(name, view, i), now.still(name, view, i))
                if box := off.getbbox():
                    top = placed(before.still(name, view, i)).getbbox()[1]
                    rows += [box[1] - top + 1, box[3] - top]
                    most = max(most, counted(off))
            made["fleeing"][direction] = {"pictures that changed": each[direction], "most pixels of one that did": most, "from the top of him, rows": [min(rows), max(rows)] if rows else None}
    flight = {d: told["from the top of him, rows"] for d, told in made["fleeing"].items()}
    if flight["west"] is not None or flight["east"][0] <= 10 or max(flight["south"][1], flight["north"][1]) > HOOD:
        raise SystemExit(f"more changed than should have: {flight}")
    return made


def bag_shown(man, name):
    """How many pixels of the bag's red and brown show, over the run: the fewest in a picture, the mean, the most."""
    made = {}
    for direction, (view, _way) in DIRECTIONS.items():
        each = []
        for i in range(FRAMES):
            pixels = man.still(name, view, i)[0].get_flattened_data()
            each.append(sum(a > 127 and r > 120 and r > 1.45 * g and b < 90 and not (r > 200 and g > 150) for r, g, b, a in pixels))
        made[direction] = [min(each), round(sum(each) / FRAMES), max(each)]
    return made


def flight_sheet(path, before, now):
    """Every picture of the flight in every direction, as it was over as it is."""
    times, margin, gap, cell, foot = 4, 20, 5, (44, 52), (22, 45)
    wide, high = cell[0] * times, cell[1] * times
    page = Image.new("RGB", (2 * margin + 2 * (4 * (wide + gap)) + 24, 78 + 8 * (2 * high + 34)), kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(26)(pen, (margin, 10), "The thief running away: as he was above, as he is now below")
    kit.writer(17, kit.SOFT)(pen, (margin, 46), f"{times} times the game's picture, four of the eight pictures of a cycle on each side")
    for n, (direction, (view, _way)) in enumerate(DIRECTIONS.items()):
        for half in range(2):
            x0, y0 = margin + half * (4 * (wide + gap) + 24), 78 + n * (2 * high + 34)
            kit.writer(15)(pen, (x0, y0), direction)
            for row, man in enumerate((before, now)):
                for i in range(4):
                    made = kit.hard(man.still("fleeing", view, 4 * half + i), times, cell, foot)
                    page.paste(made, (x0 + i * (wide + gap), y0 + 20 + row * (high + 2)))
    kit.keep(page, path)


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--before", type=Path, required=True, help="the folder robber.py wrote to")
    parser.add_argument("--now", type=Path, required=True, help="the folder changed_robber.py wrote to")
    parser.add_argument("--police", type=Path, required=True, help="the folder policeman.py wrote to")
    parser.add_argument("--today", type=Path, required=True, help="today's drawings as tools/svg-preview.sh --scale 1 writes them")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args()
    out = options.out
    out.mkdir(parents=True, exist_ok=True)
    today, police = old.Today(options.today), old.Modelled(options.police)
    before, now = old.Modelled(options.before, name="Before"), old.Modelled(options.now, name="Now")
    numbers = {"what changed": what_changed(before, now)}
    numbers["pixels of the bag that show: fewest, mean, most"] = {"before": bag_shown(before, "fleeing"), "before, under his left arm (B)": bag_shown(before, "fleeing_left"), "now": bag_shown(now, "fleeing")}
    kit.eight_sheet(
        out / "bag.png",
        "The stolen bag in the eight directions, one picture of the run",
        [
            (f"Today in the game, {kit.LARGE} times the game's picture", lambda v: kit.hard(today.still("fleeing", v), kit.LARGE)),
            ("Before: the modelled robber, the bag under the arm that can be seen", lambda v: kit.hard(before.still("fleeing", v, 3), kit.LARGE)),
            ("Now: the bag always under his left arm, and his head turned less, but as it was going east and west", lambda v: kit.hard(now.still("fleeing", v, 3), kit.LARGE)),
            ("Now, on screen", lambda v: kit.on_screen(now.still("fleeing", v, 3))),
        ],
    )
    flight_sheet(out / "sheet-fleeing.png", before, now)
    size = "pixels a second, at the size on screen enlarged twice"
    walk = old.Modelled(options.now, "walk", "Now")
    numbers["clips"] = {
        "flee-straight.webp": old.following(out / "flee-straight.webp", [before, now], old.STRAIGHT, "fleeing", 8, f"Running away with the bag at 150 {size}"),
        "flee-diagonal.webp": old.following(out / "flee-diagonal.webp", [before, now], old.ASLANT, "fleeing", 8, f"Running away with the bag at 150 {size}"),
        "walk-off-straight.webp": old.following(out / "walk-off-straight.webp", [walk], old.STRAIGHT, "walk", 5, f"Walking off after a chase he lost, at 100 {size}"),
        "walk-off-diagonal.webp": old.following(out / "walk-off-diagonal.webp", [walk], old.ASLANT, "walk", 5, f"Walking off after a chase he lost, at 100 {size}"),
        "thief-and-policeman.webp": old.the_pair(out / "thief-and-policeman.webp", (today, old.Today(options.today, "policeman")), (now, police)),
    }
    (out / "numbers.json").write_text(json.dumps(numbers, indent=1) + "\n")
    print(json.dumps(numbers, indent=1))


if __name__ == "__main__":
    main()
