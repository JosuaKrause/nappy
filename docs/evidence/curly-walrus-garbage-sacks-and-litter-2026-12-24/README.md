# Garbage sacks and litter, modelled

For the queue entry curly-walrus, step 8: "in the end nothing in the game should be flat -- everything should have a blender model for it"
(inbox #2736). Nothing in the game changes here.

**Claim.** One kit of trash, from a single sack to a heap as high as her shoulder, and the litter that lies about, as models at the game's
scale. The drawings in the game today said only what stands and lies where.
**Limits.** The streets, the houses, her and the light are the running game's, seed 4242, on days 6, 7, 9, 10 and 13; the pictures are laid
into them by a probe, at places picked by hand. The crowd, the cars, the day's events, the drawn street trees and today's sacks and litter are
taken off. Looked at on a computer and not on a phone.

| Picture | What it shows |
|---|---|
| `trash-grows-over-the-days.webp` | One place on days 7, 9 and 13, as large as on the screen |
| `heaps-upper-sidewalk.webp`, `heaps-lower-sidewalk.webp`, `heaps-streets-running-up.webp` | The three heaps on the four kinds of sidewalk, day 13 |
| `heap-beside-a-full-bin.webp`, `sacks-in-an-alley.webp` | Sacks beside the overflowing bin of `spotted-stork-the-bin-filling-2026-12-20`; an alley on day 6 |
| `she-walks-past.webp` | She walks over the litter and past a heap on day 10, a picture every 50 ms |
| `heaps-close.webp`, `bin-close.webp`, `torn-sack-close.webp` | Three times as large as on the screen |
| `the-whole-kit.webp` | Every picture with its shadow, as large as on the screen |
| `pictures/` | The pictures and the long shadows at the game's size, and `trash.json` with their canvases and ground points |

## Its size

25 pixels a meter, as the crowd's people have it: 42 pixels, 1.68 m, from the sole to the hair (`walker.py` of
`speckled-magpie-blender-walker-2026-12-13`), seen from 40 degrees above. A full sack is 60 cm thick and 75 cm high to its knot. The large heap
is 1.5 m high, 3 m long and 1.2 m deep. Cups, cans and bottles have one and a half times their true size, as those round the bin; the newspaper,
the pizza box and the shop's bag have their true size.

## The kit, and when each is meant

The city begins to fall apart on day 5 (`Tuning.degradation_for()`); sacks stand in alleys from then on and before houses from day 6.

| Pictures | Meant for |
|---|---|
| `sack_a` full, `sack_b` half full and sunk, `sacks_two` | From day 5, and on every day after it |
| `heap_small_*`: six, one white; `heap_boards_*`: three, with bundled cardboard and an open carton; `sack_torn` | From day 8, the third act |
| `heap_large_*`: fourteen, one blue and one torn, and a chair that lacks half a leg | From day 12, the fourth act |
| `litter_*`: a newspaper, loose sheets, a cup, a can, a bottle, a shop's bag, a pizza box, an eaten apple, and what the wind drifts together | From day 5 |

- **A heap has two pictures**, `_across` along a wall that runs across the screen and `_up` along one that runs up it. So has the drift.
- **What is in a torn sack and round it is what lies round the bin**, from the same models, so a heap beside a full bin is one with it.
- **A reason for each thing:** sacks lean where they were thrown, the cardboard is tied as it is put out for collection, the chair was put out with
  it, and only what a torn sack held lies before it. The drift lies along a curb or a wall's foot, where the wind leaves it.
- **Litter is duller than what a bin holds**, so that paper on the ground calls nobody, and nothing in it is higher than a cup on its side.

## For the install

Pixels of the game. "Covers" is the ground it takes from its ground point: west, north to east, south.

| Picture | Canvas | Ground point | Covers | High | Shadow's canvas; ground point |
|---|---|---|---|---|---|
| `sack_a` | 21 by 30 | 10, 23 | -8, -5 to 8, 4 | 17 | 24 by 20; 16, 6 |
| `sack_b` | 23 by 24 | 12, 16 | -9, -6 to 8, 6 | 15 | 22 by 22; 13, 7 |
| `sack_torn` | 22 by 33 | 11, 22 | -8, -7 to 8, 9 | 16 | 23 by 20; 14, 8 |
| `sacks_two` | 35 by 32 | 17, 24 | -14, -5 to 15, 7 | 17 | 38 by 18; 23, 6 |
| `heap_small_across` | 50 by 39 | 24, 27 | -21, -7 to 23, 10 | 20 | 52 by 27; 29, 8 |
| `heap_small_up` | 34 by 47 | 19, 31 | -16, -14 to 11, 15 | 20 | 35 by 38; 24, 15 |
| `heap_boards_across` | 50 by 39 | 25, 27 | -22, -7 to 22, 10 | 20 | 55 by 24; 32, 8 |
| `heap_boards_up` | 36 by 41 | 22, 31 | -16, -15 to 10, 7 | 20 | 35 by 29; 24, 15 |
| `heap_large_across` | 87 by 56 | 38, 38 | -36, -10 to 46, 16 | 30 | 94 by 31; 47, 10 |
| `heap_large_up` | 37 by 74 | 19, 43 | -16, -23 to 15, 29 | 30 | 45 by 60; 29, 24 |
| `litter_newspaper` | 20 by 12 | 10, 6 | -9, -6 to 9, 6 | 1 | in the picture |
| `litter_papers` | 17 by 11 | 8, 6 | -8, -4 to 9, 4 | 2 | in the picture |
| `litter_cup` | 9 by 9 | 5, 5 | -3, -2 to 3, 2 | 3 | in the picture |
| `litter_can` | 7 by 7 | 4, 4 | -2, -1 to 2, 1 | 2 | in the picture |
| `litter_bottle` | 13 by 7 | 7, 4 | -5, -2 to 5, 2 | 3 | in the picture |
| `litter_pizza_box` | 22 by 14 | 11, 7 | -11, -5 to 11, 5 | 2 | in the picture |
| `litter_apple` | 10 by 9 | 6, 5 | -4, -2 to 4, 2 | 4 | in the picture |
| `litter_bag` | 16 by 7 | 8, 4 | -8, -3 to 8, 3 | 2 | in the picture |
| `litter_drift_across` | 32 by 8 | 16, 5 | -15, -3 to 16, 3 | 3 | in the picture |
| `litter_drift_up` | 9 by 19 | 4, 10 | -4, -9 to 4, 9 | 3 | in the picture |

| What | Pictures | Files, bytes | In memory, bytes |
|---|---|---|---|
| Sacks | 4 | 5,697 | 10,612 |
| Heaps | 6 | 25,138 | 54,408 |
| Litter | 10 | 5,049 | 8,396 |
| Long shadows | 10 | 6,565 | 51,612 |
| All | 30 | 42,449 | 125,028 |

Memory is each picture cut to what is not empty with a pixel round it, 4 bytes a pixel (`sheets.py`); the seven pictures it replaces come off.

- **Where they stand from the wall** in these pictures: 11 pixels to a sack's ground point, 13 to 16 to a small heap's, 17 and 18 to the large
  one's. The game puts every sack 8 pixels from the wall today, which would push a heap's back into it.
- **On the lower sidewalk a heap goes on under the roof's edge**, as deep as on the upper one.
- **Doors:** the game picks a tile before a house and does not ask for a door, so a heap can stand on its steps. The pictures keep the doors clear.
- **No heap has a body today** (`garbage_sacks.gd` leaves that open until one is seen standing where she has to pass), and she would walk through one
  as high as her shoulder. The large one leaves 38 of an upper sidewalk's 72 pixels free, and 47 of the 80 beside a street running up; in an
  alley, 64 wide, `heap_large_up` leaves 32, so singles, twos and small heaps are what is meant for alleys.
- **Litter is laid at most 8 pixels from the middle of its tile today.** The drift needs the curb or the wall's foot instead.
- **Mirrored**, litter gives twice as many. A sack or a heap is not mirrored, since its shadow falls one way.
- **Code that reads the old pictures:** `src/city/prop.gd` (`SACK`, `SACK_PILE`: the drawing and, from the pictures' widths, the shadow),
  `src/city/garbage_sacks.gd` (one or a pile), `src/city/city.gd` (`_place_garbage_sacks()`), `src/city/litter.gd` (`TEXTURES`, the roll among
  them), `src/city/city_decals.gd` (lays litter by the middle of its picture), `src/dev/scene_recipe.gd` (the names a recipe may use),
  `assets/atlases/membership.json`; and `tests/test_atlas_decoration.gd`, `test_visuals.gd`, `test_bollards.gd`, `test_city_decay.gd`. The files are
  `art/props/garbage_sack*.svg`, `litter_*.svg` and their seven PNGs in `art/illustrated/svg-transfer/props/`.

## Tried and left

- The film's shine as fine creases all over a sack: at the game's size it was noise. The film lies in some fifty flat pieces, and each shines whole.
- A bundle tied both ways, which read as a present, and a chair thrown on its side, which read as a crate.
- A shop's bag with both handles spread, which looked like a crab, and a shut pizza box, whose print looked like a face.

## Make it again

From the root of the repository, with Blender 5.2.5 as `blender`; `DIR` is a folder outside it. Made on main at
f19f703c7d23bdbf02773e1452fb407eab7ad85e, and made twice with the same result to the byte.

```bash
here=docs/evidence/curly-walrus-garbage-sacks-and-litter-2026-12-24
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/trash.py -- --out DIR/renders --samples 16
uv run python $here/finish.py --renders DIR/renders --out DIR/pictures
cp $here/shots.gd tests/probes/  # taken away again afterwards
# AT=0 and ONLY=grows with DAY=7, AT=1 and ONLY=grows with DAY=9 and 13; ONLY=alley with DAY=6; ONLY=walk with DAY=10; and
# ONLY=upper, lower, left, right and bins with DAY=13
DAY=13 ONLY=upper SHOTS=DIR/shots PICTURES=DIR/pictures godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn -- probes/shots.gd
uv run python $here/sheets.py --shots DIR/shots --pictures DIR/pictures --out $here
```

`sacks.py` is the sack and how sacks lie on one another, `things.py` the cardboard, the chair and the flat litter, `trash.py` the kit. The cups, cans,
bottles and paper are `bins.py`'s of `spotted-stork-the-bin-filling-2026-12-20`, and `make.py` of `sandy-penguin-the-streets-furniture-2026-12-19`
renders, both run from their folders and changed in nothing.
