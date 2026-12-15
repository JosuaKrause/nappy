"""Runs a script of the firefighters' folder as if it stood in this one, so that it reads this folder's `layout.json`.

    blender --background --factory-startup --python here.py -- firefighter.py --out DIR
    uv run python here.py water.py --renders DIR

`docs/evidence/burning-building-firefighters-2026-12-14/` lays its men, its hose and its water by the `layout.json`
beside its scripts, for a truck the size it is today. This folder's `layout.json` is the same scene round the truck at
real size (`firetruck.py --layout` writes it). The script is read from its own folder and not changed; only the file it
believes it is, and so the folder it reads `layout.json` from, is this one. Everything else it reads it finds where it
always does, beside this folder.
"""

import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
FIREFIGHTERS = HERE.parent / "burning-building-firefighters-2026-12-14"


def main():
    after = sys.argv.index("--") + 1 if "--" in sys.argv else 1
    if len(sys.argv) <= after or sys.argv[after] in ("-h", "--help"):
        print(__doc__)
        sys.exit(0)
    name = sys.argv.pop(after)
    if name not in ("firefighter.py", "water.py"):
        sys.exit(f"here.py: runs firefighter.py or water.py, not {name}")
    if after == 1:
        sys.argv[0] = name
    source = FIREFIGHTERS / name
    code = compile(source.read_text(), str(HERE / name), "exec")
    exec(code, {"__name__": "__main__", "__file__": str(HERE / name)})


main()
