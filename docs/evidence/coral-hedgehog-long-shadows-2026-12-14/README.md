# coral-hedgehog: long shadows of the crowd's people and cars

Evidence for the queue entry coral-hedgehog, item "The long shadow in the street".

**Claim.** The crowd's modelled pedestrians and cars cast a long shadow of their own shape to the
south-west in place of an oval, at no more draw calls and no cost that shows in the time of a frame,
and nobody stands or walks elsewhere for it.

**Limits.** Two streets on one desktop computer with a fast graphics card; no phone and no browser was
measured. The machine was busy with other work in most of the timed runs.

## What is in the folder

- `crowded.gif`: a busy crossing on day 1, people walking and cars passing, the ovals and the long
  shadows side by side, at the size on screen.
- `crowded.png`, `crowded-enlarged.png`: one frame of it whole, and a part of it twice as big.
- `quiet.png`, `quiet-enlarged.png`: the same of a street of day 12 with few people and cars.
- `overlap.png`: two shadows over each other, four times the size on screen, as the game draws them (a)
  and as a trial that is not in the game drew them (b).
- `shadows.py` renders the pictures of the shadows; `streets.py` puts the others together.

## The pictures

`shadows.py` poses the crowd's own person and car (the models of
`docs/evidence/speckled-magpie-blender-walker-2026-12-13/`,
`docs/evidence/teal-osprey-modelled-pedestrians-2026-12-13/`,
`docs/evidence/rosy-dolphin-blender-car-2026-12-13/` and
`docs/evidence/tiny-badger-blender-car-parts-2026-12-13/`), presses each flat onto the ground along the
light, half its height to the west and half to the south, and renders what is left from the game's
camera, white with its coverage as alpha. It stops if a shadow falls anywhere but west and south.

| | Canvas | Point on the ground | Pictures |
|---|---|---|---|
| Person | 38×31 | (26, 7), the feet | 8 ways × (2 walks × 8 frames + standing) = 136 |
| Car | 49×34 | (27, 27), the middle of its ground line | 8 |

**Another length** takes four steps: `shadows.py --length`, its files in the place of those in
`art/illustrated/long-shadows/`, the two points in the table typed into `WalkerFigure` and `CarLook` as
the script wrote them to `shadows.json`, and the length of the shadows on the roofs
(`RoofSilhouettes.FALL`), which is this one seen in the picture. A length of 0.35 moves the feet to
(20, 8) and the car's point to (26, 27); with the new pictures and the old points the suites fail, and
with the new points they pass. Nothing fails when the roofs are forgotten.

Two runs into empty folders give the same files byte for byte (Blender 5.2.5). The 144 files are 109 KB.

**What makes them cheap.** They are on the page of the oval, so every shadow in the game is still drawn
from one texture and the number of draw calls does not move. The page goes from 100×100 to 442×496
pixels: from 1.3 KB to 61 KB as a file, and from 0.04 MB to 0.88 MB in memory. Two savings were
left: pictures at half the size would show blocks of four screen pixels, and one walk's shadows for both
walks would save 64 pictures but be wrong by 7 to 63 pixels of about 300 in a frame.

## Nobody moved

`tests/probes/teal_osprey_crowd_and_redraws.gd` steps the crowd for 35 seconds on three cities and three
days and hashes every position, speed, heading, coat and view at every tick. Eight of the nine hashes
are the same with the ovals and with the long shadows. The ninth (city 77, day 9) differs in one value
of the 525,000 behind it: at the first tick one walker, who is held still, is already drawn facing the
way he is headed instead of south. His position is the same. Drawing the shadow asks which way he
faces as he is placed, one tick sooner than the body does. Four runs of each side gave these hashes every
time.

## The time of a frame

Day 1, the fullest crowd, on an arterial street, 16 seconds in a window (`--frame-record`), read with
`docs/evidence/teal-osprey-modelled-pedestrians-2026-12-13/frame_times.py`. Ovals, long shadows and the
trial (b) in turn, twelve rounds, on an Nvidia RTX 3080 Ti under WSL. Other work kept the load of the 24
cores between 2.6 and 18 in nine rounds, whose frame times say nothing and are left out; the three rounds
below ran at a load of 1.7 to 2.4. Milliseconds a frame:

| Run | Frames | Crowd redraws a second | Redraw | Draw | Render | Work, median | Draw calls |
|---|---|---|---|---|---|---|---|
| ovals 5 | 901 | 435 | 0.37 | 0.87 | 7.10 | 12.26 | 282 |
| ovals 6 | 940 | 438 | 0.34 | 0.84 | 6.88 | 11.34 | 282 |
| ovals 7 | 847 | 432 | 0.42 | 0.89 | 7.32 | 13.09 | 282 |
| long 5 | 953 | 436 | 0.36 | 0.84 | 6.88 | 11.23 | 282 |
| long 6 | 944 | 436 | 0.36 | 0.84 | 6.92 | 11.46 | 282 |
| long 7 | 876 | 434 | 0.40 | 0.89 | 7.08 | 12.32 | 282 |
| trial (b) 5 | 891 | 433 | 0.39 | 0.87 | 7.15 | 12.32 | 282 |
| trial (b) 6 | 808 | 435 | 0.42 | 0.90 | 7.58 | 14.82 | 282 |
| trial (b) 7 | 649 | 426 | 0.63 | 1.04 | 8.90 | 20.73 | 282 |

The long shadows cost nothing that shows beside the ovals. The crowd's redraws count its bodies only. The
shadows' own redraws, counted once in the same run with a temporary counter, go from fewer than 10 a
second to about 330, since a long shadow steps with the walk and an oval does not; each is one small
picture.

## Two shadows over each other

The trial (b) draws every shadow once over a copy of the ground, so that a patch under two people is no
darker than under one:

```glsl
shader_type canvas_item;
render_mode unshaded, blend_disabled;
uniform sampler2D ground : hint_screen_texture, repeat_disable, filter_nearest;
void fragment() {
	if (texture(TEXTURE, UV).a < 0.5) { discard; }
	COLOR = vec4(texture(ground, SCREEN_UV).rgb * 0.78, 1.0);
}
```

It is not in the game, for three reasons. It copies the whole screen once a frame, at the screen's own
size: 3.7 MB at 1280×720, about 10 MB on a phone of 2400×1080, and a phone's graphics chip has to write
out and read back the picture it is working on to do it. Its time here rose in two of the three rounds,
which the other work of the machine may explain as well as the copy. And it leaves a shadow inside a
building's shadow as dark as before, since the building's is already in the copy. It also makes the
shadows' edges hard.

## Making it again

The ovals are `9510f8f0f66dc7af67f65567c217ba33d57efdf5`, on main; the long shadows are
`929ebc942f0fb92452995a91d6347055065b9c11`, reachable through `refs/pull/2229/head`. The shadows'
pictures, with the four folders named above checked out:

```sh
blender --background --factory-startup --python-exit-code 1 --python shadows.py -- --out "$SCRATCH/shadows"
```

In a checkout of each commit, the recordings, whose frames `ffmpeg -i NAME.mp4 DIR/%04d.png` takes apart:

```sh
tools/record.sh --out crowded.mp4 -- --seed 4242 --invincible --no-title --day 1 --spawn arterial \
    --walk 2s30p --after 11
tools/record.sh --out quiet.mp4 -- --seed 4242 --invincible --no-title --day 12 --spawn landmark --after 12
tools/run.sh --frame-record --after 16 --walk east --quit-when-still 3 --seed 4242 --day 1 \
    --spawn arterial --invincible --no-title --no-focus-pause --no-save --steady-camera
tools/test.sh probes/teal_osprey_crowd_and_redraws.gd
```

Then, with the frames of the two sides in `$OVALS` and `$LONG`, and of the trial in `$ONCE`:

```sh
uv run python streets.py --before $OVALS/crowded --after $LONG/crowded --name crowded --out . --still 241 \
    --enlarged 735 70 320 240 --part 570 60 260 400 --frames 421 601
uv run python streets.py --before $OVALS/quiet --after $LONG/quiet --name quiet --out . --still 181 \
    --enlarged 160 180 320 240
uv run python streets.py --before $LONG/crowded --after $ONCE/crowded --name overlap --out "$SCRATCH" \
    --still 241 --enlarged 790 320 160 150 --times 4 \
    --labels "(a) Two shadows are darker than one" "(b) Two shadows are as dark as one"
```

`overlap.png` is the last one's `overlap-enlarged.png`.
