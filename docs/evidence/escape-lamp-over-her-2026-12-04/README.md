# The escape's chandelier is drawn over her wherever she stands (inbox #1970 in woolly-gecko)

Claim: in a hallway of the escape, the chandelier (a rod with three dead bulbs, hung at the hallway's
midpoint) is drawn over her and her stroller; before, it sorted at its foot with her and was behind
the stroller and over her only at the top of the room.

Limits: the wall lamps stay under her and are held by the test only. Two stills of one hallway at the escape's start position, with her standing on the top floor
row next to the stroller she pushes. Positions further down the hallway are held by the test
`_test_every_chandelier_is_drawn_over_her_and_a_wall_lamp_under` in `tests/test_interior.gd`, not by a picture. A still
shows one frame; the dark picture is the building's own blackout lighting.

- `before-hallway-full.png`, `before-hallway-crop.png`: main at cfafe9694 (the sleep Z and the
  stroller are drawn over the chandelier's bulbs).
- `after-hallway-full.png`, `after-hallway-crop.png`: this branch (the bulbs are drawn over the stroller
  and the Z).

The `before-` and `after-hallway` stills were taken with the chandelier at the hallway's waypoint column, where the pram stands under it. `after-merged-with-1973-*.png` is the same hallway after the chandelier moved one column west beside the lift (head 651993cd9 merged with main's #1973): the Zs and the pram are clear of it.

Command, both: `RESOLUTION=1280x720 tools/shot.sh out.png 3 --no-save --start-escape hallway_second`
(the seed differs per run; the hallway is the same). The crop is a 360x130 region at offset (460, 230)
enlarged three times. Every still and crop is retained; scratch frames of other parts (lobby,
stairwell, basement) showed no chandelier and are not kept.