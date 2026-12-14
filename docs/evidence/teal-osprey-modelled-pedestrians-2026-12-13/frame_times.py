"""One line a frame record (`--frame-record`): how often the crowd was redrawn and what a frame cost.

    uv run python frame_times.py RECORD.json ...

The first 120 drawn frames are left out. `redraw` is the time after the physics step, in which the
redraws the crowd asked for run; `work` is a frame without its idle time.
"""

import json
import sys
from pathlib import Path

WARMUP = 120

if __name__ == "__main__":
    if len(sys.argv) < 2 or sys.argv[1] in ("-h", "--help"):
        sys.exit(__doc__)
    for name in sys.argv[1:]:
        record = json.loads(Path(name).read_text())
        column = record["columns"].index
        rows = [row for row in record["rows"] if row[column("drawn")]][WARMUP:]
        seconds = sum(row[column("frame_usec")] for row in rows) / 1e6
        work = sorted(row[column("frame_usec")] - row[column("wait_usec")] for row in rows)

        def mean(what, rows=rows, column=column):
            return sum(row[column(what)] for row in rows) / len(rows)

        print(
            f"{Path(name).stem}: {len(rows)} frames,"
            f" crowd redraws {mean('draws_crowd') * len(rows) / seconds:.0f}/s,"
            f" redraw {mean('physics_tail_usec') / 1000:.2f} ms, crowd tick {mean('crowd_usec') / 1000:.2f} ms,"
            f" draw {mean('draw_usec') / 1000:.2f} ms, render {mean('render_usec') / 1000:.2f} ms,"
            f" draw calls {mean('draw_calls'):.0f},"
            f" work median {work[len(work) // 2] / 1000:.2f} ms, 95th {work[len(work) * 95 // 100] / 1000:.2f} ms"
        )
