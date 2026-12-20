"""Lays the ground: the new one on the streets the player chose, and today's the way the game does it.

Places are in pixels of the game. The corner of the city's first junction is at (0, 0). A street is a row of bands, its
sidewalk, its road and its other sidewalk, each cut into tiles that are as deep as the band needs: `Band` says where
each tile begins. A street running up has sidewalks of 80 pixels and a road of 128, one running across 72 and 96; the
block between two of them is ten tiles of 32 by ten. A floor is laid by its place in pixels and cut at the tile, so it
runs on under everything without a seam. What lies along a street is laid on its band's line, a tile of 32 at a time, and
a mark of one tile on the middle of its tile.
"""

import functools
import itertools
import json
import random
from pathlib import Path

from PIL import Image

TILE = 32
BLOCK = 10
UP, ACROSS = ((40, 40), (44, 40, 44), (40, 40)), ((36, 36), (48, 48), (36, 36))  # sidewalk, road, sidewalk
SIDE, LINE, DRAIN = 8, 12, 16  # how deep the pieces are that lie on a curb, on a road's middle, and the drains
RUN, THRESHOLD = 12, 10  # and an alley's gutter, and the stones across its mouth
ART = Path("art/illustrated/svg-transfer/tiles")
TINT = (0xF2, 0xE0, 0x7A)  # `Palette.ROUTE_KERB_TINT`, laid on the curbs of her route's streets
TINT_SHARE = 0.45  # `GroundLayers.ROUTE_KERB_TINT_ALPHA`
# Where on the new curbs the yellow lies, as columns and rows: 3 pixels along the road, as wide as all of today's
# curbstone. The rest of the stone, the joint behind it and its side in the shade keep their own color.
TINTED = {"n": (0, 0, 32, 3), "s": (0, 2, 32, 5), "w": (0, 0, 3, 32), "e": (5, 0, 8, 32)}


def tinted(picture, box=None):
    """A curb with the route's yellow in it, as the game mixes it, or in a part of it alone."""
    *colors, alpha = picture.split()
    done = [c.point([round(v + (t - v) * TINT_SHARE) for v in range(256)]) for c, t in zip(colors, TINT, strict=True)]
    dyed = Image.merge("RGBA", [*done, alpha])
    if box is None:
        return dyed
    made = picture.copy()
    made.paste(dyed.crop(box), box)
    return made


class Band:
    """The streets along one axis and the blocks between them: where each of their tiles is. `parts` are the tiles of the
    sidewalk, the road and the other sidewalk, each as deep as it is."""

    def __init__(self, parts, block):
        self.street, self.block = sum(len(part) for part in parts), block
        self.road = range(len(parts[0]), len(parts[0]) + len(parts[1]))
        self.lines = [0, *itertools.accumulate([*itertools.chain(*parts), *[TILE] * block])]
        self.walk, self.wide = sum(parts[0]), sum(parts[1])
        self.across, self.period = self.lines[self.street], self.lines[-1]  # a street, and a street with its block

    def of(self, tile):
        """The number of the street or block, and the tile's place: from 0 in a street, from 0 in a block."""
        number, at = divmod(tile, self.street + self.block)
        return number, at, at - self.street

    def begins(self, number):
        """Where a street begins."""
        return number * self.period

    def edge(self, tile):
        number, at, _in_block = self.of(tile)
        return self.begins(number) + self.lines[at]

    def size(self, tile):
        return self.edge(tile + 1) - self.edge(tile)

    def tile(self, place):
        """The tile a place is in."""
        number, at = divmod(place, self.period)
        return number * (self.street + self.block) + next(k for k, end in enumerate(self.lines[1:]) if at < end)

    def tiles(self, begin, end):
        return range(self.tile(begin), self.tile(end - 1) + 1)

    def middle(self, at, size=TILE):
        """Where a mark of so many pixels begins on the middle of a street's tile, from where the street begins."""
        return (self.lines[at] + self.lines[at + 1] - size) // 2


def paved(whole, x, y, wide, high):
    """A piece of a floor by its place in the city. It is put together in parts where it crosses the picture's edge."""
    made, a, b = Image.new("RGBA", (wide, high)), x % whole.width, y % whole.height
    for dx in (0, whole.width):
        for dy in (0, whole.height):
            box = (max(a - dx, 0), max(b - dy, 0), min(a - dx + wide, whole.width), min(b - dy + high, whole.height))
            if box[0] < box[2] and box[1] < box[3]:
                made.paste(whole.crop(box), (box[0] + dx - a, box[1] + dy - b))
    return made


class Ground:
    """The new ground. `main` are the streets running up that are main roads, `route` the streets with her route's
    curbs as ("up" or "across", number, number of the block it runs along), and `lots` what is on a block that is no
    building, by its two numbers: a list of (floor, first column, first row, columns, rows). `parks` are the blocks with
    paths, `ends` the junctions with a street to three sides only, as (number, number, the side without one), `day` how
far the city has come down, from 0 to 1. `alley` is what an alley is paved with."""

    UP, ACROSS = Band(UP, BLOCK), Band(ACROSS, BLOCK)

    def __init__(self, pieces, main=(), route=(), lots=None, parks=(), stops=True, sparse=True, day=None, ends=(), alley="alley"):
        self.alley, self.her_steps = alley, "her_steps"
        self.folder, self.main, self.route = pieces, set(main), set(route)
        self.lots, self.stops, self.sparse, self.day, self.parks = lots or {}, stops, sparse, day, set(parks)
        self.ends = {(a, b): side for a, b, side in ends}

    @functools.cache
    def picture(self, name):
        return Image.open(self.folder / f"{name}.png").convert("RGBA")

    @functools.cache
    def curb(self, name):
        return tinted(self.picture(name), TINTED[name.split("_")[-2]])

    def floor_at(self, x, y):
        """The floor of a tile, or none where a house stands."""
        (a, i, u), (b, j, v) = self.UP.of(x), self.ACROSS.of(y)
        if self.ended(i, u, j, v, self.ends.get((a, b))):
            return "sidewalk"
        if u < 0 or v < 0:
            return "asphalt" if (u < 0 and i in self.UP.road) or (v < 0 and j in self.ACROSS.road) else "sidewalk"
        for floor, column, row, wide, high in self.lots.get((a, b), ()):
            if column <= u < column + wide and row <= v < row + high:
                return floor
        return None

    def ended(self, i, u, j, v, side):
        """Whether a tile lies where the road would be, if the street on that side of its junction did not end."""
        if u >= 0 or v >= 0 or side is None:
            return False
        at, band, other = (j, self.ACROSS, i in self.UP.road) if side in "ns" else (i, self.UP, j in self.ACROSS.road)
        return other and (at < band.road[0] if side in "nw" else at > band.road[-1])

    def laid(self, box):
        """The ground between (x0, y0) and (x1, y1)."""
        x0, y0, x1, y1 = box
        made = Image.new("RGBA", (x1 - x0, y1 - y0), "#8b7d6c")

        def put(picture, x, y):
            """A picture with its north-west corner on a place of the city."""
            at = (x - x0, y - y0)
            cut = (
                max(0, -at[0]),
                max(0, -at[1]),
                min(picture.width, made.width - at[0]),
                min(picture.height, made.height - at[1]),
            )
            if cut[0] < cut[2] and cut[1] < cut[3]:
                made.alpha_composite(picture.crop(cut), (max(0, at[0]), max(0, at[1])))

        for x, y in itertools.product(self.UP.tiles(x0, x1), self.ACROSS.tiles(y0, y1)):
            floor, at = self.floor_at(x, y), (self.UP.edge(x), self.ACROSS.edge(y))
            size = (self.UP.size(x), self.ACROSS.size(y))
            if floor == "grass":
                put(self.grass(x, y), *at)
            elif floor and floor != "her_steps":  # which is one picture, laid below
                put(self.paving(floor, at, size), *at)
                harm = self.broken(x, y, floor)
                if harm:
                    put(harm, *(v + (long - TILE) // 2 for v, long in zip(at, size, strict=True)))
        for a in range(x0 // self.UP.period - 1, x1 // self.UP.period + 2):
            for b in range(y0 // self.ACROSS.period - 1, y1 // self.ACROSS.period + 2):
                self.junction(put, a, b)
                self.along(put, a, b, False)
                self.along(put, a, b, True)
                if (a, b) in self.parks:
                    self.park(put, a, b)
                for lot in self.lots.get((a, b), ()):
                    floor, column, row, wide, high = lot
                    x, y = (at + n * TILE for at, n in zip(self.corner(a, b), (column, row), strict=True))
                    if floor == "her_steps":
                        put(self.picture(self.her_steps), x, y)
                    elif floor == "alley":
                        self.passage(put, x, y, wide * TILE, high * TILE)
                        self.mouths(put, x, y, lot)
        return made

    def paving(self, floor, at, size):
        """A tile's own piece of its floor."""
        return paved(self.picture(self.alley if floor == "alley" else floor), *at, *size)

    def passage(self, put, x, y, wide, high):
        """What lies on the paving of an alley `wide` by `high`: the dirt at the houses' feet, the gutter down its middle with a
        drain near its lower or eastern end, and a row of broad stones across each end that meets a sidewalk."""
        if self.alley == "alley_before":
            return
        up, (over, long) = wide < high, (wide, high) if wide < high else (high, wide)
        along = "up" if up else "across"
        for k in range(long // TILE):
            far, two, four = k * TILE, "ab"[k % 2], "abcd"[k % 4]
            for side, at in zip("we" if up else "ns", (0, over - SIDE), strict=True):
                put(self.picture(f"gutter_{side}_{four}"), *((x + at, y + far) if up else (x + far, y + at)))
            middle = (over - RUN) // 2
            put(self.picture(f"alley_gutter_{along}_{two}"), *((x + middle, y + far) if up else (x + far, y + middle)))
        side, far = (over - TILE) // 2, long - 3 * TILE
        put(self.picture("alley_drain"), *((x + side, y + far) if up else (x + far, y + side)))

    def mouths(self, put, x, y, lot):
        """The stones across an alley's ends, where they are at the edge of its block."""
        _floor, column, row, wide, high = lot
        if self.alley == "alley_before":
            return
        for meets, side, dx, dy in (
            (row == 0, "n", 0, 0),
            (row + high == BLOCK, "s", 0, high * TILE - THRESHOLD),
            (column == 0, "w", 0, 0),
            (column + wide == BLOCK, "e", wide * TILE - THRESHOLD, 0),
        ):
            if meets:
                put(self.picture(f"alley_mouth_{side}"), x + dx, y + dy)

    def corner(self, a, b):
        """Where the block south-east of a junction begins."""
        return self.UP.begins(a) + self.UP.across, self.ACROSS.begins(b) + self.ACROSS.across

    @functools.cache
    def grass(self, x, y):
        """Today's grass, with its tufts."""
        chance = random.Random(f"grass {x} {y}")
        made = Image.open(ART / "layers/grass_base.png").convert("RGBA")
        for _ in range(chance.randrange(3)):
            tuft = Image.open(ART / f"layers/grass_feature_{chance.choice('abc')}.png").convert("RGBA")
            tuft = tuft.crop(tuft.getbbox())
            made.alpha_composite(tuft, (chance.randint(0, TILE - tuft.width), chance.randint(0, TILE - tuft.height)))
        return made

    def broken(self, x, y, floor):
        """What the days have done to a tile, or none, by the game's rule (`GroundTiles._cracked()`): `day` is how far the
        city has come down, from 0 to 1."""
        share = (self.day or 0) * {"asphalt": 0.6, "sidewalk": 1.0, "alley": 1.0}.get(floor, 0.0)
        chance = random.Random(f"crack {x} {y}")
        worst = chance.random()
        if worst > share or not self.plain(x, y):
            return None
        level = "hairline" if worst > share * 2 / 3 else "cracked" if worst > share / 3 else "broken"
        return self.damage(level, chance.randrange(6))

    def damage(self, level, number):
        return self.picture(f"{level}_{'abcdef'[number]}")

    def plain(self, x, y):
        """Whether a tile has no curb, line or crossing on it, which the game leaves whole."""
        (_a, i, u), (_b, j, v) = self.UP.of(x), self.ACROSS.of(y)
        if u >= 0 and v >= 0:
            return True
        if u < 0 and v < 0:
            return (i in self.UP.road and j in self.ACROSS.road) or (
                self.BARE_CORNERS and not (i in self.UP.road or j in self.ACROSS.road)
            )
        at, band, along = (i, self.UP, v) if u < 0 else (j, self.ACROSS, u)
        return at in (0, band.street - 1) or (self.CURBS_ON_TOP and at not in band.road) or self.lane(at, band, along)

    BARE_CORNERS = False  # a corner has its lowered curbs
    CURBS_ON_TOP = True  # a curb is a piece of its own, so a crack ends under it

    def lane(self, at, band, along):
        """Whether a road's tile is a lane with no line: on a road of three tiles the outer two are."""
        return len(band.road) == 3 and at in (band.road[0], band.road[-1]) and 0 < along < band.block - 1

    def junction(self, put, a, b):
        """The crossings round a junction's box and its four corners."""
        x, y, up, across = self.UP.begins(a), self.ACROSS.begins(b), self.UP, self.ACROSS
        wide, high, east, south = up.wide, across.wide, up.walk + up.wide, across.walk + across.wide
        main, end, worn = a in self.main, self.ends.get((a, b), ""), random.Random(f"worn {a} {b}")

        def over(way):
            letter = worn.choice("ab")
            return self.picture(f"crossing_main_{way}" if main else f"crossing_{way}_{letter}")

        for far, arm in ((0, "n"), (south, "s")):
            if arm != end:
                put(over("up"), x + up.walk, y + far)
        for far, arm in ((0, "w"), (east, "e")):
            if arm != end:
                put(over("across"), x + far, y + across.walk)
        # A corner is named by the sides of it that have a crossing.
        for name, dx, dy in (("se", 0, 0), ("sw", east, 0), ("ne", 0, south), ("nw", east, south)):
            # A crossing at a corner's north or south side goes over the street to its west or east, and the other way.
            open_to = [s for s, arm in ((name[0], "ew"[name[1] == "e"]), (name[1], "sn"[name[0] == "s"])) if arm != end]
            kind = f"corner{'_main' if main else ''}_{name}"
            if len(open_to) == 1:
                kind = f"ramp{'_main' if main and open_to[0] in 'we' else ''}_{open_to[0]}"
            put(self.picture(kind), x + dx, y + dy)
        if end:  # the curb goes on where the street would be
            curb = f"curb{'_main' if main and end in 'we' else ''}_{dict(zip('nswe', 'snew', strict=True))[end]}"
            at = {
                "n": (up.walk, across.walk - SIDE),
                "s": (up.walk, south),
                "w": (up.walk - SIDE, across.walk),
                "e": (east, across.walk),
            }[end]
            for k in range((wide if end in "ns" else high) // TILE):
                far = k * TILE
                piece = self.picture(f"{curb}_{'ab'[k % 2]}")
                put(piece, x + at[0] + (far if end in "ns" else 0), y + at[1] + (0 if end in "ns" else far))
        if self.sparse:
            chance = random.Random(f"lid {a} {b}")
            column, row = chance.choice(up.road), chance.choice(across.road)
            if chance.random() < 0.5:  # at one junction in two, on any tile of its box
                put(self.picture("lid"), x + up.middle(column), y + across.middle(row))
            if chance.random() < 0.3 and column != up.road[-1]:
                put(self.picture("seam_b"), x + up.middle(up.road[-1]), y + across.walk)

    def along(self, put, a, b, up):
        """One street beside one block: its curbs, its dirt, its line, where cars wait, and what lies in it here and there.
        `up` is the street running up that begins at the block's west, else the one running across at its north."""
        bands, other = (self.UP, self.ACROSS) if up else (self.ACROSS, self.UP)
        begins, along = bands.begins(a if up else b), other.begins(b if up else a) + other.across
        walk, road, long = bands.walk, bands.wide, BLOCK * TILE
        main = up and a in self.main
        dyed = ("up" if up else "across", a, b) in self.route
        first, second = ("e", "w") if up else ("s", "n")

        def at(over, far, name, curb=False):
            made = self.curb(name) if curb and dyed else self.picture(name)
            put(made, *((begins + over, along + far) if up else (along + far, begins + over)))

        kind, line = ("curb_main", "line_main") if main else ("curb", "line_up" if up else "line_across")
        for k in range(BLOCK):
            far, two, four = k * TILE, "ab"[k % 2], "abcd"[k % 4]
            at(walk - SIDE, far, f"{kind}_{first}_{two}", True)
            at(walk + road, far, f"{kind}_{second}_{two}", True)
            at(walk, far, f"gutter_{second}_{four}")
            at(walk + road - SIDE, far, f"gutter_{first}_{four}")
        if self.sparse:
            self.here_and_there(at, random.Random(f"street {a} {b} {up}"), bands, long, up)
        for k in range(BLOCK):
            at(walk + (road - LINE) // 2, k * TILE, f"{line}_{'ab'[k % 2]}")
        if self.stops:
            near, far = ("stop_south", "stop_north") if up else ("stop_west", "stop_east")
            # Cars keep to the right: on a street running up the western half drives down, so it waits at the block's
            # lower end; on one running across the northern half drives west and waits at its west end.
            at(walk, long - TILE if up else 0, near)
            at(walk + road // 2, 0 if up else long - TILE, far)

    def park(self, put, a, b):
        """A park's low stone round the lawn, and its paths: one in from each side to a round place in the middle."""
        (x, y), long = self.corner(a, b), BLOCK * TILE
        for far in range(0, long, 2 * TILE):
            for side, dx, dy in (("n", far, 0), ("s", far, long - TILE), ("w", 0, far), ("e", long - TILE, far)):
                put(self.picture(f"lawn_edge_{side}"), x + dx, y + dy)
        for far in (0, 8 * TILE):
            put(self.picture("path_up").crop((0, 0, 2 * TILE, 2 * TILE)), x + 4 * TILE, y + far)
            put(self.picture("path_across").crop((0, 0, 2 * TILE, 2 * TILE)), x + far, y + 4 * TILE)
        for side, dx, dy in (("n", 4, 0), ("s", 4, 9), ("w", 0, 4), ("e", 9, 4)):
            put(self.picture(f"mouth_{side}"), x + dx * TILE, y + dy * TILE)
        put(self.picture("clearing"), x + 2 * TILE, y + 2 * TILE)

    def here_and_there(self, at, chance, bands, long, up):
        """One thing or two to a block, each in a place of its own along it."""
        walk, lanes = bands.walk, (bands.middle(bands.road[0]), bands.middle(bands.road[-1]))
        spots = [0, 2, 4, 6] if up else [1, 3, 5, 7]
        chance.shuffle(spots)
        if chance.random() < 0.6:
            if up:
                at(chance.choice(lanes), spots.pop() * TILE, "patch_c")
            else:
                at(chance.choice(lanes), spots.pop() * TILE, chance.choice(("patch_a", "patch_b")))
        if chance.random() < 0.5:
            at(chance.choice(lanes), spots.pop() * TILE, "lid")
        if chance.random() < 0.5:
            at(chance.choice(lanes), spots.pop() * TILE, "valve")
        if up and chance.random() < 0.5:
            at(chance.choice(lanes), spots.pop() * TILE, chance.choice(("seam_a", "seam_b")))
        # The water runs to the street's lower end, so a drain is at the same end of a block, where there is one.
        drains = ("drain_w", "drain_e") if up else ("drain_n", "drain_s")
        for over, name in zip((walk, walk + bands.wide - DRAIN), drains, strict=True):
            if chance.random() < 0.6:
                at(over, long - 2 * TILE, name)
        if chance.random() < 0.35:
            at(bands.middle(chance.choice((0, bands.street - 1))), chance.randrange(3, 7) * TILE, "plate")


class Today(Ground):
    """Today's ground on today's streets, each tile put together from its layers by the game's own table
    (`assets/ground_layers.json`), as `GroundLayers` does it."""

    UP = ACROSS = Band(((32, 32), (32, 32), (32, 32)), 8)
    TABLE = json.loads(Path("assets/ground_layers.json").read_text())
    # The sources of `GroundTiles` that lie at the sides n, s, e, w.
    CURBS, CURBS_MAIN = dict(zip("nsew", (8, 9, 10, 11), strict=True)), dict(zip("nsew", (26, 27, 28, 29), strict=True))
    WHOLE = {
        "square": "plaza",
        "quiet_square": "quiet_square",
        "courtyard": "courtyard",
        "precinct": "precinct",
        "her_steps": "stoop",
    }

    BARE_CORNERS, CURBS_ON_TOP = True, False

    def __init__(self, main=(), route=(), lots=None, day=None):
        super().__init__(None, main, route, lots, day=day)

    def damage(self, level, number):
        return Image.open(ART / f"layers/{self.TABLE['damage_pools'][level][number]}.png").convert("RGBA")

    def whole(self, x, y):
        """A tile with what the days have done to it."""
        made = self.tile(x, y)
        (a, _i, u), (b, _j, v) = self.UP.of(x), self.ACROSS.of(y)
        alley = any(f == "alley" and c <= u < c + w and r <= v < r + h for f, c, r, w, h in self.lots.get((a, b), ()))
        road = (u < 0 and _i in self.UP.road) or (v < 0 and _j in self.ACROSS.road)
        floor = (
            "alley" if u >= 0 and v >= 0 and alley else "asphalt" if road else "sidewalk" if u < 0 or v < 0 else None
        )
        harm = self.broken(x, y, floor) if made else None
        return Image.alpha_composite(made, harm) if harm else made

    @functools.cache
    def source(self, number, dyed=False):
        """The tile of a source, its curb tinted or not."""
        table = self.TABLE
        made = Image.open(ART / "layers" / table["bases"][table["source_bases"][str(number)]]).convert("RGBA")
        for layer in table["source_layers"].get(str(number), ()):
            over = Image.open(ART / "layers" / table["components"][layer["component"]]).convert("RGBA")
            over = over.rotate(-layer["rotation_degrees"])
            made.alpha_composite(tinted(over) if dyed and layer["component"] == "curbstone" else over)
        return made

    def tile(self, x, y):
        (a, i, u), (b, j, v) = self.UP.of(x), self.ACROSS.of(y)
        main = a in self.main
        if u >= 0 and v >= 0:
            for floor, column, row, wide, high in self.lots.get((a, b), ()):
                if column <= u < column + wide and row <= v < row + high:
                    if floor == "grass":
                        return self.grass(x, y)
                    if floor == "alley":
                        return self.source(14)
                    return Image.open(ART / f"{self.WHOLE[floor]}.png").convert("RGBA")
            return None
        if u < 0 and v < 0:
            if i in self.UP.road and j in self.ACROSS.road:
                return self.source(21 if main else 0)
            if i in self.UP.road:
                return self.source((36 if j in (0, 4) else 37) if main else 5)
            if j in self.ACROSS.road:
                return self.source((38 if i in (0, 4) else 39) if main else 6)
            return self.source(7)
        if u < 0:
            dyed = ("up", a, b) in self.route
            side = {1: "e", 4: "w"}.get(i)
            if side:
                return self.source((self.CURBS_MAIN if main else self.CURBS)[side], dyed)
            return self.source({2: 22 if main else 1, 3: 23 if main else 2}.get(i, 7))
        side = {1: "s", 4: "n"}.get(j)
        if side:
            return self.source(self.CURBS[side], ("across", a, b) in self.route)
        return self.source({2: 4, 3: 3}.get(j, 7))

    def laid(self, box):
        x0, y0, x1, y1 = box
        made = Image.new("RGBA", (x1 - x0, y1 - y0), "#8b7d6c")
        for x in range(x0 // TILE, -(-x1 // TILE)):
            for y in range(y0 // TILE, -(-y1 // TILE)):
                tile = self.whole(x, y)
                if tile:
                    made.paste(tile, (x * TILE - x0, y * TILE - y0))
        return made
