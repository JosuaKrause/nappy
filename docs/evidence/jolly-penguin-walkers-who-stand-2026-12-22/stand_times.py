"""One line a frame record (`--frame-record`): how often the crowd was redrawn and what a frame cost.

    uv run python stand_times.py RECORD.json ...

Only the last twenty seconds of each record are read. A second is a second of the game, `FRAMES_A_SECOND` frames, since the
runs are made with `--fixed-fps` at that rate.
"""

import json
import sys
from pathlib import Path

FRAMES_A_SECOND = 60
READ = 20 * FRAMES_A_SECOND


def main() -> None:
    if len(sys.argv) < 2 or sys.argv[1] in ("-h", "--help"):
        sys.exit(__doc__)
    for name in sys.argv[1:]:
        record = json.loads(Path(name).read_text())
        column = record["columns"].index
        rows = [row for row in record["rows"] if row[column("drawn")]][-READ:]
        work = sorted(row[column("frame_usec")] - row[column("wait_usec")] for row in rows)

        def total(what, rows=rows, column=column):
            return sum(row[column(what)] for row in rows)

        print(
            f"{Path(name).stem}: {len(rows)} frames,"
            f" crowd redraws {total('draws_crowd') * FRAMES_A_SECOND / len(rows):.2f}/s,"
            f" rest of the process step {total('process_rest_usec') / len(rows) / 1000:.3f} ms,"
            f" draw {total('draw_usec') / len(rows) / 1000:.3f} ms,"
            f" render {total('render_usec') / len(rows) / 1000:.3f} ms,"
            f" draw calls {total('draw_calls') / len(rows):.0f},"
            f" work median {work[len(work) // 2] / 1000:.2f} ms, 95th {work[len(work) * 95 // 100] / 1000:.2f} ms"
        )


if __name__ == "__main__":
    main()
