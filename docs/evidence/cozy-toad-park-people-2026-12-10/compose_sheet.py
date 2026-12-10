"""Composes the park's people comparison sheet that sits beside this script.

Each figure is its two layers drawn as the game draws them: the near-white coat layer (the
`_body` file) with every colour multiplied by a coat from `Palette.COATS`, the outline included,
and the untinted `_trim` layer above it, standing on its feet anchor; a seated person's bench
(`park_bench.svg`) is drawn under the coat, as the game draws it. Beside them stand the crowd's
own walker (front view) in the same way, the playground's swing frame on a sand patch and a park
tree, all at their own size on the park's grass (`Palette.GRASS`).

Usage, from the repository root (the output is an SVG; render it with tools/svg-preview.sh):

    python3 docs/evidence/cozy-toad-park-people-2026-12-10/compose_sheet.py OUT.svg
    tools/svg-preview.sh --out DIR --scale 2 --scale 4 OUT.svg
"""

import re
import sys
from pathlib import Path

GRASS = "#6d9159"
SAND = "#d8c79a"
OUTLINE = "#3b2d32"
# Palette.COATS, in its order.
COATS = ["#6b7a8c", "#7d6a5b", "#59636e", "#8a7d6b", "#6e5f6b", "#4f5b52", "#94806a", "#5c6a76"]
STROKE = 'stroke-width="0.8" stroke-linejoin="round" stroke-linecap="round"'


def rgb(colour: str) -> tuple[int, int, int]:
    value = colour.lstrip("#")
    return int(value[0:2], 16), int(value[2:4], 16), int(value[4:6], 16)


def multiply(a: str, b: str) -> str:
    return "#" + "".join(f"{round(x * y / 255):02x}" for x, y in zip(rgb(a), rgb(b), strict=True))


def inner(svg: str) -> str:
    svg = re.sub(r"<!--.*?-->", "", svg, flags=re.S)
    svg = re.sub(r"^.*?<svg[^>]*>", "", svg, flags=re.S)
    return re.sub(r"</svg>\s*$", "", svg)


def size(svg: str) -> tuple[float, float]:
    width = re.search(r'width="([\d.]+)"', svg)
    height = re.search(r'height="([\d.]+)"', svg)
    assert width and height
    return float(width.group(1)), float(height.group(1))


def figure(base: str, feet_x: float, feet_y: float, coat: str, mirrored: bool = False,
           under: str = "") -> str:
    body = Path(f"{base}_body.svg").read_text()
    trim = Path(f"{base}_trim.svg").read_text()
    width, height = size(body)
    tinted = inner(body)
    for white in ("#ffffff", "#f2f2f2", "#e0e0e0"):
        tinted = tinted.replace(white, multiply(white, coat))
    place = (f"translate({feet_x + width / 2} {feet_y - height}) scale(-1 1)" if mirrored
             else f"translate({feet_x - width / 2} {feet_y - height})")
    below = f'<g stroke="{OUTLINE}" {STROKE}>{inner(Path(under).read_text())}</g>' if under else ""
    return (f'<g transform="{place}">{below}<g stroke="{multiply(OUTLINE, coat)}" {STROKE}>{tinted}</g>'
            f'<g stroke="{OUTLINE}" {STROKE}>{inner(trim)}</g></g>')


def whole(path: str, feet_x: float, feet_y: float) -> str:
    svg = Path(path).read_text()
    width, height = size(svg)
    return (f'<g transform="translate({feet_x - width / 2} {feet_y - height})" stroke="{OUTLINE}" '
            f'{STROKE}>{inner(svg)}</g>')


def main() -> None:
    parts = [
        figure("art/crowd/walker_front", 14, 50, COATS[0]),
        figure("art/crowd/park_stander", 40, 50, COATS[1]),
        figure("art/crowd/park_stander", 62, 50, COATS[4], mirrored=True),
        figure("art/crowd/park_sitter", 97, 50, COATS[2], under="art/crowd/park_bench.svg"),
        figure("art/crowd/park_sitter", 135, 50, COATS[6], under="art/crowd/park_bench.svg"),
        whole("art/props/swing_frame.svg", 196, 50),
        figure("art/crowd/park_child", 164, 50, COATS[3]),
        figure("art/crowd/park_child", 228, 50, COATS[7], mirrored=True),
        figure("art/crowd/park_child", 242, 50, COATS[5]),
        whole("art/props/tree_a.svg", 290, 56),
    ]
    sheet = (
        '<svg xmlns="http://www.w3.org/2000/svg" width="330" height="62" viewBox="0 0 330 62" '
        f'shape-rendering="geometricPrecision"><rect x="0" y="0" width="330" height="62" fill="{GRASS}"/>'
        f'<rect x="176" y="34" width="80" height="22" fill="{SAND}"/>{"".join(parts)}</svg>\n'
    )
    Path(sys.argv[1]).write_text(sheet)


if __name__ == "__main__":
    main()
