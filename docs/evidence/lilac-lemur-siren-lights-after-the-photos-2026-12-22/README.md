# The lights of the police car and of the fire truck

The player: "btw what happened to the firetruck and policecar siren lights? they now look very simple and not great. I remember them
looking better? if not, have a look at the references" (inbox #2661 in silky-bison). Before, the modelled police car had one block across its roof, half
blue and half red, and the fire truck modelled larger had one plain red block over its cab. The drawn police car, before the
modelled one, had a long strip of lamps on a stand.

**Not taken.** The player, of these pictures: "the blue then red police lights and the red only bar on the fire truck references are from toys",
and of the clip "the animation is too smooth" (inbox #2681 in fluffy-chipmunk). What took their place is in
`../lilac-lemur-flashing-lights-2026-12-22/`. Everything below describes this first try and nothing in the game.

**Claim.** Both bars are modelled after the photographs, and each is seen as a row of lamps from every one of the eight directions, in the
game's own pixels. **Limits.** All but `in-the-game.png` are put together from the models' pictures and not captured from a run. Daylight only; no
dusk and no blackout.

| File | What it shows |
|---|---|
| `police-car.png` | The bars in the photographs; the police car before and now in four directions, at the size in the game today and at the size to come, on the screen and larger |
| `fire-truck.png` | The same for the fire truck, which has one size |
| `in-the-game.png` | The police car driving up a street past her in a run of the game, with its new lights, cut from a still at the size on the screen |
| `taking-turns.webp` | **A proposal nobody asked for, and not in the game**: the light going from one side of the bar to the other and back |
| `models/1.90/police_car/` | The police car's pictures at the size to come, 1.9 times today's: body, wheels in three steps, long shadow |
| `checked.json` | What was counted (below) |
| `compose.py`, `render.sh` | What makes them |

Footprint: 45 files.

## The police car's bar

After `police-car-side-01.jpg`, `police-car-side-front-01.jpg`, `police-car-side-back-01.jpg` and the toy car's pictures in
`docs/reference/`:

- **A dark rack on four feet, its front edge an arrow that points ahead**, as on the toy and on the real cars from the side.
  A clear lens stands at the tip, two blue ones along the car's right arm and two red ones along its left, each rounded, with a gap to the next.
- **From the side a bar across the roof is seen on its end**, which is what made it a block. The arms run back, so the lenses are seen one
  behind the other.
- **It is no larger than the real one**: 7.1 of the car's 42 pixels along it, a sixth, as the bar in the side photograph is of its car, and 3.4 high
  where the block was 2.8.
- **The real cars' lenses are red and clear.** Blue on the car's right and red on its left stay, as on the toy: they are what makes it the
  game's police car.

## The fire truck's lamps

After `toy-fire-truck-front-corner-01.jpg`, `toy-fire-truck-front-01.jpg` and `fire-trucks-from-above-02.jpg`:

- **The bar**: a dark tray on four feet, on each side of it two lengths of round red glass with a dark band between them, the outer one round at its
  end, and a clear lamp in the middle. It is where the block was and as large.
- **The smaller lamps**: five amber ones on the front edge of the cab's roof, a red one on each side of the grille, and a red one on
  each rear corner of the box. The lamps in the bumper, at the corners and at the tail were there before.
- The truck's own pictures of this try are in `../brisk-toad-a-larger-fire-truck-2026-12-21/` at the revision below and not in that folder
  today, which has the truck with its plain red block.

## Dark and shining

The pictures of both vehicles have every lens dark: colored glass with a glint. A shining lens is of one bright color all over with
a nearly white middle, as a lit lamp is, and gives no glow round itself. In the clip the two sides take turns, one change a second, each
fading into the other over 0.4 seconds, so that nothing flashes. The game would need two more pictures of each body for it. It is not asked for and not
built. One thing speaks against it: in the game a mark that flashes means a danger that has not begun yet, and this would be a second thing that blinks.

## Tried and left

- **Seven small lenses with a dome behind them**, as the toy has: at the size in the game today they were single pixels of blue, red and
  black, and no bar.
- **The fire truck's red in the police car's**: on a red truck the glass went into the paint, so its red is brighter.
- **A plain gap in the fire truck's glass**: from the side the nearer length hid it, so a band that stands a little proud is in its place.
- **A silver block in the middle of the fire truck's bar**: it went into the white roof.

## What was counted

`checked.json`, over all eight directions:

- The wheels of the fire truck are the ones before, byte for byte, with and without the men in it.
- The patches of the fire truck's doors and of the men seen in it (`patches.zip` of `../brisk-toad-the-doors-open-2026-12-22/`) lie nowhere on a
  pixel that changed by more than 10 of 255, so they fit the truck as it is now. The police car's do too but for one pixel: the left
  door open heading north has a dull red one of the old bar, which that patch, rendered again since, no longer has.
- Every picture keeps its canvas, with at least one row of pixels free over the vehicle.

**Which pictures elsewhere show the fire truck's plain red block**: `arrives-close.webp`, `arrives-1.webp`, `arrives-2.webp`, `doors-side.png` and
`doors-ends.png` of `../brisk-toad-the-doors-open-2026-12-22/`, and the clips of `../crisp-toad-the-larger-truck-arrives-2026-12-22/`.

**The other vehicles**: none has such a block. The riot van's first model has a dark bar with blue lamps in parts, and the one at the size to come
has no lamps on its roof, which the player said yes to (inbox #2336 in amber-lemur).

## Make it again

Source revision: before is `30afb539f22b93fb1606b2e1c460d07ba10e47b8`; the models and the scripts are at `8fb8c6cb104e0cade812bb1b3ebd2da5f3a8f0a2`, reachable
through `refs/pull/2678/head`. Blender 5.2.5 LTS, with no window. From the root of the repository, `DIR` a folder outside it:

```sh
tools/render-models.sh police-car                                           # the police car in the game
docs/evidence/brisk-toad-a-larger-fire-truck-2026-12-21/render.sh DIR/truck  # the fire truck's pictures, at that revision
here=docs/evidence/lilac-lemur-siren-lights-after-the-photos-2026-12-22
$here/render.sh DIR/lights
uv run python $here/compose.py --renders DIR/lights
tools/shot.sh DIR/shot.png 8 --seed 4242 --day 5 --spawn arterial --walk 3n9s --force police_patrol 2 --invincible --no-title
```

`in-the-game.png` is the 720 by 420 pixels of that still from (560, 200). `SHINING=blue` or `red` before a command that renders the police car, and `SHINING=left` or `right` before one that renders the
fire truck, turns that side's lamps on.
