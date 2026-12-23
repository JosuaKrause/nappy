# The houses of the game in the modelled fronts

What each house of the running game looks like with a bay and a floor of two tiles, drawn from the parts of
`art/illustrated/house-fronts/`: seed 4242, day 2, the player's view, zoomed out so that a whole house is in
the frame.

Taken on the pull request's branch at commit 0f67fe2d2031c292b7e81c79ffe605144d0879ee, with
`tools/shot.sh <file> 3 --seed 4242 --day 2 --player-view --invincible --no-title --zoom <0.45 to 0.75>` and
her stood before each house by a start tile that is no flag of the game. The colors are cut to 256 per picture.
What they do not show: how fast it draws, and any day but the second.

The four `bricks-*.png` are the commit after, the one that adds them: the same places and more with the houses in
the yellow and the red bricks of the approved fronts, brown between, and her own house brown.

The other pictures are the commit that adds them, or its uncommitted state just before: `windows-*.png`, where every
window of a house is dealt its own kind; `day-13-*.png` and `blackout-*.png` (day 14 with `--blackout`), the late
days; `burnt-*.png`, day 6 with every house of the city set burnt by a line that was never committed, since no house
of seed 4242 burns by itself where she can be stood. In the late and burnt ones a boarded house's door still shows
its light and the windows are the ones from before they were dealt one by one.

`sheets-street-of-houses.png` and `sheets-street-of-shops.png` are the game at commit
9de944920074c149ddff6bc74798fa67a71f6f63 with the sheets of the late days: strips of real captures of seed 4242 at the size the game
draws, her standing at the crossing, taken with `RESOLUTION=2560x1440 tools/shot.sh <file> <6 or 15> --seed 4242 --day
<1, 6 or 14> --player-view --invincible --no-title --zoom 0.5` and cut to the street. The strip marked B is the same
morning with a line that was never committed, which keeps every window of a ground floor, so that a sheet hangs only in
the gaps between them. In the pictures of day 14 with signs, every place of the run's list of signs is painted by
another such line, since a run started on a late day has done no task for the resistance.

`sheets-two-high.png` is the commit that adds it, the same way and the same mornings: from day 10 on the fronts begin to
be pasted two sheets high, and on day 14 all of them are. Its B2 is the same uncommitted line that keeps every window.

`fire-two-houses.png` is the game at commit 49cfe2a09ea07127aa3c5cdd8e1cc94a69d1bba6: day 3's fire on a house of
three floors and on one of one floor, seed 4242, her standing before each, at the size the game draws at `--zoom 0.5`.
The fire is sited from her walk in play; here a line that was never committed stood it before the house at dawn.

`fire-shop-portico-escape.png`, `dusk-and-blackout.png` and `court-dead-end-and-edges.png` are the commit that adds
them, seed 4242, taken the same way at `--zoom 0.5` to `0.7`: the fire on day 3 stood at dawn before three more fronts by
the line named above; dusk is day 2 with `--day-length 12`, a second and four before its end; the blackout is day 14
with `--blackout`.

The sheets of `sheets-*.png` are from before the player chose that every window stays (inbox #2651): their strips A and A2,
a wall in place of every other window, are not the game.

**The fronts as they are, every window kept**, are five pictures at commit 5b190fd80cede5011213e96a456b7b1dbde3d823, taken with
`RESOLUTION=2560x1440 tools/shot.sh <file> 3 --no-save --no-focus-pause --player-view --no-title --invincible --zoom 0.25`:

- `street-of-seed-1234-on-day-14.png` and `street-of-seed-1234-on-day-1.png`: `--seed 1234 --spawn arterial`, the whole screen.
  Day 1 is taken after nine seconds with `--walk 1s`, so that the line on how to walk is gone; no car drives yet that early
  on day 1. The colors are cut to 256.
- `row-of-one-floor-houses-days-2-and-13.png`: `--seed 909 --spawn corner:sw`, cut to two blocks and enlarged twice.
- `posters-day-8-main-and-here.png` and `posters-day-13-main-and-here.png`: `--seed 4242 --spawn arterial`, six houses on two
  streets, each cut from one screen at the size the game draws at that zoom, above on `main` at
  30afb539f22b93fb1606b2e1c460d07ba10e47b8 and below here. Blocks are deeper here than on `main`, so
  the two show the same corner and not the same events. Counted in the pictures, 40 sheets on `main` and 32
  here on day 8, 50 and 33 on day 13. No shop stands on these streets, and none of the houses is boarded up whole. How many sheets she passes over ten cities is in
  `docs/evidence/polite-moose-poster-density-2026-12-22/`.

They do not show a door boarded up in the game (`docs/evidence/polite-moose-boarded-house-doors-2026-12-22/`).

`measures/` holds what the new fronts cost beside `main` at 63ff4db96f841a72479081566f5d3d9ac0da4c07, here at
a3b28142112785c1663e99dc3e2fd85ffff24dd2: `fire-*.txt`, the lines of `tools/test.sh probes/crisp_toad_fire_cost.gd`;
`frames.txt`, `tools/run.sh --seed 4242 --day <1, 6, 14> --player-view --invincible --walk 2s30e --frame-trace --after 20`,
three times each in turn; `day-starts.txt`, the line a headless boot prints when its day starts, with the blocks' branch
(0844fb829d323de8bed2f3985a63f156da22c708) between the two. Other programs ran beside all of them, so the times say
little and the counts are what to read.
