# The burning building's new fire, in the game

Evidence for the entry crisp-toad: the fire the player said yes to as `clip-2.webp` in
`docs/evidence/burning-building-fire-2026-12-14/` ("fir looks good. (the animation one)", inbox #2293 in teal-magpie),
met in a run of day 3, beside the fire it takes the place of.

**Claim.** The fire of the game looks as that clip does at the size on screen, on a narrow front, the widest, one of shops
and a civic one, and at dusk. It is drawn anew ten times a second where the old one was on every frame. It blends 1.5 to 2.7
times the area.
**Limits.** Nothing here was run on a phone. The frame times are from a busy desktop and say only that no large cost
appeared there. The run's walker is a development rig with a target added to it, not a player.

## What is here

- `clip-day-3.webp`: five seconds of day 3, from her turning the corner to her standing before the fire while the fire
  engine drives up. `clip-before-after.webp`: the same moment of the same run with the old fire and the new one.
- `beside-the-clip.png`: the clip the player saw on the left, a frame of the run on the right, both at the size on screen.
- `fronts-1.png`, `fronts-2.png`: before and after on the widest front (22 tiles, 20 of them in view), one of shops, one of two
  tiles with a fire escape, and a civic one with its portico. `dusk.png`: the run at the light of the day's last minute.
- `tall-window.png`: the tall window, the burnt one drawn for it, and the one burnt window every style had.
- `widest.json`: the scene of the widest front. `rig.patch`: what was added to the development rigs for the run and the
  dusk, in a copy of the tree and not in the game.

Footprint: 10 files, 3.1 MB.

## What it costs

Counted off what the event tells its drawer to paint, on fronts of the shipped city, with as much of the fire in view as fits.
Areas are in screens, 1 being all the camera shows. A picture counts its rectangle, and a part of the smoke the leaning outline it
is cut to, which is what is blended. `tools/test.sh probes/crisp_toad_fire_cost.gd` counts the new fire again.

| Front | Pictures, before | after | Area, before | after | of that, smoke |
|---|---|---|---|---|---|
| 2 tiles wide, 3 high, a fire escape | 5 | 10 | 0.04 | 0.10 | 0.03 |
| 3 wide, 1 high | 8 | 7 | 0.06 | 0.11 | 0.05 |
| 8 wide, 3 high | 21 | 26 | 0.16 | 0.25 | 0.09 |
| 8 wide, 3 high, two fire escapes (the run above) | 21 | 30 | 0.16 | 0.31 | 0.09 |
| 8 wide, 2 high, shops | 21 | 21 | 0.16 | 0.29 | 0.09 |
| 8 wide, 5 high | 21 | 42 | 0.16 | 0.39 | 0.09 |
| 22 wide, 2 high | 57 | 42 | 0.39 | 0.58 | 0.36 |

- **The atlas page** of the events is 1357 by 1449 pixels where it is 1190 by 1254 without the 96 pictures of the fire: 7,681
  KiB of memory for 5,829, 32 percent more. Both are baked with the modelled policeman on the page. The pictures are 1,396 KiB of
  it by themselves; the rest is the padding round each and the gaps the packing leaves.
- **How often**: ten times a second, and at no time while the front is out of view.
- **A frame in the scene of the widest front**, eight runs of nine seconds in turn, medians after the first two seconds, at
  1280 by 720 on a desktop with a load of about 50:

| | before | after |
|---|---|---|
| the engine's side of drawing, ms | 1.15 to 1.22 | 0.88 to 1.08 |
| the renderer, ms | 9.8 to 11.3 | 9.7 to 11.4 |
| the whole frame's work, ms | 13.5 to 16.0 | 13.2 to 16.2 |
| draw calls | 160 | 178 |
| fires drawn anew, a frame | 1 | 0.2 to 0.3 |

  The renderer's time differs more between runs than between the two fires. The 18 further draw calls are the pieces of the smoke, whose ends fade
  and which are therefore polygons and not plain pictures.
- **The area is the number to watch on a phone**, since it is blended on every frame. What could go first depends on the
  building. On the widest, smoke is the largest part, 0.36 of 0.58 screens, and thinner smoke is the first thing to take away. On
  eight tiles, which are seven fronts in ten, the windows are about half, 0.12 of 0.25 on three floors, and the smoke a third, so
  thinner smoke gives back less; there a cut that counts takes flames from the windows. Nothing is cut.

## How far it is seen past its wall

On the 1,884 fronts of 16 cities the fire can be put on, by the same probe, no flame passes the wall's east end and smoke does: that
of a door in the last column by up to 15 pixels, of the roof's fire where equipment has moved it aside by 14, of the last shop by
13, of the strip over the wall by 12, and of the last window by 5.

## Making it again

The pictures of the new fire are from `10dd9e8382489d6477b6167605aa96c5177f155a` (on the pull request that puts it in
the game, `refs/pull/2317/head`), those of the old one from `395a8934caab7ad8e96597db1a365c5a906f7f23`. In a copy of each tree with `rig.patch`
applied:

```sh
tools/record.sh --out day-3.mp4 -- --invincible --day 3 --seed 4242 --route fire
ZZ_LIGHT=0.03 tools/shot.sh dusk.png 45 --day 3 --seed 4242 --route fire --invincible --player-view
tools/shot.sh widest.png 5 --recipe docs/evidence/crisp-toad-fire-in-game-2026-12-14/widest.json --recipe-mode scripted --player-view
```

`--route fire` is the patch's: she walks toward the farthest calm area until the day has sited its fire ahead of her, then to
it, and stands there for eight seconds. Seed 4242 sites it at tile (40, 154) and she stands before it at 39.7 seconds. The
clips are ten pictures a second of that film, halved to the game's own pixels. The other fronts are `widest.json` with another
place: shops (fire 2544, 464, start 2484, 478), narrow (2192, 4944 and 2262, 4958), civic (1648, 3152 and 1688, 3166). The frame record is
the same scene run with `--frame-record`.
