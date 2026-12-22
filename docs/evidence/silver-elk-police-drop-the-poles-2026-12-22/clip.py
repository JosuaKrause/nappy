"""Lays out how two policemen put the barrier up round a small park, and writes it as a clip.

    uv run python clip.py --carry handful --men DIR --svg DIR --repo DIR --out round-the-park.webp
    uv run python clip.py --carry handful --men DIR --svg DIR --repo DIR --box 100,40,200,130 --from 1.5 --to 3 --larger 3 --slower 4 --out large.webp

**A mock, and not the running game**: the pictures are the game's own (the ground, the tree, the shadows, the posts, the tape
and her), the policeman is what `render.py` beside this wrote to `--men`, and `--svg` has the posts and the tape as the
game's rasterizer makes them (`tools/svg-preview.sh --scale 1`). The places and the times are the game's rules: the line half a
barrier's depth in the park, a pole at every stretch's end, the walk 16 px outside it and square round the corners, a stretch
finished as he comes to its end. He goes at 70 px/s. The game draws two pixels of the screen for one of its own, and so
does this. `--larger` and `--slower` are over that, `--sheet` writes some moments side by side as a PNG.
"""

import argparse
import json
import math
from pathlib import Path

from PIL import Image, ImageDraw

SPEED, CYCLE, PICTURES, SHADOWS = 70.0, 38.0, 32, 16
TILE, INSET, OUTSIDE = 32, 12.0, 16.0
PARK = (56, 72, 56 + 6 * TILE, 72 + 5 * TILE)
SIZE = (PARK[2] + 56, PARK[3] + 40)
ZOOM = 2
MAN, SHADOW_AT = (36, 50), (35, 6)
WAY = {"north": (0, -1), "east": (1, 0), "south": (0, 1), "west": (-1, 0)}
# How long a pole falls, in seconds, how high over the ground its foot is in his hand, how far over its foot the hand and
# the tape are, and how far the tape hangs through while he pulls it.
FALL, LIFTED, GRIP, HOUSING, SAG = 0.2, 7.0, 9.4, 15.3, 1.5
# Under the arm: when after a drop the hand sets off for the next pole, is at it, and is out again with it.
FETCH = (0.05, 0.17, 0.21, 0.33)


class Officer:
    """One of the two: `turn` is 1 for the one who goes round with the clock, who has the line at his right."""

    def __init__(self, turn, starts, places, outwards):
        self.line = "R" if turn > 0 else "L"
        self.places, self.legs = places, []
        at = (places[0][0] - OUTSIDE, places[0][1])
        self.walk = [(starts - 40.0 / SPEED, (at[0] - 40.0, at[1])), (starts, at)]
        self.lands = [starts + FALL]
        self.lets_go = [starts]
        now = starts
        for n, out in enumerate(outwards):
            a, b = places[n], places[n + 1]
            start = (a[0] + out[0] * OUTSIDE, a[1] + out[1] * OUTSIDE)
            points = []
            if math.dist(at, start) > 1.0:
                points = [(at[0] + start[0] - a[0], at[1] + start[1] - a[1]), start]
            points.append((b[0] + out[0] * OUTSIDE, b[1] + out[1] * OUTSIDE))
            for point in points:
                now += math.dist(at, point) / SPEED
                self.walk.append((now, point))
                at = point
            self.lands.append(now)
            self.lets_go.append(now - FALL)
        self.walk.append((now + 60.0 / SPEED, (at[0] + 60.0, at[1])))

    def at(self, now):
        """Where he is, the way he faces and the ground he has covered."""
        now = min(max(now, self.walk[0][0]), self.walk[-1][0] - 1e-6)
        covered = 0.0
        for (t0, a), (t1, b) in zip(self.walk, self.walk[1:]):
            if now < t1:
                share = (now - t0) / (t1 - t0)
                way = min(WAY, key=lambda w: math.dist(WAY[w], ((b[0] - a[0]) / math.dist(a, b), (b[1] - a[1]) / math.dist(a, b))))
                return (a[0] + (b[0] - a[0]) * share, a[1] + (b[1] - a[1]) * share), way, covered + math.dist(a, b) * share
            covered += math.dist(a, b)


class Scene:
    def __init__(self, options):
        self.options = options
        self.men, self.svg = options.men, options.svg
        self.art = options.repo / "art" / "illustrated"
        self.kept = {}
        x0, y0, x1, y1 = PARK[0] + INSET, PARK[1] + INSET, PARK[2] - INSET, PARK[3] - INSET
        across, up = round((x1 - x0) / TILE), round((y1 - y0) / TILE)
        ring = []
        for (a, b, n, out) in (((x0, y0), (x1, y0), across, (0, -1)), ((x1, y0), (x1, y1), up, (1, 0)), ((x1, y1), (x0, y1), across, (0, 1)), ((x0, y1), (x0, y0), up, (-1, 0))):
            ring += [((a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n), out) for i in range(n)]
        count, first, last = len(ring), len(ring) - up // 2, across + up // 2
        with_it = [i % count for i in range(first, first + (last - first) % count + 1)]
        against = [i % count for i in range(first, first - (first - last) % count - 1, -1)]
        self.officers = [
            Officer(1, 0.0, [ring[i][0] for i in with_it], [ring[i][1] for i in with_it[:-1]]),
            Officer(-1, 18.0 / SPEED, [ring[i][0] for i in against], [ring[i][1] for i in against[1:]]),
        ]
        self.ends = max(o.lands[-1] for o in self.officers)
        self.ground = self.lay_ground()

    def picture(self, path):
        if path not in self.kept:
            self.kept[path] = Image.open(path).convert("RGBA")
        return self.kept[path]

    def lay_ground(self):
        tiles = self.art / "svg-transfer" / "tiles"
        ground = Image.new("RGBA", SIZE)
        for ty in range(-1, SIZE[1] // TILE + 2):
            for tx in range(-1, SIZE[0] // TILE + 2):
                x, y = PARK[0] % TILE + (tx - 1) * TILE, PARK[1] % TILE + (ty - 1) * TILE
                inside = PARK[0] <= x < PARK[2] and PARK[1] <= y < PARK[3]
                tile = self.picture(tiles / ("layers/grass_base.png" if inside else "sidewalk.png"))
                ground.paste(tile, (x, y))
                if inside and (tx * 7 + ty * 5) % 4 == 0:
                    grown = self.picture(tiles / "layers" / f"grass_feature_{'abc'[(tx + ty) % 3]}.png")
                    ground.alpha_composite(grown, (x, y))
        return ground.resize((SIZE[0] * ZOOM, SIZE[1] * ZOOM), Image.Resampling.NEAREST)

    def stamp(self, page, picture, left, top):
        large = picture.resize((picture.width * ZOOM, picture.height * ZOOM), Image.Resampling.NEAREST)
        lay_over(page, large, round(left * ZOOM), round(top * ZOOM))

    def hand(self, officer, now):
        """What he is drawn as, where, and where his hand on the barrier's side is, with what is in it."""
        at, way, covered = officer.at(now)
        frame = round(covered / CYCLE * PICTURES)
        ahead = frame * CYCLE / PICTURES - covered
        drawn = (at[0] + WAY[way][0] * ahead, at[1] + WAY[way][1] * ahead)
        name, tape = f"{self.options.carry}_{officer.line}_{way}", HOUSING - GRIP
        if self.options.carry == "underarm":
            since = min((now - t for t in officer.lets_go if t <= now), default=9.0)
            t0, t1, t2, t3 = FETCH
            if now >= officer.lets_go[-1]:
                reach, held = 0.0, False
            elif since < t2:
                reach, held = min(max((since - t0) / (t1 - t0), 0.0), 1.0), False
            else:
                reach, held = 1.0 - min((since - t2) / (t3 - t2), 1.0), True
            step = (0, 33, 67, 100)[round(reach * 3)]
            name += f"_{'held' if held and step < 100 else 'empty'}{step:03d}"
            tape = (HOUSING - GRIP) * (1.0 - step / 100) if held else 0.0
        hands = self.kept.setdefault(name, None) or json.loads((self.men / f"{name}.json").read_text())
        self.kept[name] = hands
        x, y = hands[str(frame % PICTURES)]
        hand = (drawn[0] + x, drawn[1] + y)
        shadow = f"policeman_walk_{way}_{round(covered / CYCLE * SHADOWS) % SHADOWS}.png"
        return self.men / f"{name}_{frame % PICTURES}.png", shadow, drawn, at, hand, (hand[0], hand[1] - tape)

    def falling(self, officer, n, now):
        """Where the foot of pole `n` is on the picture, from his hand to its place."""
        *_rest, hand, _tape = self.hand(officer, officer.lets_go[n] - 1e-4)
        place, share = officer.places[n], (now - officer.lets_go[n]) / (officer.lands[n] - officer.lets_go[n])
        if share >= 1.0:
            after = (now - officer.lands[n]) / 0.1
            return place[0], place[1] - (0.8 * math.sin(math.pi * after) if after < 1.0 else 0.0)
        start = (hand[0], hand[1] + GRIP + LIFTED)
        return start[0] + (place[0] - start[0]) * share, start[1] + (place[1] - start[1]) * share - LIFTED * (1.0 - share * share)

    def ribbon(self, page, a, b, sag=0.0):
        """The tape from `a` to `b`, its own picture slanted: the one seen broadside, or the one seen along its length."""
        across = abs(b[0] - a[0]) >= abs(b[1] - a[1])
        strip = self.picture(self.svg / ("cordon_tape_across@1x.png" if across else "cordon_tape_along@1x.png"))
        long, wide = (0, 1) if across else (1, 0)
        low, high = sorted((a, b), key=lambda p: p[long])
        length = high[long] - low[long]
        if length < 0.5:
            return
        pixels, onto = strip.load(), page.load()
        middle = 6.7 if across else 3.0
        for s in range(round(low[long] * ZOOM), round(high[long] * ZOOM)):
            along = (s + 0.5) / ZOOM
            share = min(max((along - low[long]) / length, 0.0), 1.0)
            line = low[wide] + (high[wide] - low[wide]) * share
            line += (4.0 * share * (1.0 - share) * sag) if across else 0.0
            for t in range(round((line - 3.0) * ZOOM), round((line + 3.0) * ZOOM)):
                off = (t + 0.5) / ZOOM - line + middle
                if not 0 <= off < (9 if across else 6):
                    continue
                n = int(along - a[long]) % 32
                color = pixels[(n, int(off)) if across else (int(off), n)]
                spot = (s, t) if across else (t, s)
                if color[3] and 0 <= spot[0] < page.width and 0 <= spot[1] < page.height:
                    under, k = onto[spot], color[3] / 255.0
                    onto[spot] = tuple(round(color[i] * k + under[i] * (1.0 - k)) for i in range(3)) + (255,)

    def standing(self, page, a, b):
        """A finished stretch as `CordonTape` draws it."""
        if a[1] == b[1]:
            strip = self.picture(self.svg / "cordon_tape_across@1x.png")
            left, long = min(a[0], b[0]), abs(b[0] - a[0])
            large = strip.resize((round(long * ZOOM), strip.height * ZOOM), Image.Resampling.NEAREST)
            lay_over(page, large, round(left * ZOOM), round((a[1] - strip.height) * ZOOM))
        else:
            strip = self.picture(self.svg / "cordon_tape_along@1x.png")
            top, long = min(a[1], b[1]), abs(b[1] - a[1])
            large = strip.resize((strip.width * ZOOM, round(long * ZOOM)), Image.Resampling.NEAREST)
            lay_over(page, large, round((a[0] - strip.width / 2) * ZOOM), round((top - 13.6) * ZOOM))

    def at(self, now):
        page, things, shadows = self.ground.copy(), [], []
        post = self.picture(self.svg / "cordon_post@1x.png")
        stood = []
        for officer in self.officers:
            name, shadow, drawn, at, hand, end = self.hand(officer, now)
            # Seen from behind, a hand on its way to the poles is before him, and the tape with it.
            before_him = "_north_" in name.name and "000" not in name.name
            shadows.append((shadow, drawn))
            things.append((at[1], 2, lambda n=name, d=drawn: self.stamp(page, self.picture(n), d[0] - MAN[0], d[1] - MAN[1])))
            pulled_from = None
            for n, place in enumerate(officer.places):
                if now < officer.lets_go[n]:
                    break
                foot = self.falling(officer, n, now)
                # The two share the first pole and the last one, which whoever is there first drops.
                key = (round(place[0]), round(place[1]))
                other = self.officers[1 - self.officers.index(officer)]
                shared = n in (0, len(officer.places) - 1) and officer is self.officers[1]
                if shared:
                    foot = self.falling(other, 0 if n == 0 else len(other.places) - 1, now)
                elif key not in stood:
                    stood.append(key)
                    things.append((place[1], 3, lambda f=foot: self.stamp(page, post, f[0] - 6, f[1] - 22)))
                if n and now >= officer.lands[n]:
                    before = officer.places[n - 1]
                    things.append((max(place[1], before[1]), 1, lambda a=before, b=place: self.standing(page, a, b)))
                elif n:
                    before = officer.places[n - 1]
                    a, b = (before[0], before[1] - HOUSING), (foot[0], foot[1] - HOUSING)
                    slack = SAG * (1.0 - (now - officer.lets_go[n]) / FALL)
                    things.append((max(place[1], before[1]), 1, lambda a=a, b=b, s=slack: self.ribbon(page, a, b, s)))
                pulled_from = n, (foot[0], foot[1] - HOUSING)
            if pulled_from and pulled_from[0] < len(officer.places) - 1:
                n, a = pulled_from
                ahead = officer.places[n + 1]
                key = max(officer.places[n][1], ahead[1]) if ahead[1] == officer.places[n][1] else max(officer.places[n][1], at[1])
                things.append((at[1] if before_him else key, 1.5 if before_him else 2.5, lambda a=a, b=end: self.ribbon(page, a, b, SAG)))
        her = (PARK[0] + 92, PARK[3] - INSET - 25)
        things.append((her[1], 0, lambda: self.draw_her(page, her)))
        tree = self.picture(self.art / "svg-transfer" / "props" / "tree_a.png")
        for x, y in ((PARK[0] + 40, PARK[1] + 62), (PARK[0] + 150, PARK[1] + 78)):
            things.append((y, 0, lambda x=x, y=y: self.stamp(page, tree, x - tree.width / 2, y - tree.height)))
        for name, (x, y) in shadows:
            shape = self.picture(self.art / "long-shadows" / name).getchannel("A").point(lambda v: round(v * 0.22))
            dark = Image.new("RGBA", shape.size, (0, 0, 0, 255))
            dark.putalpha(shape)
            self.stamp(page, dark, x - SHADOW_AT[0], y - SHADOW_AT[1])
        for _y, _turn, draw in sorted(things, key=lambda thing: thing[:2]):
            draw()
        return page.convert("RGB")

    def draw_her(self, page, at):
        oval = Image.new("RGBA", page.size)
        x, y = at[0] * ZOOM, at[1] * ZOOM
        ImageDraw.Draw(oval).ellipse((x - 18, y - 7, x + 18, y + 7), fill=(0, 0, 0, 56))
        ImageDraw.Draw(oval).ellipse((x + 54 - 26, y - 9, x + 54 + 26, y + 7), fill=(0, 0, 0, 56))
        page.alpha_composite(oval)
        for name, below, off in (("mother/stand_east.png", 6, (0, 0)), ("stroller/east.png", 7, (27, -2))):
            picture = self.picture(self.art / name)
            self.stamp(page, picture, at[0] + off[0] - picture.width / 2, at[1] + off[1] + below - picture.height)


def lay_over(page, picture, left, top):
    """`alpha_composite`, for a picture that hangs over the page's edge."""
    x, y = max(left, 0), max(top, 0)
    right, bottom = min(left + picture.width, page.width), min(top + picture.height, page.height)
    if right > x and bottom > y:
        page.alpha_composite(picture.crop((x - left, y - top, right - left, bottom - top)), (x, y))


def main():
    parser = argparse.ArgumentParser(prog="clip.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--carry", choices=["handful", "underarm"], required=True, help="how he carries the poles")
    parser.add_argument("--men", type=Path, required=True, help="what render.py wrote")
    parser.add_argument("--svg", type=Path, required=True, help="the posts and the tape, rasterized")
    parser.add_argument("--repo", type=Path, required=True, help="the checkout the game's pictures are read from")
    parser.add_argument("--box", help="left,top,right,bottom of the park's picture, in the game's pixels (all of it)")
    parser.add_argument("--from", type=float, default=-0.4, dest="start", help="seconds from the first pole (-0.4)")
    parser.add_argument("--to", type=float, help="the last moment (0.8 s after the last pole)")
    parser.add_argument("--larger", type=int, default=1, help="how many times as large, in hard pixels (1)")
    parser.add_argument("--slower", type=int, default=1, help="how many times as slow; from 2 on, 60 pictures a second of the game (1)")
    parser.add_argument("--quality", type=int, default=55, help="of the clip's pictures (55)")
    parser.add_argument("--sheet", help="moments with commas between, in seconds: writes them side by side as a PNG")
    parser.add_argument("--out", type=Path, required=True, help="the file to write")
    options = parser.parse_args()
    scene = Scene(options)
    box = [float(v) * ZOOM for v in options.box.split(",")] if options.box else [0, 0, *scene.ground.size]

    def shown(now):
        page = scene.at(now).crop([round(v) for v in box])
        return page.resize((page.width * options.larger, page.height * options.larger), Image.Resampling.NEAREST)

    if options.sheet:
        pages = [shown(float(v)) for v in options.sheet.split(",")]
        columns = min(len(pages), max(1, 1800 // pages[0].width))
        rows = -(-len(pages) // columns)
        sheet = Image.new("RGB", (columns * (pages[0].width + 4), rows * (pages[0].height + 4)), "white")
        for n, page in enumerate(pages):
            sheet.paste(page, (n % columns * (page.width + 4), n // columns * (page.height + 4)))
        sheet.save(options.out)
        print(options.out, sheet.size)
        return
    rate = 60 if options.slower > 1 else 30
    end = options.to if options.to is not None else scene.ends + 0.8
    made = [shown(options.start + n / rate) for n in range(round((end - options.start) * rate))]
    for_each = 1000.0 * options.slower / rate
    times = [round((n + 1) * for_each) - round(n * for_each) for n in range(len(made))]
    made[0].save(options.out, save_all=True, append_images=made[1:], duration=times, loop=0, quality=options.quality, method=6, kmin=0, kmax=1)
    print(f"{options.out}: {len(made)} pictures of {made[0].size}, {sum(times)} ms, {options.out.stat().st_size} bytes; the last pole stands at {scene.ends:.2f} s")


if __name__ == "__main__":
    main()
