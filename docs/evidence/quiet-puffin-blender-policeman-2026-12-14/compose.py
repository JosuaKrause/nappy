"""Shows the modelled policeman standing, posing and moving beside today's drawings.

    uv run python compose.py --renders DIR --today DIR --out DIR

Run from the repository root. `--renders` holds what `policeman.py` wrote, `--today` the policeman's
drawings as `tools/svg-preview.sh --scale 1` writes them. A scene is put together at two pixels for each
pixel of a picture, which is the size on screen (the camera's zoom), and enlarged from there in hard
pixels, so every comparison shows both at the game's own size. Only a row headed "the model's render"
shows him finer than the game would.

The clips are animated WebP without loss and without a palette, so they hold his own colors; each is read
back and compared with what was drawn. `numbers.json` has what was measured on the way.
"""

import argparse
import functools
import json
import math
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw, ImageFont, ImageSequence

ART = Path("art/illustrated/svg-transfer")
TILE, ZOOM, LARGE, FRAMES = 32, 2, 6, 8
SHADOW = (0, 0, 0, 56)  # `Palette.SHADOW`
HIS_SHADOW, STROLLER_SHADOW = (9.0, 3.6), (12.0, 4.8)
CHASE, CORDON, WALK, RUN = 130.0, 80.0, 92.0, 168.0  # px a second: `Tuning`
# The ground one cycle of two steps covers: the walk the pedestrians' settled one, the runs the library's
# own rates at his speed.
CYCLES = {"walk": 54.0, "jog": 121.3, "sprint": 86.7}
RATE = 0.09  # `EventLook.GAIT_RATE`: today's two lunging pictures take turns every half turn of this
INK, SOFT, PAPER, GROUND = "#1c1a1e", "#4a464f", "#f2efe9", "#9f8d78"
HARD, MEAN = Image.Resampling.NEAREST, Image.Resampling.BOX
HALF = math.sqrt(0.5)
# The direction, the view it draws, and its way on the map.
DIRECTIONS = {
    "east": ("side", (1.0, 0.0)),
    "south-east": ("front_diagonal", (HALF, HALF)),
    "south": ("front", (0.0, 1.0)),
    "south-west": ("front_diagonal_west", (-HALF, HALF)),
    "west": ("side_west", (-1.0, 0.0)),
    "north-west": ("back_diagonal_west", (-HALF, -HALF)),
    "north": ("back", (0.0, -1.0)),
    "north-east": ("back_diagonal", (HALF, -HALF)),
}
STRAIGHT, ASLANT = ("east", "west", "south", "north"), ("south-east", "south-west", "north-east", "north-west")


def lay(scene, picture, corner):
    """The picture over the scene, cut off at the scene's edges."""
    x, y = corner
    box = (max(0, -x), max(0, -y), min(picture.width, scene.width - x), min(picture.height, scene.height - y))
    if box[0] < box[2] and box[1] < box[3]:
        scene.alpha_composite(picture.crop(box), (max(0, x), max(0, y)))


def stand(scene, picture, foot, anchor, size=None):
    """A picture whose anchor stands on a point of the ground, as the game's camera shows it."""
    size = size or picture.size
    shown = picture.resize((round(size[0] * ZOOM), round(size[1] * ZOOM)), HARD)
    lay(scene, shown, tuple(math.floor((f - a) * ZOOM + 0.5) for f, a in zip(foot, anchor, strict=True)))


def oval(scene, centre, half):
    """A shadow as the game casts one: a level oval, smooth at its rim."""
    fine = 4
    (x, y), (across, down) = [[v * ZOOM for v in pair] for pair in (centre, half)]
    left, top = math.floor(x - across) - 1, math.floor(y - down) - 1
    size = (math.ceil(2 * across) + 3, math.ceil(2 * down) + 3)
    mask = Image.new("L", (size[0] * fine, size[1] * fine))
    box = [(x - across - left) * fine, (y - down - top) * fine, (x + across - left) * fine, (y + down - top) * fine]
    ImageDraw.Draw(mask).ellipse(box, fill=SHADOW[3])
    shadow = Image.new("RGBA", size, SHADOW[:3])
    shadow.putalpha(mask.resize(size, MEAN))
    lay(scene, shadow, (left, top))


class Today:
    """Today's drawings, picked as `PursuerLook` and `CordonOfficer` pick them; the west is the east mirrored."""

    name = "Today"

    def __init__(self, folder):
        self.folder = folder

    @functools.cache
    def picture(self, pose, view):
        east = view.removesuffix("_west")
        made = Image.open(self.folder / f"policeman_{pose.replace('#', east)}@1x.png").convert("RGBA")
        if view != east:
            made = made.transpose(Image.Transpose.FLIP_LEFT_RIGHT)
        return made, (made.width / 2, made.height)

    def still(self, pose, view):
        return self.picture(f"{pose}_#", view)

    def moving(self, gait, view, gone):
        """His picture after so much ground, lifted off his shadow as `EventLook.current_bob()` lifts him."""
        if gait == "walk":  # the cordon's officer is the standing picture
            pose, lift = "waiting_#", gone * math.pi / 34.0
        else:  # lifted over 34.9 pixels and not the game's 34, so that a clip ends where it began
            pose, lift = "lunging_#_b" if math.sin(2.0 * gone * RATE) > 0.0 else "lunging_#", gone * RATE
        made, (x, y) = self.picture(pose, view)
        return made, (x, y + abs(math.sin(lift)) * 2.5)

    def cycle(self, gait):
        return 34.0 if gait == "walk" else math.pi / RATE


class Modelled:
    """The Blender policeman in one gait. The nearest of its pictures is drawn for the ground covered."""

    def __init__(self, folder, gait=None, name=None):
        self.folder, self.gait, self.name = folder, gait, name or {None: "New", "walk": "New"}.get(gait, f"New, {gait}")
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
def paving(size, plain=True):
    """The game's sidewalk at the size on screen; in two of its colors for a clip, its grain being most of what one weighs."""
    tile = Image.open(ART / "tiles/sidewalk.png").convert("RGB")
    tile = (tile.quantize(2, kmeans=3, dither=Image.Dither.NONE) if plain else tile).convert("RGBA")
    ground = Image.new("RGBA", size)
    for x in range(0, size[0], TILE):
        for y in range(0, size[1], TILE):
            lay(ground, tile, (x, y))
    return ground.resize((size[0] * ZOOM, size[1] * ZOOM), HARD)


def passing(size, gone):
    """The paving under somebody the view follows, after so much ground along each axis."""
    x, y = (round(v * ZOOM) % (TILE * ZOOM) for v in gone)
    return paving(tuple(v + TILE for v in size)).crop((x, y, x + size[0] * ZOOM, y + size[1] * ZOOM))


def writer(size, fill=INK):
    font = ImageFont.load_default(size)
    return lambda pen, at, words, anchor="la": pen.text(at, words, font=font, fill=fill, anchor=anchor)


def save_clip(path, frames, ms):
    """Writes an animated WebP and reads it back: every pixel has to be the one that was drawn."""
    flat = [frame.convert("RGB") for frame in frames]
    flat[0].save(path, save_all=True, append_images=flat[1:], duration=ms, loop=0, lossless=True, quality=100, method=4)
    with Image.open(path) as made:
        back = [frame.convert("RGB") for frame in ImageSequence.Iterator(made)]
        off = 0
        # Neighbors that are the same picture are written as one frame that lasts as long as both.
        kept = [frame for n, frame in enumerate(flat) if n == 0 or ImageChops.difference(frame, flat[n - 1]).getbbox()]
        if len(back) != len(kept):
            raise SystemExit(f"{path.name}: {len(kept)} frames were drawn and {len(back)} are in the file")
        for drawn, read in zip(kept, back, strict=True):
            off = max(off, *(high for _low, high in ImageChops.difference(drawn, read).getextrema()))
    size = path.stat().st_size
    print(f"{path.name}: {flat[0].width}x{flat[0].height}, {len(flat)} frames, {sum(ms) / 1000} s, {size / 1024:.0f} KB, off by {off} of 255 at most")
    if size > 1_000_000 or off:
        raise SystemExit(f"{path.name} is too large or changes a color")


# How much of the sidewalk a clip shows round him, and where on it he stands.
PIECES = {"east": ((50, 58), (25, 50)), "west": ((50, 58), (25, 50))}
PIECES |= {d: ((44, 58), (22, 47)) for d in ("south", "south-east", "south-west")}
PIECES |= {d: ((44, 58), (22, 51)) for d in ("north", "north-east", "north-west")}


def following(path, rows, directions, gait, tiles, title, labels=None, ms=40, times=2):
    """Each row's man held in the middle while the paving passes under him at the game's speed.

    The clip ends where it began: after `tiles` whole tiles along each axis he moves on, and after whole
    cycles of every row, so a row's cycle is off its own by up to a few in a hundred, which is returned.
    """
    speed = CORDON if gait == "walk" else CHASE
    far = tiles * TILE * (1.0 if directions[0] in STRAIGHT else math.sqrt(2.0))
    count = round(far / speed * 1000.0 / ms)
    margin, gap, head, side = 10, 8, 30, 120
    size = {d: tuple(v * ZOOM * times for v in PIECES[d][0]) for d in directions}
    high = max(size[d][1] for d in directions)
    page = Image.new("RGB", (side + sum(size[d][0] + gap for d in directions) + margin - gap, head + 22 + len(rows) * (high + gap) + 4), PAPER)
    pen = ImageDraw.Draw(page)
    writer(18)(pen, (margin, 6), title)
    cycles = [max(1, round(far / man.cycle(gait))) for man in rows]
    spots = []
    for row, man in enumerate(rows):
        y = head + 22 + row * (high + gap)
        writer(40 if labels else 17)(pen, (margin, y + high // 2), labels[row] if labels else man.name.replace(", ", ",\n"), "lm")
        x = side
        for d in directions:
            if row == 0:
                writer(15, SOFT)(pen, (x, head), d)
            spots.append((row, man, d, (x, y)))
            x += size[d][0] + gap
    frames = []
    for n in range(count):
        made = page.copy()
        for row, man, d, spot in spots:
            (piece, at), (view, way) = PIECES[d], DIRECTIONS[d]
            scene = passing(piece, [math.copysign(tiles * TILE * n / count, v) if v else 0.0 for v in way])
            oval(scene, at, HIS_SHADOW)
            stand(scene, (shown := man.moving(gait, view, cycles[row] * man.cycle(gait) * n / count))[0], at, shown[1])
            made.paste(scene.resize((scene.width * times, scene.height * times), HARD).convert("RGB"), spot)
        frames.append(made)
    save_clip(path, frames, [ms] * count)
    return {
        "pixels a second": round(far / (count * ms / 1000.0), 1),
        "ground a cycle": {f"{n + 1}. {man.name}": round(far / c, 1) for n, (man, c) in enumerate(zip(rows, cycles, strict=True))},
    }


class Mother:
    """Today's mother and stroller, picked and placed as `Stroller` does, walking or running east."""

    @functools.cache
    def picture(self, name):
        return Image.open(ART / f"rig/{name}.png").convert("RGBA")

    def draw(self, scene, at, gone):
        pram = self.picture("pram_side")
        size = (pram.width * 7 / 6, pram.height * 7 / 6)
        her = self.picture(f"mother_side_{'acbc'[math.floor(gone * RATE / (math.tau / 4.0)) % 4]}")
        oval(scene, at, HIS_SHADOW)
        oval(scene, (at[0] + 24.0, at[1]), STROLLER_SHADOW)
        stand(scene, her, at, (her.width / 2, her.height))
        stand(scene, pram, (at[0] + 24.0, at[1]), (size[0] / 2, size[1]), size)


def chasing(path, rows, ms=50, times=2):
    """He runs after today's mother along a street, the view on her as in the game: she walks, then she runs.

    She walks as long as she runs, so he gains 38 px a second and then loses as much, and the clip ends
    where it began after 19 whole tiles.
    """
    far, size, at = 19 * TILE, (200, 64), (156, 47)
    seconds = far / CHASE
    count = 2 * round(seconds * 500.0 / ms)
    margin, gap, head = 10, 8, 34
    wide, high = (v * ZOOM * times for v in size)
    page = Image.new("RGB", (wide + 2 * margin, head + len(rows) * (high + 24 + gap)), PAPER)
    pen = ImageDraw.Draw(page)
    writer(18)(pen, (margin, 6), "Running after today's mother: she walks (92 px a second), then runs (168); he runs at 130")
    street = Image.new("RGBA", (size[0] + TILE, size[1]))
    for x in range(0, street.width, TILE):
        for y, name in ((-TILE, "sidewalk"), (0, "sidewalk"), (TILE, "sidewalk_kerb_s")):
            tile = Image.open(ART / f"tiles/{name}.png").convert("RGB").quantize(2, kmeans=3, dither=Image.Dither.NONE)
            lay(street, tile.convert("RGBA"), (x, y))
    street = street.resize((street.width * ZOOM, street.height * ZOOM), HARD)
    mother, frames, near, distant = Mother(), [], 1e9, 0.0
    for row, man in enumerate(rows):
        writer(16)(pen, (margin, head + row * (high + 24 + gap)), man.name)
    for n in range(count):
        t = seconds * n / count
        hers = WALK * min(t, seconds / 2.0) + RUN * max(0.0, t - seconds / 2.0)
        behind = 130.0 + hers - CHASE * t
        near, distant = min(near, behind), max(distant, behind)
        made = page.copy()
        for row, man in enumerate(rows):
            x = round(hers * ZOOM) % (TILE * ZOOM)
            scene = street.crop((x, 0, x + size[0] * ZOOM, size[1] * ZOOM))
            cycles = round(far / man.cycle("jog"))
            his = (at[0] - behind, at[1])
            oval(scene, his, HIS_SHADOW)
            shown, anchor = man.moving("jog", "side", cycles * man.cycle("jog") * n / count)
            stand(scene, shown, his, anchor)
            mother.draw(scene, at, round(far / (math.tau / RATE)) * (math.tau / RATE) * hers / far)
            made.paste(scene.resize((wide, high), HARD).convert("RGB"), (margin, head + 22 + row * (high + 24 + gap)))
        frames.append(made)
    save_clip(path, frames, [ms] * count)
    return {"he is behind her by, px": [round(near, 1), round(distant, 1)]}


# ---------------------------------------------------------------- the stills ---

CELL, FOOT = (46, 56), (23, 47)


def hard(shown, times, cell=CELL, foot=FOOT):
    """One of the game's pictures on a plain ground, so many times enlarged in hard pixels."""
    picture, anchor = shown
    scene = Image.new("RGBA", tuple(v * times for v in cell), GROUND)
    lay(scene, picture.resize((picture.width * times, picture.height * times), HARD), tuple(round((f - a) * times) for f, a in zip(foot, anchor, strict=True)))
    return scene.convert("RGB")


def fine(shown, cell=CELL, foot=FOOT):
    """The model's own render on the same ground, `LARGE` times the game's size."""
    picture, anchor = shown
    scene = Image.new("RGBA", tuple(v * LARGE for v in cell), GROUND)
    lay(scene, picture, tuple(round((f - a) * LARGE) for f, a in zip(foot, anchor, strict=True)))
    return scene.convert("RGB")


def on_screen(shown, cell=CELL, foot=FOOT):
    scene = paving(cell, plain=False).copy()
    oval(scene, foot, HIS_SHADOW)
    stand(scene, shown[0], foot, shown[1])
    return scene.convert("RGB")


def keep(page, path):
    page.save(path, optimize=True)
    if path.stat().st_size > 1_000_000:
        raise SystemExit(f"{path.name} is too large")
    print(f"{path.name}: {page.width}x{page.height}, {path.stat().st_size / 1024:.0f} KB")


def eight_sheet(path, title, rows):
    """Rows of the eight directions: each row its words, and what it draws for a view."""
    margin, gap = 20, 6
    step = CELL[0] * LARGE + gap
    heights = [rows_draw("side").height for _words, rows_draw in rows]
    page = Image.new("RGB", (2 * margin + 8 * step - gap, 50 + sum(h + 34 for h in heights) + 6), PAPER)
    pen = ImageDraw.Draw(page)
    writer(26)(pen, (margin, 10), title)
    y = 50
    for (words, draw), height in zip(rows, heights, strict=True):
        writer(17)(pen, (margin, y + 4), words)
        for i, (direction, (view, _way)) in enumerate(DIRECTIONS.items()):
            made = draw(view)
            page.paste(made, (margin + i * step, y + 28))
            if height > CELL[1] * ZOOM:
                writer(14)(pen, (margin + i * step + 6, y + 32), direction)
        y += height + 34
    keep(page, path)


def standing_sheet(path, today, new):
    rows = [
        (f"Today, {LARGE} times the game's picture", lambda v: hard(today.still("waiting", v), LARGE)),
        (f"New, {LARGE} times the game's picture", lambda v: hard(new.still("waiting", v), LARGE)),
        ("Today, on screen", lambda v: on_screen(today.still("waiting", v))),
        ("New, on screen", lambda v: on_screen(new.still("waiting", v))),
        ("The model's render, finer than the game's picture: the game never shows this", lambda v: fine(new.still("waiting", v, large=True))),
    ]
    eight_sheet(path, "The policeman standing, in the eight directions", rows)


def poses_sheet(path, today, new):
    words = {"alert": "palm raised", "lunging": "lunging at her", "gripping": "holding somebody"}
    rows = []
    for pose, word in words.items():
        for man in (today, new):
            rows.append((f"{man.name}, {word}, {LARGE} times the game's picture", lambda v, m=man, p=pose: hard(m.still(p, v), LARGE)))
    eight_sheet(path, "His other poses, in the eight directions", rows)


def gait_sheet(path, gait, today, new):
    """Every picture of a gait in every view, four times the game's, today's at the left."""
    times, margin, gap, cell, foot = 4, 20, 5, (44, 52), (22, 45)
    olds = [("waiting_#", "standing")] if gait == "walk" else [("lunging_#", "first"), ("lunging_#_b", "second")]
    wide, high = cell[0] * times, cell[1] * times
    left = margin + len(olds) * (wide + gap) + 20
    page = Image.new("RGB", (left + FRAMES * (wide + gap) + margin, 96 + 8 * (high + 24)), PAPER)
    pen = ImageDraw.Draw(page)
    title = {"walk": "His walk", "jog": "His run, the library's jog", "sprint": "His run, the library's sprint"}[gait]
    writer(26)(pen, (margin, 10), f"{title}: today's at the left, the eight modelled pictures at the right")
    note = f"{times} times the game's picture. The cycle covers {CYCLES[gait]:.0f} pixels of ground, so a picture is shown for {CYCLES[gait] / FRAMES:.1f}."
    writer(17, SOFT)(pen, (margin, 46), note)
    y = 76
    for direction, (view, _way) in DIRECTIONS.items():
        writer(15)(pen, (margin, y), f"Today, {direction}")
        writer(15)(pen, (left, y), f"New, {direction}")
        for i, (pose, _word) in enumerate(olds):
            page.paste(hard(today.picture(pose, view), times, cell, foot), (margin + i * (wide + gap), y + 20))
        for i in range(FRAMES):
            page.paste(hard(new.still(gait, view, i), times, cell, foot), (left + i * (wide + gap), y + 20))
        y += high + 24
    keep(page, path)


def frames_page(path, new):
    """Every modelled picture at the game's size, a row a view: his four still poses, then the three gaits."""
    names = [(pose, 0) for pose in ("waiting", "alert", "lunging", "gripping")] + [(g, i) for g in CYCLES for i in range(FRAMES)]
    cell, foot = (48, 56), (24, 48)
    page = Image.new("RGBA", (len(names) * cell[0], 8 * cell[1]))
    for row, (view, _way) in enumerate(DIRECTIONS.values()):
        for i, (name, frame) in enumerate(names):
            picture, anchor = new.still(name, view, frame)
            spot = tuple(round(f - a) for f, a in zip(foot, anchor, strict=True))
            page.paste(picture, (i * cell[0] + spot[0], row * cell[1] + spot[1]))
    keep(page, path)


def mirrored(new):
    """How a western picture differs from its eastern one mirrored: the share of his pixels that do, by name."""
    made = {}
    for name in ("waiting", "jog"):
        for view in ("side", "front_diagonal", "back_diagonal"):
            sheets = []
            for shown, flipped in ((new.still(name, view), True), (new.still(name, f"{view}_west", 4 if name == "jog" else 0), False)):
                picture, (x, y) = shown
                if flipped:
                    picture, x = picture.transpose(Image.Transpose.FLIP_LEFT_RIGHT), picture.width - x
                sheet = Image.new("RGBA", (60, 60))
                sheet.paste(picture, (30 - x, 50 - y))
                sheets.append(sheet)
            flat = [Image.alpha_composite(Image.new("RGBA", s.size, GROUND), s).convert("RGB") for s in sheets]
            changed = ImageChops.difference(*flat).convert("L").point([0] * 25 + [255] * 231)
            his = ImageChops.lighter(*(s.getchannel("A") for s in sheets)).point([0] * 128 + [255] * 128)
            both = ImageChops.multiply(changed, his)
            made[f"{name}, {view}"] = round(both.histogram()[255] / his.histogram()[255], 2)
    return made


def heights(today, new):
    """How many rows of a picture he covers standing, sole to cap, counting pixels more than half solid: by view."""
    made = {}
    for man in (today, new):
        rows = made[man.name] = {}
        for direction, (view, _way) in DIRECTIONS.items():
            box = man.still("waiting", view)[0].getchannel("A").point([0] * 128 + [255] * 128).getbbox()
            rows[direction] = box[3] - box[1]
    return made


def slides(report):
    """How far a standing foot slides on the ground in one step, and how long one picture is held, in pixels.

    Going north or south the camera sees only the sine of its pitch of a step, and the ground passes whole.
    """
    seen, made = math.sin(math.radians(report["pitch"])), {}
    for gait, told in report["gaits"].items():
        share = told["stands until"] / 8.0
        each = {}
        for name, (x, y) in {"east and west": (1.0, 0.0), "the diagonals": (HALF, HALF), "north and south": (0.0, 1.0)}.items():
            left = math.hypot(x * (CYCLES[gait] - told["cycle"]), y * (CYCLES[gait] - told["cycle"] * seen))
            each[name] = round(left * share, 1)
        speed = CORDON if gait == "walk" else CHASE
        made[gait] = {
            "a foot slides in a step": each,
            "ground one picture is held for": round(CYCLES[gait] / FRAMES, 1),
            "steps a second": round(2.0 * speed / CYCLES[gait], 2),
        }
    return made


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="the folder policeman.py wrote to")
    parser.add_argument("--today", type=Path, required=True, help="his drawings as tools/svg-preview.sh --scale 1 writes them")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    parser.add_argument("--stills", action="store_true", help="only the pictures that do not move")
    options = parser.parse_args()
    out = options.out
    out.mkdir(parents=True, exist_ok=True)
    today, new = Today(options.today), Modelled(options.renders)
    standing_sheet(out / "standing.png", today, new)
    poses_sheet(out / "poses.png", today, new)
    for gait in CYCLES:
        gait_sheet(out / f"sheet-{gait}.png", gait, today, new)
    frames_page(out / "frames.png", new)
    numbers = {"he is so many pixels high": heights(today, new)}
    numbers |= {"share of his pixels a mirrored picture gets wrong": mirrored(new), "in pixels of the game": slides(new.report)}
    if not options.stills:
        jog, sprint, walk = (Modelled(options.renders, gait) for gait in ("jog", "sprint", "walk"))
        running, walking = "Running at 130 pixels a second, at the size on screen enlarged twice", "Walking at 80 pixels a second, at the size on screen enlarged twice"
        numbers["clips"] = {
            "run-straight.webp": following(out / "run-straight.webp", [today, jog, sprint], STRAIGHT, "run", 8, running),
            "run-diagonal.webp": following(out / "run-diagonal.webp", [today, jog, sprint], ASLANT, "run", 8, running, ms=56),
            "jog-or-sprint.webp": following(out / "jog-or-sprint.webp", [jog, sprint], ("east", "south", "north"), "run", 11, "Which run? " + running, ["A", "B"]),
            "walk-straight.webp": following(out / "walk-straight.webp", [today, walk], STRAIGHT, "walk", 5, walking),
            "walk-diagonal.webp": following(out / "walk-diagonal.webp", [today, walk], ASLANT, "walk", 6, walking),
            "chase.webp": chasing(out / "chase.webp", [today, jog, sprint]),
        }
        (out / "numbers.json").write_text(json.dumps(numbers, indent=1) + "\n")
    print(json.dumps(numbers, indent=1))


if __name__ == "__main__":
    main()
