# A stroller ramp on the steps to her door

Pictures for the player's question whether a ramp on her steps looks good (inbox #2498 in plush-beaver), the entry
`docs/todo/2026-12-21-cozy-dolphin/`. Nothing in the game changes.

**Claim.** What the six brownstone steps to her door look like with a ramp in the middle of them and with one along their eastern side, beside
the steps as the game has them, in the running game's street and close.

**Limits.** Her steps are a picture on level ground in the game, so she is drawn no higher on a ramp than on the steps. Neither ramp has been
seen at dusk or in the later acts. The door in the fine renders is the one of the front's first model; the game's own pixels show the door
the game has.

| Picture | What to look at |
|---|---|
| `in-the-street.png` | The running game, as large as on the screen: does a ramp look good before her house, with her on it and with her beside it |
| `close.png` | The same three close: the model, four times finer than the game ever draws it, and under it the game's own pixels |
| `steps_middle.png`, `steps_side.png` | The two pictures that would take the place of `art/illustrated/ground/her_steps.png`, 64 by 64 |

## The ramps

- **Brownstone let into the steps**, both of them, so that the two differ in their place alone. Slabs with a joint between them, scored aslant so that a
  shoe holds, rubbed lighter where the wheels run, and a low curb that climbs with the steps. At the side the stoop's own wall is the
  second curb.
- **Wide enough**: 88 cm between the curbs; the game's stroller is about 55 cm wide over its wheels, 22 px and 14.
- **Steep**: 1.08 m up over 2.16 m, 1 in 2 or 27 degrees; the steps themselves climb at 29. Stone ramps on stairs for baby
  carriages are about that steep: a person can push a stroller up one, with effort, and nobody would call it comfortable. A wheelchair's ramp, 1 in
  12, would be 13 m long, about as far as across the street.
- **Its ends**: it begins at the sidewalk's edge, so nothing stands on the sidewalk, and ends in the joint of the landing, 54 cm before the
  wall the door is in.
- **What is left of the steps**: 73 cm on each side of the ramp in the middle, 157 cm beside the one at the side.

**Tried and left**: dark grooves, which read as painted arrows at the game's size; four slabs, whose joints read as steps. Not
made: a metal ramp laid on the steps. A folding one of 2.4 m would be as steep and would stand 60 cm out on the sidewalk.

## How they were made

From commit e8cc8ae76dd04171ffcb8745f93bd634cb404eef and the two scripts here. The front is the one model of
`docs/evidence/sandy-penguin-the-ground-2026-12-19/front.py`, run from there. Rendered again as it is, its steps are the game's `her_steps.png` but for 8 of 4,096
pixels that are off by 1 of 255.

```sh
blender --background --factory-startup --threads 4 --python-exit-code 1 \
    --python docs/evidence/cozy-dolphin-a-ramp-on-her-stoop-2026-12-24/ramps.py -- --out FRONTS --whole --card
```

`front_none.png` was the `her_front_fine.png` that the model's own `make_front.py` writes, the same render under another name. For
the captures each picture of the steps was put in the place of `her_steps.png` in turn, taken back afterwards and never
committed, and the game was run at 1280 by 720:

```sh
tools/shot.sh SHOTS/KIND-on.png 2.5 --seed 2 --day 2 --parent mother --player-view --invincible --no-save --walk 2.2p3n
tools/shot.sh SHOTS/KIND-beside.png 2.75 --seed 2 --day 2 --parent mother --player-view --invincible --no-save --walk 2.2p0.45w5p
```

KIND is `none`, `middle` or `side`; for `side-on` she walks `1.97p0.23e3n`, which brings her to the ramp. Then
`uv run python docs/evidence/cozy-dolphin-a-ramp-on-her-stoop-2026-12-24/sheet.py --shots SHOTS --fronts FRONTS --out DIR`.
