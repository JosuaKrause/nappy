# curly-marmot — A street's sidewalk and road each have a width in px, by direction · 2026-12-20

Step W3 of the plan (`docs/todo/2026-12-19-curly-marmot/plan.md`). The player's streets (inbox #2427 in speckled-marmot) have sidewalks and roads that are not 32 px a tile. All four widths are 64 px, so nothing moves and the player sees nothing; the flip (step G) sets them.

## What was built

- **Four widths** in `tuning.gd`, one for the sidewalk and one for the road of each direction. `StreetLattice` is their one reader.
- **A `StreetSection` shares its band's width out among the tiles:** alike on both sides of the middle, in multiples of 4 px, the rest on the outer ones. 128 px in three tiles are 44, 40 and 44.
- **A width is refused, with the street, the tile and the reason,** where a tile would be under 32 px (a search that steps 32 px passes over it), 56 px or over (she fits beside a body in one tile), or where the band cannot be shared out alike. A width of 0 given to the lattice is 32 px a tile, so the hand-drawn lattices of the suites keep their four counts.
- **Who has no street asks for the one that binds, by name:** `narrowest_sidewalk_px()`, `widest_sidewalk_px()`, `nearest_far_lane_px()`. The lattice's `sidewalk_px()` and `far_lane_px()` took the narrower direction without saying so; the section answers them now. `narrowest_street_px()` had no reader left.

## The reads no check sees

| What it answers | On 32 px tiles | On the player's widths |
|---|---|---|
| how far from the burnt building's door she can touch it | 50.6 px | 54.4 |
| how far the door's point stands over its sidewalk tile's middle | 32 | 34 |
| how wide a strip round her way an event is sited in | 160 | 248 |
| how far a slow walker's noise may reach | 112 | 150 |

The plan listed these four. Going through every reader found five more: the route's line (`route_line.gd`), what is on her sidewalk and her street (`seen_things.gd`), the copy of a row kept per street (`event_def.gd`), the widest street a scene is drawn across (`event_catalogue.gd`) and the kerb-and-road body (`body_spec.gd`). The review found four after that: how near the middle of the map's last row the escape is won and how far past it the map's edge lies, both from the row's depth that the day's start hands on (`DaySpec.exit_row_px()`, in place of `FINALE_EXIT_DEPTH`), and in the route rig the lanes a checkpoint hut opens and the ground a tile covers. Reading finds what it looks for, which is why step U runs the game on such tiles.

## The 84 failing checks of the Opus probe

| Checks | Cause | Settled |
|---|---|---|
| 66 of `test_turns` | px written for tiles of 32, over tiles of another size | here: a lattice carries its own widths |
| 8 of `test_turns`, 8 of `test_crowd_bodies` | the suites' own arithmetic, and the crowd's | the suites here, the crowd in step W2, with the eight quarter turns |
| 2 of `test_crowd_bodies` | the crash's two cars stand where a picture of a 192 px street has them | step G |

A trial outside the pull request, with the crowd's lines converted and the player's widths set, passes `test_turns` whole, fails only the crash's two, and plans day 1.

## Measured against main

42 dawns and 3 walks of the crowd equal; a crowd step 3443 and 3444 us against 3444 and 3448; a dawn 1701 ms against 1704.

## Set aside

- **The turns on the player's widths in this step:** `car_turn.gd` is step W2's, so its rows wait in that item rather than as a red suite.
- **The door's two measures left in `ResistanceDirector`:** day 8, the last night and the route rig read them, so they are `Building`'s.
