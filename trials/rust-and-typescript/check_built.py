"""Whether the built pages belong to the sources beside them. `--write` notes the sources' sum after a build.

python3 trials/rust-and-typescript/check_built.py
"""

import hashlib
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
NOTE = HERE / "built" / "SOURCES.sha256"
SOURCES = (
    "shared",
    "typescript",
    "rust",
    "godot",
    "pages",
    "data",
    "package.json",
    "package-lock.json",
    "build.sh",
    "make_pictures.py",
    "make_places.py",
)
LEFT_OUT = {"target", "node_modules", ".out"}


def files(root: Path) -> list[Path]:
    found = [root] if root.is_file() else [path for path in root.rglob("*") if path.is_file()]
    return sorted(path for path in found if not LEFT_OUT & set(path.relative_to(HERE).parts))


def sum_of_the_sources() -> str:
    total = hashlib.sha256()
    for source in SOURCES:
        for path in files(HERE / source):
            total.update(str(path.relative_to(HERE)).encode() + b"\0" + hashlib.sha256(path.read_bytes()).digest())
    return total.hexdigest()


def sum_of_the_built() -> str:
    total = hashlib.sha256()
    for path in sorted(path for path in (HERE / "built").rglob("*") if path.is_file() and path != NOTE):
        total.update(str(path.relative_to(HERE)).encode() + b"\0" + hashlib.sha256(path.read_bytes()).digest())
    return total.hexdigest()


def main(argv: list[str]) -> int:
    if argv in (["--help"], ["-h"]):
        print(__doc__)
        return 0
    if argv == ["--version-of-the-sources"]:
        print(sum_of_the_sources()[:10])
        return 0
    if argv not in ([], ["--write"]):
        print(__doc__, file=sys.stderr)
        return 2
    now = f"{sum_of_the_sources()} sources\n{sum_of_the_built()} built\n"
    if argv == ["--write"]:
        NOTE.write_text(now, encoding="utf-8")
        return 0
    if not NOTE.is_file() or NOTE.read_text(encoding="utf-8") != now:
        print(
            "the trial's built pages are not of these sources: run trials/rust-and-typescript/build.sh", file=sys.stderr
        )
        return 1
    print("the trial's built pages belong to their sources")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
