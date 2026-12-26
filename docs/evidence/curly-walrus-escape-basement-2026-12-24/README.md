# The escape's basement, its model

For step 11 of the entry curly-walrus (`docs/todo/2026-12-23-curly-walrus/the-whole-escape.md`). The player's words, inbox #2736 in amber-marten: "you should model them properly instead of relying on the pixel level instructions I gave before".

**Claim.** The basement is modelled as one real room, on the kit of the hallways and the stairwell
(`docs/evidence/curly-walrus-escape-hallways-and-stairwell-2026-12-24/`): the same camera, scale, doors and lamps. Its
three stretches, the passages between them, the stair, the exit, the three grates, the puddle, the bricks and the rat are on
the tiles where `InteriorMap._build_basement()` has them (`src/interior/interior_map.gd` at
8016c714252c8e33248e5afdba41a7157de3fcc0). The player's sketch is `docs/reference/escape-basement-sketch-01.jpg`; walls, pipes, hose and door
are after the photos `docs/reference/basement-*` and `door-steel-basement-01.jpg`.

**Limits.** No picture here is of the running game; those are in `docs/evidence/curly-walrus-the-escapes-basement-in-the-game-2026-12-25/`.
She is laid into the renders on ground she can walk on. In these pictures, committed with 475ee7cdeeb25cdfacfe9147b6b9c3b2753c2be4, she
is a stand-in with the baby in her arms; `show.py` lays in the game's own pictures of her. When each vent blows in the clip is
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
tile before them. Its sign is green and says EXIT.

**The animal that crosses** goes the way and at the speed of the alleys' mouse (`BuildingPlan._place_the_basement()`), and is a rat.
A mouse at its true size beside her is five pixels long and no animal to the eye; the one here is not quite twice that.

## What the game holds

`art/illustrated/escape-basement/`, which `install.py` writes. The light is in the room's picture; the color the game lays over the
basement (`Palette.ESCAPE_BASEMENT_GLOOM`) is not.

| Picture | Count | Size | Ground point or offset | Drawn |
|---|---|---|---|---|
| `basement` | 1 | 242 x 602 | its corner at -9, -118 from the basement's first tile | under her |
| `rat_N` | 12, a loop, ten a second | 24 x 22 | 12, 14, at 73, 82 of the plan | under her |
| `rat_run_WAY_N` | 6 in each of 8 ways | 30 x 25 | 15, 15; 24 pixels of ground to a cycle | by its feet |
| `rat_wait_WAY_N` | 2 in each of 8 ways: its nose up, its nose down, in the stance of `rat_run_WAY_0`, which comes between them | 30 x 25 | 15, 15 | by its feet |
| `steam_rise_N`, `steam_N`, `steam_end_N` | 15, 16 and 15; the first two for 100 and 50 ms each, the last by how long its grate rests (`SteamLook`) | 24 x 42, drawn twice as large | 24, 74 as drawn, the grate's middle | by the grate's row |

The room is one picture, no tiles: its floor, its walls, the stair, the exit's door, the grates, the puddle and the bricks. Nothing of
it is drawn over her. The shadow of the rat that sits there is in it too, since that rat never leaves its place. What comes up first and
what thins out last show nothing and are left out. The mouse of `moving.py` is not in the game: the alleys keep theirs until
their own step.

## Making the pictures again

`tools/render-models.sh escape-basement` renders and installs all of it, and with `--check` says whether the installed pictures are
what the models give. The pictures of this folder, by Blender 5.2.5, no window, nothing installed beside it, from the root of the
repository, one after the other; the folders are any fresh ones:

```sh
HERE=docs/evidence/curly-walrus-escape-basement-2026-12-24
BLENDER="blender --background --factory-startup --threads 4 --python-exit-code 1 --python"
$BLENDER $HERE/shoot.py -- --out ROOM --card
$BLENDER $HERE/moving.py -- --out MOVING --samples 48 --card
uv run python $HERE/show.py --room ROOM --moving MOVING --out PICTURES
```

`--card` uses the graphics card. The room is rendered in strips, so that a render needs about 2.1 GB of memory.
