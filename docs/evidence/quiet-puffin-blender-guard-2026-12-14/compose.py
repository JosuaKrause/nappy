"""Shows the modelled guard standing, posing and moving beside today's drawings, and among the other people.

    uv run python compose.py --renders DIR --today DIR --out DIR

Run from the repository root. `--renders` holds what `guard.py` wrote, `--today` the drawings named in the
README as `tools/svg-preview.sh --scale 1` writes them. The sheets' and the clips' own tools are the modelled
policeman's (`compose.py` in his folder, read and not changed): a scene is put together at two pixels for each
pixel of a picture, which is the size on screen, and enlarged from there in hard pixels. Only a row headed "the
model's render" shows him finer than the game would.

The clips are animated WebP without loss; each is read back and compared with what was drawn. `numbers.json`
has what was measured on the way.
"""

import argparse
import functools
import importlib.util
import json
import math
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

POLICEMAN = Path(__file__).resolve().parent.parent / "quiet-puffin-blender-policeman-2026-12-14"


def policemans_sheets():
    sys.dont_write_bytecode = True
    told = importlib.util.spec_from_file_location("policemans_sheets", POLICEMAN / "compose.py")
    made = importlib.util.module_from_spec(told)
    told.loader.exec_module(made)
    return made


his = policemans_sheets()
DIRECTIONS, TILE, ZOOM, LARGE, FRAMES, HARD = his.DIRECTIONS, his.TILE, his.ZOOM, his.LARGE, his.FRAMES, his.HARD
CYCLES = his.CYCLES | {"leading": his.CYCLES["walk"]}
CHASE, AWAY = 130.0, 100.0  # px a second: `Tuning.HEAT_HUNTS_SPEED`, and the pace of a man who walks off
STRAIGHT, ASLANT = his.STRAIGHT, his.ASLANT
BOB, BOB_HIGH = math.pi / 34.0, 2.5  # `EventPictures.BOB_PER_PX`, `BOB_HEIGHT`
EAST = ("side", "front_diagonal", "front", "back_diagonal", "back")
# `EventPictures.HELD_AT_BY_VIEW`: where the feet of somebody he holds stand from his, and their shadow's reach.
HELD_AT = {"front": (-10.0, -6.6), "back": (0.0, 12.0), "side": (-12.0, 0.0), "front_diagonal": (-8.5, -8.5), "back_diagonal": (-8.5, 8.5)}
HELD_SHADOW = (7.0, 2.8)
COATS = ("6b7a8c", "8a7d6b", "4f5b52")  # three of `Palette.COATS`, the last the one nearest to his own colors


def flipped(shown):
    """A western picture: the eastern one mirrored about the spot he stands on."""
    picture, (x, y) = shown
    return picture.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (picture.width - x, y)


def opened(path):
    with Image.open(path) as picture:
        return picture.convert("RGBA")


def tinted(picture, coat):
    flat = Image.new("RGB", picture.size, f"#{coat}")
    return Image.merge("RGBA", (*ImageChops.multiply(picture.convert("RGB"), flat).split(), picture.getchannel("A")))


class Today:
    """Today's drawings of him, picked as `PursuerLook` and `RoadblockLook` pick them."""

    name = "Today"
    GRIPS = {"leading": "gripping_#"}

    def __init__(self, folder, gait=None):
        self.folder, self.gait = folder, gait

    @functools.cache
    def picture(self, pose, view):
        made = opened(self.folder / f"guard_{pose.replace('#', view.removesuffix('_west'))}@1x.png")
        shown = made, (made.width / 2 if made.width != 36 else 17, made.height)
        return flipped(shown) if view.endswith("_west") else shown

    def still(self, pose, view):
        return self.picture(self.GRIPS.get(pose, f"{pose}_#"), view)

    def moving(self, gait, view, gone):
        """His picture after so much ground: the lunge in a chase and walking off after one, the standing picture
        leaving his roadblock, and two pictures by turns holding somebody; lifted as `current_bob()` lifts him."""
        pose = {"leaving": "standing_#"}.get(gait, "lunging_#")
        if gait == "leading":
            pose = "gripping_#_b" if math.sin(2.0 * gone * his.RATE) > 0.0 else "gripping_#"
        made, (x, y) = self.picture(pose, view)
        return made, (x, y + abs(math.sin(gone * self.cycle_rate(gait))) * BOB_HIGH)

    def cycle_rate(self, gait):
        # With two pictures the bob turns over in 34.9 pixels and not the game's 34, so that a clip ends where it began.
        return his.RATE if gait == "leading" else BOB

    def cycle(self, gait):
        return math.pi / self.cycle_rate(gait)

    def stepping(self, gone):
        return math.sin(2.0 * gone * his.RATE) > 0.0


class Modelled:
    """The Blender guard in one gait. The nearest of its pictures is drawn for the ground covered."""

    def __init__(self, folder, gait=None, name="New"):
        self.folder, self.gait, self.name = folder, gait, name
        self.report = json.loads((folder / "report.json").read_text())

    @functools.cache
    def still(self, pose, view, frame=0, large=False):
        east = view.removesuffix("_west")
        made = opened(self.folder / f"{pose}_{east}_{frame}{f'@{LARGE}x' if large else ''}.png")
        x, y = self.report["anchor"][pose][east]
        if view == east:
            return made, (x, y)
        return made.transpose(Image.Transpose.FLIP_LEFT_RIGHT), (self.report["canvas"][pose][east][0] - x, y)

    def moving(self, gait, view, gone):
        gait = self.gait or gait
        return self.still(gait, view, math.floor(gone / CYCLES[gait] * FRAMES + 0.5) % FRAMES)

    def cycle(self, gait):
        return CYCLES[self.gait or gait]

    def stepping(self, gone):
        return math.sin(2.0 * gone * his.RATE) > 0.0


class Held:
    """The passer-by a van's man walks back to it, as `HeldPasserByLook` draws them: today's drawing in either row."""

    def __init__(self, folder):
        self.folder = folder

    @functools.cache
    def picture(self, view, stepping):
        east, b = view.removesuffix("_west"), "_b" if stepping else ""
        made = tinted(opened(self.folder / f"held_passer_by_{east}_body{b}@1x.png"), COATS[0])
        made.alpha_composite(opened(self.folder / f"held_passer_by_{east}_trim{b}@1x.png"))
        shown = made, (9, 38)
        return flipped(shown) if view.endswith("_west") else shown

    def at(self, view):
        x, y = HELD_AT[view.removesuffix("_west")]
        return (-x if view.endswith("_west") else x), y


def pair(scene, at, view, shown, held, stepping):
    """He and whoever he holds, the one nearer the viewer over the other, and both their shadows."""
    x, y = held.at(view)
    spot = (at[0] + x, at[1] + y)
    his.oval(scene, at, his.HIS_SHADOW)
    his.oval(scene, spot, HELD_SHADOW)
    theirs = held.picture(view, stepping)
    for picture, where in ((theirs, spot), (shown, at)) if y <= 0.0 else ((shown, at), (theirs, spot)):
        his.stand(scene, picture[0], where, picture[1])


# ---------------------------------------------------------------- the clips ---

HOLDING = {"east": ((62, 58), (35, 50)), "west": ((62, 58), (27, 50)), "south": ((56, 60), (32, 52)), "north": ((46, 62), (23, 44))}
HOLDING |= {"south-east": ((62, 60), (36, 52)), "south-west": ((62, 60), (26, 52)), "north-east": ((62, 62), (36, 48)), "north-west": ((62, 62), (26, 48))}


def following(path, rows, directions, gait, speed, tiles, title, labels=None, held=None, ms=40, times=2):
    """Each row's man held in the middle while the paving passes under him at the game's speed.

    The clip ends where it began: after `tiles` whole tiles along each axis he moves on, and after whole cycles of
    every row, so a row's cycle is off its own by up to a few in a hundred, which is returned.
    """
    pieces = HOLDING if held else his.PIECES
    far = tiles * TILE * (1.0 if directions[0] in STRAIGHT else math.sqrt(2.0))
    count = round(far / speed * 1000.0 / ms)
    margin, gap, head, side = 10, 8, 30, 120
    size = {d: tuple(v * ZOOM * times for v in pieces[d][0]) for d in directions}
    high = max(size[d][1] for d in directions)
    page = Image.new("RGB", (side + sum(size[d][0] + gap for d in directions) + margin - gap, head + 22 + len(rows) * (high + gap) + 4), his.PAPER)
    pen = ImageDraw.Draw(page)
    his.writer(18)(pen, (margin, 6), title)
    cycles = [max(1, round(far / man.cycle(gait))) for man in rows]
    spots = []
    for row, man in enumerate(rows):
        y = head + 22 + row * (high + gap)
        words = labels[row] if labels else man.name
        his.writer(40 if len(words) == 1 else 17)(pen, (margin, y + high // 2), words, "lm")
        x = side
        for d in directions:
            if row == 0:
                his.writer(15, his.SOFT)(pen, (x, head), d)
            spots.append((row, man, d, (x, y)))
            x += size[d][0] + gap
    frames = []
    for n in range(count):
        made = page.copy()
        for row, man, d, spot in spots:
            (piece, at), (view, way) = pieces[d], DIRECTIONS[d]
            scene = his.passing(piece, [math.copysign(tiles * TILE * n / count, v) if v else 0.0 for v in way])
            gone = cycles[row] * man.cycle(gait) * n / count
            shown = man.moving(gait, view, gone)
            if held:
                # Their own two pictures take turns every 17.5 pixels, for as many whole turns as fit the clip.
                turn = math.pi / his.RATE
                pair(scene, at, view, shown, held, man.stepping(round(far / turn) * turn * n / count))
            else:
                his.oval(scene, at, his.HIS_SHADOW)
                his.stand(scene, shown[0], at, shown[1])
            made.paste(scene.resize((scene.width * times, scene.height * times), HARD).convert("RGB"), spot)
        frames.append(made)
    his.save_clip(path, frames, [ms] * count)
    return {
        "pixels a second": round(far / (count * ms / 1000.0), 1),
        "ground a cycle": {f"{n + 1}. {labels[n] if labels else man.name}".replace("\n", " "): round(far / c, 1) for n, (man, c) in enumerate(zip(rows, cycles, strict=True))},
    }


# ---------------------------------------------------------------- the stills ---


def standing_sheet(path, today, new):
    rows = [
        (f"Today, {LARGE} times the game's picture", lambda v: his.hard(today.still("standing", v), LARGE)),
        (f"New, {LARGE} times the game's picture", lambda v: his.hard(new.still("standing", v), LARGE)),
        ("Today, on screen", lambda v: his.on_screen(today.still("standing", v))),
        ("New, on screen", lambda v: his.on_screen(new.still("standing", v))),
        ("The model's render, finer than the game's picture: the game never shows this", lambda v: his.fine(new.still("standing", v, large=True))),
    ]
    his.eight_sheet(path, "The guard standing at his post, in the eight directions", rows)


def poses_sheet(path, today, new):
    words = {"alert": "hand raised", "lunging": "lunging at her", "leading": "holding somebody"}
    rows = []
    for pose, word in words.items():
        for man in (today, new):
            rows.append((f"{man.name}, {word}, {LARGE} times the game's picture", lambda v, m=man, p=pose: his.hard(m.still(p, v), LARGE)))
    his.eight_sheet(path, "His other poses, in the eight directions", rows)


def gait_sheet(path, gait, today, new):
    """Every picture of a gait in every view, four times the game's, today's at the left."""
    times, margin, gap, cell, foot = 4, 20, 5, (48, 54), (24, 47)
    olds = {"walk": ("lunging_#", "standing_#"), "leading": ("gripping_#", "gripping_#_b")}.get(gait, ("lunging_#",))
    wide, high = cell[0] * times, cell[1] * times
    left = margin + len(olds) * (wide + gap) + 20
    page = Image.new("RGB", (left + FRAMES * (wide + gap) + margin, 96 + 5 * (high + 24)), his.PAPER)
    pen = ImageDraw.Draw(page)
    title = {"walk": "His walk", "jog": "His run, the library's jog", "sprint": "His run, the library's sprint", "leading": "Walking somebody away"}[gait]
    his.writer(26)(pen, (margin, 10), f"{title}: today's at the left, the eight modelled pictures at the right")
    note = f"{times} times the game's picture. The cycle covers {CYCLES[gait]:.0f} pixels of ground, so a picture is shown for {CYCLES[gait] / FRAMES:.1f}. West is east mirrored."
    his.writer(17, his.SOFT)(pen, (margin, 46), note)
    y = 76
    for direction, (view, _way) in DIRECTIONS.items():
        if view not in EAST:
            continue
        his.writer(15)(pen, (margin, y), f"Today, {direction}")
        his.writer(15)(pen, (left, y), f"New, {direction}")
        for i, pose in enumerate(olds):
            page.paste(his.hard(today.picture(pose, view), times, cell, foot), (margin + i * (wide + gap), y + 20))
        for i in range(FRAMES):
            page.paste(his.hard(new.still(gait, view, i), times, cell, foot), (left + i * (wide + gap), y + 20))
        y += high + 24
    his.keep(page, path)


def frames_page(path, new):
    """Every modelled picture at the game's size, a row a view: the three still poses, then the four gaits."""
    names = [(pose, 0) for pose in ("standing", "alert", "lunging")] + [(g, i) for g in ("walk", "leading", "jog", "sprint") for i in range(FRAMES)]
    cell, foot = (48, 56), (24, 48)
    page = Image.new("RGBA", (len(names) * cell[0], len(EAST) * cell[1]))
    for row, view in enumerate(EAST):
        for i, (name, frame) in enumerate(names):
            picture, anchor = new.still(name, view, frame)
            page.paste(picture, (i * cell[0] + foot[0] - anchor[0], row * cell[1] + foot[1] - anchor[1]))
    his.keep(page, path)


class Street:
    """Everybody he has to be told apart from, each as a picture and the spot it stands on."""

    def __init__(self, today, new, drawings):
        self.today, self.new, self.drawings = today, new, drawings
        self.policemen = opened(POLICEMAN / "frames.png")

    def policeman(self, view, column):
        """One of the modelled policeman's pictures, cut from the page of all of them."""
        row = [v for v, _way in DIRECTIONS.values()].index(view)
        return self.policemen.crop((column * 48, row * 56, column * 48 + 48, row * 56 + 56)), (24, 48)

    def drawn(self, name, view):
        made = opened(self.drawings / f"{name.replace('#', view.removesuffix('_west'))}@1x.png")
        shown = made, (made.width / 2, made.height)
        return flipped(shown) if view.endswith("_west") else shown

    def walker(self, view, frame, coat):
        folder = Path("art/illustrated/crowd-walkers")
        east = view.removesuffix("_west")
        made = tinted(opened(folder / f"walker_{east}_body_by_hand_{frame}.png"), coat)
        made.alpha_composite(opened(folder / f"walker_{east}_trim_by_hand_{frame}.png"))
        return flipped((made, (13, 35))) if view.endswith("_west") else (made, (13, 35))

    def people(self, newer, view, going):
        """The guard, the policeman and the robber standing, then running or lunging, with two passers-by between."""
        guard = self.new if newer else self.today
        made = [guard.still("standing", "front"), self.policeman("front", 0) if newer else self.drawn("policeman_waiting_#", "front"), self.drawn("robber_waiting_#", "front"), self.walker("front", 1, COATS[0])]
        made += [guard.still("alert", "front"), self.policeman("front", 1) if newer else self.drawn("policeman_alert_#", "front"), self.drawn("robber_alert_#", "front"), self.walker(view, 3, COATS[1])]
        if newer:
            made += [self.new.still("sprint", view, going), self.policeman(view, 20 + going)]
        else:
            made += [self.today.still("lunging", view), self.drawn("policeman_lunging_#", view)]
        return [*made, self.drawn("robber_lunging_#", view), self.walker("side_west", 0, COATS[2])]


def street_sheet(path, street, times=2):
    """One sidewalk with all of them on it, at the size on screen and enlarged."""
    size, step, margin = (12 * 36 + 8, 2 * TILE), 36, 16
    ground = Image.new("RGBA", (size[0] + TILE, size[1]))
    for x in range(0, ground.width, TILE):
        for y, name in ((-8, "sidewalk"), (TILE - 8, "sidewalk"), (2 * TILE - 8, "sidewalk_kerb_s")):
            his.lay(ground, opened(his.ART / f"tiles/{name}.png"), (x, y))
    ground = ground.crop((0, 0, *size)).resize((size[0] * ZOOM, size[1] * ZOOM), HARD)
    wide, high = size[0] * ZOOM, size[1] * ZOOM
    page = Image.new("RGB", (wide * times + 2 * margin, 48 + 2 * (high * times + 34) + 34 + high + 14), his.PAPER)
    pen = ImageDraw.Draw(page)
    his.writer(24)(pen, (margin, 10), "On one street: the guard, the policeman, the robber and a passer-by; then each on the alert; then each after her")
    words = {
        False: "Today's guard, policeman and robber, with the modelled passers-by, the size on screen enlarged twice",
        True: "The modelled guard and policeman, with today's robber, the size on screen enlarged twice",
    }
    y = 48
    scenes = []
    for newer in (False, True):
        scene = ground.copy()
        for n, (picture, anchor) in enumerate(street.people(newer, "side", 3)):
            spot = (step * n + 22, size[1] - 12)
            his.oval(scene, spot, his.HIS_SHADOW)
            his.stand(scene, picture, spot, anchor)
        scenes.append(scene)
        his.writer(17)(pen, (margin, y + 4), words[newer])
        page.paste(scene.resize((wide * times, high * times), HARD).convert("RGB"), (margin, y + 28))
        y += high * times + 34
    his.writer(17)(pen, (margin, y + 4), "The size on screen: today's at the left, the modelled at the right")
    for i, scene in enumerate(scenes):
        page.paste(scene.crop((0, 0, wide, high)).convert("RGB"), (margin + i * wide, y + 28))
    his.keep(page, path)


def holding_sheet(path, today, new, held):
    """The grip with somebody in it, in the eight directions."""
    times, margin, gap = 3, 20, 6
    wide, high = (max(HOLDING[d][0][i] for d in HOLDING) * ZOOM * times for i in (0, 1))
    page = Image.new("RGB", (2 * margin + 8 * (wide + gap) - gap, 50 + 2 * (high + 34)), his.PAPER)
    pen = ImageDraw.Draw(page)
    his.writer(26)(pen, (margin, 10), "Walking a passer-by away, in the eight directions, the size on screen enlarged three times")
    for row, man in enumerate((today, new)):
        y = 50 + row * (high + 34)
        his.writer(17)(pen, (margin, y + 4), f"{man.name}; the passer-by is today's drawing")
        for i, (d, (view, _way)) in enumerate(DIRECTIONS.items()):
            (piece, at) = HOLDING[d]
            scene = his.paving(piece, plain=False).copy()
            pair(scene, at, view, man.still("leading", view), held, False)
            shown = scene.resize((scene.width * times, scene.height * times), HARD).convert("RGB")
            page.paste(shown, (margin + i * (wide + gap), y + 28))
            his.writer(14)(pen, (margin + i * (wide + gap) + 6, y + 32), d)
    his.keep(page, path)


# ---------------------------------------------------------------- the numbers ---


def heights(today, new):
    """How many rows of a picture he covers standing, sole to helmet, counting pixels more than half solid."""
    made = {}
    for man in (today, new):
        each = made[man.name] = {}
        for direction, (view, _way) in DIRECTIONS.items():
            box = man.still("standing", view)[0].getchannel("A").point([0] * 128 + [255] * 128).getbbox()
            each[direction] = box[3] - box[1]
    return made


def slides(report):
    """How far a standing foot slides on the ground in one step, how long a picture is held and how many steps a second."""
    seen, made = math.sin(math.radians(report["pitch"])), {}
    for gait, told in report["gaits"].items():
        share, each = told["stands until"] / 8.0, {}
        for name, (x, y) in {"east and west": (1.0, 0.0), "the diagonals": (his.HALF, his.HALF), "north and south": (0.0, 1.0)}.items():
            left = math.hypot(x * (CYCLES[gait] - told["cycle"]), y * (CYCLES[gait] - told["cycle"] * seen))
            each[name] = round(left * share, 1)
        speeds = (AWAY, CHASE) if gait == "walk" else (CHASE,)
        made[gait] = {
            "a foot slides in a step": each,
            "ground one picture is held for": round(CYCLES[gait] / FRAMES, 1),
            "steps a second": {f"at {speed:.0f} px a second": round(2.0 * speed / CYCLES[gait], 2) for speed in speeds},
        }
    return made


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="the folder guard.py wrote to")
    parser.add_argument("--today", type=Path, required=True, help="the drawings as tools/svg-preview.sh --scale 1 writes them")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--stills", action="store_true", help="only the pictures that do not move")
    options = parser.parse_args()
    out = options.out
    out.mkdir(parents=True, exist_ok=True)
    today, new, held = Today(options.today), Modelled(options.renders), Held(options.today)
    standing_sheet(out / "standing.png", today, new)
    poses_sheet(out / "poses.png", today, new)
    holding_sheet(out / "holding.png", today, new, held)
    street_sheet(out / "street.png", Street(today, new, options.today))
    for gait in CYCLES:
        gait_sheet(out / f"sheet-{gait}.png", gait, today, new)
    frames_page(out / "frames.png", new)
    numbers = {"he is so many pixels high": heights(today, new), "in pixels of the game": slides(new.report)}
    if not options.stills:
        walk, jog, sprint, leading = (Modelled(options.renders, gait) for gait in ("walk", "jog", "sprint", "leading"))
        screen = "at the size on screen enlarged twice"
        numbers["clips"] = {
            "run-straight.webp": following(out / "run-straight.webp", [today, sprint], STRAIGHT, "run", CHASE, 8, f"Running at 130 pixels a second, {screen}"),
            "run-diagonal.webp": following(out / "run-diagonal.webp", [today, sprint], ASLANT, "run", CHASE, 8, f"Running at 130 pixels a second, {screen}"),
            "jog-or-sprint.webp": following(out / "jog-or-sprint.webp", [jog, sprint], ("east", "south", "north"), "run", CHASE, 11, f"The two runs at 130 pixels a second, {screen}", ["A", "B"]),
            "walk-straight.webp": following(out / "walk-straight.webp", [today, walk], STRAIGHT, "walk", AWAY, 5, f"Walking off at 100 pixels a second, {screen}"),
            "walk-diagonal.webp": following(out / "walk-diagonal.webp", [today, walk], ASLANT, "walk", AWAY, 6, f"Walking off at 100 pixels a second, {screen}"),
            "leaving.webp": following(out / "leaving.webp", [today, walk, jog], ("east", "south", "north"), "leaving", CHASE, 8, f"Leaving his roadblock at 130 pixels a second, {screen}", ["Today", "A", "B"]),
            "holding-straight.webp": following(out / "holding-straight.webp", [today, leading], STRAIGHT, "leading", AWAY, 5, f"Walking a passer-by away at 100 pixels a second, {screen}", held=held),
            "holding-diagonal.webp": following(out / "holding-diagonal.webp", [today, leading], ASLANT, "leading", AWAY, 6, f"Walking a passer-by away at 100 pixels a second, {screen}", held=held, ms=56),
            "chase.webp": his.chasing(out / "chase.webp", [today, sprint]),
        }
        (out / "numbers.json").write_text(json.dumps(numbers, indent=1) + "\n")
    print(json.dumps(numbers, indent=1))


if __name__ == "__main__":
    main()
