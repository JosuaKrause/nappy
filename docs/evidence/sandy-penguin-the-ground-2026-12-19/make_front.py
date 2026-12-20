"""Renders her home's front, all of it in one scene, and cuts the game's pieces out of it.

Run by Blender, with no window and nothing installed beside it:

    blender --background --factory-startup --threads 8 --python-exit-code 1 --python make_front.py -- --out DIR \
        [--only VERSION ...] [--whole FOLDER] [--samples N] [--card]

A version is the steps' sides and the garden, `stone-fence` the one that is taken. For that one DIR gets `her_steps.png`,
`her_garden_west.png`, `her_garden_east.png`, her door shut, open, sealed and sealed open, and `her_front_fine.png`, the
whole render four times finer than the game; for the others the first three and the shut door, with the version's name
after theirs. It prints how far the pieces laid together are from the whole render they are cut from. `front.json` has each piece's ground point and the shadow
the gardens throw on the sidewalk.
"""

import argparse
import json
import sys
from pathlib import Path

sys.dont_write_bytecode = True
sys.path.insert(0, str(Path(__file__).resolve().parent))

import front  # noqa: E402
from drawing import save  # noqa: E402

TAKEN = "stone-fence"
VERSIONS = ("stone-fence", "iron-fence", "stone-open")
DOORS = {"shut": (False, False), "open": (True, False), "sealed": (False, True), "sealed_open": (True, True)}
NAMES = {"steps": "her_steps", "west": "her_garden_west", "east": "her_garden_east", "door": "her_door"}


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--out", type=Path, required=True, help="the folder the pieces go to")
    parser.add_argument("--whole", type=Path, help="a folder for the whole render of each version, eight times finer")
    parser.add_argument("--only", nargs="*", choices=VERSIONS, help="these versions alone")
    parser.add_argument("--doors", nargs="*", choices=DOORS, default=list(DOORS), help="these states of the door")
    parser.add_argument("--samples", type=int, default=24, help="rays of light to a fine pixel")
    parser.add_argument("--card", action="store_true", help="render on the graphics card, through CUDA")
    options = parser.parse_args(argv)
    front.Rendered.CARD = options.card
    for folder in (options.out, options.whole):
        if folder:
            folder.mkdir(parents=True, exist_ok=True)
    listed = options.out / "front.json"
    table = json.loads(listed.read_text()) if listed.exists() else {}
    for version in VERSIONS:
        if options.only is not None and version not in options.only:
            continue
        sides, garden = version.split("-")
        end = "" if version == TAKEN else f"_{version.replace('-', '_')}"
        for state in options.doors if version == TAKEN else options.doors[:1]:
            first = state == options.doors[0]
            cut = front.Cut(front.built(sides, garden, *DOORS[state]), options.out, options.samples, not first)
            for piece, name in NAMES.items():
                if piece != "door" and not first:
                    continue
                full = f"{name}_{state}{end}" if piece == "door" else f"{name}{end}"
                save(cut.piece(piece)[0], options.out / f"{full}.png")
                table[full] = {"foot": front.foot(piece)}
            if first:
                if version == TAKEN:
                    save(front.halved(cut.whole), options.out / "her_front_fine.png")
                off, most = cut.seam()
                print(f"the pieces laid together differ from the whole in {off} pixels, by {most} of 255 at most")
                if options.whole:
                    save(cut.whole, options.whole / f"{version}.png")
            print("made", version, state, flush=True)
        table[f"shadow{end}"] = front.fallen(sides, garden, options.out)
    listed.write_text(json.dumps(dict(sorted(table.items())), separators=(",", ":")).replace('},"', '},\n"') + "\n")


if __name__ == "__main__":
    main()
