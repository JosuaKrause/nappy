# A street's four widths in px

**Step W3 of the plan.** The lattice is made from four counts and four widths in px (the sidewalk and the road of each direction), 64 each at first. The sections answer every width, middle, curb and lane in px; a sidewalk's width and its lanes' distance are asked by direction; the lattice refuses a band whose tiles are under 32 px or 56 px and over (the second bound is this plan's own rule); a fixture of the player's widths, `Lattices.the_players_streets()` (new), joins the others.

**Files:** `src/autoload/tuning.gd`, `src/city/street_lattice.gd`, `street_section.gd`, `street_lane.gd`, `src/routes/street_spread.gd`, the seven readers of a sidewalk's width; `tests/lattices.gd`, `test_street_lattice.gd`; `tools/check_lattice_readers.py`. **Waits for:** nothing. **She sees:** nothing.

**Check:** on the game's lattice every answer in px equals today's; on the fixture the suites of the lattice, the route cells, the route tree, the lanes, the turns and what spans a street pass. The 84 failing checks of `test_turns` and `test_crowd_bodies` found by the Opus probe on the player's widths are traced here. **city** governs the files.
