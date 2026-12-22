# The opening shot's way, before and after its obstacles stand on it

Why: day 1's opening shot passes streets whose planned events were not in the world, since she is at her door
(inbox #2573). These show the whole travel in one city, seed 7, which has thirty planned events in view on it.

- `both.mp4`: before above, after below, half size, every frame of the run at 30 a second.
- `before.webp`, `after.webp`: the same two apart, 15 frames a second, each frame a whole picture.

Where: before is commit b6dca9e263bc33d1d4f6031d6807f8d6efde6e92, after is commit e32de45aacb1fb62e675ea6761b5bd8a0749a5c1.

How: `tests/probes/woolly_lynx_shot_clip.gd` with `CLIP_SEED=7 CLIP_AFTER=30`, the engine's `--write-movie` at
`--fixed-fps 30` and 1280x720 on a virtual display, frames 18 to 242 scaled to 640x360. The shot is the one of
those commits: one second of rest and five of travel. The cars and walkers are the crowd's own and differ a
little where a body stands on the way.

## With the lesson's dog walker, at half the speed

`half-speed.mp4` and `half-speed.webp` (10 frames a second, each a whole picture, from the end of the fade on)
are seed 7 again at commit beb868b9a964a0428407b1acb4e07ee799194fae, recorded at 60 frames a second and played
at 30. On her way stand, in the order the camera meets them: the homeless man who shouts, the delivery van, the
dog walker and the food stand.

## What stands on her way, and what the shot does to the day

`tests/probes/woolly_lynx_shot_events.gd` at that same commit, seeds 1 to 20, with one second of rest and five of
travel. `on-her-way.txt` is its `WAY` lines, one a city.

| On her way | cities of 20 | seconds in the picture |
|---|---|---|
| the food stand | 20 | 1.2 to 1.3 |
| the dog walker | 20 | 0.7 |
| the delivery van that shuts one sidewalk | 20 | 0.6 to 0.7 |
| the homeless man who shouts | 20 (two of him in one) | 0.6 to 1.1 |
| the neighbor by her door, the day's own | 9 | 0.8 to 1.5 |

Beside it, on the streets that cross and in the alleys, 19 to 28 a city, 0.8 seconds each on average.

- **Planned events whose place comes into the picture: 512; standing there: 512.** With nothing shown, 105,
  those the day has round her door; with the squirrels the shot had before, 125. None appears or goes in view.
- **The hand-over**, the tick all figures go and her own camera has the picture, is in that count at commit
  583aa3fa94f23053a926772d553ad6a5d8d77bb6, the same 20 cities: again 512 of 512, and nothing appears or goes in
  view, nor with a skip at tick 90 (`SHOT_SKIP=90`; 325 of 325 up to there). The probe's `HAND` lines give the
  nearest figure's picture as 430 to 464 px outside hers, by city, and the dog walker's as 479 px in each.
- **The day** after the shot, after a shot showing nothing and after one skipped at its tick 90: the same rows,
  places, ways, undrawn units and ground, 16929 lines, and every plan not in the world untouched. The events
  round her door differ in age alone, by one number for the whole city: the ticks that city had run since the title.
- **The cost**, on a machine with a dozen other runs: about 0.9 ms a tick at the median and 3 to 6 ms at the
  worst; 7 to 21 ms once as the shot begins, under the fade's black. The longest frame of the shot in ten cities
  is 39 to 45 ms, a tick being 33, with the base at ac92b01a33dfe00b0d41640f91b26bc73fabe5c0, timed with a
  stopwatch that is not in the tree.
