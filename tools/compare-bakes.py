#!/usr/bin/env python3
"""Lays the pictures of two bakes side by side, picture by picture: Godot's and another's.

Each folder holds what a bake writes, one PNG a group and regions.json. Every picture is put back on
its canvas from its page (a page by number through its colors) and compared as it can be seen: over
black and over white, so that a difference in a clear pixel counts for nothing and one in a faint
edge for what it shows on the darkest or the lightest ground. A pixel's difference is the largest
of the six channel differences, 0 to 255.

With --out it writes `table.tsv` (every picture drawn from an SVG, worst first), `summary.txt` and
the worst pictures as sheets: Godot's, the other's and the difference, at the size the game draws
them (zoom 2) and the part that differs most at four times that.

  tools/compare-bakes.py --godot assets/atlases/baked --ours build/bake-without-godot \\
      --out build/bake-compare
"""

from __future__ import annotations

import argparse
import json
import re
import sys
from dataclasses import dataclass
from pathlib import Path
from typing import Any

import evidence_picture
from PIL import Image, ImageChops, ImageDraw, ImageFont

# The zoom the game draws a sheet pixel at (scenes/player/stroller.tscn's camera).
GAME_ZOOM = 2
# The second view is this many times the game's size.
CLOSE = 4
# The part of a picture the close view shows, in sheet pixels a side.
WINDOW = 40
# A road-like gray under the pictures.
GROUND = (104, 104, 110, 255)
# A difference a player could see on a still picture, and one that stands out.
SEEN = 24
STRONG = 64
ROWS_A_SHEET = 10
FEATURES = (
    ("clip", r"<clipPath"),
    ("crisp", r'shape-rendering="crispEdges"'),
    ("dash", r"stroke-dasharray"),
    ("gradient", r"Gradient"),
    ("opacity", r"[\s-]opacity="),
    ("stroke", r"stroke-width"),
    ("transform", r"transform="),
)


@dataclass
class Bake:
    folder: Path
    regions: dict[str, dict[str, Any]]
    mode: str
    pages: dict[str, Image.Image]

    @classmethod
    def read(cls, folder: Path) -> Bake:
        with (folder / "regions.json").open(encoding="utf-8") as handle:
            table = json.load(handle)
        return cls(folder, table["regions"], table["mode"], {})

    def page(self, group: str) -> Image.Image:
        if group not in self.pages:
            with Image.open(self.folder / f"{group}.png") as opened:
                opened.load()
                page = opened.copy()
            colors = self.regions.get(f"{group}_colors")
            if colors is not None:
                page = colored(page, colors)
            self.pages[group] = page.convert("RGBA")
        return self.pages[group]

    def canvas(self, name: str) -> Image.Image:
        region = self.regions[name]
        x, y, w, h = region["rect"]
        at_x, at_y = region.get("at", [0, 0])
        width, height = region["size"]
        picture = Image.new("RGBA", (width, height), (0, 0, 0, 0))
        picture.paste(self.page(region["group"]).crop((x, y, x + w, y + h)), (at_x, at_y))
        return picture


def colored(numbers: Image.Image, colors: dict[str, Any]) -> Image.Image:
    """A page by number back in its colors: the number is the column of the color rows."""
    _, top, width, _ = colors["rect"]
    gray = numbers.convert("L")
    bands = []
    for part in range(4):
        row = gray.crop((0, top + part, width, top + part + 1)).tobytes()
        bands.append(gray.point([row[n] if 0 < n < width else 0 for n in range(256)]))
    return Image.merge("RGBA", bands)


@dataclass
class Difference:
    name: str
    source: str
    group: str
    size: tuple[int, int]
    drawn: int
    differing: int
    seen: int
    strong: int
    largest: int
    total: int
    one_only: int
    same_region: bool = True
    features: str = ""

    def rank(self) -> tuple[int, int, int, str]:
        return (-self.strong, -self.seen, -self.total, self.name)


def visible_difference(left: Image.Image, right: Image.Image) -> Image.Image:
    """For each pixel, the largest channel difference of the two over black or over white."""
    worst = Image.new("L", left.size, 0)
    for ground in ((0, 0, 0, 255), (255, 255, 255, 255)):
        under = Image.new("RGBA", left.size, ground)
        shown = ImageChops.difference(
            Image.alpha_composite(under, left).convert("RGB"), Image.alpha_composite(under, right).convert("RGB")
        )
        for band in shown.split():
            worst = ImageChops.lighter(worst, band)
    return worst


def measure(name: str, group: str, source: str, left: Image.Image, right: Image.Image) -> Difference:
    if left.size != right.size:
        raise ValueError(f"{name}: the canvas is {left.size} in one bake and {right.size} in the other")
    counts = visible_difference(left, right).histogram()
    painted_left = left.getchannel("A").point([0] + [255] * 255)
    painted_right = right.getchannel("A").point([0] + [255] * 255)
    return Difference(
        name=name,
        source=source,
        group=group,
        size=left.size,
        drawn=ImageChops.lighter(painted_left, painted_right).histogram()[255],
        differing=sum(counts[1:]),
        seen=sum(counts[SEEN + 1 :]),
        strong=sum(counts[STRONG + 1 :]),
        largest=max((value for value, n in enumerate(counts) if n), default=0),
        total=sum(value * n for value, n in enumerate(counts)),
        one_only=ImageChops.difference(painted_left, painted_right).histogram()[255],
    )


def sources(root: Path, mode: str) -> dict[str, tuple[str, str]]:
    """Each region name's kind of source ('svg', 'png' or 'drawn') and the path of its member."""
    with (root / "assets/atlases/membership.json").open(encoding="utf-8") as handle:
        groups = json.load(handle)["groups"]
    found: dict[str, tuple[str, str]] = {"shadows/oval": ("drawn", "")}
    for record in groups.values():
        for member in record.get("members", []) + record.get(f"members_{mode}", []):
            name = member.removeprefix("art/").rsplit(".", 1)[0]
            kind = "png"
            if member.endswith(".svg"):
                transfer = root / "art/illustrated/svg-transfer" / f"{name}.png"
                kind = "svg" if mode == "svg" or not transfer.is_file() else "png"
            found[name] = (kind, member)
    return found


def features_of(path: Path) -> str:
    text = re.sub(r"<!--.*?-->", "", path.read_text(encoding="utf-8"), flags=re.S)
    return ",".join(word for word, pattern in FEATURES if re.search(pattern, text))


def compare(godot: Bake, ours: Bake, root: Path) -> tuple[list[Difference], list[str]]:
    """Every picture's difference, and the names only one bake holds."""
    kinds = sources(root, godot.mode)
    found = []
    for name in sorted(set(godot.regions) & set(ours.regions)):
        if name.endswith("_colors"):
            continue
        kind, member = kinds.get(name, ("unknown", ""))
        difference = measure(name, godot.regions[name]["group"], kind, godot.canvas(name), ours.canvas(name))
        difference.same_region = godot.regions[name] == ours.regions[name]
        if kind == "svg":
            difference.features = features_of(root / member)
        found.append(difference)
    return found, sorted(set(godot.regions) ^ set(ours.regions))


def summary(found: list[Difference], only: list[str], tables_equal: bool) -> str:
    lines = [f"regions.json the same to the letter: {'yes' if tables_equal else 'no'}"]
    if only:
        lines.append(f"pictures in one bake only: {', '.join(only)}")
    for kind in sorted({d.source for d in found}):
        of_kind = [d for d in found if d.source == kind]
        lines.append(
            f"{kind}: {len(of_kind)} pictures; {sum(d.differing == 0 for d in of_kind)} the same as seen; "
            f"{sum(d.strong > 0 for d in of_kind)} with a pixel over {STRONG}; "
            f"{sum(d.seen > 0 and d.strong == 0 for d in of_kind)} with one over {SEEN} and none over {STRONG}; "
            f"{sum(d.seen == 0 and d.differing > 0 for d in of_kind)} differ by {SEEN} or less; "
            f"{sum(not d.same_region for d in of_kind)} with another region; "
            f"pixels drawn {sum(d.drawn for d in of_kind)}, differing {sum(d.differing for d in of_kind)}, "
            f"over {SEEN} {sum(d.seen for d in of_kind)}, over {STRONG} {sum(d.strong for d in of_kind)}"
        )
    return "\n".join(lines) + "\n"


def table(found: list[Difference]) -> str:
    rows = [
        "picture\tgroup\tcanvas\tdrawn\tdiffering\tshare%\tover24\tover64\tlargest\tmean\tdrawn_by_one"
        "\tsame_region\tsvg_uses"
    ]
    for d in sorted((d for d in found if d.source == "svg"), key=Difference.rank):
        share = 100.0 * d.differing / d.drawn if d.drawn else 0.0
        mean = d.total / d.differing if d.differing else 0.0
        rows.append(
            f"{d.name}\t{d.group}\t{d.size[0]}x{d.size[1]}\t{d.drawn}\t{d.differing}\t{share:.1f}\t{d.seen}"
            f"\t{d.strong}\t{d.largest}\t{mean:.0f}\t{d.one_only}\t{'yes' if d.same_region else 'no'}\t{d.features}"
        )
    return "\n".join(rows) + "\n"


def window_of(difference: Image.Image) -> tuple[int, int, int, int]:
    """The WINDOW-sided box holding the most difference, searched in steps of a quarter of it."""
    width, height = difference.size
    side_x, side_y = min(WINDOW, width), min(WINDOW, height)
    step = WINDOW // 4
    boxes = [
        (x, y, x + side_x, y + side_y)
        for y in [*range(0, height - side_y, step), height - side_y]
        for x in [*range(0, width - side_x, step), width - side_x]
    ]
    return max(boxes, key=lambda box: sum(value * n for value, n in enumerate(difference.crop(box).histogram())))


def enlarged(picture: Image.Image, scale: int) -> Image.Image:
    return picture.resize((picture.width * scale, picture.height * scale), Image.Resampling.NEAREST)


def shown(picture: Image.Image, scale: int) -> Image.Image:
    return enlarged(Image.alpha_composite(Image.new("RGBA", picture.size, GROUND), picture), scale)


def marked(picture: Image.Image, difference: Image.Image, scale: int) -> Image.Image:
    """The first bake's picture faded, its differing pixels red, the deeper the larger."""
    over = Image.alpha_composite(Image.new("RGBA", picture.size, GROUND), picture)
    faded = Image.blend(over, Image.new("RGBA", picture.size, (40, 40, 40, 255)), 0.6)
    strength = difference.point([0] + [min(255, 60 + v * 3) for v in range(1, 256)])
    faded.paste(Image.new("RGBA", picture.size, (255, 40, 40, 255)), (0, 0), strength)
    return enlarged(faded, scale)


def sheet(godot: Bake, ours: Bake, rows: list[Difference]) -> Image.Image:
    """One row a picture: at the game's size Godot's, ours and the difference, then the close view."""
    font = ImageFont.load_default(size=14)
    close = GAME_ZOOM * CLOSE
    gap, label = 8, 20
    cells = []
    for d in rows:
        left, right = godot.canvas(d.name), ours.canvas(d.name)
        difference = visible_difference(left, right)
        box = window_of(difference)
        small = [shown(left, GAME_ZOOM), shown(right, GAME_ZOOM), marked(left, difference, GAME_ZOOM)]
        big = [
            shown(left.crop(box), close),
            shown(right.crop(box), close),
            marked(left.crop(box), difference.crop(box), close),
        ]
        cells.append((d, small, big))
    small_width = max(small[0].width for _, small, _ in cells)
    big_width = max(big[0].width for _, _, big in cells)
    heights = [max(small[0].height, big[0].height) + label + gap for _, small, big in cells]
    width = max(3 * small_width + 3 * big_width + 7 * gap, 760)
    out = Image.new("RGB", (width, sum(heights) + label), (24, 24, 26))
    draw = ImageDraw.Draw(out)
    draw.text(
        (gap, 2),
        "Godot | without Godot | difference, at the game's size; then the part that differs most, 4 times that",
        font=font,
        fill=(255, 255, 255),
    )
    top = label
    for (d, small, big), height in zip(cells, heights, strict=True):
        draw.text(
            (gap, top),
            f"{d.name}  {d.size[0]}x{d.size[1]}  over {SEEN}: {d.seen} px, over {STRONG}: {d.strong} px, "
            f"largest {d.largest}",
            font=font,
            fill=(220, 220, 220),
        )
        for index, picture in enumerate(small):
            out.paste(picture.convert("RGB"), (gap + index * (small_width + gap), top + label))
        for index, picture in enumerate(big):
            out.paste(picture.convert("RGB"), (4 * gap + 3 * small_width + index * (big_width + gap), top + label))
        top += height
    return out


def write(out: Path, godot: Bake, ours: Bake, found: list[Difference], only: list[str], worst: int) -> None:
    equal = (godot.folder / "regions.json").read_bytes() == (ours.folder / "regions.json").read_bytes()
    out.mkdir(parents=True, exist_ok=True)
    (out / "table.tsv").write_text(table(found), encoding="utf-8")
    text = summary(found, only, equal)
    (out / "summary.txt").write_text(text, encoding="utf-8")
    print(text, end="")
    ranked = sorted((d for d in found if d.source == "svg" and d.differing), key=Difference.rank)[:worst]
    for index in range(0, len(ranked), ROWS_A_SHEET):
        part = ranked[index : index + ROWS_A_SHEET]
        destination = out / f"worst-{index + 1:02d}-{index + len(part):02d}.webp"
        evidence_picture.save_still(sheet(godot, ours, part), destination)
        print(f"wrote {destination}")


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        prog="tools/compare-bakes.py",
        description=__doc__,
        formatter_class=argparse.RawDescriptionHelpFormatter,
        allow_abbrev=False,
    )
    parser.add_argument("--godot", type=Path, required=True, help="the folder of Godot's bake")
    parser.add_argument("--ours", type=Path, required=True, help="the folder of the other bake")
    parser.add_argument("--out", type=Path, required=True, help="where the table, the summary and the sheets go")
    parser.add_argument("--root", type=Path, default=Path(), help="the repository both bakes read (default: here)")
    parser.add_argument("--worst", type=int, default=20, help="how many pictures the sheets show (default: 20)")
    return parser


def main(argv: list[str] | None = None) -> int:
    args = build_parser().parse_args(argv)
    try:
        godot, ours = Bake.read(args.godot), Bake.read(args.ours)
        found, only = compare(godot, ours, args.root)
        write(args.out, godot, ours, found, only, args.worst)
    except (OSError, ValueError, KeyError) as error:
        print(f"tools/compare-bakes.py: {error}", file=sys.stderr)
        return 1
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
