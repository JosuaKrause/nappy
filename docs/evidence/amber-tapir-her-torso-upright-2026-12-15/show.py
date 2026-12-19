"""Shows the mother before and after from the side, moving, and in the eight directions, and checks what must not change.

    uv run python show.py --renders DIR --out DIR

Run from the repository root. In the renders' folder `before` is what `her.py` of the heads' folder wrote, `after` what
`upright.py` beside this wrote and `him` what `his.py` wrote; `before.json`, `after.json` and `him.json` are
what `measure.py` wrote of the three. "Before" in a picture is the game's own picture, read from the commit in `GAME`,
and "After" is made from the render as the game's pictures are made. The stroller is the game's own in both.
"""

import argparse
import functools
import io
import json
import subprocess
import sys
from pathlib import Path

from PIL import Image, ImageChops, ImageDraw

sys.dont_write_bytecode = True
EVIDENCE = Path(__file__).resolve().parent.parent
sys.path[:0] = [str(EVIDENCE / "golden-magpie-blender-mother-2026-12-13"), str(EVIDENCE / "golden-magpie-parents-in-game-2026-12-14")]
import compose  # noqa: E402
import pictures  # noqa: E402

GAME = "4143896961fecc2ea60909f4d27a154289fafc80"
TIMES = 3  # how much larger than on screen the large pictures are
PLACES = json.loads((EVIDENCE / "golden-magpie-parents-in-game-2026-12-14" / "pictures.json").read_text())["stroller's place"]
# `PushingFigure`: how far under the ground point the pictures end. The shadows are `Stroller`'s ovals.
HER_BELOW, ITS_BELOW, HERS, ITS, SQUASH = 6, 7, 9.0, 12.0, 0.4
# What is shown: the words, the gait and the number of the picture in it.
POSES = (("Standing", "stand", 0), ("Walking", "walk", 1), ("Walking", "walk", 3), ("Running", "run", 2), ("Running", "run", 6))
# The piece of ground from the side and where on it she stands.
SIDE, SPOT = (68, 54), (18, 49)
ROUND = (("east", "south-east", "south", "south-west"), ("west", "north-west", "north", "north-east"))


@functools.cache
def in_the_game(name):
    """One of the game's pictures."""
    shown = subprocess.run(["git", "show", f"{GAME}:art/illustrated/{name}.png"], check=True, capture_output=True).stdout
    return Image.open(io.BytesIO(shown)).convert("RGBA")


class Rendered:
    """Her pictures made from a folder of renders, as `pictures.py` makes the game's."""

    def __init__(self, folder):
        self.folder = folder
        table = json.loads((folder / "report.json").read_text())["her canvas"]
        self.views = {view: pictures.whole_canvas(view, table) for view in pictures.WAYS.values()}
        self.canvases = pictures.even(self.views)

    @functools.cache  # noqa: B019  (one for each folder, for as long as the script runs)
    def __call__(self, pose, way, frame):
        view = pictures.WAYS[way]
        size, anchor = self.views[view]
        small = pictures.reduced(self.folder / f"mother_{pose}_{view}_{frame}@{pictures.SCALE}x.png", size)
        return pictures.place(small, anchor, self.canvases[view])


def before(pose, way, frame):
    return in_the_game(f"mother/{pose}_{way}" + (f"_{frame}" if pose != "stand" else ""))


def stands(scene, picture, at, below):
    """A picture on its ground point, at the size on screen."""
    zoom = compose.ZOOM
    shown = picture.resize((picture.width * zoom, picture.height * zoom), compose.HARD)
    compose.lay(scene, shown, (round(at[0] * zoom) - shown.width // 2, round((at[1] + below) * zoom) - shown.height))


def pair(scene, her, way, at, wheels=0):
    """Her and the stroller on a scene as the game draws them, each over an oval shadow."""
    there = (at[0] + PLACES[way][0], at[1] + PLACES[way][1])
    compose.oval(scene, at, (HERS, HERS * SQUASH))
    compose.oval(scene, there, (ITS, ITS * SQUASH))
    files = list(pictures.rolled(way))
    parts = [(her, at, HER_BELOW), (in_the_game(f"stroller/{files[wheels % len(files)]}"), there, ITS_BELOW)]
    for part in reversed(parts) if "north" in way else parts:
        stands(scene, *part)


def large(scene, times=TIMES):
    return scene.resize((scene.width * times, scene.height * times), compose.HARD).convert("RGB")


def side(path, who):
    """From the side: each pose before and after next to each other, and then all of them on one street on screen."""
    margin, gap, head = 16, 12, 30
    wide, high = (v * compose.ZOOM * TIMES for v in SIDE)
    strip = (2 * wide + gap) // compose.ZOOM
    page = Image.new("RGB", (2 * (margin + wide) + gap, 8 + len(POSES) * (high + head) + 2 * (head + 68 * compose.ZOOM) + 4), compose.PAPER)
    pen, words = ImageDraw.Draw(page), compose.writer(20)
    for row, (said, gait, frame) in enumerate(POSES):
        y = 8 + row * (high + head)
        for column, (name, hers) in enumerate(who):
            scene = compose.paving(SIDE).copy()
            pair(scene, hers(gait, "east", frame), "east", SPOT, frame)
            x = margin + column * (wide + gap)
            words(pen, (x, y), f"{name}, {said.lower()}")
            page.paste(large(scene), (x, y + head - 4))
    top = 8 + len(POSES) * (high + head)
    for name, hers in who:
        scene = compose.paving((strip, 68)).copy()
        kerb = Image.open(compose.ART / "tiles/sidewalk_kerb_s.png").convert("RGBA").resize((64, 64), compose.HARD)
        for x in range(0, strip, compose.TILE):
            compose.lay(scene, kerb, (x * compose.ZOOM, 2 * 64 - 36))
        for n, (_said, gait, frame) in enumerate(POSES):
            pair(scene, hers(gait, "east", frame), "east", (24 + n * (strip // len(POSES)), 50), frame)
        words(pen, (margin, top), f"{name}, at the size on screen")
        page.paste(scene.convert("RGB"), (margin, top + head - 4))
        top += head + 68 * compose.ZOOM
    compose.keep(page, path)


def directions(path, who):
    """The eight directions standing: four across, before over after, and the other four under them."""
    margin, gap, head = 16, 10, 28
    size = (66, 66)
    spots = {way: compose.PIECES[way][1][1] for way in PLACES}
    wide, high = (v * TIMES * compose.ZOOM for v in size)
    page = Image.new("RGB", (2 * margin + 4 * (wide + gap) - gap, 8 + 4 * (high + head) + 8), compose.PAPER)
    pen, words = ImageDraw.Draw(page), compose.writer(20)
    for block, ways in enumerate(ROUND):
        for row, (name, hers) in enumerate(who):
            y = 8 + (2 * block + row) * (high + head)
            for column, way in enumerate(ways):
                scene = compose.paving(size).copy()
                pair(scene, hers("stand", way, 0), way, (33 - PLACES[way][0] // 2, spots[way]))
                x = margin + column * (wide + gap)
                words(pen, (x, y), f"{name}, going {way}")
                page.paste(large(scene), (x, y + head - 4))
    compose.keep(page, path)


def clip(path, gait, who):
    """Before and after side by side from the side at the game's speed: large, and under it at the size on screen."""
    margin, gap, head = 10, 8, 22
    (straight, _aslant), _todays, cycles = compose.LOOP[gait]
    count, ground = cycles * pictures.POSES[gait], straight * compose.TILE
    turns = round(ground / 8.0 / pictures.WHEELS) * pictures.WHEELS  # `RollingWheels.STEP`, and whole turns in a loop
    small = tuple(v * compose.ZOOM for v in SIDE)
    wide, high = (v * TIMES for v in small)
    blank = Image.new("RGB", (2 * (margin + wide) + gap, head + high + 8 + small[1] + margin), compose.PAPER)
    for column, (name, _hers) in enumerate(who):
        compose.writer(16)(ImageDraw.Draw(blank), (margin + column * (wide + gap), 2), name)
    frames, shown, seconds = [], [], ground / compose.SPEED[gait]
    for n in range(count):
        page = blank.copy()
        for column, (_name, hers) in enumerate(who):
            scene = compose.passing(SIDE, (ground * n / count, 0.0))
            pair(scene, hers(gait, "east", n % pictures.POSES[gait]), "east", SPOT, turns * n // count)
            x = margin + column * (wide + gap)
            page.paste(large(scene), (x, head))
            page.paste(scene.convert("RGB"), (x, head + high + 8))
        frames.append(page)
        shown.append(10 * (round(100.0 * seconds * (n + 1) / count) - round(100.0 * seconds * n / count)))
    compose.save_clip(path, frames, shown)


def cause(path, folder):
    """The model's renders from the side, with the line through her joints and the one along her back."""
    times, size, at = 10, (34, 48), (15, 46)
    margin, gap, head = 16, 10, 28
    wide, high = (v * times for v in size)
    three = (("Before", "before"), ("After", "after"), ("The father", "him"))
    poses = [POSES[n] for n in (0, 2, 3)]
    page = Image.new("RGB", (2 * margin + 3 * (wide + gap) - gap, 8 + 3 * (high + head) + 8), compose.PAPER)
    pen, words = ImageDraw.Draw(page), compose.writer(20)
    for column, (name, who) in enumerate(three):
        table = json.loads((folder / who / "report.json").read_text())["her canvas"]["side"]
        told = json.loads((folder / f"{who}.json").read_text())
        for row, (said, gait, frame) in enumerate(poses):
            scene = Image.new("RGBA", (wide, high), compose.GROUND)
            with Image.open(folder / who / f"mother_{gait}_side_{frame}@16x.png") as opened:
                render = opened.convert("RGBa").resize([v * times for v in table[0]], Image.Resampling.BOX).convert("RGBA")
            compose.lay(scene, render, tuple((a - b) * times for a, b in zip(at, table[1], strict=True)))
            draw = ImageDraw.Draw(scene)
            places = told[gait]["places"][frame]
            for which, color in (("joints", "#ffffff"), ("behind", "#ffe14d")):
                line = [((x + at[0]) * times, (at[1] - y) * times) for x, y in places[which]]
                draw.line(line, fill=color, width=4)
                for x, y in line:
                    draw.ellipse((x - 6, y - 6, x + 6, y + 6), fill=color, outline="#1c1a1e", width=2)
            x, y = margin + column * (wide + gap), 8 + row * (high + head)
            words(pen, (x, y), f"{name}, {said.lower()}")
            page.paste(scene.convert("RGB"), (x, y + head - 4))
    compose.keep(page, path)


def furthest(one, other):
    """How far any channel of the two pictures is apart, of 255."""
    return max(high for _low, high in ImageChops.difference(one.convert("RGBa"), other.convert("RGBa")).getextrema())


def check(folder, old, new):
    """Stops where something changed that has to stay: the stroller, her height, her legs and shoes, and her hands."""
    for file in sorted((folder / "before").glob("stroller_*.png")):
        if file.read_bytes() != (folder / "after" / file.name).read_bytes():
            raise SystemExit(f"{file.name} is not what it was")
    heights, legs, hands, same, face = set(), 0, 0, 0, {}
    eyes = [json.loads((folder / who / "report.json").read_text())["eye"] for who in ("before", "after")]
    for pose, frames in pictures.POSES.items():
        for way, view in pictures.WAYS.items():
            for frame in range(frames):
                was, now = before(pose, way, frame), new(pose, way, frame)
                same = max(same, furthest(was, old(pose, way, frame)))
                box = (0, now.height - HER_BELOW - 9, now.width, now.height)
                legs = max(legs, furthest(was.crop(box), now.crop(box)))
                if way == "east":  # only there are the hands before nothing else; over 9 pixels the hem begins
                    hands = max(hands, furthest(was.crop((28, 18, 34, 30)), now.crop((28, 18, 34, 30))))
                if pose == "stand":
                    solid = now.getchannel("A").point([0] * 128 + [255] * 128).getbbox()
                    heights.add(solid[3] - solid[1])
                # Her face over the pixel of the nearer eye, where she has one to be seen and no collar comes.
                if "north" not in way:
                    crops = []
                    for shown, told in zip((was, now), eyes, strict=True):
                        x, y = (int(a + e // 1) for a, e in zip((now.width // 2, now.height - HER_BELOW), told[pose][view][frame], strict=True))
                        crops.append(shown.crop((x - 2, y - 8, x + 3, y + 1)))
                    face[way] = max(face.get(way, 0), furthest(*crops))
    print(f"the renders of before are the game's pictures within {same} of 255; she is {heights} pixels high standing")
    print(f"her legs and shoes differ by at most {legs} of 255 up to 9 pixels over the ground, her hands by {hands}, her face and hair round the eye by {face}")
    if same > 1 or heights != {45} or legs or hands or max(face.values()) > 4:
        raise SystemExit("something changed that has to stay")


def main():
    parser = argparse.ArgumentParser(prog="show.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--renders", type=Path, required=True, help="the folder with the three folders of renders and the three measures")
    parser.add_argument("--out", type=Path, required=True, help="the folder the pictures go to")
    options = parser.parse_args()
    options.out.mkdir(parents=True, exist_ok=True)
    old, new = (Rendered(options.renders / name) for name in ("before", "after"))
    who = (("Before", before), ("After", new))
    side(options.out / "side.png", who)
    directions(options.out / "directions.png", who)
    cause(options.out / "cause.png", options.renders)
    for gait in ("walk", "run"):
        clip(options.out / f"{gait}.webp", gait, who)
    check(options.renders, old, new)


if __name__ == "__main__":
    main()
