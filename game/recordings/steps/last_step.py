"""Holds the last step of a walk that was recorded against the one of the same walk with nothing heard."""

import sys
from pathlib import Path

# Read off the things and not heard, so both plays have them.
READ = ["her", "camera", "baby", "day", "walkers", "cars", "events", "warnings", "draws"]
FINGERPRINT = 8
QUESTION_PRINT = 10
WIDTHS = {"f32": 4, "f64": 8, "i32": 4, "u32": 4, "u8": 1, "word": 4}


def last_step(path: Path) -> dict[str, bytes]:
    """Give the bytes of each group in the last step of the walk in `path`."""
    data = path.read_bytes()
    assert data[:4] == b"NWLK", path
    behind = 12 + int.from_bytes(data[8:12], "little")
    groups: list[tuple[str, int]] = []
    for line in data[12:behind].decode().splitlines():
        cells = line.split("\t")
        if cells[0] == "group":
            groups.append((cells[1], sum(WIDTHS[cell.split(":")[1]] for cell in cells[2:])))
    step: dict[str, bytes] = {}
    at = behind
    while data[at : at + 1] != b"E":
        if data[at : at + 1] == b"W":
            at += 7 + int.from_bytes(data[at + 5 : at + 7], "little")
            continue
        at += 5
        for name, width in groups:
            kind, start = data[at], at
            at += 1
            if kind == 2:
                continue
            count = int.from_bytes(data[at : at + 4], "little")
            at += 4 + (FINGERPRINT if kind == 0 else count * (width if kind == 1 else QUESTION_PRINT))
            step[name] = data[start:at]
    return step


def main() -> int:
    """Name each group that differs."""
    if len(sys.argv) != 3 or sys.argv[1].startswith("-"):
        print("usage: last_step.py WITH WITHOUT", file=sys.stderr)
        return 0 if sys.argv[1:] in (["--help"], ["-h"]) else 2
    one, two = (last_step(Path(word)) for word in sys.argv[1:])
    differs = [name for name in READ if one.get(name) is None or one.get(name) != two.get(name)]
    for name in differs:
        print(f"last_step.py: {name} is another with the recorder than without it")
    if not differs:
        print(f"last_step.py: the same with the recorder and without it: {', '.join(READ)}")
    return 1 if differs else 0


if __name__ == "__main__":
    sys.exit(main())
