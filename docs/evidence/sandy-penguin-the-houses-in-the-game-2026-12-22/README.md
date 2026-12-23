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

`fire-two-houses.png` is the game at commit 49cfe2a09ea07127aa3c5cdd8e1cc94a69d1bba6: day 3's fire on a house of
three floors and on one of one floor, seed 4242, her standing before each, at the size the game draws at `--zoom 0.5`.
The fire is sited from her walk in play; here a line that was never committed stood it before the house at dawn.

`fire-shop-portico-escape.png`, `dusk-and-blackout.png` and `court-dead-end-and-edges.png` are the commit that adds
them, seed 4242, taken the same way at `--zoom 0.5` to `0.7`: the fire on day 3 stood at dawn before three more fronts by
the line named above; dusk is day 2 with `--day-length 12`, a second and four before its end; the blackout is day 14
with `--blackout`.

**The fronts on the modelled ground, with their posters**, at the commit that adds them, taken with
`RESOLUTION=2560x1440 tools/shot.sh <file> <seconds> --no-save --no-focus-pause --player-view --no-title --invincible`. Each color is
rounded to a step of 5 in 255, for the file's size.

- `street-of-seed-4242-on-day-2-with-rooms.png` and `street-of-seed-4242-on-day-13-with-rooms.png`: seven seconds, `--zoom 0.28`,
  her stood by a start tile (169, 60) that is no flag of the game, cut to six blocks: houses of one, two and three floors, shops and a
  public building. On day 13 two house windows of the ground floor are boarded up, one with a poster over its boards.
- `one-house-and-its-rooms-by-day-and-at-dusk.png`: a house of the day 2 picture, four times enlarged in hard pixels, and the same at
  dusk, without `--invincible`, which stops the clock, and with `--day-length 13 --walk 1s`, after thirteen seconds. `three-cages.png`: three windows
  of the same seed and day, eight times enlarged, the box from a start tile (108, 163).
- `ground-floor-bars-before-and-now.png`: two windows of the day 2 street, six times enlarged in hard pixels, at commit
  636ac052e4f8c5b2394010cd53aa96e31ef4e057 and at the one that adds the picture. The two streets and the one house show
  the plain bars of a ground floor flat; the other pictures here with such bars are from commits where they belly out,
  and their shadow is bent in them.
- `wall-at-an-alley-before-and-now.png`: a piece of an earlier day 2 picture, before the rooms, three times enlarged in hard pixels, at commit
  718c738105bda1704d20734a9bcdd863d7270439 and at the one that adds the picture. `windows-over-an-alley.png`: the same seed and day at
  the player's own zoom, 1280 by 720, her stood by such a start tile (49, 125).
- `boarded-window-with-its-poster-before-and-now.png`: `--seed 909 --day 13 --spawn corner:sw --zoom 0.25`, three seconds, one house four
  times enlarged in hard pixels, at commit b4e3dfbd08784b52b3bdd8b0119c951f5012b44b and at the one that adds the picture.
- `street-of-seed-1234-on-day-1.png`: `--spawn arterial --zoom 0.25`, the whole screen at commit 5b190fd80cede5011213e96a456b7b1dbde3d823, on
  the ground of that commit. It is taken after nine seconds with `--walk 1s`, so that the line on how to walk is gone; no car drives
  yet that early on day 1.

They do not show a door boarded up in the game (`docs/evidence/polite-moose-boarded-house-doors-2026-12-22/`).

`smoke-from-the-windows-before-and-now.png` is day 3's fire on three fronts of seed 4242, taken as the other fires, after six
seconds at `--zoom 0.5` and cut to the house: on the left the smoke as the commit before drew it, on the right as the commit
that adds the picture draws it. `street-with-a-public-building.png` is that commit, day 2 at `--zoom 0.3`;
`burnt-public-building-with-its-relief.png` the same building on day 3, set burnt by a line that was never committed.
`public-building.png`, `burnt-public-building.png` and the two `fire-*.png` before them show the bare wall over a portico
and the smoke as they were at their own commits.

`measures/` holds what the new fronts cost beside `main` at 63ff4db96f841a72479081566f5d3d9ac0da4c07, here at
a3b28142112785c1663e99dc3e2fd85ffff24dd2: `fire-*.txt`, the lines of `tools/test.sh probes/crisp_toad_fire_cost.gd`;
`frames.txt`, `tools/run.sh --seed 4242 --day <1, 6, 14> --player-view --invincible --walk 2s30e --frame-trace --after 20`,
three times each in turn; `day-starts.txt`, the line a headless boot prints when its day starts, with the blocks' branch
(0844fb829d323de8bed2f3985a63f156da22c708) between the two. Other programs ran beside all of them, so the times say
little and the counts are what to read.
