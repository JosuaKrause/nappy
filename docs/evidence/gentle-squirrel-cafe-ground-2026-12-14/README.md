# A café's tables never stand inside a seal's van, fence or stall (gentle-squirrel)

Base commit (before): `88790397b8050b277b85aef6d4e6844d11b53245`, main as the branch was cut. After: the
branch's code commit `69710d5ac0eb70a34c1901161e729fd139e3c502` (`refs/pull/2354/head` keeps it once the branch is gone). The
record is `tools/decisions.sh gentle-squirrel`.

**The claim.** A row the day draws is no longer put down on the ground of a seal's body or the region
wall's: the meetings the height trial counted between a café's tables and a delivery van, a moving van
or roadworks are gone from the trial's own runs, and from every planned day of 18 cities by 14 days,
at the price of about half an ice cream van a day on days 2 to 8.

**Its limits.** The census reads what she sees along the trial's scripted walk, so it proves the meetings
gone on those 40 runs only; the probe counts the plan, everywhere, but by the bodies the model holds,
not by the pictures. Bodies wider than the 64px spacing (the protest's ranks, the raid van, a
roadblock's band) still touch what stands just past them, a handful of times in the 252 days; that kind
needs a reading of bodies rather than of places and is left as it is. The café beside a sack pile, which
the trial counted three times, is the city's dressing and not a placement, and is not read here.

## What is here

- `corner-before.png`, `corner-after.png`: one corner, seed 901, day 7, the trial's route, the camera held
  on world (2128, 3616) at tick 860, the moment the trial met the café inside the moving van. Before, the
  café's tables stand on the north moving van; after, the vans stand alone and the café is drawn on the
  south sidewalk four tiles west of the south van (tile (62, 116)).
- `numbers/census-before.txt`, `numbers/census-after.txt`: the trial's census over its 40 runs, every pair
  of two events that met, the runs it met in and how often.
- `numbers/shared-ground-before.txt.gz`, `numbers/shared-ground-after.txt.gz`: the probe
  `tests/probes/shared_ground.gd` over 18 cities by days 1 to 14 (252 planned days): every pair that shares
  ground by kind and day (`SG`), the first three places of each (`SGAT`, with how deep the bodies stand in
  each other), the rows a day placed (`SGROW`) and each day's count and plan hash (`SGDAY`).
- `numbers/placements-per-day.txt`: from the two probe readings, each row's mean a day before and after,
  the mean of the paired difference per city and day with its standard error, and each day's mean count.
- `numbers/planning-time.txt`: what the rule costs to plan, the escape's plan on a restart and a day's
  dawn, with the rule asking every plan of the list (the code commit above), with no rule, and with the
  rule as the branch's head has it, reading what stands kept across lists.

## How it was made

The census is the trial's `height_census.gd` (`docs/evidence/plaid-puffin-height-trial-2026-12-14/`), run
in a copy of each tree with one change made in the copy alone: a pair is counted only where both things
are events, since only events are placed by the day's rules (8169 looks either way, the trial's own
count). The car's heights it reads were made as that README says, with Blender from
`docs/evidence/rosy-dolphin-blender-car-2026-12-13/car.py`. Each of the 40 runs, in each tree:

    HC_HEIGHTS=<heights> HC_OUT=<out> HC_NAME=s<seed>-d<day> godot --headless --fixed-fps 30 --path <tree> \
        res://docs/evidence/plaid-puffin-height-trial-2026-12-14/height_census.tscn -- \
        --no-save --no-title --no-telemetry --invincible --seed <seed> --day <day> --route mark,task,calm,home

for seeds 4242, 77, 901, 555 and 31 and days 1, 3, 5, 7, 9, 11 and 13, and day 2 with
`--spawn arterial --route spawn:signal,spawn:square,spawn:landmark,home`. The corner stills come from the
same scene in the same copies, with a camera of the game's zoom held on the place from the tick named,
the screen's furniture hidden, and the view saved six ticks later, on a display (1280x720).

The probe, in each tree (the before tree is the base commit with the probe and its two-line helper
in `tests/probes/placement_probe_day.gd` copied in):

    SG_PLANS=1 tools/test.sh probes/shared_ground.gd

`SG_PLANS=1` prints every plan, which `numbers/placements-per-day.txt` compares; the plan lines are left
out of the kept readings.

The planning times are `tools/test.sh probes/escape_replan_time.gd` and `SG_SEEDS=6 SG_DAYS=2,5,8,11,14
tools/test.sh probes/shared_ground.gd` (its `SGTIME` lines), run in the branch's worktree on one machine,
one after another, the escape's three versions twice in turn; "none" is the code commit with the line
of `StreetInvalidation` that composes the rule taken out.

## What the numbers say

**The census, café pairs:** before, the café's tables met roadworks 5 times, a delivery van 3 times and a
moving van 2 times, ten meetings in five runs; after, none. The café's two meetings left are with a dog
walker and a cat passing by, the same as before. The README of the trial counts 15 for the café because
it adds those two and three with a sack pile to the ten.

**Who was placed first, at the five places** (read from the day's plan at the trial's moment): in four the
pair of a soft seal stood at dawn (seed 901 day 7 the moving van pair, seed 4242 day 5 and seed 901 day 2
the roadworks pair, seed 77 day 9 the delivery van pair) and a street's draw put the café on one of its
tiles, 0 to 32px from the body; in one (seed 555 day 5) the seal was the café pair and the draw put
roadworks on it.

**The probe:** before, 2780 pairs of standing bodies that overlap in 252 days, nearly all a drawn row
in a seal's body (the café with a seal's moving van 156 times, market stall 152, delivery van 143, café
134, roadworks 113); after, 29, each where the reach of the two bodies, measured where each stands, passes the 64px
between their places, touching by 2 to 39px (the protest's ranks, a raid van, a roadblock's band, and a
market stall or roadworks two tiles from a seal's band of the same). Walkers setting out inside a body, where it would stop her: 195 before, 6 after,
each beside a roadblock's or a car accident's band, whose reach passes the 64px. The masts' 104 pairs are the curfew loudspeaker standing
on its mast on purpose, the same before and after.

**What it costs**, from `numbers/placements-per-day.txt`: one row moves, the ice cream van, 2.52 to 2.04 a
day (paired difference -0.48, standard error 0.05), on days 2 to 8; every other row's mean moves by less
than 0.07 a day. Its wide field keeps it to the middle of an off-route street, away from the junction
boxes her line and the unused calm are kept clear at, which is where a soft seal stands. The day's mean
count falls by 0.1 events on day 1 and by 0.6 to 1.1 on days 2 to 8, and moves by under half an event
either way from day 9.

**Where the plan changes.** The rule draws on no stream, so a candidate it lets stand is built and
judged as before; what changes is the refused candidates and what the draw does instead, and from there
the rest of that day's draw: of the 26505 distinct plans before, 22791 are the same plan after. So a run
that plays a changed day plays it differently, which moves two recorded baselines (the record says
which). The probe gives the same hashes run twice.

**What it costs to plan** (`numbers/planning-time.txt`): asking every plan of the list, the escape's plan
on a restart took a median of about 369ms against 246ms with no rule, and a day's dawn a mean of 721ms
against 624ms; reading what stands kept across lists, as the branch's head does, about 285ms and 639ms,
with the same plans on the 30 days read.
