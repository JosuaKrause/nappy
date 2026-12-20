"""One line a frame record (`--frame-record`): how often the scenery was redrawn and what a frame cost.

    uv run python park_times.py RECORD.json ...

Only the frames of the last twenty seconds are read, in which she stands in the park.
"""

import json
import sys
from pathlib import Path

STANDING = 20e6

if __name__ == "__main__":
    if len(sys.argv) < 2 or sys.argv[1] in ("-h", "--help"):
        sys.exit(__doc__)
    for name in sys.argv[1:]:
        record = json.loads(Path(name).read_text())
        column = record["columns"].index
        drawn = [row for row in record["rows"] if row[column("drawn")]]
        end = drawn[-1][column("start_usec")]
        rows = [row for row in drawn if row[column("start_usec")] >= end - STANDING]
        seconds = sum(row[column("frame_usec")] for row in rows) / 1e6
        work = sorted(row[column("frame_usec")] - row[column("wait_usec")] for row in rows)

        def mean(what, rows=rows, column=column):
            return sum(row[column(what)] for row in rows) / len(rows)

        places = {(round(row[column("player_x")]), round(row[column("player_y")])) for row in rows}
        print(
            f"{Path(name).stem}: {len(rows)} frames at {sorted(places)[:2]},"
            f" scenery redraws {mean('draws_scenery') * len(rows) / seconds:.1f}/s,"
            f" rest of the process step {mean('process_rest_usec') / 1000:.3f} ms,"
            f" draw {mean('draw_usec') / 1000:.3f} ms, render {mean('render_usec') / 1000:.3f} ms,"
            f" draw calls {mean('draw_calls'):.0f}, objects {mean('render_objects'):.0f},"
            f" work median {work[len(work) // 2] / 1000:.2f} ms, 95th {work[len(work) * 95 // 100] / 1000:.2f} ms"
        )
