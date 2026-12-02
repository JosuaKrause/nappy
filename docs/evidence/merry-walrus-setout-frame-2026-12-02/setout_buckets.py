"""Every bucket of the park cordon's set-out frame, from the frame records of the park-cordon evidence.

  python3 setout_buckets.py CORDON_EVIDENCE_DIR

Reads each windowed run's frame record under the folder (`windowed*/N-main|change/*.record.json.gz`),
takes the frame at the set-out tick (seed 4242 614, seed 1234 1204, seed 67 2412; the record's tick is
the running sum of `physics_steps`) and prints the frame, the dev route rig's bucket (`rig_usec`: zero
in play), the frame without it, the resistance's bucket and every other bucket over 0.3 ms.
"""

import gzip
import json
import sys
from pathlib import Path

SET_OUT = {4242: 614, 1234: 1204, 67: 2412}


def main(root):
    print("| run | seed | tick | frame ms | rig ms | frame without rig ms | resistance ms | other buckets over 0.3 ms |")
    print("|---|---|---:|---:|---:|---:|---:|---|")
    for path in sorted(Path(root).glob("windowed*/*/*.record.json.gz")):
        seed = next(s for s in SET_OUT if f"seed{s}" in path.name)
        data = json.loads(gzip.decompress(path.read_bytes()))
        cols, rows = data["columns"], data["rows"]
        steps = cols.index("physics_steps")
        total, ticks = 0, []
        for row in rows:
            total += row[steps]
            ticks.append(total)
        near = [i for i, t in enumerate(ticks) if abs(t - SET_OUT[seed]) <= 3]
        if not near:
            continue
        i = max(near, key=lambda k: rows[k][cols.index("frame_usec")])
        row = rows[i]
        ms = {c[:-5]: row[j] / 1000 for j, c in enumerate(cols) if c.endswith("_usec") and c not in ("start_usec", "frame_usec", "render_cpu_usec")}
        frame = row[cols.index("frame_usec")] / 1000
        rest = ", ".join(f"{k} {v:.1f}" for k, v in ms.items() if v > 0.3 and k not in ("rig", "resistance"))
        label = f"{path.parent.parent.name}/{path.parent.name}"
        print(f"| {label} | {seed} | {ticks[i]} | {frame:.1f} | {ms.get('rig', 0):.1f} | {frame - ms.get('rig', 0):.1f} | {ms.get('resistance', 0):.1f} | {rest} |")


if __name__ == "__main__":
    main(sys.argv[1])
