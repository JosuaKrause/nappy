# The garbage in the running game

For the queue entry curly-walrus, step 8: "in the end nothing in the game should be flat -- everything should have a blender model for it"
(inbox #2736 in amber-marten). The models are those of `curly-walrus-garbage-sacks-and-litter-2026-12-24`.

**Claim.** The sacks, the heaps and the litter of the later days are the modelled ones, they lean on their wall, a place gathers more over
the days, none stands in what the day puts down, before a door or on a street tree's pit, and none lies over a place a chalk mark may stand.
**Limits.** The pictures are seed 4242 at places a probe picks: her put beside the garbage, the day's crowd and events as they are, the
screen's own furniture hidden, the light near dusk set by the probe. The counts are planned days, their units drawn one after another,
and not walks. Looked at on a computer and not on a phone.

| Picture | What it shows |
|---|---|
| `one-place-days-7-9-13.webp` | One tile's garbage on days 7, 9 and 13; on day 9 a restaurant stands there and the heap beside it |
| `day-6.webp` | Day 6, the day of the first chalk mark: the first few sacks before houses |
| `day-7.webp`, `day-9.webp` | A lower sidewalk and an alley on day 7; sidewalks and an alley on day 9 |
| `day-13-four-sidewalks.webp` | The upper and the lower sidewalk of a street running across, the left and the right one of a street running up |
| `day-13-near-dusk.webp` | Three places of day 13 near dusk |
| `the-chalk-marks-stay-in-sight.webp` | The day's chalk mark on day 11 in cities 401, 410, 427 and 428, where a heap lay over most of it before the pictures were asked |
| `an-eaten-apple.webp` | An eaten apple on the sidewalk, day 13, as large as on the screen and three times as large |
| `she-walks-through-a-large-heap.webp` | She walks through a large heap on day 13, before it on an upper sidewalk and behind it on a lower one: it has no body |

All as large as on the screen.

## How much garbage a day has

Six cities a day (`tests/probes/curly_walrus_garbage_ground.gd`). "Before" is main at d8fa8a9e022f34fd3db055c423fb3a57972cb737, where a
place that rolls garbage has it whatever stands there.

| Day | Before | of them inside a body | Now | of them inside a body | twos | small heaps | large heaps |
|---|---|---|---|---|---|---|---|
| 5 | 63 | 1 | 63 | 0 | 4 | 0 | 0 |
| 6 | 129 | 0 | 834 | 0 | 60 | 0 | 0 |
| 7 | 2312 | 335 | 2267 | 0 | 236 | 0 | 0 |
| 9 | 3728 | 308 | 3669 | 0 | 49 | 571 | 0 |
| 11 | 5214 | 506 | 5094 | 0 | 99 | 1140 | 0 |
| 13 | 6631 | 688 | 6369 | 0 | 156 | 1052 | 794 |
| 14 | 7366 | 698 | 7083 | 0 | 219 | 1289 | 958 |

- **As dirty as before**: 96 to 100 of every 100 sacks and piles are kept, since one whose place is taken stands up to three tiles further on.
- **A single sack is smaller than the old one** (16 pixels wide for 28), as large as a full one is beside her, and a large heap twice as wide as
  the old pile.
- Working it out takes 0.1 to 0.3 s of a day's start with the machine busy, half of it the rolls that main makes too. A row put down as she
  walks takes at most 2.6 ms to make way for, over 12 planned days.

**No picture hides a mark.** Of the places a chalk mark may stand in six cities, before the pictures were asked 51 of 571 lay under a sack or
a heap on day 7, 99 of 572 on day 9, 141 of 576 on day 11 and 185 of 579 on day 13, the worst with 97 of 100 of the mark covered. Now none does on
any of the seven days, nor in 36 cities on day 11 (from city 400).

**In the running game** her place was moved across city 777 at 4 px a tick: 8 pieces of garbage came or went on day 9 and 17 on day 13 for rows put
down later, the nearest 1516 px from her.

Before houses sacks stand from day 6 now, a few of them, so that day has 834 where it had 129 in the alleys alone.

## The days beside main's

Thirty cities by days 6 to 14, 270 planned days: every plan, every route tree and every closed tile the same as main's, by fingerprint
(`tests/probes/curly_walrus_day_prints.gd`, run on both).

**The tick on day 13** (`tests/probes/curly_walrus_garbage_tick.gd`, her walking up and down her street, seed 4242, no picture drawn), the middle
of 1200 in ms, seven runs of each, one after the other on a busy machine: 13.4, 13.9, 14.2, 13.0, 10.4, 10.4, 13.2, and on main 12.9, 12.3, 12.8,
11.3, 10.2, 11.1, 13.1. With no garbage put out at all it is 12.0, 10.6 and 12.1. Nothing here runs in a tick, and the runs differ by more
than the two do. **The garbage's page** is 0.17 MB in memory, on the days from 5 on; the page the old pictures were on keeps its size.

## Make it again

```bash
# once each with AT=0, 1 and 3 and DAY=6, 7, 9 and 13, and with TILE=108,29 for the first picture
DAY=13 AT=0 SHOTS=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn -- probes/curly_walrus_garbage_in_game.gd
uv run python docs/evidence/curly-walrus-the-garbage-in-the-game-2026-12-24/sheets.py --out <file.webp> --box 300,60,980,560 --columns 2 <captures>
# the marks: MODE=marks DAY=11 SEEDS=401,410,427,428, box 340,110,940,610, 2 columns; the heap: MODE=through DAY=13 SEEDS=4242, box
# 380,180,900,560, 3 columns; the apple: MODE=apple DAY=13 SEEDS=4242, cut by hand and laid beside itself three times as large
MODE=marks DAY=11 SEEDS=401 SHOTS=<folder> godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn -- probes/curly_walrus_garbage_and_marks.gd
DAYS=9 FROM=0 CITIES=6 tools/test.sh probes/curly_walrus_garbage_ground.gd
DAYS=9 FROM=0 CITIES=30 tools/test.sh probes/curly_walrus_day_prints.gd  # on both branches
```
