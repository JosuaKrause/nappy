# Walkers past the end of a precinct, before and after

**The claim:** a walker who comes down the middle of a precinct leaves it by a sidewalk and a crosswalk, where before he
walked on down the road. In 24 crowds of a minute on hand-drawn streets, walkers stood on a road tile in 33,980
walker-frames before and in none after. The sidewalks right past a precinct hold no more people than the rest of that
street.

**Its limits:** the pictures are staged. The day's own crowd has few walkers on a precinct's middle lanes, so two were put
down on each lane, the same ones at the same places on both sides, and the events are hidden. They are one end of one
precinct of one city (seed 7132, day 2). The counts are of crowds on hand-drawn streets, with nothing standing on them.

**Where:** the pictures before at 5b5e6f7844608599d639a74a65c2a4d42cdb2862, the head of pull request #2511 this one stands
on, with the probe copied in; after at 6d2bf92d1fe16d3b3c0f0714ac80236331b906f1. The counts before with the crowd of
13fe3ad27961f435c87116e17323a7d3c6030b0b, after with that of 7640d316118b1bce5acc0f2aa305e9fdd66b6746. The commits of this
branch are kept at `refs/pull/N/head`, N its pull request. The probe gives the same counts after at
1b146df97813ead40298f82186fd8ba0681405c3, where a walker is no longer put down on a middle lane of the last rows on the
way out. The pictures are from before that and have one put down there, on lane 2 two tiles before the junction; the
probe in the tree puts him, and the others, a little further back.

Footprint: 5 files.

- `before.png`, `after.png`: the junction past the precinct's last block, 2.0 to 9.5 s after the crowd starts, one picture
  every 1.5 s, left to right and down. Before, two walkers are in the open junction in the third picture and one walks into
  a car in the fourth. After, the same people cross on the stripes.
- `stills.txt`: for each picture how many walkers are on the road, and the lane of each walker put down.
- `past-a-precinct.txt`: the counts, six crowds a line. `road` is walker-frames on a road tile. `sidewalk` is the walkers a
  frame on the sidewalks of the precinct's street in the first five tiles past the junction (near) and the next five
  (far), and on a street two over. `near` is pairs of walkers closer than a contact, per walker, in the precinct's last
  ten tiles and past it.

## How

```sh
tools/test.sh probes/tiny_tapir_walkers_past_a_precinct.gd
STILLS_OUT=<a new folder> godot --path . --resolution 1280x720 res://tests/tests.tscn -- probes/tiny_tapir_a_precincts_end_stills.gd
```
