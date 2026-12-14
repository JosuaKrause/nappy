# striped-raven: shadows on the roofs, and what passes their edge on the street

What stands on a roof, photographed with no shadow under it and with its shadow on the roof, the part
past the edge moved down the screen by the height of the building.

**Claim.** Each thing's shadow lies on its roof; the part past the edge lies on the street, moved down by
the wall's drawn height, or on a lower roof, moved by the difference of the two walls. Where it meets a
building's own shadow the ground is no darker than under one. A taller building shades a lower roof
beside it by the tile it shades on the street. At the spot with the most things on roofs in view it
costs about four draw calls on 270, and working it out takes well under a millisecond for most roofs.

**What the pictures show about the fall.** A building's own shadow covers the first 32px of the street
to its south and west. In the three cities of `work.txt` everything that falls from an ordinary roof
lies inside it, so it is not seen; what is seen on the street is the far end of the power station's two
chimneys.

**Limits.** The streets are emptied by the rig. The game stands nothing in a roof's outermost column, so
no tank is ever near enough to a west edge for its shadow to pass it: in `west-edge` and `neighbor` the
rig stood the tank there, on both checkouts. Every other still is the city as the seed makes it. The
frame times say nothing for or against: other programs rendered on the same machine (a 1-minute load of
8 to 22 on 24 cores), and one view's median moved between 15 and 33 ms with the load alone. The draw
calls do not move with the load, only with the few people and cars in view.

## What is in this folder

- `middle`, `west-edge`, `south-edge`, `chimneys`, `step-east`, `step-north`: the item's five cases
  (the fifth, a low roof beside a taller building, from both sides), before and after, two screen
  pixels to a world pixel as the game shows them. `-enlarged` is the same at four, in hard pixels.
  Where something falls onto the street, a third picture tints it red over everything.
- `neighbor`: a tank whose shadow falls four walls' height onto a lower roof.
- `each-kind.png`: every other kind of thing on a roof with its shadow.
- `cases.txt`: which building each still shows.
- `cost-before.txt`, `cost-after.txt`: three runs each of 600 frames at the spot of the city with the
  most things on roofs in view, with its crowd.
- `work.txt`: for three cities, how long the shadows take to work out, how much falls and how much of
  that shows.

## Commands

Source revisions: before `9510f8f0f66dc7af67f65567c217ba33d57efdf5`, after
`e80bfc4e4704bc17a42276bce3eb803c49e01991` (the pull request's head is `refs/pull/2226/head`). The rig is
`tests/probes/roof_shadow_cases.{gd,tscn}` as the branch holds it, copied into the older checkout.

```sh
# the stills; SHADOWS_MARK=1 takes the tinted ones too, on the branch alone
SHADOWS_MARK=1 SHADOWS_OUT=<dir> godot --path . --resolution 1280x720 \
    res://tests/probes/roof_shadow_cases.tscn -- \
    --no-save --no-title --no-telemetry --invincible --steady-camera --seed 901 --day 1
# the cost, three runs each, the two checkouts alternating
SHADOWS_MODE=cost SHADOWS_AT=roofs SHADOWS_OUT=<dir> godot --path . --resolution 1280x720 \
    --disable-vsync res://tests/probes/roof_shadow_cases.tscn -- \
    --no-save --no-title --no-telemetry --invincible --steady-camera --seed 4242 --day 4
# the work, for the seeds 4242, 77 and 901
SHADOWS_OUT=<dir> godot --headless --path . res://tests/probes/roof_shadow_work.tscn -- \
    --no-save --no-title --no-telemetry --invincible --seed <seed> --day 1
```
