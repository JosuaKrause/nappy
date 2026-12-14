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
| her stroller and a person, a tree, a sack, a signal or a car | 90 | 1.9 | 111 (450) | the same |
| pigeons and squirrels, and a person, a car, a wall or a tree | 52 | 1.1 | 74 (240) | a flock is sorted as one thing |
| the rest (a robbery at a building's corner, a post of a roadblock behind a signal) | 9 | 0.2 | 66 (144) | |

- **The chasers' row is too high for real play**: the runs are kept alive after she is caught (`--invincible`), so a
  chaser goes on standing on her.
- **Left out, because I guessed the height**: a burnt-out car beside a building (a box 16 rows high) and the
  loudspeaker, whose horn is on its pole and not on the ground.
- **No difference at all**: two people shoulder to shoulder, or a person and a tree, a signal or a sack, since each
  stands on one line of the ground (the count passes such pairs over); a person and a building, 20255 overlaps and
  one of 8 pixels, its furniture on the roof included; a person and a van, 138 overlaps and none (the vans' heights are
  a box, guessed).
- **Not in the count, seen in the pictures**: the end post of a barrier that runs up the street, which the game draws
  over the last trestle. By height the trestle's plank, read here as standing, is in front of it.
- **Not asked of the game**: the sea wall and the water are ground, under everything standing, and nothing in the
  walks overlapped them; a shadow stays where it is, on the ground, in every way here.

A count is of the pixels of the two things alone; a third thing over them is not taken off.

## The pictures

In each sheet the columns are today | slices | a shader in 2D | 3D with soft edges | 3D with hard edges, each crop twice its
size on the screen. The moments are the game's own, written down while it ran, and drawn by `street/`.

- `pictures/cars.png`: people behind a car; people as a car comes; a person inside a car's own ground, which no order
  can make right.
- `pictures/pram.png`: the stroller beside a person, behind a street tree, under a guard who chases her, and held into
  the far side of a car.
- `pictures/birds-and-barrier.png`: pigeons behind a person, pigeons behind a car, a barrier's end post.
- `pictures/crowded-today.png` and `pictures/crowded-3d.png`: the crowded avenue the cost is measured on, 80 people
  and eight cars, at the screen's size. `pictures/avenue-today.png` is the same avenue as the game had it.

## The ways

| Way | What it does |
|---|---|
| `sorted` | the game's: each thing one canvas item, sorted by its feet, shadows on a layer under them |
| `slices` | the same, with the stroller and each bird sorted at its own feet, and a car cut in two halves |
| `shader` | what is deep (buildings, cars, vans) is drawn twice, once into a picture of heights; then everybody else, sorted by feet, leaves out the pixels where that picture is higher |
| `depth` | a 3D scene seen straight on: a card per picture whose depth is its ground row, the car's from its height picture, one MultiMesh per atlas page; solid pixels write depth, see-through ones are blended after |
| `depth-hard` | the same with every pixel either whole or absent |
| `…-one` | any of them with every atlas page on one 2048 by 2048 picture |

The shader way compares upright against deep only. Deep against deep is by feet: 2D has no depth to write, so
everything against everything needs a copy of the screen for each thing drawn.

**Are the pictures the same where nothing overlaps?** Pixels of the 1280 by 720 screen that differ from today's, with
the places where the order differs included (`street.gd`, `--shots`):

| Scene | `slices` | `shader` | `depth` | `depth-hard` |
|---|---|---|---|---|
| crowded: more than one step of 255 | 4138 | 2888 | 45654 | 103187 |
| crowded: more than 24 steps | 3279 | 2224 | 2406 | 33893 |
| as the game had it: more than one step | 644 | 640 | 18661 | 55997 |
| as the game had it: more than 24 steps | 624 | 624 | 624 | 24329 |

- `shader` and `slices` are the same pixel for pixel outside those places, in the browser too.
- `depth` is in the same place, with no blur and no shift. Its small differences are on soft edges: a pixel at least
  nine tenths solid is drawn solid, since an inside pixel that is nearly solid (the hood of the stroller has them)
  would otherwise let what is behind it through. A camera within a 250th of a pixel of a picture's own edge rounds
  to the other side in 3D; the rig moves the camera off such a spot for every way.
- `depth-hard` is not the same picture. Half of the filled pixels of her picture, a third of a walker's and a quarter of a
  shadow's are see-through, and it shows as a darker, ragged outline. Shadows can be drawn no other way than blended.

## The cost

The crowded avenue (80 people, 8 cars, 2 buildings, 102 things), everybody walking. Every way in turn, 4 rounds of 240
frames, twice; the software browser 3 rounds of 40 frames, twice. Each figure is the middle of the rounds' middles,
with the lowest and highest round for a frame. Other programs kept the machine busy, so a frame's time spreads by
half; read a difference within the spread as none.

| Way | draws | moving, ms | drawing (CPU), ms | a frame on the desktop, ms | a frame in Chrome on the same card, ms | a frame in Chrome drawn in software, ms | textures, MB |
|---|---|---|---|---|---|---|---|
| `sorted` (today) | 22 | 0.20 | 1.22 | 7.2 (4.5 to 10.0) | 6.4 (5.9 to 10.1) | 73 (64 to 77) | 16.0 |
| `slices` | 23 | 0.18 | 1.14 | 6.4 (5.3 to 8.4) | 8.2 (5.7 to 11.9) | 74 (70 to 78) | 16.0 |
| `shader` | 31 | 0.25 | 1.93 | 6.8 (6.0 to 12.0) | 6.7 (6.1 to 11.9) | 80 (65 to 86) | 23.1 |
| `depth` | 16 | 1.06 | 1.19 | 8.3 (7.0 to 11.2) | 7.8 (7.4 to 13.0) | 116 (103 to 129) | 16.0 |
| `depth-hard` | 9 | 0.50 | 1.07 | 7.2 (4.8 to 10.6) | 8.4 (6.4 to 13.0) | 88 (85 to 98) | 16.0 |
| `sorted-one` | 2 | 0.21 | 1.13 | 7.1 (5.3 to 10.5) | 6.2 (5.6 to 11.0) | 71 (66 to 75) | 47.4 |
| `shader-one` | 9 | 0.27 | 1.95 | 7.3 (5.9 to 11.5) | 6.6 (5.5 to 10.6) | 81 (73 to 88) | 54.4 |
| `depth-one` | 8 | 0.91 | 1.11 | 7.5 (6.0 to 12.6) | 7.7 (7.1 to 14.3) | 114 (82 to 130) | 47.4 |

"Moving" is the script's time to bring everything to its new place: 1.3 ms for `depth` in the browser against 0.2 for today,
since the far things are sorted first for their soft edges and every card is written out again. "Drawing" is the
engine's own CPU time; in the browser it is 0.2 to 0.4 ms for every way. `numbers/` has every round, and the avenue as
the game had it (12 people, 17 draws today).

What the numbers do not say:
- **Nothing here is a phone.** The browser drawn in software is the nearest to a weak graphics card, and it is not
  one: it says only that 3D's second pass and the shader's second picture are more pixels to fill.
- **The rig is cheaper than the game.** Its avenue takes 22 draws where the game's own count on that street is over 300,
  as the ground is one photograph and no events, marks or meters are drawn. So the rig tells the ways apart, and not
  what share of a real frame they are. The 3D way saves 6 draws here; what it would save in the game is not measured.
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
street/prepare.sh $R $S/heights $S/streets $S/street && cd $S/street && godot --headless --import --path .
godot --path . -- --shots $S/shots --scenes avenue,crowded
godot --path . -- --measure $S/native.json --scene crowded --rounds 4 --frames 240
godot --headless --path . --export-release Web $S/web/index.html
python3 street/web_run.py $S/web "measure=1&scene=crowded&rounds=4&frames=240" $S/web.json CHROME PROFILE 600 \
    --disable-frame-rate-limit --disable-gpu-vsync
```

The other moments: `car-b` seed 555 day 7 at 7.33 s, `car-a` seed 77 day 3 at 5 s, `car-c` seed 555 day 5 at 3.33 s,
`pram-walker` seed 901 day 3 at 15 s, `pram-tree` seed 4242 day 9 at 57 s, `pram-robber` seed 4242 day 7 at 26 s,
`pram-car` seed 901 day 7 at 16.67 s, all on `--route mark,task,calm,home`; `birds-walker` seed 77 at 16 s and
`car-birds` seed 4242 at 11 s, day 2 on `--spawn arterial --route spawn:signal,spawn:square,spawn:landmark,home`.
