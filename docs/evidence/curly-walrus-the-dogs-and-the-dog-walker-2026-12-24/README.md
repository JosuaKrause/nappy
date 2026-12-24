# The dogs and the man who walks one, as models

For the queue entry curly-walrus, step 7, its first half. **Nothing in the game changes here**: the models, their pictures and their
shadows to look at, and what an install needs.

**Why.** "in the end nothing in the game should be flat -- everything should have a blender model for it" (inbox #2736 in amber-marten).
The drawings in the game today were read for what each thing does and which poses it needs, and for nothing of its look.

**What it shows.** One dog, built from bones and measures, and three breeds of it, told apart by shape, color and stance:

| | Who | At the shoulder | How one knows it |
|---|---|---|---|
| Walked | A tan mongrel | 55 cm | Hanging ears, tail up and wagging, tongue out, red collar, leash to the man |
| Loose | A white spaniel with brown patches | 51 cm | Long ears that fly, blue collar, its leash dragged behind |
| Charging | A black and rust dog, twice as heavy | 73 cm | Ears that stand, head low, teeth, the hair on its shoulders up; no collar |

The man is on the bones, the size and the 32-picture walk of the city's people (24 px to the meter: `walker.py`, speckled-magpie, with
the walk of `leafy-stork-crowd-walks-in-32-2026-12-21`). He is stout, past fifty, bearded, in a blue wool cap, a padded olive vest and a checked red
shirt. His right hand holds the leash.

**Limits.** The street, the houses, she and the light are the running game's (city 4242, day 1); the pictures are laid into it by a probe, so
nothing here is played, and she stands still. The crowd, the cars and the drawn street trees are taken off. No phone was looked at.
The leash is a line drawn by code here as in the game, made from the table below.

## The pictures

| File | What it shows |
|---|---|
| `three-dogs-and-the-man.png` | All of them beside her, as large as in the game and three times as large |
| `dog-walker-goes-{right,left,down,up}.webp` | He and his dog at 32 px a second; the paving stands still under their feet |
| `dog-walker-stands.webp` | He holds against the pull, then the dog sniffs, then it looks round |
| `loose-dog-runs-past.webp`, `loose-dog-runs-down.webp` | The loose dog at 132 px a second |
| `charging-dog-warns-and-comes.webp` | It sits, stands up, warns, comes at 130 px a second, gives up, turns and trots off at 110 |
| `*-slow.webp` | The same pictures at a third of the speed |
| `every-way-{gaits,poses}.png`, `every-way-moving.webp` | Every way of the map, from the pictures themselves, twice as large as in the game and as large |
| `pictures/` | Every picture at the game's size, a sheet a pose: a row a way, a column a picture; `things.json` is the table |

Every clip has a picture each 50 ms, the slow ones each 150 ms.

## What they do, and at which pace

Read from the table of events, `EventInstance` and `FigureLook`. **A picture belongs to the ground covered**: it is the share of a cycle that ground
is, and `cycle` in `things.json` has the pixels of the map a cycle covers along each way, less up and down the screen than across, as the
camera shortens the ground. So no paw or shoe slides in any direction.

| Who | Pose | When the game needs it | Pictures a way | Ways | A cycle covers, px: across, slant, up or down |
|---|---|---|---|---|---|
| Man | `walks` | On his way, 32 px a second | 32 | 8 | 34.9, 26.7, 22.4 |
| | `braced` | Stopped, the dog pulls | 8 | 8 | |
| | `stands` | Stopped, the leash slack | 4 | 8 | |
| Walked | `walk`, `walk_bark` | Beside him; barking as he walks | 32, 32 | 5 | 19.3, 14.7, 12.4 |
| | `stands`, `looks`, `sniffs`, `barks` | He has stopped | 8, 4, 8, 2 | 5 | |
| | `turn_left`, `turn_right` | He turns back | 2, 2 | 9 | |
| Loose | `gallop`, `gallop_bark` | 132 px a second | 24, 24 | 5 | 45.1, 34.5, 29.0 |
| | `stands`, `looks`, `sniffs`, `barks` | Held up | 8, 4, 8, 2 | 5 | |
| Charging | `sits`, `rises` | Waiting for her; she is noticed | 8, 6 | 5 | |
| | `alert`, `alert_bark` | The warning | 8, 2 | 5 | |
| | `gallop` | The charge, 130 px a second | 24 | 5 | 65.1, 49.8, 41.9 |
| | `trot` | It gives up and leaves, 110 px a second | 24 | 5 | 41.4, 31.6, 26.6 |
| | `turn_left`, `turn_right` | It comes round on the spot | 2, 2 | 9 | |

- **24 for a run and 32 for a walk:** at full speed the loose dog bounds 2.9 times a second, which a screen of 60 pictures a second shows in 21.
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
  14 px going up or down, so that he never hides it. Today it is always 26 px to one side of him, whichever way he goes.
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

Together, cut to what is on each as the bake cuts them (`pack.py` prints it): 1564 pictures, 3.4 MB in memory and 1.2 MB of download; 632 shadows, 1.5 MB in memory and
0.2 MB of download. The 46 drawings they replace go. A pose with no shadow of its own takes the one `SHADED` in `scenes.py` names.
What can be left out if that is too much: `walk_bark` and `gallop_bark` in every other picture, 140 pictures.

## What an install touches

- `src/events/simulation/views/event_pictures.gd`: `PERSON*`, `DOG*`, `dog_picture()`, `CHARGING_DOG*`, the pictures a look is made of and the one
  her thought shows (`DOG`, the side view).
- `src/events/simulation/views/figure_look.gd`: `_draw_dog_walker()`, `_draw_loose_dog()`, `_charging_dog_pictures()`, with the two leashes.
- `src/events/simulation/views/event_look.gd`: the bob (`current_bob()`), which these pictures have in them, the two halves of the old stride
  (`gait_is_second_half()`), and what tells a redraw apart (`_picture_key()`).
- `src/events/simulation/event_footprints.gd`, which measures the charging dog by its alert picture, and `LOOSE_LEAD_REACH` in
  `src/events/data/event_catalogue.gd`.
- `src/world/modelled_figure.gd` already has what a figure of this kind needs: gaits by the ground covered, mirrored ways, long shadows.
- `assets/atlases/membership.json` (46 members of `events`), a row in `tools/render_models.py`, `docs/GRAPHICS.md`, and the suites `test_event_strides`,
  `test_event_redraw`, `test_event_views`, `test_hint_pictures`, `test_seen_things`, `test_thought_picture`.
- The badge at the screen's edge that says a dog is coming is a sign and stays.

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
```

`shapes.py` grows limbs together into one skin and makes the pictures, `dog.py` is the dog, its gaits and its breeds, `man.py` the man,
`render.py` every picture and shadow, `pack.py` the sheets and the table, `scenes.py` who is where in each clip, `street.gd` the probe in the
game, `sheets.py` the stills and the clips.
