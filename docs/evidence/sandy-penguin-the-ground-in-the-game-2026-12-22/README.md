# The modelled ground in the game

The pictures of `art/illustrated/ground/`, how they are made, and captures of the game that draws them, for step O of
`docs/todo/2026-12-14-sandy-penguin/plan.md`. The models are those of `docs/evidence/sandy-penguin-the-ground-2026-12-19/`.

**Claim.** The game draws the streets, alleys, squares, her steps and a park's paths from the models, on streets of any width.
**Limits.** The captures are of the city 4242. The sand, the forest, the spoiled calm places and the land round the city have no
model yet and are drawn as before, and so is the grass.

| Picture | What it shows |
|---|---|
| `day-1-four-places.webp` | The main road's crossing, a park with its paths round the trees and the sand, an alley in its lighter stones, a square, each at half the size |
| `day-1-her-street.webp`, `day-1-a-park.webp`, `day-1-an-alley.webp`, `day-13-the-main-road.webp` | The first captures, with the alley's stones as they were first rendered and a park's paths through its trees |

`day-1-four-places.webp` comes from the commit ffb4cbae37cd9f55d26cb34dc96fa0129d19e09d of the branch
`feature-sandy-penguin-the-ground-is-drawn-from-the-models`, the others from its commit
ab0cb4f145e542aa669246a237b42bd7f761420a; taken with
`tools/shot.sh OUT.png 2 --seed 4242 --no-save --no-title --no-telemetry --player-view --day 1 --spawn PLACE`.

## How it is made

`tools/render-models.sh ground` runs all of it. By hand, from the repository's root, with Blender 5.2.5:

```sh
blender --background --factory-startup --threads 8 --python-exit-code 1 \
    --python docs/evidence/sandy-penguin-the-ground-in-the-game-2026-12-22/make_alley.py -- \
    --out docs/evidence/sandy-penguin-the-ground-in-the-game-2026-12-22/alley --card
uv run python docs/evidence/sandy-penguin-the-ground-in-the-game-2026-12-22/family.py --out art/illustrated/ground
uv run python docs/evidence/sandy-penguin-the-ground-in-the-game-2026-12-22/tell_apart.py
```

- `make_alley.py` renders the alley again in warmer and lighter stones: in the game the first ones were still too close to the
  road's gray, in the shade of the houses most of all, which is what the player had found of the old alley (inbox #2451 in
  bouncy-finch). `alley/` is what it renders.
- `family.py` lays the lengths of a strip end to end and cuts off what is empty round a piece. It draws and colors nothing.
- `tell_apart.py` measures the alley against the road and the sidewalk, in the open and in a house's shade:

| The alley's paving | To the road | Lighter by | To the sidewalk | Lighter by |
|---|---|---|---|---|
| As first rendered, in the open | 13.0 | 3.8 | 22.5 | -22.3 |
| **Now, in the open** | **24.1** | **12.6** | 14.8 | -13.4 |
| As first rendered, in the shade | 10.6 | 3.1 | 18.3 | -18.1 |
| **Now, in the shade** | **19.6** | **10.3** | 12.1 | -10.9 |

Every step lighter takes from the resistance's chalk mark, which was 58 lighter than the first stones at full strength and 30 at
half (the table "Told apart" of the models' folder); on these it is about 49 and 25, worked out from the table above.
