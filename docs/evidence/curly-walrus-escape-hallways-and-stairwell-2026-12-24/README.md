# The escape's hallways and stairwell, as models to look at

For step 11 of the entry curly-walrus (`docs/todo/2026-12-23-curly-walrus/the-whole-escape.md`). The player's words, inbox #2736 in amber-marten: "I'm saying you should model them properly
instead of relying on the pixel level instructions I gave before".

**Claim.** The two hallways above the lobby and the stairwell are modelled as real rooms, with one kit for the house from
inside that takes over the approved lobby's walls, floor, runner, lamps and light. Doors, landings, flights, windows, lamps
and the ways through are where the escape with two hallways has them (`src/interior/interior_map.gd` at
461c7ea66 on the branch of #2586). The player's sketches are `docs/reference/escape-{floor-hallway,stairwell}-sketch-01.jpg`.

**Limits.** Nothing is installed: no picture here is of the running game. She is laid into the renders at her size on tiles
she can stand on. She is her own model with the baby in her arms, a stand-in for these pictures (`carrying.py`); how she
carries is the entry golden-magpie's. The fire on the stairs, the masked man, the lobby and the basement are not in them.

| Picture | What to look at |
|---|---|
| `her-floor-power-out.png`, `her-floor-lamps-on.png` | Her floor, the ceiling down across it |
| `lower-hallway-dark-and-flash.png`, `lower-hallway-lamps-on.png` | The hallway below: dark, in a window flash, and with its lamps on |
| `stairwell-power-out.png`, `stairwell-lamps-on.png` | The whole stairwell, she on each of its two flights |
| `she-goes-down.webp` | She walks from the upper door to the lobby's, 50 ms a picture |

All are twice the game's pixels, which is their size on the screen.

**The stair is a real one.** The upper flight goes down to the right along the back wall and the lower one comes back in
front of it, so the wall under the upper flight stands one flight nearer the eye, and the lobby's door is in that wall. That is
the one arrangement with straight flights which puts all three doors, both flights and the landings on the plan's rows. A
flight falls as many rows as it goes columns, so it is steeper than a house's: 53 degrees, 24 steps.

**Sizes.** She is 45 pixels high, 59 of the model's units, so a door is 70 units high, the size of the street doors beside her, the windows are as large as
the fronts', their sill at her waist, and the wall is 98.

## For the install

The pictures the game would hold are in `held/`: the light is in them, and the color the game lays over the whole building
(`Palette.ESCAPE_*`) is not. Whole rooms, no tiles. An offset is from the first pixel of the part's own origin tile to the
picture's upper left corner.

| Picture | Size | Offset | Drawn |
|---|---|---|---|
| `hallway-power-out`, `hallway-flash` | 498 x 176 | -9, -82 | under her |
| `hallway-top-power-out`, `hallway-top-flash` | 498 x 176 | -9, -82 | under her |
| `chandelier-power-out`, `chandelier-flash` | on the hallway's canvas, 28 x 56 used | -9, -82 | over her |
| `stairwell-power-out` | 274 x 636 | 23, -48 | under her |
| `stairwell-rails-power-out` | the stairwell's canvas | 23, -48 | over her |

With the lamps on (`*-lamps-on`) the rooms are shown for the look; the escape is the night of the blackout and never shows them so.

## Making the pictures again

By Blender 5.2.5, no window, nothing installed beside it, from the root of the repository, one after the other; the folders are any fresh ones:

```sh
HERE=docs/evidence/curly-walrus-escape-hallways-and-stairwell-2026-12-24
BLENDER="blender --background --factory-startup --threads 4 --python-exit-code 1 --python"
$BLENDER $HERE/render.py -- --out ROOMS --samples 24 --card
$BLENDER $HERE/carrying.py -- --out HER --frames 16 --gait stand --gait walk
uv run python $HERE/lay.py --rooms ROOMS --her HER --out PICTURES
```

`--card` uses the graphics card. A room is rendered in strips, so that a render needs about 2.3 GB of memory. The models it
builds on are those of bcdb7b3cfe57bc5629e60d49c5ffb8fb555ddd50, in the folders `her-lobby-behind-the-door-2026-12-23`,
`azure-lynx-all-the-fronts-2026-12-19`, `azure-lynx-one-shop-one-door-2026-12-15` and `amber-tapir-her-torso-upright-2026-12-15`.
