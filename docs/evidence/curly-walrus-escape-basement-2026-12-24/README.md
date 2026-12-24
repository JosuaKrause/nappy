# The escape's basement, as a model to look at

For step 11 of the entry curly-walrus (`docs/todo/2026-12-23-curly-walrus/the-whole-escape.md`). The player's words, inbox #2736 in amber-marten: "you should model them properly instead of relying on the pixel level instructions I gave before".

**Claim.** The basement is modelled as one real room, on the kit of the hallways and the stairwell
(`docs/evidence/curly-walrus-escape-hallways-and-stairwell-2026-12-24/`): the same camera, scale, doors and lamps. Its
three stretches, the passages between them, the stair, the exit, the three grates, the puddle, the bricks and the rat are on
the tiles where `InteriorMap._build_basement()` has them (`src/interior/interior_map.gd` at
8016c714252c8e33248e5afdba41a7157de3fcc0). The player's sketch is `docs/reference/escape-basement-sketch-01.jpg`; walls, pipes, hose and door
are after the photos `docs/reference/basement-*` and `door-steel-basement-01.jpg`.

**Limits.** Nothing is installed: no picture here is of the running game. She is laid into the renders on ground she can
walk on, a stand-in with the baby in her arms (`carrying.py` of the hallways' folder). When each vent blows in the clip is
chosen for the clip; how long it warns and blows is the game's.

| Picture | What to look at |
|---|---|
| `basement-whole.png` | The whole basement, she beside the puddle |
| `at-the-puddle.png`, `at-the-bricks.png`, `at-the-exit.png` | Its three stretches, she in each |
| `steam-shuts-the-way.png`, `the-steam.webp` | The first grate blowing, and one blow from its first wisps to its last |
| `she-walks-out.webp` | From the stair to the exit, 50 ms a picture; a rat crosses before her and runs on |
| `the-animals.png` | The rat and the mouse, four times the game's pixels: the rat at the wall, both at a run |

All but the last are twice the game's pixels, which is their size on the screen.

**Why each thing is there.** The steam pipe runs along the walls and goes down into the floor beside the first two grates,
which lie over its trench. The water drips from the pipe's elbow, runs down the wall and over the floor to the puddle, which
mirrors the lamp over it. The bricks came out of the hole in the wall behind them. The narrow place of the middle stretch is
a brick pier. The steel cabinet is the house's electric panel, with no sign on it: at this size none can be read. Nothing on
the floor but the walls stops her, so all that lies there lies flat.

**The exit** is up two steps in a recess behind the wall, as the player drew it. She does not climb them: the game's exit is the
tile before them, as now. Its sign is green, like the band on the door the game draws today, which has no word on it.

**The animal that crosses.** In the game the mouse of the alleys crosses the first passage before her
(`BuildingPlan._place_the_basement()`), and the rat is a still picture. In the clip a rat goes the mouse's way, at its speed.
A mouse at its true size beside her is five pixels long and no animal to the eye; the one here is not quite twice that.

## For the install

The pictures the game would hold are in `held/`. The light is in the room's picture; the color the game lays over the basement
is not, and `Palette.ESCAPE_BASEMENT_GLOOM` would go from (0.33, 0.34, 0.44) to (0.76, 0.77, 0.84), or neither she nor the
way is seen at a glance.

| Picture | Count | Size | Ground point or offset | Drawn |
|---|---|---|---|---|
| `basement` | 1 | 242 x 602 | its corner at -9, -118 from the basement's first tile | under her |
| `rat_N` | 12, a loop | 24 x 22 | 12, 14, at 73, 82 of the plan | under her, as the rat is now |
| `run_VIEW_N`, if a rat crosses | 6 in each of 8 directions | 30 x 25 | 15, 15; 24 pixels of ground to a cycle | by its feet |
| `mouse_VIEW_N`, for the alleys and the basement | 6 in each of 8 directions | 20 x 17 | 10, 11; 16 pixels of ground to a cycle | by its feet |
| `steam_rise_N`, `steam_N`, `steam_end_N` | 16 each, 100, 50 and 100 ms | 48 x 84 | 24, 74, the grate's middle | by the grate's row |

The room is one picture, no tiles: it takes the place of the floor, the walls, the stair, the exit's door, the grates, the
puddle and the bricks. Nothing of it is drawn over her. In `held/` each family of what moves is one sheet, a row to a sequence
or a direction (in the order `show.VIEWS`). As single files all of it is under 0.4 MB, and 1.6 MB as plain pixels; half of that is
the steam.

## Making the pictures again

By Blender 5.2.5, no window, nothing installed beside it, from the root of the repository, one after the other; the folders are any fresh ones:

```sh
HERE=docs/evidence/curly-walrus-escape-basement-2026-12-24
HALLS=docs/evidence/curly-walrus-escape-hallways-and-stairwell-2026-12-24
BLENDER="blender --background --factory-startup --threads 4 --python-exit-code 1 --python"
$BLENDER $HERE/shoot.py -- --out ROOM --card
$BLENDER $HERE/moving.py -- --out MOVING --samples 48 --card
$BLENDER $HALLS/carrying.py -- --out HER --frames 16 --gait stand --gait walk
uv run python $HERE/show.py --room ROOM --moving MOVING --her HER --out PICTURES
```

`--card` uses the graphics card. The room is rendered in strips, so that a render needs about 2.1 GB of memory.
