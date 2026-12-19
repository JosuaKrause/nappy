"""Lays the ground: the new one on the planned streets, and today's the way the game does it.

Places are in pixels of the game. The corner of the city's first junction is at (0, 0); a street running up is seven
tiles wide and one running across six, and the block between two of them is ten by ten. A tile of a floor is the one its
place in the city has on the floor's picture, so a floor runs on under everything without a seam.
"""

import functools
import json
import random
from pathlib import Path

from PIL import Image

TILE = 32
BLOCK = 10
UP, ACROSS = (2, 3, 2), (2, 2, 2)  # sidewalk, road, sidewalk
ART = Path("art/illustrated/svg-transfer/tiles")
TINT = (0xF2, 0xE0, 0x7A)  # `Palette.ROUTE_KERB_TINT`, laid on the curbs of her route's streets
TINT_SHARE = 0.45  # `GroundLayers.ROUTE_KERB_TINT_ALPHA`
# Where on the new curbs the yellow lies, as columns and rows: 3 pixels along the road, as wide as all of today's
# curbstone. The rest of the stone, the joint behind it and its side in the shade keep their own color.
TINTED = {"n": (0, 0, 64, 3), "s": (0, 26, 64, 29), "w": (0, 0, 3, 64), "e": (29, 0, 32, 64)}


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
    """The streets along one axis: which tile of a street, or of the block after it, a tile is."""

    def __init__(self, parts, block):
        self.parts, self.street, self.block = parts, sum(parts), block
        self.road = range(parts[0], parts[0] + parts[1])

    def of(self, tile):
        """The number of the street or block, and the tile's place: from 0 in a street, from 0 in a block."""
        number, at = divmod(tile, self.street + self.block)
        return number, at, at - self.street

    def starts(self, number):
        return number * (self.street + self.block)


class Ground:
    """The new ground. `main` are the streets running up that are main roads, `route` the streets with her route's
    curbs as ("up" or "across", number, number of the block it runs along), and `lots` what is on a block that is no
    building, by its two numbers: a list of (floor, first column, first row, columns, rows). `parks` are the blocks with
    paths, `ends` the junctions with a street to three sides only, as (number, number, the side without one), `day` how
    far the city has come down, from 0 to 1."""

    UP, ACROSS = Band(UP, BLOCK), Band(ACROSS, BLOCK)

    def __init__(self, pieces, main=(), route=(), lots=None, parks=(), stops=True, sparse=True, day=None, ends=()):
        self.folder, self.main, self.route = pieces, set(main), set(route)
        self.lots, self.stops, self.sparse, self.day, self.parks = lots or {}, stops, sparse, day, set(parks)
        self.ends = {(a, b): side for a, b, side in ends}

    @functools.cache
    def picture(self, name):
        return Image.open(self.folder / f"{name}.png").convert("RGBA")

    @functools.cache
    def curb(self, name):
        return tinted(self.picture(name), TINTED[name[-1]])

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

        tiles = [(x, y) for x in range(x0 // TILE, -(-x1 // TILE)) for y in range(y0 // TILE, -(-y1 // TILE))]
        for x, y in tiles:
            floor = self.floor_at(x, y)
            if floor == "grass":
                put(self.grass(x, y), x * TILE, y * TILE)
            elif floor and floor != "doorstep":  # which is one picture, laid below
                whole = self.picture(floor)
                a, b = x * TILE % whole.width, y * TILE % whole.height
                put(whole.crop((a, b, a + TILE, b + TILE)), x * TILE, y * TILE)
                harm = self.broken(x, y, floor)
                if harm:
                    put(harm, x * TILE, y * TILE)
        for a in range(self.UP.of(x0 // TILE)[0] - 1, self.UP.of(x1 // TILE)[0] + 2):
            for b in range(self.ACROSS.of(y0 // TILE)[0] - 1, self.ACROSS.of(y1 // TILE)[0] + 2):
                self.junction(put, a, b)
                self.along(put, a, b, False)
                self.along(put, a, b, True)
                if (a, b) in self.parks:
                    self.park(put, a, b)
                for floor, column, row, _wide, _high in self.lots.get((a, b), ()):
                    if floor == "doorstep":
                        x, y = (
                            self.UP.starts(a) + self.UP.street + column,
                            self.ACROSS.starts(b) + self.ACROSS.street + row,
                        )
                        put(self.picture(floor), x * TILE, y * TILE)
        return made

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
        x, y = self.UP.starts(a) * TILE, self.ACROSS.starts(b) * TILE
        wide, high, side = UP[1] * TILE, ACROSS[1] * TILE, UP[0] * TILE
        kind, end = "crossing_main" if a in self.main else "crossing", self.ends.get((a, b), "")
        for far, arm in ((0, "n"), (side + high, "s")):
            if arm != end:
                put(self.picture(f"{kind}_up"), x + side, y + far)
        for far, arm in ((0, "w"), (side + wide, "e")):
            if arm != end:
                put(self.picture(f"{kind}_across"), x + far, y + side)
        # A corner is named by the sides of it that have a crossing.
        for name, dx, dy in (
            ("se", 0, 0),
            ("sw", side + wide, 0),
            ("ne", 0, side + high),
            ("nw", side + wide, side + high),
        ):
            # A crossing at a corner's north or south side goes over the street to its west or east, and the other way.
            open_to = [s for s, arm in ((name[0], "ew"[name[1] == "e"]), (name[1], "sn"[name[0] == "s"])) if arm != end]
            put(self.picture(f"corner_{name}" if len(open_to) == 2 else f"ramp_{open_to[0]}"), x + dx, y + dy)
        if end:  # the curb goes on where the street would be
            curb, long = self.picture(f"curb_{dict(zip('nswe', 'snew', strict=True))[end]}"), 2 * TILE
            at = {
                "n": (side, side - TILE),
                "s": (side, side + high),
                "w": (side - TILE, side),
                "e": (side + wide, side),
            }
            for far in range(0, wide if end in "ns" else high, long):
                piece = curb.crop((0, 0, min(long, wide - far), TILE)) if end in "ns" else curb
                put(piece, x + at[end][0] + (far if end in "ns" else 0), y + at[end][1] + (0 if end in "ns" else far))
        if self.sparse:
            chance = random.Random(f"lid {a} {b}")
            over, down = chance.randrange(16, wide - 15), chance.randrange(14, high - 13)
            if chance.random() < 0.5:  # at one junction in two, anywhere in its box
                put(self.picture("lid"), x + side + over - 16, y + side + down - 16)
            if chance.random() < 0.3 and over < 50:
                put(self.picture("seam_b"), x + side + 44, y + side)

    def along(self, put, a, b, up):
        """One street beside one block: its curbs, its dirt, its line, where cars wait, and what lies in it here and there.
        `up` is the street running up that begins at the block's west, else the one running across at its north."""
        bands = self.UP if up else self.ACROSS
        other = self.ACROSS if up else self.UP
        begins, along = bands.starts(a if up else b) * TILE, (other.starts(b if up else a) + other.street) * TILE
        walk, road, long = bands.parts[0] * TILE, bands.parts[1] * TILE, BLOCK * TILE
        main = up and a in self.main
        dyed = ("up" if up else "across", a, b) in self.route
        first, second = ("e", "w") if up else ("s", "n")

        def at(over, far, name, curb=False):
            made = self.curb(name) if curb and dyed else self.picture(name)
            put(made, *((begins + over, along + far) if up else (along + far, begins + over)))

        kind = "curb_main" if main else "curb"
        for far in range(0, long, 2 * TILE):
            at(walk - TILE, far, f"{kind}_{first}", True)
            at(walk + road, far, f"{kind}_{second}", True)
        for far in range(0, long, 4 * TILE):
            for over, side in ((walk, second), (walk + road - TILE, first)):
                name, rest = f"gutter_{side}", long - far
                made = self.picture(name)
                if rest < 4 * TILE:
                    made = made.crop((0, 0, TILE, rest) if up else (0, 0, rest, TILE))
                put(made, *((begins + over, along + far) if up else (along + far, begins + over)))
        chance = random.Random(f"street {a} {b} {up}")
        if self.sparse:
            self.here_and_there(at, chance, walk, road, long, up)
        for far in range(0, long, 2 * TILE):
            if up:
                at(walk + TILE, far, "line_main" if main else "line_up")
            else:
                at(walk, far, "line_across")
        if self.stops and up:
            at(walk, 0, "stop_north")
            at(walk, long - TILE, "stop_south")
        elif self.stops:
            at(walk, 0, "stop_west")
            at(walk, long - TILE, "stop_east")

    def park(self, put, a, b):
        """A park's low stone round the lawn, and its paths: one in from each side to a round place in the middle."""
        x, y, long = (
            (self.UP.starts(a) + self.UP.street) * TILE,
            (self.ACROSS.starts(b) + self.ACROSS.street) * TILE,
            BLOCK * TILE,
        )
        for far in range(0, long, 2 * TILE):
            for side, dx, dy in (("n", far, 0), ("s", far, long - TILE), ("w", 0, far), ("e", long - TILE, far)):
                put(self.picture(f"lawn_edge_{side}"), x + dx, y + dy)
        for far in (0, 8 * TILE):
            put(self.picture("path_up").crop((0, 0, 2 * TILE, 2 * TILE)), x + 4 * TILE, y + far)
            put(self.picture("path_across").crop((0, 0, 2 * TILE, 2 * TILE)), x + far, y + 4 * TILE)
        for side, dx, dy in (("n", 4, 0), ("s", 4, 9), ("w", 0, 4), ("e", 9, 4)):
            put(self.picture(f"mouth_{side}"), x + dx * TILE, y + dy * TILE)
        put(self.picture("clearing"), x + 2 * TILE, y + 2 * TILE)

    def here_and_there(self, at, chance, walk, road, long, up):
        """One thing or two to a block, each in a place of its own along it."""
        lanes = (walk, walk + road - TILE)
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
        for over, name in zip(lanes, drains, strict=True):
            if chance.random() < 0.6:
                at(over, long - 2 * TILE, name)
        if chance.random() < 0.35:
            at(chance.choice((0, walk + road + TILE)), chance.randrange(3, 7) * TILE, "plate")


class Today(Ground):
    """Today's ground on today's streets, each tile put together from its layers by the game's own table
    (`assets/ground_layers.json`), as `GroundLayers` does it."""

    UP = ACROSS = Band((2, 2, 2), 8)
    TABLE = json.loads(Path("assets/ground_layers.json").read_text())
    # The sources of `GroundTiles` that lie at the sides n, s, e, w.
    CURBS, CURBS_MAIN = dict(zip("nsew", (8, 9, 10, 11), strict=True)), dict(zip("nsew", (26, 27, 28, 29), strict=True))
    WHOLE = {
        "square": "plaza",
        "quiet_square": "quiet_square",
        "courtyard": "courtyard",
        "precinct": "precinct",
        "doorstep": "stoop",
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
