# The crowd beside a parked van, main and curly-marmot C

**The claim:** with step C of curly-marmot (a sidewalk lane whose line lies in a strip under her 28 px beside a body is
shut to the crowd's walkers), walkers no longer slip by behind a van parked on a street running across, where it leaves
20 px on today's sidewalk of 64 and 27 px on the player's of 72; they turn round short of it. Nothing piles up at a
van. The crowd's step is a few tenths of a percent over main's, inside the spread of main's own runs (`timing.txt`).

**Its limits:** the stills are one van on one street of one city (seed 7132, day 2), the crowd started round it and
photographed whenever a walker was on its sidewalk within 72 px of it, so they are a selection of moments, not a
sample. The figures are of hand-drawn streets and of 24 parked bodies on 4 generated cities, not of a played day. The
black band at the bottom of each still is the block south of the street, which the probe's hidden layers leave
undrawn.

**Where:** main at 948017aedf39347c29da341ddb3c7b152752272d; this branch at 52a093d0b5fae6ce845d270b17ad479648410bfa
(and `refs/pull/N/head` of its pull request, N as the pull request names it) for the stills and `beside-vans.txt`, at
7e9619afb7a65855bb701a8a8bb8c7c4f781afc9 for `real-days.txt`, and as `timing.txt` says for each series of times. The
probes were copied into a detached checkout of main to run there.

## The files

Footprint: 7 files.

- `sheet-1.png`, `sheet-2.png`: the eight stills of each run, main above and this branch below, four to a sheet, each
  640 by 300 screen px round the van (the camera's zoom makes that about 320 by 150 px of the street). Main's walkers
  go along the curb between the van and the road; this branch's turn round at it.
- `stills.txt`: each still's time and where each walker beside the van stood, px along from its middle and px into its
  sidewalk from the curb.
- `beside-vans.txt`: `tests/probes/curly_marmot_crowd_beside_vans.gd` on main and here: a delivery van on each sidewalk
  of a street up and one across, on today's streets and the player's, three mornings of a minute each. `narrow` is
  walker-frames in a strip under 28 px beside the van and `passes` the walkers that got by it; on a street across both
  are 0 here where main has up to 1250 and 97. On a street up nothing changes, since the van takes both lanes. The one
  narrow frame on today's street up, on main and here, is a walker the morning puts at the van's rounded end, in a
  25 px strip, for one frame.
- `real-days.txt`: `tests/probes/curly_marmot_crowd_at_vans_on_real_days.gd`: 4 cities (4242, 24757, 91117, 7), days 2,
  6 and 11, two parked bodies a day on a street across, the crowd started round each for 30 s. Floor, contacts and
  walkers beside each body are the same on both; the flow along those streets is 6216 on main and 6228 here.
- `timing.txt`: the crowd's step summed over that probe's 24 runs, main and this branch alternating, the order of each
  round reversed every other round. The machine has 24 cores and its one-minute load stayed between 0.6 and 2.5 while
  they ran, one Godot run at a time.

## How

```sh
tools/test.sh probes/curly_marmot_crowd_beside_vans.gd
tools/test.sh probes/curly_marmot_crowd_at_vans_on_real_days.gd
STILLS_OUT=<a new folder> godot --path . --resolution 1280x720 res://tests/tests.tscn -- probes/curly_marmot_crowd_at_a_van_stills.gd
```

each in a checkout of the commit named above, main's with the three probes copied in. The sheets lay the first four and
the last four `frame-<n>.png` of the two runs side by side, main's row above.
