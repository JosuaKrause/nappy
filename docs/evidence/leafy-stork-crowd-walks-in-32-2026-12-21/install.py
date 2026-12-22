"""Puts the crowd's walk of 32 pictures, and the shadow of each, where the game reads them, from what `render.py` wrote.

    uv run --with numpy python install.py --from DIR [--check]

Run from the repository's root, on the game's walk of 8 pictures. Picture n of the 8 is picture 4n of the 32 and keeps its file
as it is, moved with `git mv`: this Blender draws a few pixels of them a shade apart from the files the game has, which are the
ones the player has seen. The other 24 of each walk are copied from the render, and every new name is written into
`assets/atlases/membership.json`. It prints how far today's pictures are from the render's; `--check` does that alone.
"""

import argparse
import json
import shutil
import subprocess
from pathlib import Path

import numpy as np
from PIL import Image

ART = Path("art/illustrated")
MEMBERS = Path("assets/atlases/membership.json")
WALKS = ("by_hand", "library")
VIEWS = ("front", "back", "side", "front_diagonal", "back_diagonal")
WAYS = ("east", "south-east", "south", "south-west", "west", "north-west", "north", "north-east")
BEFORE, PICTURES = 8, 32


def families():
    """The game's folder, the render's, the group of the page and the names before the picture's number."""
    bodies = [f"walker_{view}_{layer}_{walk}" for view in VIEWS for layer in ("body", "trim") for walk in WALKS]
    shadows = [f"walker_{way}_{walk}" for way in WAYS for walk in WALKS]
    return (("crowd-walkers", "pictures", "crowd", bodies), ("long-shadows", "shadows", "shadows", shadows))


def main():
    parser = argparse.ArgumentParser(prog="install.py", description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--from", type=Path, required=True, dest="made", help="the folder render.py wrote")
    parser.add_argument("--check", action="store_true", help="compare alone and change nothing")
    options = parser.parse_args()
    members = json.loads(MEMBERS.read_text())
    for folder, made, group, names in families():
        apart, most, size = [], 0, None
        for name in names:
            for n in range(BEFORE):
                old = Image.open(ART / folder / f"{name}_{n}.png").convert("RGBA")
                new = Image.open(options.made / made / f"{name}_{4 * n}.png").convert("RGBA")
                if old.size != new.size:
                    raise SystemExit(f"{name}_{n} is {old.size} and the render {new.size}")
                off = np.abs(np.asarray(old).astype(int) - np.asarray(new)).max(axis=2)
                apart.append(int((off > 0).sum()))
                most = max(most, int(off.max()))
                size = old.size
        same = sum(count == 0 for count in apart)
        print(f"{folder}: {len(apart)} pictures of {size}, {same} the same, at most {max(apart)} pixels apart, by {most} of 255")
        if options.check:
            continue
        listed = members["groups"][group]["members"]
        family = str(ART / folder / "walker_")
        first = next(at for at, member in enumerate(listed) if member.startswith(family))
        kept = {member for member in listed if member.startswith(family) and member.endswith("_stand.png")}
        walked = {str(ART / folder / f"{name}_{n}.png") for name in names for n in range(PICTURES)}
        after = [member for member in listed[first:] if not member.startswith(family)]
        members["groups"][group]["members"] = listed[:first] + sorted(kept | walked) + after
        for name in names:
            for n in reversed(range(1, BEFORE)):
                subprocess.run(["git", "mv", ART / folder / f"{name}_{n}.png", ART / folder / f"{name}_{4 * n}.png"], check=True)
            for n in range(PICTURES):
                path = ART / folder / f"{name}_{n}.png"
                if n % 4:
                    shutil.copyfile(options.made / made / path.name, path)
    if not options.check:
        MEMBERS.write_text(json.dumps(members, indent=2) + "\n")


if __name__ == "__main__":
    main()
