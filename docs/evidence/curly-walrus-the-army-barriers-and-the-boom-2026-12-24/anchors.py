"""Writes the middles of the pictures in `src/events/data/barrier_kit.gd` from the `things.json` a render left:

    uv run python anchors.py DIR/things.json
"""

import json
import re
import sys
from pathlib import Path

KIT = Path(__file__).resolve().parents[3] / "src/events/data/barrier_kit.gd"
ENTRY = re.compile(r'Picture\.new\("(\w+)", Vector2\([\d., ]+\), Vector2\([\d., ]+\)(, "(\w+)")?\)')


def main() -> None:
    things = json.loads(Path(sys.argv[1]).read_text())

    def written(found: re.Match[str]) -> str:
        name, of = found[1], found[3] or found[1]
        if name not in things:
            return found[0]
        (x, y), (sx, sy) = things[name]["foot"], things[of]["shadow"]
        return f'Picture.new("{name}", Vector2({x:.1f}, {y:.1f}), Vector2({sx:.1f}, {sy:.1f}){found[2] or ""})'

    text = KIT.read_text()
    KIT.write_text(ENTRY.sub(written, text))
    print("changed" if KIT.read_text() != text else "as they were")


if __name__ == "__main__":
    main()
