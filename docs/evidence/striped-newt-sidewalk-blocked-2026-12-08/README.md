# striped-newt: which thing asks for the "sidewalk is blocked" thought after the dog walker crossing

Evidence of the record `docs/decisions/2026-12-07-striped-newt.md`.

**It proves** the counts below for the probe's bare crossing walk of day 1 (`tests/probes/dotted_hare_glow_cross.gd`: the walk crosses at the crosswalk when the dog walker's thought goes up) over 450 game seeds (1 to 150 and 1000 to 1299), and seven played walks, each a burst of the thought "The sidewalk is blocked. Let's cross the street." going up. **It does not prove** how often a player meets any of it: the probe's walker has no physics (it goes through bodies), no crowd and fixed 0.1 s steps, and a played walk is an open-loop script, so the thought went up at another second than the probe's for the same seed.

## Revisions

- Main at `aab58f4bb`. The probe sweeps ran at `8e77cb5da` (the probe's two additions, `BLOCKED` at `b65ae17b8` and `FIRSTASK` at `8e77cb5da`, nothing under `src/` changed).
- The played walks of seeds 6, 20, 23, 46, 150 and 1195 ran at `8e77cb5da`; seed 1's at `b65ae17b8` (the run folder's name says so). `src/` is the same at both.

## What is kept, and why

- `probe/seeds-1-150.txt`, `probe/seeds-1000-1299.txt`: the probe's `BLOCKED` line of each crossing walk (the second the thought goes up, her tile, the way across it points, `BACK` or `ONWARD` of the crossing at the dog walker, and the bodies that ask: row, tile, distance), its `FIRSTASK` line (the first tick after the crossing that the watcher asks, what holds the line then, and the asker), and the summaries (`BLOCKEDSUMMARY`, `BLOCKEDROWS`, `BLOCKEDSETS`, `BLOCKEDROWWAY`, `BLOCKEDNONE`, `FIRSTASKSUMMARY`, `FIRSTASKROWS`, `FIRSTASKSETS`, `FIRSTASKHOLDERS`). The route's-line walks print their summaries too (the thought goes up on 5 of 450, with no crossing); their per-walk lines are left out. Every number in the record is counted from these files.
- `bursts/<run folder>/`: one folder per played walk, named as the run folder is. Each holds `sheet-every-third-frame.png` (twelve of the burst's 36 frames, with their frame number and elapsed second; the HUD line at the bottom of each frame is the thought's text), `burst.json` (the frame timing) and `cues.txt` (the run log's lines that place the burst: the day's tutorial slots, the dog walker's thought, her crossing, the stall near, the thought's coming and going). Seeds 1, 6, 20, 23 and 150 are walks the market stall asks on; seeds 46 and 1195 are walks where the day's market stall has no tile and a thing ten tiles ahead asks. Seeds 20, 23 and 150 are the probe's rows cafe tables, leaf blower and delivery van: in play the stall asks on each. A failed first try of each is not kept (a first burst that began after the thought was up, a first script with no stand that crossed before the dog walker's thought).
- `bursts/walk-scripts.txt`: the seven commands.

Footprint: 25 files, about 2.9 MB, the largest 405,131 bytes.

## Commands

```sh
GLOW_SEEDS=1:150    tools/test.sh probes/dotted_hare_glow_cross.gd   # about 9 minutes bare
GLOW_SEEDS=1000:1299 tools/test.sh probes/dotted_hare_glow_cross.gd  # about 24 minutes bare
# the played walks: bursts/walk-scripts.txt (no --invincible, so the run log carries the game's clock)
```

Both ranges print the per-walk lines; `grep -E '^(BLOCKED|FIRSTASK)'` keeps these files' lines. The sheets were made from each burst's frames with a scratch Pillow script (every third frame, 480 by 270 each).

## Limits

- **The probe's walker goes through bodies**, so what the thought is up for in the probe (`BLOCKED`) can be a thing farther along than the one that asked first (`FIRSTASK`): the stall asks as she steps off the crosswalk, the dog walker's thought still holds the line, and by the time it is down she has walked through the stall and a thing ten tiles ahead asks. A played walk cannot go through the stall, and the stall asks (seeds 1, 6, 20, 23, 150). So the record's counts of what asks are `FIRSTASK`'s, and `BLOCKED`'s are kept to show the difference.
- **A played walk is open loop.** Its seconds are the game's own and differ from the probe's (the dog walker's thought at 4.4 to 5.3 s against the probe's 4.4 to 5.0 s, the thought at 8.5 to 9.5 s against 8.8 to 10.3 s); the order (the dog walker's thought, the crossing, the stall's thought) is the probe's. Seed 23's burst began at 7.5 s and the thought went up at 9.4 s (an earlier try had it at 7.8 s); the others began 0.3 s before it.
- **`BACK`** is the direction of the way across the thought points against the way she crossed at the dog walker (opposite unit steps): the same street, back over it, on every walk of the 372 that crossed.
- **A frame proves the one moment it shows.** The sheets hold a selection of every burst, and the frames after the thought's second or so are the script walking on, not a player's choice.
