
import gzip, json, re, sys
from pathlib import Path
S = Path(sys.argv[1])  # a folder holding headless-laps/ with the lap run's records (not kept in the repository)
print("# Headless records at the mark's touch ticks\n")
print("Source: the frame records of the first lap run (`headless-laps-1`, headless, instrumented checkout; the records themselves are not kept). A touch is the tick of a `res.complete_the_contact` lap (record tick = lap tick - 10); the row is the frame at that tick or the next. `physics_tail` is the largest in the run elsewhere, outside the touch ticks.\n")
print("| day | seed | step | touch tick | physics_tail at it ms | resistance ms | frame ms | largest physics_tail of the run elsewhere ms |")
print("|---|---:|---:|---:|---:|---:|---:|---:|")
res = json.loads((S / "headless-laps/results.json").read_text())
for e in res:
    if e["day"] not in (8, 10, 11, 12): continue
    log = (S / "headless-laps" / (e["label"] + ".log")).read_text(errors="replace")
    touches = []
    for line in log.splitlines():
        for part in line.split("[SPIKE] ")[1:]:
            m = re.match(r"res\.complete_the_contact ([\d.]+)ms tick=(\d+) step (\d+)", part)
            if m: touches.append((int(m.group(2)) - 10, int(m.group(3))))
    d = json.loads(gzip.decompress((S / "headless-laps" / (e["label"] + ".record.json.gz")).read_bytes()))
    c = d["columns"]; rows = d["rows"]
    tick = 0; frames = []
    for r in rows:
        tick += r[c.index("physics_steps")]
        frames.append((tick, r[c.index("physics_tail_usec")] / 1000, r[c.index("resistance_usec")] / 1000, r[c.index("frame_usec")] / 1000))
    near = set()
    for t, step in touches:
        hit = [f for f in frames if t - 1 <= f[0] <= t + 1 and f[3] > 0]
        f = max(hit, key=lambda f: f[1]) if hit else None
        if f:
            near.add(f[0]); near.add(f[0] + 1); near.add(f[0] - 1)
    other = max((f[1] for f in frames if f[0] not in near and f[0] > 30), default=0)
    for t, step in touches:
        hit = [f for f in frames if t - 1 <= f[0] <= t + 1]
        f = max(hit, key=lambda f: f[1]) if hit else None
        if f:
            print(f"| {e['day']} | {e['seed']} | {step} | {t} | {f[1]:.1f} | {f[2]:.1f} | {f[3]:.1f} | {other:.1f} |")
