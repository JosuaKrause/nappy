# The escape's hallways and stairwell, and the fire on its stairs, as models to look at

For step 11 of the entry curly-walrus (`docs/todo/2026-12-23-curly-walrus/the-whole-escape.md`, and the record
curly-walrus-sunny-ferret). The player's words, inbox #2736 in amber-marten: "I'm saying you should model
them properly instead of relying on the pixel level instructions I gave before"; and of the first pictures of these rooms, inbox
#2800: "the wall side handrails end before the stairs? Also, can you show how it looks like with the fire?" and "the spacing of
the apartments is odd. Also the lamps look very simple".

**Claim.** The two hallways above the lobby and the stairwell are modelled as real rooms, with one kit for the house from
inside that takes over the approved lobby's walls, floor, runner, brass, glass and light, and the fire that shuts the lower flight
burns in the stairwell with the burning building's own flames. Landings, flights, the stairs' doors, windows, lamps and
the ways through are where the escape with two hallways has them (`src/interior/interior_map.gd` at
461c7ea66 on the branch of #2586), and so is the fire (`BuildingPlan.fire_tile()` there: the landing's second tile, before the
flight down to the lobby). The player's sketches are `docs/reference/escape-{floor-hallway,stairwell}-sketch-01.jpg`.

**Limits.** No picture here is of the running game, which has these rooms: its clips are in
`docs/evidence/curly-walrus-the-escapes-rooms-in-the-game-2026-12-25/`. Rooms and fire are laid together by a script, and she is
laid in, the game's own picture of the mother carrying the baby (`art/illustrated/mother-carrying/`), on tiles she can stand on.
In the clips she goes 124.2 px of the game a second, `Tuning.WALK_SPEED`, 6.2 px a picture of 50 ms. The masked man, the lobby and the
basement are not in them.

| Picture | What to look at |
|---|---|
| `rail-before-and-now.png` | The four ends of the handrails on the wall, before on the left and now on the right of each pair |
| `she-meets-the-fire.webp` | She comes down to the fire, stands before it and leaves by the door behind her, 50 ms a picture |
| `she-leaves-the-fire.webp` | The hallway below hers: she comes out of the stairs, whose fire lights that end |
| `fire-close.png` | The fire with her before it, three times as large, power out and lamps on |
| `fire-whole.png` | The whole burning stairwell, the same two |
| `hallway-before-and-now.png` | The lower hallway dark, lit and in the flash, before and now: the apartments' doors and the lamps |
| `lamps-before-and-now.png` | A wall lamp and the hanging lamp six times as large, dark, lit and in the flash, before above and now below |
| `her-floor-power-out.png`, `her-floor-lamps-on.png` | Her floor, the ceiling down across it |
| `lower-hallway-dark-and-flash.png`, `lower-hallway-lamps-on.png` | The hallway below: dark, in a window flash, and with its lamps on |
| `stairwell-power-out.png`, `stairwell-lamps-on.png` | The whole stairwell without the fire, she on each of its two flights |
| `she-goes-down.webp` | She walks from the upper door to the lobby's, 50 ms a picture |

All are twice the game's pixels, which is their size on the screen, but for those that say so.

**The stair is a real one.** The upper flight goes down to the right along the back wall and the lower one comes back in
front of it, so the wall under the upper flight stands one flight nearer the eye, and the lobby's door is in that wall. That is
the one arrangement with straight flights which puts all three doors, both flights and the landings on the plan's rows. A
flight falls as many rows as it goes columns, but for 4 columns at each end, so it is steeper than a house's: 53 degrees, 24 steps.

**The handrails on the wall** run along the whole flight and on, level, past its first and its last step, to the frame of the door,
where they turn into the wall. A foot would be 7.5 px; the flights begin 4 px inside their tiles and the doors stand 1 px nearer the side
walls, which leaves 5.6. At the head of the lower flight there is no wall any more, and the rail ends in the newel the upper flight
starts from. The green field goes as far as the steps, there up to the stringer that comes down on it.

**The apartments.** A floor has three, as many as fit behind the ten windows of the house's front, at columns 3, 7 and 11 of 15: 128 px
from door to door, symmetric about hers, a lamp or the elevator across from each. Today's four are at 2, 5, 7 and 10. Their
doors are locked and only drawn (`LOCKED_APARTMENT_COLUMNS`): no man comes out and she cannot go in. Hers in the middle, where she starts, and the
stairs' doors at both ends do not move, and none lies under the fallen ceiling at 8 and 9. No door has a number or a name, as the
player has it (PLAYTEST-131 2): during the escape only a door's back is shown.

**The fire.** `simulate.py`'s fire of the burning building, with its colors, line and loop of eight pictures at ten a second,
stands on the steps in four rows of five flames, each at its own moment, so all move. The flames stand before the post at the
foot of the upper flight and its rail, which stand at the back of the shaft, and behind the post at the head of the lower
flight, its rail and its bars, which are nearest the eye. The player of the post behind the flames: "maybe let's move that in
front of the pole?" (inbox #2813), and "maybe you put the wrong pole behind the fire. the pole at the bottom is now behind the
fire when it should be in front" (inbox #2828). Its light is a picture of its own, rendered
from lights in the flames and added to the room: it falls off evenly to nothing, with no edge, and breathes slowly.

**Sizes.** She is 45 pixels high, 59 of the model's units, so a door is 70 units high, the size of the street doors beside her, the windows are as large as
the fronts', their sill at her waist, and the wall is 98.

## What each part is for

The player: "think about purposes of different parts when modeling". Each part of the rooms, what it does, and what follows from it:

| Part | What it is for | So |
|---|---|---|
| Handrail on the wall | A hand holds it from before the first step until after the last | It runs on past both, level, turns into the wall so that no sleeve catches, and stands on brackets every 40 px |
| Rail toward the eye | Keeps one from falling off the flight and the landings | On every open edge, with bars; its newels carry it where a flight turns |
| Short rail at the foot | Keeps people out from under the lower flight, where the head has no room | From the newel to the south wall |
| Lamp in a cage | Lights a door and its landing, and the middle of a flight; the cage keeps knocks off the glass | One over each door, one over each flight, each at the end of its wire's pipe |
| Two red lamps on a box | Show the way out when the power fails, from the battery in the box | Over each door, over the lamp |
| Pipe with the wires | Feeds the lamps | From lamp to lamp and up |
| Red pipe with a valve | The fire brigade screws a hose on | Out of the wall under the upper flight, and it ends at a hand's height over the steps, over the rail |
| Green paint, a line on it | Takes the scuffs of people on the stairs | As high as a hip, along steps and landings alone |
| Wall lamp | Lights the hallway between two windows | Its plate holds the arm, the arm holds the glass off the wall, the glass throws the light down |
| Hanging lamp | Lights the middle, before the elevator | A plate at the ceiling holds the chain, the chain the stem; it hangs higher than she is tall |
| Radiator | Warms the cold air under a window | Under a window, its valve at the pipe |
| Door of an apartment | Shuts a flat off | The casing covers the gap to the wall, the saddle the gap under the door, the mat lies before it. Behind each lies one flat, its rooms one behind the other as in an old narrow house, 4 columns wide; two of the four doors before stood 2 columns apart, which leaves a flat no width |
| Boots, a folded paper | Left by who lives there | At two of the doors, flat or low, against the wall |

## For the install

The pictures the game holds are in `art/illustrated/escape-rooms/`, under the names `install.py` gives them: the light is in them, and the color the game lays over the whole building
(`Palette.ESCAPE_*`, the scene's `modulate`) is not. Whole rooms, no tiles. An offset is from the first pixel of the part's own origin tile to the
picture's upper left corner.

| Picture | Size | Offset | Drawn |
|---|---|---|---|
| `hallway-power-out`, `hallway-flash` | 498 x 176 | -9, -82 | under her |
| `hallway-top-power-out`, `hallway-top-flash` | 498 x 176 | -9, -82 | under her |
| `chandelier-power-out`, `chandelier-flash` | on the hallway's canvas | -9, -82 | over her |
| `stairwell-power-out` | 274 x 636 | 23, -48 | under her |
| `stairwell-rails-power-out` | the stairwell's canvas | 23, -48 | over her |
| `stairwell-burning-power-out`, `-firelight` | 274 x 636 | 23, -48 | the left stairwell's room, under her |
| `stairwell-burning-rails-upper-power-out`, `-firelight` | 223 x 221 | 9, 132 on the stairwell's canvas | the upper flight's rail: under the flames |
| `stairwell-burning-rails-lower-power-out`, `-firelight` | 190 x 232 | 42, 388 on it | the lower flight's rail: over the flames |
| `hallway-burning-power-out`, `-flash`, `-firelight` | 498 x 176 | -9, -82 | the lower hallway, whose west end is the burning stairs' |

The loops of the fire and the burning stairwell's two rails lie on the stairwell's canvas, at (160, 294) for the fire, (7, 10) for the smoke and (155, 219) for the sparks,
counted from its first pixel. Memory is 4 bytes a pixel of the whole picture:

| Loop | Pictures, ten a second | Size | Memory |
|---|---|---|---|
| `fire` | 8 | 104 x 179 | 0.57 MB |
| `smoke` | 16 | 260 x 348 | 5.52 MB; at half the size and drawn twice as large 1.4 MB, its forms being soft |
| `sparks` | 16 | 103 x 186 | 1.17 MB |
| The rooms without the fire | 8 | above | 3.34 MB, 2.4 MB with the empty edges cut off |
| The burning stairwell, its rails and the hallway beside it | 9 | above | 3.05 MB |

Today's whole page for the inside of the house, the lobby and the basement included, is 428 x 326, 0.5 MB, and today's fire there is one flame drawn five times.

**What the fire asks of the game's drawing:**

- **Its light is added** (`CanvasItemMaterial.BLEND_MODE_ADD`), its strength going up and down slowly (`flicker()` in `lay.py`).
- **It keeps its own colors.** The scene's `modulate` colors all in it, so the fire, its light and its sparks are drawn with the inverse of
  that color, or outside the scene that has it; in red light alone they would be red and dark.
- **She is lit too**: more of the fire's color the nearer she is (`Fire.picture()`).
- **In order**: room, its firelight, smoke, she, the upper flight's rail with its firelight, flames, the lower flight's rail with its
  firelight, sparks. The flames are one loop, since no rail is drawn between two rows of them. Over her where she can stand come
  single sparks; in the clip a flame's tip reaches 2 of her pixels at most.
- **What the fire costs at the moment** (a pulse of 3 seconds) is told by the rim the game draws round it; the flames keep their colors.
- What of it does harm, how near she may go and what it costs stay the game's own.

With the lamps on (`*-lamps-on`) the rooms are shown for the look; the escape is the night of the blackout and never shows them so.

## Making the pictures again

By Blender 5.2.5, no window, nothing installed beside it, from the root of the repository, one after the other; the folders are any fresh ones:

```sh
HERE=docs/evidence/curly-walrus-escape-hallways-and-stairwell-2026-12-24
FIRST=docs/evidence/burning-building-fire-2026-12-14
BLENDER="blender --background --factory-startup --threads 4 --python-exit-code 1 --python"
for room in hallway hallway-top stairwell; do $BLENDER $HERE/render.py -- --out ROOMS --room $room --samples 24 --card; done
for room in hallway-burning stairwell-burning; do $BLENDER $HERE/render.py -- --out ROOMS --room $room --samples 32 --card; done
for scene in big small smoke; do $BLENDER $FIRST/simulate.py -- --scene $scene --out SEEN; done
uv run --with numpy --with pillow python $HERE/burning.py --seen SEEN --rooms ROOMS --out FIRE
uv run --with numpy --with pillow python $HERE/install.py --rooms ROOMS --fire FIRE --out GAME
uv run --with numpy --with pillow python $HERE/lay.py --rooms ROOMS --fire FIRE --out PICTURES --before BEFORE
```

`install.py` makes the game's pictures from `ROOMS/held` and `FIRE`: the smoke at half its size, the haze under the lower hallway's
ceiling, and that hallway's firelight with the lamps' glass dimmed as the wall beside each is. The render lights the glass however far
off the fire is, which `she-leaves-the-fire.webp` still shows. `tools/render-models.sh escape-rooms` runs all of these steps.

`--card` uses the graphics card. A room is rendered in strips, so that a render needs about 2.3 GB of memory and takes 5 to 15 minutes. `BEFORE` is what
`render.py` wrote at 838165ac10ed91ad2a3a80105fa3f7ffa40391de; without it the pictures side by side are left out. The models it
builds on are those of b765b286500f6cf9a077be2848990e48402fd2f8, in the folders `her-lobby-behind-the-door-2026-12-23`,
`azure-lynx-all-the-fronts-2026-12-19` and `azure-lynx-one-shop-one-door-2026-12-15`.
