"""Shows the modelled robber waiting, coming at her, running and fleeing beside today's drawings.

    uv run python compose.py --renders DIR --police DIR --today DIR --out DIR

Run from the repository root. `--renders` holds what `robber.py` wrote, `--police` what `policeman.py` in the
policeman's folder of evidence wrote, `--today` the drawings of the robber, the policeman and the guard as
`tools/svg-preview.sh --scale 1` writes them. The sheets and the clips are put together by the policeman's
`compose.py`: at two pixels for each pixel of a picture, the size on screen, and enlarged from there in hard
pixels. Only a row headed "the model's render" shows him finer than the game would.

Each clip is read back and compared with what was drawn. `numbers.json` has what was measured on the way.
"""

import argparse
import functools
import importlib.util
import json
import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

HERE = Path(__file__).resolve().parent
POLICEMAN = HERE.parent / "quiet-puffin-blender-policeman-2026-12-14"
spec = importlib.util.spec_from_file_location("policeman_compose", POLICEMAN / "compose.py")
kit = importlib.util.module_from_spec(spec)
spec.loader.exec_module(kit)

HARD, FRAMES, TILE, ZOOM, LARGE, HALF = kit.HARD, kit.FRAMES, kit.TILE, kit.ZOOM, kit.LARGE, kit.HALF
DIRECTIONS, STRAIGHT, ASLANT = kit.DIRECTIONS, kit.STRAIGHT, kit.ASLANT
# Pixels a second, from the rows `alley_robbery`, `robber_giving_chase` and `street_chase` of the event catalogue.
CREEPS, LEAVES, CHASES, FLEES = 40.0, 100.0, 130.0, 150.0
SPEEDS = {"creep": CREEPS, "walk": LEAVES, "jog": CHASES, "sprint": CHASES, "fleeing": FLEES}
BEHIND = 64.0  # `EventCatalogue.CHASE_TRAIL`: the policeman behind the thief
# The ground one cycle of two steps covers: the walks' a little more than his legs reach, the runs' the library's own.
CYCLES = {"creep": 38.0, "walk": 54.0, "jog": 121.3, "sprint": 86.7, "fleeing": 86.7, "fleeing_left": 86.7}
WORDS = {"creep": "Coming at her", "walk": "Walking off", "jog": "The jog", "sprint": "The sprint", "fleeing": "Fleeing with the bag"}
COATS = ("#6b7a8c", "#4f5b52", "#94806a")  # three of `Palette.COATS`


class Today:
    """Today's drawings of one man, as the game picks them; the west is the east mirrored."""

    def __init__(self, folder, who="robber", name="Today"):
        self.folder, self.who, self.name = folder, who, name

    @functools.cache
    def picture(self, pose, view):
        east = view.removesuffix("_west")
        called = f"{self.who}_{pose.replace('#', east)}".replace("fleeing_side", "fleeing")
        made = Image.open(self.folder / f"{called}@1x.png").convert("RGBA")
        if view != east:
            made = made.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        return made, (made.width / 2, made.height)

    def still(self, pose, view):
        return self.picture(f"{pose}_#", view)

    @staticmethod
    def pose(gait):
        return {"creep": "alert", "fleeing": "fleeing"}.get(gait, "lunging")

    def cycle(self, gait):
        """The ground in which his two pictures take turns once: 36 for the thief, for the others 34.9."""
        return 36.0 if gait == "fleeing" else math.pi / kit.RATE

    def moving(self, gait, view, gone):
        """His picture after so much ground, lifted off his shadow as `EventLook.current_bob()` lifts him."""
        turn = gone / self.cycle(gait)
        second = turn % 1.0 >= 0.5 if gait == "fleeing" else 0.0 < turn % 1.0 < 0.5
        made, (x, y) = self.picture(f"{self.pose(gait)}_#{'_b' if second else ''}", view)
        return made, (x, y + abs(math.sin(math.pi * turn)) * 2.5)


class Modelled:
    """A man from Blender, in one gait or in the one asked for."""

    def __init__(self, folder, gait=None, name="New"):
        self.folder, self.gait, self.name = folder, gait, name
        self.report = json.loads((folder / "report.json").read_text())

    @functools.cache
    def picture(self, name, large=False):
        return Image.open(self.folder / f"{name}{f'@{LARGE}x' if large else ''}.png").convert("RGBA")

    def still(self, pose, view, frame=0, large=False):
        return self.picture(f"{pose}_{view}_{frame}", large), tuple(self.report["anchor"][pose][view])

    def moving(self, gait, view, gone):
        gait = self.gait or gait
        return self.still(gait, view, math.floor(gone / CYCLES[gait] * FRAMES + 0.5) % FRAMES)

    def cycle(self, gait):
        return CYCLES[self.gait or gait]


@functools.cache
def walker(coat, view, frame):
    """A pedestrian of the crowd as `WalkerFigure` draws one: the body in its coat's color, the trim over it."""
    east, whole = view.removesuffix("_west"), None
    for layer in ("body", "trim"):
        made = Image.open(f"art/illustrated/crowd-walkers/walker_{east}_{layer}_{frame}.png").convert("RGBA")
        if layer == "body":
            tinted = ImageChops.multiply(made.convert("RGB"), Image.new("RGB", made.size, coat))
            tinted.putalpha(made.getchannel("A"))
            whole = tinted
        else:
            whole.alpha_composite(made)
    if view != east:
        whole = whole.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
    return whole, (whole.width / 2, 35)


# ---------------------------------------------------------------- the clips ---


def following(path, rows, directions, gait, tiles, title, ms=40, times=2, pieces=kit.PIECES):
    """Each row's man held in the middle while the paving passes under him at the game's speed.

    The clip ends where it began: after `tiles` whole tiles along each axis he moves on, and after whole cycles
    of every row, so a row's cycle is off its own by a few in a hundred, which is returned.
    """
    speed = SPEEDS[gait]
    far = tiles * TILE * (1.0 if directions[0] in STRAIGHT else math.sqrt(2.0))
    count = round(far / speed * 1000.0 / ms)
    margin, gap, head, side = 10, 8, 30, 120
    size = {d: tuple(v * ZOOM * times for v in pieces[d][0]) for d in directions}
    high = max(size[d][1] for d in directions)
    page = Image.new("RGB", (side + sum(size[d][0] + gap for d in directions) + margin - gap, head + 22 + len(rows) * (high + gap) + 4), kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(18)(pen, (margin, 6), title)
    cycles = [max(1, round(far / man.cycle(gait))) for man in rows]
    spots = []
    for row, man in enumerate(rows):
        y = head + 22 + row * (high + gap)
        kit.writer(40 if len(man.name) == 1 else 17)(pen, (margin, y + high // 2), man.name.replace(", ", ",\n"), "lm")
        x = side
        for d in directions:
            if row == 0:
                kit.writer(15, kit.SOFT)(pen, (x, head), d)
            spots.append((row, man, d, (x, y)))
            x += size[d][0] + gap
    frames = []
    for n in range(count):
        made = page.copy()
        for row, man, d, spot in spots:
            (piece, at), (view, way) = pieces[d], DIRECTIONS[d]
            scene = kit.passing(piece, [math.copysign(tiles * TILE * n / count, v) if v else 0.0 for v in way])
            kit.oval(scene, at, kit.HIS_SHADOW)
            shown, anchor = man.moving(gait, view, cycles[row] * man.cycle(gait) * n / count)
            kit.stand(scene, shown, at, anchor)
            made.paste(scene.resize((scene.width * times, scene.height * times), HARD).convert("RGB"), spot)
        frames.append(made)
    kit.save_clip(path, frames, [ms] * count)
    return {"pixels a second": round(far / (count * ms / 1000.0), 1), "ground a cycle": {f"{n + 1}. {man.name}": round(far / c, 1) for n, (man, c) in enumerate(zip(rows, cycles, strict=True))}}


def the_pair(path, today, new, ms=40, times=2):
    """The street chase of day 3: the thief with the bag, and the policeman 64 pixels behind him on the same ground."""
    tiles = 8
    far = tiles * TILE
    count = round(far / FLEES * 1000.0 / ms)
    scenes = {"east": ((128, 60), (98, 51)), "west": ((128, 60), (30, 51)), "south": ((48, 120), (24, 110))}
    margin, gap, head = 10, 8, 30
    wide = {d: size[0] * ZOOM * times for d, (size, _at) in scenes.items()}
    high = 120 * ZOOM * times
    # Today's and the new side by side: east over west at the left, south beside them.
    page = Image.new("RGB", (2 * margin + 2 * (wide["east"] + gap + wide["south"]) + 24, head + 24 + high + 10), kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(18)(pen, (margin, 6), "The thief of day 3 and the policeman 64 pixels behind him, at 150 pixels a second")
    frames = []
    block = wide["east"] + gap + wide["south"] + 24
    for side, name in enumerate(("Today", "New")):
        kit.writer(16)(pen, (margin + side * block, head), name)
    for n in range(count):
        made = page.copy()
        gone = far * n / count
        for side, (thief, policeman) in enumerate((today, new)):
            for d, (size, at) in scenes.items():
                view, way = DIRECTIONS[d]
                scene = kit.passing(size, [gone * v for v in way])
                men = []
                for man, gait, back, apart in ((thief, "fleeing", 0.0, 0.0), (policeman, "sprint", BEHIND, 0.5)):
                    foot = tuple(a - back * v for a, v in zip(at, way, strict=True))
                    kit.oval(scene, foot, kit.HIS_SHADOW)
                    cycle = man.cycle(gait)
                    men.append((foot, man.moving(gait, view, (round(far / cycle) * n / count + apart / 2.0) * cycle)))
                for foot, (shown, anchor) in sorted(men, key=lambda each: each[0][1]):
                    kit.stand(scene, shown, foot, anchor)
                x = margin + side * block + {"east": 0, "west": 0, "south": wide["east"] + gap}[d]
                y = head + 22 + (60 * ZOOM * times if d == "west" else 0)
                made.paste(scene.resize((scene.width * times, scene.height * times), HARD).convert("RGB"), (x, y))
        frames.append(made)
    kit.save_clip(path, frames, [ms] * count)
    return {"pixels a second": round(far / (count * ms / 1000.0), 1)}


# ---------------------------------------------------------------- the stills ---


def standing_sheet(path, today, new):
    rows = [
        (f"Today, {LARGE} times the game's picture", lambda v: kit.hard(today.still("waiting", v), LARGE)),
        (f"New, {LARGE} times the game's picture", lambda v: kit.hard(new.still("waiting", v), LARGE)),
        ("Today, on screen", lambda v: kit.on_screen(today.still("waiting", v))),
        ("New, on screen", lambda v: kit.on_screen(new.still("waiting", v))),
        ("The model's render, finer than the game's picture: the game never shows this", lambda v: kit.fine(new.still("waiting", v, large=True))),
    ]
    kit.eight_sheet(path, "The robber waiting in the alley, his hands in his coat, in the eight directions", rows)


def poses_sheet(path, today, new):
    rows = []
    for old, pose, frame, words in (("alert", "alert", 0, "warning her where he stands, his hands out"), ("alert_b", "creep", 4, "coming at her, in mid-step"), ("lunging", "lunging", 0, "lunging at her"), ("fleeing", "fleeing", 3, "fleeing with the stolen bag, looking back")):
        rows.append((f"Today, {words}, {LARGE} times the game's picture", lambda v, p=old: kit.hard(today.picture(p.replace("alert", "alert_#") if p.startswith("alert") else f"{p}_#", v), LARGE)))
        rows.append((f"New, {words}, {LARGE} times the game's picture", lambda v, p=pose, f=frame: kit.hard(new.still(p, v, f), LARGE)))
    kit.eight_sheet(path, "His other poses, in the eight directions", rows)


def gait_sheet(path, gait, today, new):
    """Every picture of a gait in every view, four times the game's, today's two at the left."""
    times, margin, gap, cell, foot = 4, 20, 5, (46, 54), (23, 46)
    wide, high = cell[0] * times, cell[1] * times
    left = margin + 2 * (wide + gap) + 20
    page = Image.new("RGB", (left + FRAMES * (wide + gap) + margin, 96 + 8 * (high + 24)), kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(26)(pen, (margin, 10), f"{WORDS[gait]}: today's two pictures at the left, the eight modelled ones at the right")
    note = f"{times} times the game's picture. At {SPEEDS[gait]:.0f} pixels a second; the cycle covers {CYCLES[gait]:.0f} pixels of ground, so a picture is shown for {CYCLES[gait] / FRAMES:.1f}."
    kit.writer(17, kit.SOFT)(pen, (margin, 46), note)
    y = 76
    for direction, (view, _way) in DIRECTIONS.items():
        kit.writer(15)(pen, (margin, y), f"Today, {direction}")
        kit.writer(15)(pen, (left, y), f"New, {direction}")
        for i, stride in enumerate(("", "_b")):
            page.paste(kit.hard(today.picture(f"{today.pose(gait)}_#{stride}", view), times, cell, foot), (margin + i * (wide + gap), y + 20))
        for i in range(FRAMES):
            page.paste(kit.hard(new.still(gait, view, i), times, cell, foot), (left + i * (wide + gap), y + 20))
        y += high + 24
    kit.keep(page, path)


def frames_page(path, new):
    """Every picture he needs at the game's size, a row a view: waiting, warning her, lunging, then the five gaits."""
    names = [("waiting", 0), ("alert", 0), ("lunging", 0)] + [(g, i) for g in SPEEDS for i in range(FRAMES)]
    cell, foot = (50, 56), (25, 48)
    page = Image.new("RGBA", (len(names) * cell[0], 8 * cell[1]))
    for row, (view, _way) in enumerate(DIRECTIONS.values()):
        for i, (name, frame) in enumerate(names):
            picture, anchor = new.still(name, view, frame)
            page.paste(picture, (i * cell[0] + foot[0] - anchor[0], row * cell[1] + foot[1] - anchor[1]))
    kit.keep(page, path)


def street_sheet(path, today, new, police, guard):
    """Everybody he must be told apart from on one sidewalk, at the size on screen and that twice enlarged."""
    cell, foot, times = (42, 58), (21, 50), 2
    mother = kit.Mother()

    def hers(view, frame):
        made = mother.picture(f"mother_{view.removesuffix('_west')}_{'acbc'[frame % 4]}")
        if view.endswith("_west"):
            made = made.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        return made, (made.width / 2, made.height)

    def crowd(coat):
        return lambda view, frame, moves: walker(coat, view, f"library_{frame}" if moves else "stand")

    people = [
        ("Robber, today", lambda v, f, m: today.picture(f"lunging_#{'_b' if f % 2 else ''}" if m else "waiting_#", v)),
        ("Robber, new", lambda v, f, m: new.still("sprint" if m else "waiting", v, f if m else 0)),
        ("Policeman, new", lambda v, f, m: police.still("sprint" if m else "waiting", v, f if m else 0)),
        ("Guard, today", lambda v, f, m: guard.picture("lunging_#" if m else "standing_#", v)),
        *((f"Pedestrian {n + 1}", crowd(coat)) for n, coat in enumerate(COATS)),
        ("Mother, today", lambda v, f, m: hers(v, f)),
    ]
    rows = [("standing", "south", 0, False), ("standing", "south-east", 0, False), ("running or walking", "east", 3, True), ("running or walking", "south", 2, True), ("running or walking", "north-west", 7, True)]
    margin, side, step = 12, 150, cell[0] * ZOOM * times
    page = Image.new("RGB", (side + len(people) * step + margin, 64 + len(rows) * (cell[1] * ZOOM * times + 8) + 4), kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(22)(pen, (margin, 8), "On one street, at the size on screen, enlarged twice in hard pixels")
    for i, (name, _draw) in enumerate(people):
        kit.writer(15)(pen, (side + i * step + step // 2, 42), name, "ma")
    for r, (words, direction, frame, moves) in enumerate(rows):
        view = DIRECTIONS[direction][0]
        ground = kit.paving((cell[0] * len(people), cell[1]), plain=False).copy()
        for i, (_name, draw) in enumerate(people):
            at = (i * cell[0] + foot[0], foot[1])
            kit.oval(ground, at, kit.HIS_SHADOW)
            picture, anchor = draw(view, frame, moves)
            kit.stand(ground, picture, at, anchor)
        y = 64 + r * (cell[1] * ZOOM * times + 8)
        page.paste(ground.resize((ground.width * times, ground.height * times), HARD).convert("RGB"), (side, y))
        kit.writer(16)(pen, (margin, y + cell[1] * ZOOM), f"{words},\n{direction}", "lm")
    kit.keep(page, path)


def bag_sheet(path, new):
    """The question of the bag: under the arm that can be seen, or always under his left."""
    rows = [
        ("A: under the arm that can be seen. It changes arms as he turns, as today", lambda v: kit.hard(new.still("fleeing", v, 3), LARGE)),
        ("B: always under his left arm. Going east it is behind him", lambda v: kit.hard(new.still("fleeing_left", v, 3), LARGE)),
    ]
    kit.eight_sheet(path, "Where does he hold the bag?", rows)


# ---------------------------------------------------------------- what is measured ---

MIRRORS = {"waiting": 1, "alert": 1, "lunging": 1} | dict.fromkeys(SPEEDS, FRAMES)


def laid(shown, flipped=False):
    """A picture on the ground of the sheets, its foot at one place, and where it is."""
    picture, (x, y) = shown
    if flipped:
        picture, x = picture.transpose(Image.Transpose.FLIP_LEFT_RIGHT), picture.width - x
    sheet = Image.new("RGBA", (64, 64))
    sheet.paste(picture, (32 - x, 52 - y))
    return Image.alpha_composite(Image.new("RGBA", sheet.size, kit.GROUND), sheet).convert("RGB"), sheet.getchannel("A")


def mirrored(new):
    """How each western picture differs from the eastern one mirrored, half a cycle on.

    For each pose or gait: the most pixels of one picture that differ by more than 24 of 255 in a color, their
    share of his pixels, and the largest difference there is.
    """
    made = {}
    for name, count in MIRRORS.items():
        worst, share, most = 0, 0.0, 0
        for view in ("side", "front_diagonal", "back_diagonal"):
            for frame in range(count):
                east, his = laid(new.still(name, view, (frame + count // 2) % count), True)
                west, hers = laid(new.still(name, f"{view}_west", frame))
                parts = ImageChops.difference(east, west).split()
                off = functools.reduce(ImageChops.lighter, parts)
                many = sum(off.histogram()[25:])
                solid = sum(ImageChops.lighter(his, hers).histogram()[128:])
                worst, share, most = max(worst, many), max(share, many / solid), max(most, off.getextrema()[1])
        made[name] = {"pixels that differ": worst, "share of him": round(share, 3), "largest difference of 255": most}
    return made


def mirror_sheet(path, new):
    """The western pictures rendered, the eastern ones mirrored, and where they differ."""
    shown = [("waiting", 0), ("alert", 0), ("lunging", 0), ("creep", 0), ("sprint", 3), ("fleeing", 3)]
    times, cell, gap, margin = 5, 46, 6, 16
    step = cell * times + gap
    columns = [(name, frame, view) for name, frame in shown for view in ("side", "front_diagonal", "back_diagonal")]
    half = columns[:9], columns[9:]
    page = Image.new("RGB", (2 * margin + 9 * step, 44 + 2 * (3 * (50 * times + 24) + 14)), kit.PAPER)
    pen = ImageDraw.Draw(page)
    kit.writer(22)(pen, (margin, 8), f"May the west be the east mirrored? {times} times the game's picture")
    y = 44
    for part in half:
        for words, row in (("the western picture, rendered", 0), ("the eastern one, mirrored", 1), ("what differs, four times as strong", 2)):
            kit.writer(15)(pen, (margin, y + 2), words)
            for i, (name, frame, view) in enumerate(part):
                count = MIRRORS[name]
                west, _ = laid(new.still(name, f"{view}_west", frame))
                east, _ = laid(new.still(name, view, (frame + count // 2) % count), True)
                off = ImageChops.difference(west, east).point([min(255, 4 * v) for v in range(256)] * 3)
                page.paste((west, east, off)[row].crop((9, 7, 9 + cell, 57)).resize((cell * times, 50 * times), HARD), (margin + i * step, y + 22))
            y += 50 * times + 24
        y += 14
    kit.keep(page, path)


def heights(today, new):
    """How many rows of a picture he covers waiting, sole to hood, counting pixels more than half solid: by view."""
    made = {}
    for man in (today, new):
        rows = made[man.name] = {}
        for direction, (view, _way) in DIRECTIONS.items():
            box = man.still("waiting", view)[0].getchannel("A").point([0] * 128 + [255] * 128).getbbox()
            rows[direction] = box[3] - box[1]
    return made


def slides(report):
    """How far a standing foot slides on the ground in one step, and how long one picture is held, in pixels."""
    seen, made = math.sin(math.radians(report["pitch"])), {}
    for gait, speed in SPEEDS.items():
        told, each = report["gaits"][gait], {}
        for name, (x, y) in {"east and west": (1.0, 0.0), "the diagonals": (HALF, HALF), "north and south": (0.0, 1.0)}.items():
            each[name] = round(math.hypot(x * (CYCLES[gait] - told["cycle"]), y * (CYCLES[gait] - told["cycle"] * seen)) * told["stands until"] / 8.0, 1)
        made[gait] = {
            "pixels a second": speed,
            "a foot slides in a step": each,
            "ground one picture is held for": round(CYCLES[gait] / FRAMES, 1),
            "steps a second": round(2.0 * speed / CYCLES[gait], 2),
        }
    return made


def red_of(new):
    """How many pixels of the bag's red and brown show, the mean over the run, for each way to hold it."""
    made = {}
    for name in ("fleeing", "fleeing_left"):
        row = made[name] = {}
        for direction, (view, _way) in DIRECTIONS.items():
            count = 0
            for frame in range(FRAMES):
                for r, g, b, a in new.still(name, view, frame)[0].get_flattened_data():
                    count += a > 127 and r > 120 and r > 1.45 * g and b < 90 and not (r > 200 and g > 150)
            row[direction] = round(count / FRAMES)
    return made


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="the folder robber.py wrote to")
    parser.add_argument("--police", type=Path, required=True, help="the folder policeman.py wrote to")
    parser.add_argument("--today", type=Path, required=True, help="today's drawings as tools/svg-preview.sh --scale 1 writes them")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--stills", action="store_true", help="only the pictures that do not move")
    options = parser.parse_args()
    out = options.out
    out.mkdir(parents=True, exist_ok=True)
    today, new, police = Today(options.today), Modelled(options.renders), Modelled(options.police)
    standing_sheet(out / "standing.png", today, new)
    poses_sheet(out / "poses.png", today, new)
    for gait in SPEEDS:
        gait_sheet(out / f"sheet-{gait}.png", gait, today, new)
    frames_page(out / "frames.png", new)
    street_sheet(out / "street.png", today, new, police, Today(options.today, "guard"))
    bag_sheet(out / "bag.png", new)
    mirror_sheet(out / "mirror.png", new)
    numbers = {"he is so many pixels high": heights(today, new), "the hood changes by, of 255": new.report["the hood changes"]}
    numbers |= {"a western picture against the eastern one mirrored": mirrored(new), "in pixels of the game": slides(new.report)}
    numbers |= {"pixels of the bag that show": red_of(new)}
    if not options.stills:
        sprint, jog, walk = (Modelled(options.renders, gait, f"New, {gait}") for gait in ("sprint", "jog", "walk"))
        a, b = Modelled(options.renders, "walk", "A"), Modelled(options.renders, "jog", "B")
        size = "pixels a second, at the size on screen enlarged twice"
        numbers["clips"] = {
            "run-straight.webp": following(out / "run-straight.webp", [today, sprint], STRAIGHT, "sprint", 8, f"Running at 130 {size}"),
            "run-diagonal.webp": following(out / "run-diagonal.webp", [today, sprint], ASLANT, "sprint", 8, f"Running at 130 {size}"),
            "jog-or-sprint.webp": following(out / "jog-or-sprint.webp", [jog, sprint], ("east", "south", "north"), "sprint", 11, f"The two runs, at 130 {size}"),
            "creep-straight.webp": following(out / "creep-straight.webp", [today, new], STRAIGHT, "creep", 6, f"Coming at her at 40 {size}", ms=60),
            "creep-diagonal.webp": following(out / "creep-diagonal.webp", [today, new], ASLANT, "creep", 5, f"Coming at her at 40 {size}", ms=60),
            "walk-off-straight.webp": following(out / "walk-off-straight.webp", [today, walk], STRAIGHT, "walk", 5, f"Walking off at 100 {size}"),
            "walk-off-diagonal.webp": following(out / "walk-off-diagonal.webp", [today, walk], ASLANT, "walk", 5, f"Walking off at 100 {size}"),
            "walk-or-jog-off.webp": following(out / "walk-or-jog-off.webp", [a, b], ("east", "south", "north"), "walk", 11, "Walking off or jogging off, at 100 pixels a second, after a chase he lost", ms=50),
            "flee-straight.webp": following(out / "flee-straight.webp", [today, new], STRAIGHT, "fleeing", 8, f"Fleeing at 150 {size}"),
            "flee-diagonal.webp": following(out / "flee-diagonal.webp", [today, new], ASLANT, "fleeing", 8, f"Fleeing at 150 {size}"),
            "thief-and-policeman.webp": the_pair(out / "thief-and-policeman.webp", (today, Today(options.today, "policeman")), (new, police)),
            "chase.webp": kit.chasing(out / "chase.webp", [today, sprint, jog]),
        }
        (out / "numbers.json").write_text(json.dumps(numbers, indent=1) + "\n")
    print(json.dumps(numbers, indent=1))


if __name__ == "__main__":
    main()
