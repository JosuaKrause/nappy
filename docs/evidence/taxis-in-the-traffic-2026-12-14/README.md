# taxis in the traffic: one car in ten is a yellow taxi

Evidence for the item `a-taxi-among-the-cars.md` of the queue entry busy-koala, after the player's yes to the taxi shown in
pull request #2323 and their words that taxis come in at random from the car spawner (inbox #2334 in pebbly-otter). The
model is the one of `docs/evidence/busy-koala-blender-taxi-2026-12-14/`; this folder says how its ten pictures got into the
game and shows the game's own street with one.

**Claim.** A car the traffic brings in is a taxi one time in ten, in the model's yellow, and nothing else of the crowd moves
for it: for 600 seeds, the cars placed after the change stand where, how fast and in which paint they did before, but for the
taxis' paint.
**Limits.** The first street below has one taxi in it, among walkers, taken at the share the game ships; the second shows several at a raised share. How
often a taxi is met in a walk, and whether one in ten is the right number, are not measured and are the player's to judge.
A taxi in the blackout and at dusk in acts II and III is not shown.

## What is in the folder

- `street-day-and-dusk.png`: a taxi on the arterial by day and, below it, at dusk, in the game's own pixels at the size on
  screen (480 by 240 each). `street-day-and-dusk-enlarged.png` is the same twice as large in hard pixels. The taxi honks at her,
  so the game's rim is round it, as it is round every car that honks.
- `install.py`: copies the ten pictures into `art/illustrated/crowd-taxi/` and refuses one that is not on its view's canvas.

- `taxis-among-cars-day-and-dusk.png` and `taxis-among-cars-driving.webp`: taxis beside the crowd's other cars on an east-west
  street, seen from the side, by day (above) and at dusk (below), at the size on screen (880 by 240 each). The sign dims at
  dusk, and at dusk one taxi wears the honk rim. **These were taken with `CarLook.TAXI_ONE_IN` set to 3 in the checkout for
  the capture and nothing else changed**, so that several taxis stand in one frame; the share the game ships is ten.

## Making it again

Source revision: the game, the crowd's car and the model's script are those of `4c1dfd5284d325b6d7930c2d330b7e3c0af1b71d` (the main this branch was cut from);
the frames and the probe's two outputs were taken on it with the branch's changes.

The pictures are the ones the model's script renders. From the repository root, with `$SCRATCH` a fresh folder:

```sh
blender --background --factory-startup --python-exit-code 1 \
    --python docs/evidence/busy-koala-blender-taxi-2026-12-14/taxi.py -- --out "$SCRATCH/renders" --kind plain
uv run python docs/evidence/taxis-in-the-traffic-2026-12-14/install.py --renders "$SCRATCH/renders"
```

Blender 5.2.5 LTS, with no window. `--kind plain` is the taxi whose sign is the pale cream of a lit one, which the game's
daylight dims at dusk. Of what the script writes the game takes the white body and the trim of the five views and nothing
more: the wheels and the long shadows are the crowd car's own. The ten files are the model's, byte for byte.

The street, by day and at dusk (`--day-length 8` makes the clock reach dusk in the seven seconds; the day clock runs because
the run is not `--invincible`):

```sh
RESOLUTION=1280x720 tools/shot.sh day.png 7 --seed 93 --day 1 --spawn arterial --no-title
RESOLUTION=1280x720 tools/shot.sh dusk.png 7 --seed 93 --day 1 --spawn arterial --no-title --day-length 8
```

The taxis among the cars, with `TAXI_ONE_IN` edited to 3 locally for the two runs (the day clock stands still under
`--invincible`, so the dusk run is without it):

```sh
tools/record.sh --out day.mp4 -- --invincible --no-title --seed 4242 --day 1 --spawn edge:w --walk 4e7p2w30p --after 19
tools/record.sh --out dusk.mp4 -- --no-title --seed 4242 --day 1 --spawn edge:w --walk 4e7p2w30p --day-length 20 --after 19
```

The still is frame 20 of the first, and frame 34 of the second, each cut at two frames a second, from x 400, y 330 of the
frame, 880 by 240 pixels. The clip is seconds 9 to 12 of the first above seconds 14 to 17 of the second.

The pictures of the single taxi here are the 480 by 240 pixels from x 480, y 400 of each frame. Seed 93 is the first of 50 seeds from 70 up
whose frame at seven seconds had a yellow car in it; the debug readout is cropped away.

## What a taxi is in the game

- **Where it is decided.** `CrowdAgent._dress()` is where every crowd member is dressed as it is placed, and it hands each
  look the state of the agent's own random numbers once the paint is rolled. `CarLook.dress()` reads that state and never draws
  from it, and a taxi is one state in `CarLook.TAXI_ONE_IN` (ten). So a car that comes out a taxi leaves every draw after
  it where it was.
- **The yellow** is `Palette.TAXI_PAINT` (`e3a21c`); `AgentLook.paint()` hands it over the rolled paint, so the agent's
  `clothing_colour()` is the yellow, and the body is tinted by it as the six paints are.
- **The pictures** are `CarLook.TAXI_BODY_BY_VIEW` and `TAXI_TRIM_BY_VIEW`, ten of them, in place of the crowd car's body and
  trim. The wheels, the anchor, the bob, the redraw key and the long shadow are the crowd car's own.
- **A car is a taxi or not afresh each time the traffic brings it in.** `LaneMover._recycle()` ends in `_come_in_anew()`,
  which `CrowdAgent` answers by having the look read the state again (`AgentLook.come_in_anew()`, no draw) and by laying the
  yellow, or not, over the paint the car rolled when it was placed.

## The crowd for a seed, before and after

`tests/probes/taxis_same_crowd.gd` places a car for each of 600 seeds as the game places one and prints where it stands, its
heading, its speed and its paint, with `taxi` for the paint of a taxi. Run on the branch before `CarLook` changed, where only
`CrowdAgent._dress()` was reshaped and nothing in a car's dressing had moved (main at 4c1dfd528), and on the finished branch:

```sh
tools/test.sh probes/taxis_same_crowd.gd
```

The 600 `CAR` lines of the two runs are the same but for the paint on 64 of them, and those are the 64 the branch's `SHARE`
line counts, 10.7 of 100. Cutting the paint off every line leaves two outputs with no difference.

## The atlas page

The crowd's page (`art/illustrated/crowd-taxi/` added to the group `crowd` of `assets/atlases/membership.json`, a direct PNG
family and so on the page in both bakes) goes from 508 by 534 pixels with 198 members to 430 by 689 with 208: 1,060 KiB to
1,157 KiB in memory, 97 KiB more, for ten pictures of 68 KiB before the page trims them.

## Where else a crowd car is drawn

- Only the live crowd draws its cars (`CrowdAgent._draw()` through `CarLook`): the streets of a day, the pan under the title
  and the opening shot, a car that has been struck and stands, and the cars a scene recipe places. A taxi can show in each,
  and looks as it does here.
- The hints and the thoughts draw glyphs, and the finale has no crowd. The crash closure's two cars are the SVG cars, not a
  crowd car, and no taxi is one of them. The run log names a car by its kind (`traffic`), never by its paint.
