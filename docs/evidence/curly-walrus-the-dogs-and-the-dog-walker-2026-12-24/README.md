# The dogs and the man who walks one, as models

For the queue entry curly-walrus, its step 7: the models of the dogs and of the man who walks one, their pictures and their
shadows, and what they look like in the running game (`in-game/`).

**Why.** "in the end nothing in the game should be flat -- everything should have a blender model for it" (inbox #2736 in amber-marten).
The old drawings were read for what each thing does and which poses it needs, and for nothing of its look.

**What it shows.** One dog, built from bones and measures, and three breeds of it, told apart by shape, color and stance:

| | Who | At the shoulder | How one knows it |
|---|---|---|---|
| Walked | A tan mongrel | 55 cm | Hanging ears, tail up and wagging, tongue out, red collar, leash to the man |
| Loose | A white spaniel with brown patches | 51 cm | Long ears that fly, blue collar, its leash dragged behind |
| Charging | A black and rust dog, twice as heavy | 73 cm | Ears that stand, head low, teeth, the hair on its shoulders up; no collar |

The man is on the bones, the size and the 32-picture walk of the city's people (24 px to the meter: `walker.py`, speckled-magpie, with
the walk of `leafy-stork-crowd-walks-in-32-2026-12-21`). He is stout, past fifty, bearded, in a blue wool cap, a padded olive vest and a checked red
shirt. His right hand holds the leash.

**Limits.** In `in-game/` the game itself puts each of them down and moves them, on a street with no street tree in view and with the
day's other events taken off; she is held still or walked by the probe. In the pictures and clips beside this file the street, she and the light are the running
game's (city 4242, day 1) and the pictures are laid into it by a probe, so nothing there is played; the crowd, the cars and the drawn street trees are taken
off. No phone was looked at. The leash is a line drawn by code, made from the table below.

## In the running game

Above or to the left each clip is as large as on the screen, and the rest is the same pixels three times as large. Each shows its
pictures 50 ms apart, one for every 50 ms of the game, so they run at the game's own pace: read off the pictures she walks 123 px a second
and runs 230 (the game's 124 and 227), the loose dog goes 164 and the charging one 176. She runs from it a third of a second after it sets off. Seed 4242, day 1, with the game's own
crowd and cars, but where a row says otherwise.

| File in `in-game/` | What it shows |
|---|---|
| `dog-walker-in-game-{across,up,at-dusk}.webp` | He walks past her. Going up he turns off the sidewalk at the end, where something shuts it |
| `loose-dog-in-game-{across,up,at-dusk}.webp` | It runs past her, the leash after it |
| `charging-dog-in-game-across.webp`, `charging-dog-in-game-at-dusk.webp` | One that waits: she comes near, it stands up and warns, comes, and lets go of her as she runs, on a sidewalk where nothing stops it (`AT=0`) |
| `charging-dog-in-game-down.webp` | The same, coming down the street |
| `charging-dog-in-game-gives-up.webp` | One sent at her across a street dug up from side to side: it is held at the works, gives up, stands and stares without a bark, and trots off. Staged: the works are put there and the crowd is taken off |
| `dogs-under-a-roof.png` | On the lower sidewalk of a street running across, where a roof covers the paws: all of them as large as on the screen and three times as large. The black dog sitting and warning, the loose one, the man with his dog |
| `badge-and-thoughts.png` | The charging dog's badge at the edge of the screen and her thoughts about the other two, three and two times as large as on the screen |

The clips are of 5ad6bf641f8f9c7136ff246f99c6d59cf50ff0ca (`refs/pull/2774/head`), at her pace of #2615. The still under a roof is of
e20f1d0b2be0224f6316e7c48713645b34dc06ba and the badge and the thoughts of 4be2d2388cf8580c908d407e4b9d6f6fca4ff83a; the dogs' pictures are the same in all three. The cuts leave out the
roofs' tanks and pipes, which are still old drawings.

## The pictures

| File | What it shows |
|---|---|
| `three-dogs-and-the-man.png` | All of them beside her, as large as in the game and three times as large |
| `dog-walker-goes-{right,left,down,up}.webp` | He and his dog at 32 px a second; the paving stands still under their feet |
| `dog-walker-stands.webp` | He holds against the pull, then the dog sniffs, then it looks round |
| `loose-dog-runs-past.webp`, `loose-dog-runs-down.webp` | The loose dog at 132 px a second, its pace before #2615, when a bound covered what its legs do |
| `loose-dog-runs-past-slow.webp` | The same pictures at a third of the speed |
| `every-way-{gaits,poses}.png`, `every-way-moving.webp` | Every way of the map, from the pictures themselves, twice as large as in the game and as large |
| `pictures/` | Every picture at the game's size, a sheet a pose: a row a way, a column a picture; `things.json` is the table |

Every clip has a picture each 50 ms, the slow ones each 150 ms.

## What they do, and at which pace

Read from the table of events and `EventInstance`. **A picture belongs to the ground covered**: it is the share of a cycle that ground
is, and `cycle` in `things.json` has the pixels of the map a cycle covers along each way, less up and down the screen than across, as the
camera shortens the ground. So no paw or shoe slides in any direction. **In the game a bound covers more than the table says**, since the two
running dogs are faster than when they were modelled: 56.2 px for the loose one and 87.8 for the charging one, across. What is over what
the legs cover is covered in the two parts of the bound in which all four paws are in the air (`flying_farther()` in `src/world/modelled_figure.gd`).

| Who | Pose | When the game needs it | Pictures a way | Ways | A cycle covers, px: across, slant, up or down |
|---|---|---|---|---|---|
| Man | `walks` | On his way, 32 px a second | 32 | 8 | 34.9, 26.7, 22.4 |
| | `braced` | Stopped, the dog pulls | 8 | 8 | |
| | `stands` | Stopped, the leash slack | 4 | 8 | |
| Walked | `walk`, `walk_bark` | Beside him; barking as he walks | 32, 32 | 5 | 19.3, 14.7, 12.4 |
| | `stands`, `looks`, `sniffs`, `barks` | He has stopped | 8, 4, 8, 2 | 5 | |
| | `turn_left`, `turn_right` | He turns back | 2, 2 | 9 | |
| Loose | `gallop`, `gallop_bark` | 164 px a second | 24, 24 | 5 | 45.1, 34.5, 29.0 |
| | `stands`, `looks`, `sniffs`, `barks` | Held up | 8, 4, 8, 2 | 5 | |
| Charging | `sits`, `rises` | Waiting for her; she is noticed | 8, 6 | 5 | |
| | `alert`, `alert_bark` | The warning | 8, 2 | 5 | |
| | `gallop` | The charge, 175.5 px a second | 24 | 5 | 65.1, 49.8, 41.9 |
| | `trot` | It gives up and leaves, 110 px a second | 24 | 5 | 41.4, 31.6, 26.6 |
| | `turn_left`, `turn_right` | It comes round on the spot | 2, 2 | 9 | |

- **24 for a run and 32 for a walk:** at full speed the loose dog bounds 2.9 times a second across the screen and 4.5 up and down it, the charging one
  2 and 3.1.
- **Read off the running game**, every drawn frame at 60 a second, before and after a run's pictures were
  fitted to the pace of #2615. The game moves things 30 times a second, and before it picked a run's picture once in each of them.

  | | Bounds or steps a second | Pictures shown of one | A paw that is down moves at most |
  |---|---|---|---|
  | Loose dog across: before, now | 3.6, 2.9 | 8, 20 | 4.5 px, 1.7 |
  | Loose dog up the street: before, now | 5.5, 4.5 | 5, 13 | 3.4 px, 0.9 |
  | Charging dog across: before, now | 2.6, 1.9 | 11, 23 | 2.3 px, 2.7 |
  | Walked dog across; down (his pace is the same, 32 px a second) | 1.7; 2.6 | 32; 23 | nothing |
- **5 ways** are east, south-east, south, north-east and north; the western ones are mirrored. **9** are the half turn from north to south by east,
  every 22.5 degrees; coming round to the left through the west is `turn_right` mirrored.
- **Measured** (`render.py --check-pace`): a standing foot strays from its spot by one picture's ground at most, 0.4 to 1.1 px walking and 1.1 to 2.7 px
  running. Drawn on the ground its picture belongs to, as the game draws the city's people, it strays by nothing; the clips draw the man and
  his dog so.
- **Mirroring** (`--check-mirror`): the mirrored picture and the dog truly headed west differ by more than 8 of 255 in at most 3 pixels.

## The leash

`leash` in `things.json` has, for every picture, where the leash is held or tied: x to the right and y down from the foot point, in pixels of the
map. For a mirrored picture x is taken with the other sign.

- **The walked dog's** goes from the man's right hand to the top of the collar. It is drawn between the two, over the one farther up the screen and under the one
  nearer. He walks with the dog 27 units of ground ahead (27 px across, 17 px up or down) and to his right by 4 px going across, 9 to
  14 px going up or down, so that he never hides it.
- **The loose dog's** hangs from the right side of its collar, over the first of the two places in `drag` (past the chest, beside the elbow) to the second, on
  the ground beside its hind legs. Behind it lies a chain of 13 links of 2 px, each pulled along by the one before it (`Dragged` in
  `scenes.py`), so that it follows late and rounds a corner after the dog, and ends in the loop for a hand.

## Sizes, foot points and what the atlas grows by

| Who | Canvas, px | Foot point | Pictures | Shadow canvas | Its foot point | Shadows |
|---|---|---|---|---|---|---|
| Man | 26 × 44 | 13, 37 | 352 | 37 × 31 | 27, 6 | 144 |
| Walked | 32 × 34 | 15, 24 | 466 | 38 × 27 | 24, 9 | 144 |
| Loose | 34 × 33 | 16, 23 | 350 | 38 × 27 | 24, 9 | 112 |
| Charging | 47 × 43 | 22, 30 | 396 | 53 × 38 | 33, 13 | 232 |

Together, everything rendered, cut to what is on each as the bake cuts them (`pack.py` prints it): 1564 pictures, 3.4 MB in memory and 1.2 MB of download; 632 shadows, 1.5 MB in memory and
0.2 MB of download. A pose with no shadow of its own takes the one `SHADED` in `scenes.py` names.

**In the game** are the 1176 pictures and 584 shadows of what it shows (`pack.py --game`, `GAME` in it), under `art/illustrated/{dog-walker,walked-dog,loose-dog,charging-dog,long-shadows}/`.
Him standing and holding against the pull, the walked dog and the loose one standing, looking round and sniffing, and every turn on the spot are rendered and left out: over
13000 ticks of days walked neither the man nor the loose dog ever stood.

**`badge.png`** in each dog's folder is one of its pictures cut to what is drawn on it, for the badge and the thought: with the empty part of the canvas
round it the dog was shown a third smaller there. The black dog's has a pale line of one pixel round it, since it was hardly seen on the badge's dark ground.

## Made after

Photographs on Wikimedia Commons, looked at and not kept: Rottweilers walking and standing, a Dobermann, a Boxer and small mongrels running, a
Cane Corso standing, dogs on a leash in a street. From them come how low a big dog carries its head as it comes, the rust over the eyes, on the muzzle and on the
legs, how the ears fly, and that a leash hangs in a bow when nobody pulls.

## Make it again

From the root of the repository, with Blender 5.2 as `blender`; `DIR` is a folder outside the repository. Made on main at
a96c7c50b9a3eb4db0d1beddc6cb41189e906c54. Two runs give the same files.

```bash
here=docs/evidence/curly-walrus-the-dogs-and-the-dog-walker-2026-12-24
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/render.py -- --out DIR
uv run python $here/pack.py --from DIR --out $here/pictures
uv run python $here/scenes.py --from DIR --out DIR/timelines
cp $here/street.gd tests/probes/street.gd  # taken away again afterwards
SHOTS=DIR/shots TIMELINES=DIR/timelines godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn -- probes/street.gd
uv run python $here/sheets.py --shots DIR/shots --out $here

# the game's own files, into art/illustrated/ (renders all of it first; --check compares and installs nothing)
tools/render-models.sh dog-walker walked-dog loose-dog charging-dog

# a clip of the running game
SHOTS=DIR/game CLIP=5 MEN=dog_walker,loose_dog,waits PLACES=upper godot --path . --resolution 1280x720 --fixed-fps 60 \
    res://tests/tests.tscn -- probes/curly_walrus_dogs_shots.gd > DIR/game/log.txt  # PLACES=right WAY=-1 is up the street, DAYLIGHT=0.12 dusk
uv run python $here/game.py --shots DIR/game --name dog_walker-upper --out dog-walker-in-game-across.webp --cut 200 170 760 230
# under a roof: CLIP=4 MEN=waits,loose_dog,dog_walker PLACES=lower AT=3, pictures cut round each
# the one that gives up: CLIP=7 MEN=held PLACES=upper AT=3, then
uv run python $here/game.py --shots DIR/game --name held-upper --out charging-dog-in-game-gives-up.webp --cut 540 180 720 260 --to 70
```

`shapes.py` grows limbs together into one skin and makes the pictures, `dog.py` is the dog, its gaits and its breeds, `man.py` the man,
`render.py` every picture and shadow, `pack.py` the sheets, the table and the game's own files, `scenes.py` who is where in each clip, `street.gd` the probe in the
game, `sheets.py` the stills and the clips, `game.py` the clips of the running game.
