# The escape's chandelier is drawn over her wherever she stands (inbox #1970 in woolly-gecko)

Claim: in a hallway of the escape, the chandelier (a rod with three dead bulbs, hung from the
hallway's ceiling) is drawn over her and the baby's sleep Zs; before, it sorted at its foot with her
and was behind the Zs and over her only at the top of the room.

Limits: three stills (each a full frame and a crop) of the second floor's hallway, taken with the dev
flag at the hallway's waypoint, where she stands on the south row (the debug panel reads
`tile 7, 1`), facing north; they are not a normal start (a normal escape starts on the top floor).
What the bulbs cover or are covered by is the Zs over the pram; the stroller itself is behind her body
and no still shows it. Positions further down the hallway are held by the test
`_test_every_chandelier_is_drawn_over_her_and_a_wall_lamp_under` in `tests/test_interior.gd`, not by a
picture. A still shows one frame; the dark picture is the building's own blackout lighting.

- `before-hallway-full.png`, `before-hallway-crop.png`: main at cfafe9694; the Zs are drawn over the
  chandelier's bulbs.
- `after-hallway-full.png`, `after-hallway-crop.png`: this branch with the chandelier hung at the
  waypoint's column, where the pram stands under it; the bulbs and shade are drawn over the Zs (two of
  the three are hidden).
- `after-merged-with-1973-full.png`, `after-merged-with-1973-crop.png`: this branch merged with
  main's #1973 (head 651993cd9), where the chandelier hangs one column west beside the lift, so the Zs at
  her start are clear of it. She walks under it on the first steps of every escape, where the first
  pair of stills shows what it does to the Zs.

Command, all three: `RESOLUTION=1280x720 tools/shot.sh out.png 3 --no-save --start-escape hallway_second`
(the seed differs per run; the hallway is the same). The crop is a 360x130 region at offset (460, 230)
enlarged three times. Every still and crop is retained; scratch frames of other parts (lobby,
stairwell, basement) showed no chandelier and are not kept.
