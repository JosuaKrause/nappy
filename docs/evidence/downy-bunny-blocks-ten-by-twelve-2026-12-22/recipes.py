#!/usr/bin/env python3
"""Carries scene recipes written for blocks 10 tiles deep over to blocks 12 deep.

    uv run python docs/evidence/downy-bunny-blocks-ten-by-twelve-2026-12-22/recipes.py scene-recipes/*.json

Every block gets two rows more. Where a recipe holds its whole city (a stretch), the two rows are put where they
cut through no alley, court, square, swing or doorstep and leave no house under four rows, block by block; elsewhere
they go in the middle of the block. A leg of her walk up or down the screen is lengthened by the rows it now passes,
and what the recipe looks at afterwards waits as much longer. Run it once: a file already on the new blocks is refused.
"""
import json
import re
import sys
from itertools import combinations_with_replacement
from pathlib import Path

STREET_ROWS, OLD, NEW, STREET_PX = 6, 10, 12, 240
UP, WIDE = 7, 10
ROWS_X = [40, 40, 44, 40, 44, 40, 40] + [32] * 10
ROWS_Y = [36, 36, 48, 48, 36, 36]
WALK, TICKS = 92.0, 30
Rect = list[int]


def column_of(x: float) -> int:
    """The tile column a place lies in."""
    period = sum(ROWS_X)
    whole, rest = divmod(x, period)
    tile = 0
    while rest >= ROWS_X[tile]:
        rest -= ROWS_X[tile]
        tile += 1
    return int(whole) * len(ROWS_X) + tile


class Rows:
    """Which rows of each block are laid twice, by the tile column asked for."""

    def __init__(self, recipe: dict) -> None:
        self.twice: dict[tuple[int, int], tuple[int, int]] = {}
        context = recipe.get("context")
        if context is None:
            return
        self.group = {}
        for zx, zy, zw, zh in context["zones"]:
            for bx in range(zx, zx + zw):
                for by in range(zy, zy + zh):
                    self.group[(bx, by)] = (zx, zw)
        keep, houses = [], [r for r in context["building_rects"]]
        for block in context["blocks"]:
            layout = block["layout"]
            for name, rect in layout.items():
                if name in ("open_rect",) and rect[3] > 4:
                    continue
                if name == "more_passages":
                    keep += [r for r in rect if r[2] > r[3]]
                elif isinstance(rect, list) and rect[3] and not (name in ("passage", "alley") and rect[3] >= rect[2]):
                    keep.append(rect)
        keep.append(context["home_rect"])
        if context["power_station_door"][3]:
            keep.append(context["power_station_door"])
        home = context["home_rect"]
        self.yards = [r for r in houses if r[1] == home[1] and r[3] == home[3]
                      and (r[0] + r[2] == home[0] or home[0] + home[2] == r[0])]
        for by in range(11):
            top = by * (STREET_ROWS + OLD) + STREET_ROWS
            for column in range(2 * 11 + 1):
                x0 = column // 2 * (UP + WIDE) + (UP if column % 2 else 0)
                x1 = x0 + (WIDE if column % 2 else UP)
                zone = self._zone(column, by)
                if zone:
                    x0, x1 = zone[0] * 17 + 7, (zone[0] + zone[1]) * 17
                hits = [r for r in keep if r[0] < x1 and r[0] + r[2] > x0 and r[1] < top + OLD and r[1] + r[3] > top]
                walls = [r for r in houses if r[0] < x1 and r[0] + r[2] > x0 and r[1] < top + OLD and r[1] + r[3] > top
                         and r not in self.yards]
                self.twice[(column, by)] = self._pick(top, hits, walls, (column, by))

    def _zone(self, column: int, by: int) -> tuple[int, int] | None:
        """The columns of the lot of several blocks the band is in, where it is in one."""
        if column % 2:
            return self.group.get((column // 2, by))
        west, east = self.group.get((column // 2 - 1, by)), self.group.get((column // 2, by))
        return west if west and west == east else None

    @staticmethod
    def _pick(top: int, hits: list[Rect], walls: list[Rect], where: tuple[int, int]) -> tuple[int, int]:
        pairs = sorted(combinations_with_replacement(range(OLD), 2), key=lambda p: abs(p[0] - 4.5) + abs(p[1] - 4.5))
        for pair in pairs:
            inside = [sum(r[1] <= top + k < r[1] + r[3] for k in pair) for r in hits]
            deep = [r[3] + sum(r[1] <= top + k < r[1] + r[3] for k in pair) for r in walls]
            if not any(inside) and all(d >= 4 for d in deep):
                return pair
        raise SystemExit(f"no two rows fit {where}: {hits} {walls}")

    def pair(self, column: int, by: int) -> tuple[int, int]:
        cx, rest = divmod(column, UP + WIDE)
        return self.twice.get((2 * cx + (1 if rest >= UP else 0), by), (4, 4))

    def rows(self, column: int, row: int) -> range:
        """The new rows the old one is laid on."""
        by, off = divmod(row, STREET_ROWS + OLD)
        base = by * (STREET_ROWS + NEW)
        if off < STREET_ROWS:
            return range(base + off, base + off + 1)
        r = off - STREET_ROWS
        pair = self.pair(column, by)
        first = base + STREET_ROWS + r + sum(k < r for k in pair)
        return range(first, first + 1 + pair.count(r))

    def rect(self, r: Rect) -> Rect:
        if not (r[2] and r[3]):
            return r
        first = self.rows(r[0], r[1])[0]
        return [r[0], first, r[2], self.rows(r[0], r[1] + r[3] - 1)[-1] + 1 - first]

    def y(self, x: float, y: float) -> float:
        by, off = divmod(y, STREET_PX + OLD * 32)
        base = by * (STREET_PX + NEW * 32)
        if off < STREET_PX:
            return base + off
        r, inside = divmod(off - STREET_PX, 32)
        pair = self.pair(column_of(x), int(by))
        return round(base + STREET_PX + (r + sum(k < r for k in pair)) * 32 + inside, 2)

    def place(self, at: list[float]) -> list[float]:
        return [at[0], self.y(at[0], at[1])]


def lay(rows: Rows, recipe: dict) -> None:
    context, stretch = recipe["context"], recipe["stretch"]
    old = [[t for t, n in row for _ in range(n)] for row in context["tiles"]]
    new: list[list[str]] = [[""] * len(old[0]) for _ in range(11 * 18 + 6)]
    for y, row in enumerate(old):
        for x, kind in enumerate(row):
            for to in rows.rows(x, y):
                new[to][x] = kind
    assert all(all(row) for row in new)
    context["tiles"] = []
    for row in new:
        runs: list[list] = []
        for kind in row:
            if runs and runs[-1][0] == kind:
                runs[-1][1] += 1
            else:
                runs.append([kind, 1])
        context["tiles"].append(runs)
    context["size"] = [len(new[0]), len(new)]
    context["front_yard_rects"] = rows.yards
    context["building_rects"] = [r for r in context["building_rects"] if r not in rows.yards]
    for name in ("building_rects", "front_yard_rects", "big_buildings", "alley_rects", "square_rects",
                 "courtyard_rects"):
        context[name] = [rows.rect(r) for r in context[name]]
    for name in ("home_rect", "power_station", "power_station_door"):
        context[name] = rows.rect(context[name])
    for block in context["blocks"]:
        for name, rect in block["layout"].items():
            if name == "more_passages":
                block["layout"][name] = [rows.rect(r) for r in rect]
            elif isinstance(rect, list):
                block["layout"][name] = rows.rect(rect)
    for entry in context["built_over"]:
        entry["rect"] = rows.rect(entry["rect"])
    context["trees"] = [[x, rows.rows(x, y)[0]] for x, y in context["trees"]]
    for kind, runs in stretch["tiles"].items():
        spread: dict[int, list[int]] = {}
        for y, x0, x1 in runs:
            for x in range(x0, x1 + 1):
                for to in rows.rows(x, y):
                    spread.setdefault(to, []).append(x)
        stretch["tiles"][kind] = out = []
        for y in sorted(spread):
            for x in sorted(spread[y]):
                if out and out[-1][0] == y and out[-1][2] == x - 1:
                    out[-1][2] = x
                else:
                    out.append([y, x, x])
    for house in stretch.get("buildings", []):
        house["lot"] = rows.rect(house["lot"])
        depth = house["lot"][3]
        house["height"] = min(house["height"], max(depth - 3, min(2, depth - 1)))
    stretch["trees"] = [[x, rows.rows(x, y)[0]] for x, y in stretch.get("trees", [])]
    stretch["cracks"] = [[x, rows.rows(x, y)[0], *rest] for x, y, *rest in stretch.get("cracks", [])]
    for thing in stretch.get("props", []) + stretch.get("litter", []):
        thing["at"] = rows.place(thing["at"])


def anchors(rows: Rows, spec: object) -> object:
    if isinstance(spec, dict) and "tile" in spec:
        spec["tile"][1] = rows.rows(*spec["tile"])[0]
    elif isinstance(spec, dict) and "world" in spec:
        spec["world"] = rows.place(spec["world"])
    return spec


def middle(tile: list[int]) -> list[float]:
    x = sum(ROWS_X) * (tile[0] // 17) + sum(ROWS_X[: tile[0] % 17]) + ROWS_X[tile[0] % 17] / 2
    by, off = divmod(tile[1], 16)
    tall = ROWS_Y + [32] * 10
    return [x, 560 * by + sum(tall[:off]) + tall[off] / 2]


def walk(rows: Rows, recipe: dict, at: list[float]) -> list[tuple[float, float]]:
    """Lengthens the legs up and down the screen; what was added, by when it had been walked before."""
    play, added, now = recipe["playback"], [], 0.0
    x, y = at
    out = ""
    for seconds, way in re.findall(r"([\d.]+)([nsewp]|@[-\d.]+@)", play.get("walk", "")):
        long = float(seconds)
        if way in "ns":
            to = y + WALK * long * (1 if way == "s" else -1)
            more = (abs(rows.y(x, to) - rows.y(x, y)) - abs(to - y)) / WALK
            y = to
        else:
            more = 0.0
            x += WALK * long * {"e": 1, "w": -1, "p": 0}.get(way, 0)
        now += long
        if more > 0.01:
            added.append((now, more))
        out += f"{round(long + max(more, 0), 2):g}{way}"
    if play.get("walk") and re.sub(r"\s", "", play["walk"]) == "".join(
            s + w for s, w in re.findall(r"([\d.]+)([nsewp]|@[-\d.]+@)", play["walk"])):
        play["walk"] = out
    else:
        print("  walk left as it is:", play.get("walk"))
        return []
    return added


def written(value: object, indent: str = "") -> str:
    """The value as the drafting tool writes it: what fits in 120 characters is on one line."""
    line = json.dumps(value, separators=(",", ":"), ensure_ascii=False)
    if (len(line) <= 120 and indent) or not isinstance(value, (dict, list)) or not value:
        return line
    inner = indent + "  "
    if isinstance(value, dict):
        parts = [f"{inner}{json.dumps(k)}: {written(v, inner)}" for k, v in value.items()]
        return "{\n" + ",\n".join(parts) + f"\n{indent}}}"
    return "[\n" + ",\n".join(inner + written(v, inner) for v in value) + f"\n{indent}]"


def main() -> None:
    for name in sys.argv[1:]:
        path = Path(name)
        recipe = json.loads(path.read_text())
        if "context" in recipe and "front_yard_rects" in recipe["context"]:
            raise SystemExit(f"{name} is on the new blocks")
        rows = Rows(recipe)
        start = recipe["anchors"].get(recipe["setup"]["player"]["at"])
        at = middle([97, 95]) if start == "doorstep" else start.get("world") or middle(start["tile"])
        later = walk(rows, recipe, list(at))
        if "context" in recipe:
            lay(rows, recipe)
        for key, spec in recipe["anchors"].items():
            recipe["anchors"][key] = anchors(rows, spec)
        setup, play, extent = recipe["setup"], recipe["playback"], recipe["extent"]
        if "bounds" in extent:
            extent["bounds"] = rows.rect(extent["bounds"])
        for move in recipe["city"].get("tree_moves", []):
            for end in ("from", "to"):
                move[end][1] = rows.rows(*move[end])[0]
        for things in ("actors", "events", "posters", "closures"):
            for thing in setup.get(things, []):
                if isinstance(thing.get("at"), list):
                    thing["at"] = rows.place(thing["at"])
        for roof in setup.get("roof_fixtures", []):
            roof["lot"] = rows.rect(roof["lot"])
        for tile in recipe.get("draft", {}).get("include", []):
            tile[1] = rows.rows(*tile)[0]
        for seen in play.get("observations", []):
            seen["tick"] += round(TICKS * sum(more for when, more in later if when * TICKS < seen["tick"] + 1))
            if isinstance(seen.get("at"), list):
                seen["at"] = rows.place(seen["at"])
        for when in ("duration", "capture_at"):
            if when in play:
                play[when] = round(play[when] + sum(more for at_, more in later if at_ < play[when] + 0.05), 2)
        path.write_text(written(recipe) + "\n")
        print(name, play.get("walk", ""), later)


if __name__ == "__main__":
    main()
