# The height rule on a street, drawn three ways beside today's (plaid-puffin)

Source commit: `f409bfc356131a3821353d6b4da42ecbad74fcf3`. Nothing of the game is changed by what is here.

The player proposed (inbox #2254 in freckled-pelican) that at each pixel the thing that is higher, its own height plus its
floor's, is drawn in front, where the game sorts whole things by their feet. This trial asks where the two draw a
street otherwise, what three ways of drawing by height look like there, and what each costs. The answers and the
recommendation are in the record plaid-puffin (`tools/decisions.sh plaid-puffin`); the pictures and the numbers are here.

## The rule as the rig computes it

A point `h` pixels above the ground, seen at row `y` of the world, stands over the ground row `y + h`. At one pixel
`y` is the same for everything, so the higher thing is the one whose ground row is further south. A person's every
pixel has one ground row, the feet; a roof's pixel has its own row plus the wall's rows; a car's has its own row plus
the height of the model there; a bird's is the spot on the ground it rises from.

## Where the two differ

`height_census.gd` plays the real game along a scripted route and every third of a second takes every two things that
overlap in the view. 40 runs: seeds 4242, 77, 901, 555 and 31, days 1 to 13 by twos on `--route mark,task,calm,home`,
and day 2 from a crowded avenue; 8169 looks over 46.6 minutes of play. Sizes are in world pixels, which are two
by two on the screen; a person's picture is 24 by 42.

| What overlaps | meetings | a minute | pixels drawn otherwise, mean (most) | today |
|---|---|---|---|---|
| a person (now and then a dog, a cat or another car) and a car | 170 | 3.6 | 75 (192) | stands on the hood or the roof from behind the car |
| her stroller and who chases or robs her | 160 | 3.4 | 269 (415) | the stroller is sorted at her feet, not its own |
| her stroller and a person, a tree, a sack, a signal or a car | 89 | 1.9 | 108 (450) | the same |
| pigeons and squirrels, and a person, a car, a wall or a tree | 52 | 1.1 | 74 (240) | a flock is sorted as one thing |
| a guard posted at a roadblock, and a person or a tree | 40 | 0.9 | 107 (268) | he is sorted at the middle of the barrier, up to 46 rows from his feet |
| **her stroller and a building's corner** | 1 | 0.02 | 387 (387) | the stroller is sorted at her feet: she is 4 rows south of the building's front, the stroller 3 rows north of it |
| the rest (a robbery at a building's corner, the end post of a roadblock and a signal) | 9 | 0.2 | 66 (144) | |

- **The chasers' row is too high for real play**: the runs are kept alive after she is caught (`--invincible`), so a
  chaser goes on standing on her.
- **The building's corner happened once** (seed 4242, day 11, 43 s in) and it is a look of its own: today both are in front
  of the wall, by height the corner cuts the stroller while she is in front (`pictures/buildings.png`).
- **No difference at all**: two people shoulder to shoulder, or a person and a tree, a signal or a sack, since each
  stands on one line of the ground (the count passes such pairs over); a person and a building, 20255 overlaps and
  one of 8 pixels, its furniture on the roof included; a person and a van, 138 overlaps and none.
- **Counted and left out of the table**: a burnt-out car beside a building and the loudspeaker (29 meetings), since the
  height of the one is a guess and the horn of the other is on its pole; a café's tables with a van or a works fence standing
  on the same ground (15 meetings), which no order can make right.
- **Read, and never met over anything that differs**: the people who sit and stand in a park. **Read, and not met at all**: the
  statue, the fountain, the quay's lanterns, the quay's rail within reach of her, a closed street's barrier and what lies
  behind it. A fountain's rim is 52 pixels across and sorted at its middle, so it is expected to differ as a car does.
- **Guessed heights**: the vans and a closed street's wreck (a box), the statue's step and the fountain's rim (6 and 9
  pixels). Only the crowd's car has a model to read.
- **Not read**: her home's door, which lies in the wall, and the city's edge (the bridge and the tunnel's mouth); `unread` in
  `numbers/count.json` says how often each was near her. The small arrows over people and events are not read either.
- **Drawn otherwise by the rig, and no fault of the game**: the end post of a barrier that runs up the street. The rig sorts it by its
  feet and so puts it behind the last stretch of the board; the game draws it in front, as the player has it (PLAYTEST-124, statement
  21: "only the near post stands in front"). What height says there hangs on how high the board is, which the rig guesses.
- **Not asked of the game**: the sea wall and the water are ground, under everything standing; a shadow stays where it
  is, on the ground, in every way here.

### Birds at a building: it is the roof's height that says

A roof is as high as its wall, 32 pixels for each row; a pigeon circles at 20 to 54 and climbs on as it leaves. Pixels where a
bird and a building overlap in the 40 runs, and in how many of them the bird is in front:

| Wall | overlap | by height | today |
|---|---|---|---|
| 1 row (32 pixels) | 9210 | 7406 | 9210 |
| 2 rows | 14417 | 1534 | 1534 |
| 3 rows | 3311 | 40 | 374 |
| 4 rows | 2107 | 44 | 44 |

No flock rose from behind a one-row building in these runs, so the case where today's order hides a bird that the rule puts
over the roof is reasoned from the same heights and not counted. The low buildings are the two beside the notch in front of her
home (seeds 4242, 77 and 901).

A count is of the pixels of the two things alone; a third thing over them is not taken off.

## The pictures

Every column and every row has its name in the picture. The columns: today | own feet (step 1: the stroller, each bird, the
posted guard sorted at their own feet) | step 1 and the car in two halves | step 1 and the shader |
3D with soft edges | 3D with hard edges. Each crop is twice its size on the screen. The moments are the game's own,
written down while it ran, and drawn by `street/`.

- `pictures/cars.png`: people behind a car; people as a car comes; a person inside a car's own ground, which no order
  can make right.
- `pictures/pram.png`: the stroller beside a person, behind a street tree (the dark figure is a robber, over her), under
  a guard who chases her, and held into the far side of a car.
- `pictures/buildings.png`: the stroller at a building's corner, and pigeons at the low building beside her home, still
  below its roof's height.
- `pictures/birds-and-guard.png`: pigeons behind a person, pigeons behind a car, a person behind a guard posted at a
  roadblock. The small dark bar on the car's hood in the last three columns of the second row is the top row of a pigeon's
  picture: its spot on the ground is inside the car's own ground.
- `pictures/crowded-today.png`, `pictures/crowded-3d.png` and `pictures/flocked-own-feet.png`: the crowded avenue the
  cost is measured on, 80 people and nine cars, at the screen's size, without and with the flock.
  `pictures/avenue-today.png` is the same avenue as the game had it.

## The ways

| Way | What it does |
|---|---|
| `sorted` | the game's: each thing one canvas item, sorted by its feet, shadows on a layer under them |
| `feet` | step 1: the same, with the stroller, each bird and the posted guard sorted at their own feet (and the barrier's post, see above); the car whole |
| `feet-bands` | step 1, with the birds whose feet are within the same 12 rows kept in one canvas item |
| `slices` | step 1, and a car cut in two halves |
| `shader` | step 1, and what is deep (buildings, cars, vans) is drawn twice, once into a picture of heights; then everybody else, sorted by feet, leaves out the pixels where that picture is higher |
| `depth` | a 3D scene seen straight on: a card per picture whose depth is its ground row, the car's from its height picture, one MultiMesh per atlas page; solid pixels write depth, see-through ones are blended after |
| `depth-hard` | the same with every pixel either whole or absent |
| `…-birds`, `…-two`, `…-kin` | any of them with the birds on the crowd's atlas page; with the birds and the stroller; with those and her. The picture is the same, pixel for pixel |
| `…-one` | any of them with every atlas page on one 2048 by 2048 picture |

The shader way compares upright against deep only. Deep against deep is by feet: 2D has no depth to write, so
everything against everything needs a copy of the screen for each thing drawn.

**Are the pictures the same where nothing overlaps?** Pixels of the 1280 by 720 screen that differ from today's, with
the places where the order differs included (`street.gd`, `--shots`):

| Scene | `feet` | `slices` | `shader` | `depth` | `depth-hard` |
|---|---|---|---|---|---|
| crowded: more than one step of 255 | 640 | 4138 | 2888 | 45654 | 103187 |
| crowded: more than 24 steps | 624 | 3279 | 2224 | 2406 | 33893 |
| crowded, with the flock: more than 24 steps | 1431 | 3841 | 2726 | 2878 | 34579 |
| as the game had it: more than one step | 640 | 644 | 640 | 18661 | 55997 |
| as the game had it: more than 24 steps | 624 | 624 | 624 | 624 | 24329 |

- `feet`, `slices` and `shader` are the same pixel for pixel outside those places, the last two in the browser too.
- `depth` is in the same place, with no blur and no shift. Its small differences are on soft edges: a pixel at least
  nine tenths solid is drawn solid, since an inside pixel that is nearly solid (the hood of the stroller has them)
  would otherwise let what is behind it through. A camera within a 250th of a pixel of a picture's own edge rounds
  to the other side in 3D; the rig moves the camera off such a spot for every way.
- `depth-hard` is not the same picture. Half of the filled pixels of her picture, a third of a walker's and a quarter of a
  shadow's are see-through, and it shows as a darker, ragged outline. Shadows can be drawn no other way than blended.

## The cost

The crowded avenue (80 people, 9 cars, 2 buildings, 102 things), everybody walking; the same with a flock of 11 pigeons
over it, each on a small round of its own; and a third street with few people and a flock over a car (`car-birds`).
Every way in turn, 5 rounds of 150 frames, twice; the software browser 3 rounds of 40, twice. **Draws are read on every
frame**: the middle, with the least and the most over the walk. The other figures are the middle of the rounds' middles,
with the lowest and highest round for a frame, all with the flock in view. Other programs kept the machine busy, so a
frame's time spreads by more than half; read a difference within the spread as none.

| Way | draws, crowded | draws, crowded and a flock | draws, a flock over a car | moving, ms | drawing (CPU), ms | a frame on the desktop, ms | a frame in Chrome on the same card, ms | a frame in Chrome drawn in software, ms | textures, MB |
|---|---|---|---|---|---|---|---|---|---|
| `sorted` (today) | 21 (21 to 22) | 23 (21 to 24) | 22 (21 to 24) | 0.25 | 1.20 | 6.9 (4.9 to 13.0) | 7.2 (6.3 to 8.1) | 76 (68 to 78) | 16.0 |
| `feet` (step 1) | 24 (22 to 27) | 34 (29 to 41) | 28 (25 to 34) | 0.27 | 1.29 | 7.6 (4.7 to 13.4) | 7.3 (6.7 to 8.5) | 76 (74 to 78) | 16.0 |
| `feet-bands` | 24 (22 to 27) | 30 (26 to 34) | 26 (24 to 30) | 0.27 | 1.35 | 8.3 (4.6 to 14.9) | 7.3 (6.2 to 8.2) | 76 (66 to 78) | 16.0 |
| `feet-kin` | 21 (20 to 23) | 21 (20 to 23) | 18 (16 to 19) | 0.27 | 1.21 | 7.3 (5.0 to 14.6) | 7.0 (6.4 to 7.9) | 75 (73 to 78) | 18.6 |
| `slices` | 24 (22 to 27) | 35 (27 to 42) | 30 (26 to 38) | 0.29 | 1.28 | 7.8 (6.6 to 16.3) | 7.2 (6.5 to 8.5) | 74 (74 to 78) | 16.0 |
| `slices-kin` | 21 (20 to 23) | 21 (20 to 23) | 18 (16 to 19) | 0.31 | 1.37 | 7.7 (6.5 to 14.2) | 7.2 (6.5 to 8.1) | 76 (74 to 77) | 18.6 |
| `shader` | 31 (29 to 34) | 41 (34 to 48) | 38 (33 to 45) | 0.42 | 2.29 | 8.6 (6.4 to 19.4) | 7.5 (6.8 to 9.2) | 85 (78 to 88) | 23.1 |
| `shader-kin` | 28 (26 to 30) | 28 (26 to 30) | 28 (26 to 29) | 0.39 | 2.19 | 7.9 (5.6 to 15.6) | 7.2 (6.6 to 8.7) | 84 (83 to 88) | 25.7 |
| `depth` | 16 (16 to 16) | 18 (18 to 18) | 18 (18 to 18) | 1.47 | 1.33 | 11.0 (7.9 to 17.5) | 9.1 (8.1 to 10.2) | 126 (124 to 130) | 16.0 |
| `depth-hard` | 9 (9 to 9) | 10 (10 to 10) | 10 (10 to 10) | 0.60 | 1.17 | 8.0 (5.2 to 15.9) | 7.5 (7.0 to 8.8) | 97 (95 to 100) | 16.0 |

**What step 1 costs by itself.** Without birds 3 draws more than today, with a flock 11 more in the middle, and up to 41
where today's most is 24, and no difference in time that shows here. A draw ends where two neighbors in the order come from
different atlas pages: the birds are on the events' page, the people and the cars on the crowd's, she and the stroller on pages of
their own. So each bird that stands between two people by its feet costs up to two draws, whatever it is made of:
- one item a bird and one item for each band of 12 rows differ by 4 draws, since the birds of a flock are spread over
  more rows than a band has and people stand between them;
- on the crowd's page they cost nothing more.

**Which pictures have to move.** The same streets again, 5 rounds of 150 frames, twice (`numbers/…-pages-….json`), every
way in turn in one session, so its times compare with each other and not with the table above:

| Way | draws, crowded | draws, crowded and a flock | draws, a flock over a car | moving, ms | drawing (CPU), ms | a frame on the desktop, ms | a frame in Chrome drawn in software, ms | textures, MB |
|---|---|---|---|---|---|---|---|---|
| `sorted` (today) | 21 (21 to 22) | 23 (21 to 24) | 22 (21 to 24) | 0.27 | 1.33 | 8.0 (4.8 to 15.1) | 73 (58 to 77) | 16.0 |
| `feet` (step 1) | 24 (22 to 27) | 34 (29 to 41) | 28 (25 to 34) | 0.34 | 1.61 | 9.1 (5.6 to 16.6) | 74 (64 to 75) | 16.0 |
| `feet-birds` | 24 (22 to 27) | 24 (22 to 27) | 21 (19 to 22) | 0.29 | 1.35 | 8.3 (4.6 to 16.0) | 73 (68 to 76) | 18.9 |
| **`feet-two` (recommended)** | 22 (21 to 25) | 23 (21 to 25) | 20 (18 to 21) | 0.33 | 1.56 | 9.5 (5.0 to 15.5) | 72 (66 to 76) | 18.8 |
| `feet-kin` | 21 (20 to 23) | 21 (20 to 23) | 18 (16 to 19) | 0.33 | 1.43 | 8.6 (4.5 to 15.8) | 74 (62 to 75) | 18.6 |
| `slices-two` | 22 (21 to 25) | 23 (21 to 25) | 20 (18 to 21) | 0.37 | 1.67 | 10.1 (4.3 to 15.5) | 74 (59 to 78) | 18.8 |
| `shader` | 31 (29 to 34) | 41 (34 to 48) | 38 (33 to 45) | 0.48 | 2.73 | 10.9 (4.9 to 17.2) | 82 (76 to 86) | 23.1 |
| `shader-two` | 29 (27 to 32) | 30 (27 to 32) | 30 (28 to 31) | 0.45 | 2.53 | 9.7 (5.8 to 18.5) | 82 (77 to 83) | 25.9 |
| `depth` | 16 (16 to 16) | 18 (18 to 18) | 18 (18 to 18) | 1.61 | 1.49 | 11.2 (7.2 to 20.1) | 122 (117 to 130) | 16.0 |

The birds and the stroller are enough: with a flock in view step 1 then takes today's draws. Her own page could go too and would save 2
more, but the parents are on pages of their own because the player asked for it, "since it's guaranteed to not use half of
it" (PLAYTEST-109): a run loads only the parent it draws. Today's order with all three on the crowd's page takes 19
(`numbers/native-…-crowd-page.json`). The page here is laid out wastefully, which is most of the 3 MB more.

**With every page on one picture** (`numbers/native-…-one-page.json`): `sorted-one` and `feet-one` 2 draws, `depth-one`
8, `shader-one` 9, with or without the flock, for 47.4 MB of textures (54.4 for the shader) against 16.0. Such a picture
is 2048 by 2048 and mostly empty here.

"Moving" is the script's time to bring everything to its new place: 2.0 ms for `depth` in the browser against 0.3 for today,
since the far things are sorted first for their soft edges and every card is written out again. "Drawing" is the
engine's own CPU time; in the browser it is 0.2 to 0.4 ms for every way. `numbers/` has every round, and the avenue as
the game had it (12 people; today 17 draws, 14 to 18, and step 1 18, 16 to 20).

What the numbers do not say:
- **Nothing here is a phone**, and that holds for step 1 as for the shader. The browser drawn in software is the nearest to
  a weak graphics card, and it is not one. There the 3D way is clearly longer (126 against 76 ms, the ranges far
  apart). The shader's 85 (78 to 88) against 76 (68 to 78), and 82 (76 to 86) against 73 (58 to 77) the second time, has ranges that
  touch, so it may be longer and by how much is not known. Step 1 shows no difference.
- **The rig is cheaper than the game.** Its avenue takes 21 draws where the game's own count on that street is over 300,
  as the ground is one photograph and no events, marks or meters are drawn. So the rig tells the ways apart, and not
  what share of a real frame they are. The 3D way saves 5 draws here; what it would save in the game is not measured.
- No roadblock with its guards stands in the streets that were measured. A posted guard sorted at his own feet is one
  more thing from the events' page for each guard.
- **The rig draws every shadow on a layer of its own.** In the game a bird that is a node of its own would fill its shadow in
  place, among the people (`EventLook._put_down_shadow()`), which the figures here do not show.
- The textures include the car's height picture (1 MB) for every way, today's too. The depth and color buffers of
  the 3D view are not in the engine's count; by size they are about 7 MB at 1280 by 720.

**The download.** The web engine is built without 3D. All its left-out parts together save 2,901,797 bytes of the
compressed engine, from 10,054,758 to 7,159,098 (the record breezy-tapir). The `depth` ways need one of them back
(`disable_3d` in `tools/web-template/profile.args`; 3D physics, navigation and headsets can stay out), so they cost
the player at most 2.9 MB more. That is a bound from the record: no engine was built. The other ways need nothing.
The trial's own web export used the engine's stock template.

## Run it again

The scratch folders (`$S`) are not kept. `$R` is the checkout, after `tools/check.sh` has baked its atlases.

```sh
# the car's heights, from its model
blender --background --factory-startup --python car_heights.py -- \
    --model $R/docs/evidence/rosy-dolphin-blender-car-2026-12-13/car.py --out $S/heights
# the count, one run
HC_HEIGHTS=$S/heights HC_OUT=$S/census HC_NAME=walk godot --headless --fixed-fps 30 --path $R \
    res://docs/evidence/plaid-puffin-height-trial-2026-12-14/height_census.tscn -- --no-save --no-title \
    --no-telemetry --invincible --seed 4242 --day 3 --route mark,task,calm,home
# one street written down, 6 s in, with its ground; needs a display
HC_HEIGHTS=$S/heights HC_OUT=$S/streets HC_NAME=avenue HC_STREET=6 godot --fixed-fps 30 --resolution 1280x720 \
    --path $R res://docs/evidence/plaid-puffin-height-trial-2026-12-14/height_census.tscn -- --no-save --no-title \
    --no-telemetry --invincible --steady-camera --seed 4242 --day 4 --spawn arterial --walk east
python3 crowd_a_street.py $S/streets/avenue.street.json $R/assets/atlases/baked/regions.json \
    $S/streets/crowded.street.json && cp $S/streets/avenue.ground.png $S/streets/crowded.ground.png
# the same with the flock of another moment over it
python3 crowd_a_street.py $S/streets/avenue.street.json $R/assets/atlases/baked/regions.json \
    $S/streets/flocked.street.json $S/streets/birds-walker.street.json && \
    cp $S/streets/avenue.ground.png $S/streets/flocked.ground.png
street/prepare.sh $R $S/heights $S/streets $S/street && cd $S/street && godot --headless --import --path .
godot --path . -- --shots $S/shots --scenes avenue,crowded,flocked
kinds.sh $S/shots cars.png "car-b:780:540:People behind a car"   # a sheet with its labels
godot --path . -- --measure $S/native.json --scene crowded --rounds 5 --frames 150 \
    --ways sorted,feet,feet-birds,feet-two,feet-kin,slices-two,shader,shader-two,depth
godot --headless --path . --export-release Web $S/web/index.html
python3 street/web_run.py $S/web "measure=1&scene=crowded&rounds=5&frames=150" $S/web.json CHROME PROFILE 600 \
    --disable-frame-rate-limit --disable-gpu-vsync
```

The other moments: `car-b` seed 555 day 7 at 7.33 s, `car-a` seed 77 day 3 at 5 s, `car-c` seed 555 day 5 at 3.33 s,
`pram-walker` seed 901 day 3 at 15 s, `pram-tree` seed 4242 day 9 at 57 s, `pram-robber` seed 4242 day 7 at 26 s,
`pram-car` seed 901 day 7 at 16.67 s, `corner` seed 4242 day 11 at 43 s, `low-roof-birds` seed 4242 day 3 at
6.67 s, `guard` seed 901 day 13 at 16.33 s, all on `--route mark,task,calm,home`; `birds-walker` seed 77 at 16 s and
`car-birds` seed 4242 at 11 s, day 2 on `--spawn arterial --route spawn:signal,spawn:square,spawn:landmark,home`.
