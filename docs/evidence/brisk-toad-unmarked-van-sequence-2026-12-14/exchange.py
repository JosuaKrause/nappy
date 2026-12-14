"""Puts the modelled van, the modelled guard and the van's sliding door into a checkout of the game.

    uv run python exchange.py --van DIR --guard DIR --game DIR

`--van` is what `render_van.py` wrote, `--guard` what `render_guard.py` wrote, and `--game` a checkout at the commit the
README names, made for this and thrown away afterwards: nothing of it is ever committed. It copies the pictures in, adds
them to the atlas pages' list, and applies `exchange.patch` from beside this file. The README
says what the patch changes.
"""

import argparse
import json
import shutil
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
OPEN = 5  # the door's fifth picture is the open one, after four on its way


def van_pictures(van):
    """Every picture of the van by the name the patch draws it by."""
    for folder in sorted(path for path in van.iterdir() if path.is_dir()):
        side, _, step = folder.name.partition("_")
        for path in sorted(folder.glob("unmarked_van_*_body.png")):
            way = path.stem.removeprefix("unmarked_van_").removesuffix("_body")
            wheels = path.with_name(f"unmarked_van_{way}_wheels.png")
            if folder.name == "shut":
                yield path, f"shut_{way}"
                yield wheels, f"wheels_0_{way}"
            elif side == "wheel":
                yield wheels, f"wheels_{step}_{way}"
            else:
                state = f"{side}_{step or OPEN}"
                yield path, f"{state}_{way}"
                yield wheels, f"wheels_{state}_{way}"


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--van", type=Path, required=True, help="the folder render_van.py wrote")
    parser.add_argument("--guard", type=Path, required=True, help="the folder render_guard.py wrote")
    parser.add_argument("--game", type=Path, required=True, help="the checkout to change")
    options = parser.parse_args()
    art = "art/illustrated"
    put = {"events": [], "shadows": []}

    def keep(path, name, group):
        to = options.game / art / name
        to.parent.mkdir(parents=True, exist_ok=True)
        shutil.copyfile(path, to)
        put[group].append(f"{art}/{name}")

    for path, name in van_pictures(options.van):
        keep(path, f"unmarked_van/{name}.png", "events")
    for path in sorted((options.van / "shut" / "shadow").glob("unmarked_van_*.png")):
        keep(path, f"long-shadows/{path.name}", "shadows")
    for path in sorted((options.guard / "guard").glob("*.png")):
        keep(path, f"guard/{path.name}", "events")
    for path in sorted((options.guard / "long-shadows").glob("*.png")):
        keep(path, f"long-shadows/{path.name}", "shadows")
    listed = options.game / "assets/atlases/membership.json"
    pages = json.loads(listed.read_text(encoding="utf-8"))
    for group, names in put.items():
        members = pages["groups"][group]["members"]
        members += [name for name in names if name not in members]
        members.sort()
    listed.write_text(json.dumps(pages, indent=2) + "\n", encoding="utf-8")
    subprocess.run(["git", "-C", str(options.game), "apply", str(HERE / "exchange.patch")], check=True)
    print(", ".join(f"{len(names)} pictures to the {group} page" for group, names in put.items()))


if __name__ == "__main__":
    main()
