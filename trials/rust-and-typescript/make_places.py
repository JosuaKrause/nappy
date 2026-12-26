"""Writes built/places.json: where the editor's Godot has everybody at each second of the minute, as sums of data/truth-*.bin.

python3 trials/rust-and-typescript/make_places.py

The game's own page tells the start page where its people stand after the timed steps, and the start page compares the sums.
"""

import hashlib
import json
import struct
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
SECONDS = 60


def sums(people: int) -> list[str]:
    rows = list(struct.iter_unpack("<3f", (HERE / "data" / f"truth-{people}.bin").read_bytes()))
    # The third number of a row is how the plan stands, which the game's page does not tell.
    seconds = [rows[second * people : (second + 1) * people] for second in range(SECONDS)]
    return [hashlib.sha256(b"".join(struct.pack("<2f", x, y) for x, y, _ in rows)).hexdigest()[:16] for rows in seconds]


if __name__ == "__main__":
    if len(sys.argv) > 1:
        print(__doc__, file=sys.stdout if sys.argv[1] in ("-h", "--help") else sys.stderr)
        sys.exit(0 if sys.argv[1] in ("-h", "--help") else 2)
    places = {str(people): sums(people) for people in (200, 400, 800)}
    (HERE / "built" / "places.json").write_text(json.dumps(places) + "\n", encoding="utf-8")
