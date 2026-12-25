"""Makes the game's files of what `render.py` and `gravel.py` rendered.

    uv run python family.py --things DIR --gravel DIR --out ART

`ART/park-things/` gets every picture and `places.json`, `ART/long-shadows/in_park_*.png` the shadows.

- The hedge's pieces lie on one canvas with one ground point, the trees on another; anything else has its own.
- A water picture (`fountain_water_K`, `pond_ripple_N_K`) holds the pixels of a whole picture that differ from the still one,
  so that the still one with it laid over is the whole picture; the script stops where that is not so.
- `park_lamp_glass` is the lit lamp's pixels that differ from the dark one's, as the street lamp's glass is cut.
- A hedge piece's shadow is the part of the whole hedge's that lies on its own tile and, where the hedge does not go on, on
  the tiles west, south and southwest of it, so that no two pieces' shadows lie over each other. In the corner inside a hedge
  under its northeast corner two would: the piece there takes `hedge_up_inner`.
"""

import argparse
import json
from pathlib import Path

import numpy as np
from PIL import Image

HEDGES = ("hedge_low", "hedge")
TREES = ("park_oak", "park_maple", "park_birch", "wood_pine", "wood_beech", "bush")
TREE_SHADOWS = set(TREES)
FRAMES, RIPPLES = 6, 8
LANE, LEVEL, WIDER, OUT = 20, 21, 12, 12  # as `family.py` of the ground has them for the openings of a round place
WEST, EAST, NORTH, SOUTH = 1, 2, 4, 8
TILE = 32
# Of `gravel.py`'s way in: how long its ends and its middle are, how deep the strip's pictures are, and where the path's picture
# begins, over the strip, and half of how wide it is.
END, MIDDLE, STRIP, INTO, MOUTH = 16, 64, 42, 26, 30


def opened(path):
    return np.array(Image.open(path).convert("RGBA")).astype(int)


def save(pixels, path):
    pixels = np.where(pixels[..., 3:] > 0, pixels, 0)
    Image.fromarray(pixels.astype(np.uint8)).save(path, optimize=True)


def together(pictures):
    """Pictures, each with its ground point, on the smallest canvas that holds them all with that point in one place."""
    west = max(at[0] for _p, at in pictures.values())
    north = max(at[1] for _p, at in pictures.values())
    wide = west + max(p.shape[1] - at[0] for p, at in pictures.values())
    high = north + max(p.shape[0] - at[1] for p, at in pictures.values())
    made = {}
    for name, (one, at) in pictures.items():
        sheet = np.zeros((high, wide, 4), int)
        x, y = west - at[0], north - at[1]
        sheet[y : y + one.shape[0], x : x + one.shape[1]] = one
        made[name] = sheet
    return cut(made, (west, north))


def cut(pictures, at):
    """Pictures of one canvas cut to what any of them holds, and the ground point there."""
    used = np.max([one[..., 3] for one in pictures.values()], axis=0) > 0
    rows, columns = np.flatnonzero(used.any(axis=1)), np.flatnonzero(used.any(axis=0))
    box = (slice(rows[0], rows[-1] + 1), slice(columns[0], columns[-1] + 1))
    return {name: one[box] for name, one in pictures.items()}, [int(at[0] - columns[0]), int(at[1] - rows[0])]


def differing(whole, still, least):
    """What of a picture is not in the still one, alone."""
    moved = np.abs(whole - still).sum(axis=2) > least
    return np.where((moved & (whole[..., 3] > 0))[..., None], whole, 0)


def laid(over, under):
    """One picture over another, as the game draws them."""
    a, b = over[..., 3:] / 255.0, under[..., 3:] / 255.0
    whole = a + b * (1 - a)
    color = (over[..., :3] * a + under[..., :3] * b * (1 - a)) / np.maximum(whole, 1e-9)
    return np.dstack([color, whole * 255.0])


def checked(name, over, still, whole):
    off = laid(over, still) - whole
    off[..., :3] *= whole[..., 3:] / 255.0
    worst = np.abs(off).max(axis=2)
    if (worst > 40).sum() > 12:
        raise SystemExit(f"{name}: {(worst > 40).sum()} pixels differ from the whole picture")
    return int((worst > 8).sum())


class Family:
    def __init__(self, things, gravel, out):
        self.things, self.gravel = things, gravel
        self.here, self.dark = out / "park-things", out / "long-shadows"
        self.table = json.loads((things / "things.json").read_text())
        self.hedges = json.loads((things / "hedges.json").read_text())
        self.places = {"pictures": {}, "shadows": {}, "things": {}}
        for folder in (self.here, self.dark):
            folder.mkdir(parents=True, exist_ok=True)

    def keep(self, group, pictures, at, folder=None):
        for name, one in pictures.items():
            save(one, (folder or self.here) / f"{name}.png")
        first = next(iter(pictures.values()))
        self.places["shadows" if folder else "pictures"][group] = {
            "canvas": [first.shape[1], first.shape[0]], "ground": at, "names": sorted(pictures)}  # fmt: skip

    def thing(self, name):
        return opened(self.things / f"{name}.png"), self.table[name]["foot"]

    def standing(self):
        hedges = {name: self.thing(name) for name in self.table if name.startswith("hedge")}
        self.keep("hedge", *together(hedges))
        self.keep("tree", *together({name: self.thing(name) for name in TREES}))
        for name in ("gatepost", "round_bed", "long_bed", "statue", "swing", "slide", "seesaw", "pit",
                     "pond", *(f"pond_reeds_{n}" for n in "ab")):  # fmt: skip
            one, at = self.thing(name)
            self.keep(name, *cut({name: one}, at))
        # Its front plank lies over the children in it (`make_sandbox.py` of `minty-ibis-the-playground-floor-2026-12-23`).
        box, at = self.thing("sandbox")
        self.keep("sandbox", *cut({"sandbox": box, "sandbox_front": opened(self.things / "sandbox_front.png")}, at))
        dark, at = self.thing("park_lamp")
        lit, _at = self.thing("park_lamp_lit")
        self.keep("park_lamp", *cut({"park_lamp": dark, "park_lamp_lit": lit, "park_lamp_glass": differing(lit, dark, 30)}, at))
        for name, one in self.table.items():
            if "covers" in one and not name[-1].isdigit() and not name.endswith("_lit"):
                self.places["things"][name] = {"covers": one["covers"], "high": one["high"]}

    def water(self):
        for name in ("fountain", "fountain_large"):
            still, at = self.thing(name)
            frames = {}
            for k in range(FRAMES):
                whole, _at = self.thing(f"{name}_{k}")
                frames[f"{name}_water_{k}"] = differing(whole, still, 6)
                print(name, k, "off by more than 8 levels:", checked(name, frames[f"{name}_water_{k}"], still, whole))
            self.keep(name, *cut({name: still}, at))
            self.keep(f"{name}_water", *cut(frames, at))
        still, at = self.thing("pond")
        moved = [differing(self.thing(f"pond_{k}")[0], still, 6) for k in range(RIPPLES)]
        spots = json.loads((self.things / "breaths.json").read_text())
        left = [one.copy() for one in moved]
        for name, (x, y, wide, high) in spots.items():
            box = (slice(round(at[1] - y - high), round(at[1] - y + high)), slice(round(at[0] + x - wide), round(at[0] + x + wide)))
            frames = {}
            for k, one in enumerate(moved):
                alone = np.zeros_like(one)
                alone[box] = one[box]
                left[k][box] = 0
                frames[f"pond_ripple_{name}_{k}"] = alone
            self.keep(f"pond_ripple_{name}", *cut(frames, at))
        print("the pond's pixels that move in no breath:", [int((one[..., 3] > 0).sum()) for one in left])

    def paths(self):
        closed, wide_open = (opened(self.gravel / f"round_wide{end}.png") for end in ("", "_open"))
        middle, wide, high = closed.shape[1] // 2, 128, 88
        half_wide, half_high, lane, level = wide + 4, high + 4, LANE + WIDER, LEVEL + WIDER
        up = int(high * (1 - (lane / wide) ** 2) ** 0.5) - 6
        side = int(wide * (1 - (level / high) ** 2) ** 0.5) - 6
        for name, one, (x0, y0, x1, y1) in (
            ("round_wide", closed, (-half_wide, -half_high, half_wide, half_high)),
            ("round_wide_n", wide_open, (-lane, -half_high - OUT, lane, -up)),
            ("round_wide_s", wide_open, (-lane, up, lane, half_high + OUT)),
            ("round_wide_w", wide_open, (-half_wide - OUT, -level, -side, level)),
            ("round_wide_e", wide_open, (side, -level, half_wide + OUT, level)),
        ):
            self.keep(name, {name: one[middle + y0 : middle + y1, middle + x0 : middle + x1]}, [-x0, -y0])
        whole = END + MIDDLE + END
        for side in "nswe":
            # Each part's ground point is on the sidewalk's edge: at the gap's western or northern post for `first`, at the other for
            # `last`, where it begins for `middle`, and in the middle of the path for `path`.
            for part, end, start, stop, point, into, deep in (
                ("first", "", 0, END, 0, 0, STRIP), ("middle", "", END, END + MIDDLE, 0, 0, STRIP),
                ("last", "", whole - END, whole, END, 0, STRIP),
                ("path", "_open", whole // 2 - MOUTH, whole // 2 + MOUTH, MOUTH, INTO, None),
            ):  # fmt: skip
                one = opened(self.gravel / f"strip_{side}{end}.png")
                turned = one if side in "ns" else one.transpose(1, 0, 2)
                turned = turned[::-1] if side in "se" else turned  # rows count from the sidewalk now
                piece, row = turned[into:deep, start:stop], -into
                if side in "se":
                    piece, row = piece[::-1], piece.shape[0] + into
                name, at = f"way_in_{side}_{part}", [point, row] if side in "ns" else [row, point]
                self.keep(name, {name: piece if side in "ns" else piece.transpose(1, 0, 2)}, at)

    def shadows(self):
        report = json.loads((self.things / "shadows.json").read_text())
        rows = {}
        for path in sorted((self.things / "shadows").glob("*.png")):
            if path.stem == "pass":
                continue
            kind = path.stem if path.stem in report else "pond_reeds" if "reeds" in path.stem else "park_tree" if path.stem in TREE_SHADOWS else "hedge"
            rows.setdefault(kind, {})[path.stem] = opened(path)
        x, y = report["hedge"]["anchor"]
        high, wide = next(iter(rows["hedge"].values())).shape[:2]
        across, down = np.arange(wide) - x, np.arange(high) - y
        tiles = {piece["tile"]: piece for piece in self.hedges.values()}
        for name, one in list(rows["hedge"].items()):
            links, long = tiles[name]["links"], tiles[name]["long"]
            half_x, half_y = (TILE // 2, long // 2) if links in (NORTH, SOUTH, NORTH | SOUTH) else (long // 2, TILE // 2)
            own_x, own_y = (across >= -half_x) & (across < half_x), (down >= -half_y) & (down < half_y)
            west, south = (across < -half_x) & (across >= -half_x - TILE), (down >= half_y) & (down < half_y + TILE)
            kept = np.outer(own_y, own_x)
            if not links & WEST:
                kept |= np.outer(own_y, west)
            if not links & SOUTH:
                kept |= np.outer(south, own_x)
            if not links & (WEST | SOUTH):
                kept |= np.outer(south, west)
            rows["hedge"][name] = np.where(kept[..., None], one, 0)
        for kind in HEDGES:
            up, over = rows["hedge"][f"{kind}_up"], rows["hedge"][f"{kind}_across"]
            inner = up.copy()  # what the piece west of the corner throws on the tile under it is taken off
            cover = np.zeros((high, wide), int)
            cover[y - 16 : y + 16, x - 48 : x - 16] = over[y + 16 : y + 48, x - 16 : x + 16, 3]
            beside = np.outer((down >= -16) & (down < 16), (across < -16) & (across >= -48))
            inner[..., 3] = np.maximum(inner[..., 3] - np.where(beside, cover, 0), 0)
            rows["hedge"][f"{kind}_up_inner"] = inner
        for kind, named in rows.items():
            made, at = cut({f"in_park_{name}": one for name, one in named.items()}, report[kind]["anchor"])
            self.keep(kind, made, at, self.dark)


def main():
    parser = argparse.ArgumentParser(prog="family.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    for name, said in (("things", "what `render.py` wrote"), ("gravel", "what `gravel.py` wrote"), ("out", "where the game's go")):
        parser.add_argument(f"--{name}", type=Path, required=True, help=said)
    options = parser.parse_args()
    family = Family(options.things, options.gravel, options.out)
    family.standing()
    family.water()
    family.paths()
    family.shadows()
    family.places["reeds"] = json.loads((options.things / "reeds.json").read_text())
    family.places["hedges"] = {
        name: {key: piece[key] for key in ("low", "links", "long", "post") if key in piece} for name, piece in family.hedges.items()
    }
    family.places["times"] = json.loads((options.things / "times.json").read_text())
    (family.here / "places.json").write_text(json.dumps(family.places, indent=1) + "\n", encoding="utf-8")


if __name__ == "__main__":
    main()
