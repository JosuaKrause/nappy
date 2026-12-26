# busy-koala: the police car with rolling spoked wheels, in the game

Evidence for the wheels of the police car (the queue entry busy-koala): five muted spokes that roll, in wheel arches that
come down to the tire, beside the plain wheels they take the place of. They are the wheels the player was shown in
[the trial](../busy-koala-wheels-with-spokes-2026-12-14/README.md) and called good (inbox #2264 in sandy-heron), and
[the crowd's cars](../busy-koala-wheels-in-the-game-2026-12-14/README.md) have the same.

**Claim.** In a run of the game the wheels step forward as the police car drives and stand as it stands, with no gap over them.
The car drives, stops and warns where and when it did. Driving a straight road it is drawn again 9.3 to 9.4 times a second,
where it was 20.0.
**Limits.** Two streets on day 12 and one on day 8; the diagonals and the turns are shown on bare road, by the game's own row,
look and drawer with no city round them. From the front and from behind nothing inside a wheel shows, so there it is only the closed arch
that changes. Dusk and the car at her door in the raid were not recorded: they draw the same pictures through the same code.
The redraws are counted with no caret over the car; a car with one is drawn again for the caret as well, as before. Whoever
made this went through the clips picture by picture and did not see them play.

## What is in the folder

In every picture the game before is on the left and after on the right, at the same seed and the same moment.

- `across.webp`: the car drives west past her, at the size on screen. `rolling.png`: the same drive, six moments a tenth of a second
  apart, twice enlarged. The wheels take their three pictures in order.
- `north.webp`: the car drives north on the main road behind the crowd's cars, at the size on screen.
- `standing.webp`: the car drives up to a red light and stands, at the size on screen. `standing.png`: the same car, three times enlarged.
- `all-ways.webp`: the car drives an octagon, through all eight directions and the turns between them, twice enlarged.
- `across.json`, `light.json`: the scene recipes of the first and the third (seed 11, city seed 1917501, the crowd on).
- `police_shadows.py`: renders the long shadows of the police car with its arches closed.
- `redraws.gd`: counts how often the car is drawn again. `clips.sh`: cuts the clips and the stills.

Footprint: 12 files, 2.2 MB.

## The pictures

- **The bodies and the wheels are the trial's**: the trial's `wheels.py`, run again, gives all 28 pictures byte for byte as a run
  kept from the trial.
- **Only the arches and the wheels changed.** Compared pixel by pixel with the pictures before, what differs on a body is at a
  near wheel's arch (along the flanks, from the front and from behind), or where a far arch rose over the hood's or the trunk's edge and no
  longer does, but for a few faint pixels that are not the arch's: the same script with the arches left open gives the bodies before again but for one to four pixels in five of the eight, 21 of 255 apart at most.
- **The shadows are the closed car's.** `police_shadows.py --open` gives the eight shadows before byte for byte.

## What was measured

| | Before | After |
|---|---|---|
| Drawn again a second, driving straight east, south, south-east | 20.0, 20.0, 20.0 | 9.3, 9.4, 9.4 |
| Drawn again a second, round an octagon | 20.3 | 9.8 |
| The events' page | 1472×1921, 10.79 MiB uncompressed | 1933×1482, 10.93 MiB |
| The shadows' page | 1074×1512, 6.19 MiB | 1073×1510, 6.18 MiB |

**The run log** of seed 4242 on day 5 and of seed 11 on day 12, each walked to the park and home, and of the drive in `across.webp`, is the
same line for line before and after, but for the version in its first line, the loading times and sizes of the pages, and the frame times.

## Making it again

Source revision: before is `8899ef78a3f3536149f75eebcb5267af36d8bea3`, after is `c9224f93628cd32b0aaf602d6182da51d6ecf9ce`, reachable
through `refs/pull/2382/head`. Blender 5.2.5 LTS, Godot 4.7.2, the compatibility renderer.

The pictures, from the repository root, with `$SCRATCH` a fresh folder. `muted/` holds them: a `_body.png` goes into the game under the
plain name, `_wheels_0.png` as `_wheels.png`, and the other two steps under their own names.

```sh
blender --background --factory-startup --python-exit-code 1 \
    --python docs/evidence/busy-koala-wheels-with-spokes-2026-12-14/wheels.py -- --car police_car --out "$SCRATCH/renders"
blender --background --factory-startup --python-exit-code 1 \
    --python docs/evidence/busy-koala-police-car-wheels-2026-12-15/police_shadows.py -- --out "$SCRATCH/shadows"
```

The recordings, in a checkout of each revision, with `<here>` this folder and `<toad>` the folder
`docs/evidence/brisk-toad-police-car-in-game-2026-12-14`:

```sh
tools/record.sh --out across.mp4 -- --recipe <here>/across.json
tools/record.sh --out north.mp4 -- --recipe <toad>/north.json
tools/record.sh --out light.mp4 -- --recipe <here>/light.json
godot --path . --fixed-fps 60 -s <toad>/drive_round.gd -- <folder for the frames> <toad>/rig.gd
godot --headless --path . --fixed-fps 30 -s <here>/redraws.gd -- <toad>/rig.gd
```

The recordings go into `before/` and `after/` of one folder, the octagon's frames into `round/` of each, and `clips.sh <that folder> <out>`
cuts them. The run logs are from
`godot --headless --path . --fixed-fps 60 --quit-after 7200 -- --no-title --no-focus-pause --no-save --nerves 9 --route calm,home`
with `--seed 4242 --day 5` and with `--seed 11 --day 12`.
