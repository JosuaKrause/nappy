# The flashing lamps of the police car and of the fire truck

The player, of the first try (`../lilac-lemur-siren-lights-after-the-photos-2026-12-22/`): its bars were after toys; "the real police has the
caret shape with alternating white and red and the sirens also alternate like this", and "since this is not a real flash we can do two
frames and alternate between them". Then, from footage they looked at, the lamps, their colors and their order, and "we could simplify and do
5 only? blue/white red/white red red/white blue/white"; of the truck "on the top there are four lights on each side diagonally and two in the
middle (we can simplify this, too)", and "at the back of a fire truck there are rear light pairs on each side with red (outer) blue
(inner) just alternating on both sides" (all inbox #2681 in fluffy-chipmunk).

**Claim.** Both vehicles' lamps are the real ones' in place, number and color, but for what is simplified below, and at the size in the game
the lamp that is on can be told from its neighbors from each of the eight directions. **Limits.** All but `in-the-game.webp` are put
together from the pictures and not captured from a run.

| File | What it shows |
|---|---|
| `police-car-lights.png` | The lamps in the photographs, and the police car dark and at three moments, at the size in the game today and at the size to come |
| `police-car-ten-steps.png` | The ten steps of two rounds in a row, each with the number of its lamp |
| `police-car-true-speed.webp`, `police-car-quarter-speed.webp` | The car standing in four directions, at the true speed and at a quarter of it |
| `fire-truck-lights.png`, `fire-truck-steps.png` | The same of the truck in the game today, and of the larger one with two lamps on each side and with four |
| `fire-truck-true-speed.webp`, `fire-truck-quarter-speed.webp` | The three trucks under one another |
| `in-the-game.webp` | The police car of a run, stopping for her |
| `models/1.90/police_car/` | The police car's pictures at the size to come, 1.9 times today's: body, wheels in three steps, long shadow, and every lamp |
| `models/truck-2/`, `models/truck-4/` | The larger truck's lamps while they shine, with two on each side and with four, laid over its pictures in `../brisk-toad-a-larger-fire-truck-2026-12-21/models/` |
| `police_lamps.py`, `render.sh`, `cut_lamps.py`, `compose.py` | What makes them |

Footprint: FILES files.

## The police car

After `police-car-side-01.jpg` and the other `police-car-*` in `docs/reference/`.

- **A black rack on four feet, a caret whose tip points ahead**, as wide as the roof, with a low box under its back edge.
- **Five lamps along it**, blocks with sloped sides, where the real one has seven. They take nearly the whole rack, so there is less black
  between them than on the photographs.
- **Dark they are clear, red, clear, red, clear**, by turns as the seven are. The two red ones shine white in one round, which red
  glass could not; two halves, one of each color, were tried and ran together at the size in the game.
- **In the order 3, 2, 4, 1, 5**, a tenth of a second each, one lit at a time. The lamp before still glows at 40 in 100, the one before
  that at 15, in steps and with no fade.
- **Colors by rounds**: 1 and 5 blue with 2 and 4 white, then 1 and 5 white with 2 and 4 red, and 3 always red. So neighbors differ and every
  round has white in it.
- **Two small red ones in the grille**, left and right by turns, 0.35 seconds each.

**What is lost at the size in the game today**: a lamp is two or three pixels each way. Which one is lit, and in which color, can be told
from every side; the shape of a lens cannot, and from the side a lamp that glows after covers part of the next. At the size to come each is a
block of its own.

## The fire truck

After `fire-trucks-from-above-01.jpg` and `-02.jpg` and the player's footage. No bar: on each front corner of the cab's roof a row of lamps at
an angle, its inner end ahead.

- **As it is, four on each side**: counted from left to right as one looks at its front, 1 red, 2 white, 3 red, 4 white, two red ones in
  the middle, 5 white, 6 red, 7 white, 8 red; in the order 5, 7, 4, 2, 6, 8, 3, 1, a tenth of a second each.
- **Simplified, two on each side**: 1 red, 2 white, the two in the middle, 3 white, 4 red; in the order 3, 2, 4, 1, an eighth of a second
  each. It is the same rule: the white ones from the inside outward, then the red ones.
- **By turns, a quarter of a second each**: the two in the middle, two red ones over the headlights, and at the back a pair on each
  corner, the red outer ones of both sides and then the blue inner ones.
- **The truck in the game today** is a drawing and has two on each side, for want of room. **The larger one** is in no day yet and is made with
  both.

## No harm from the flashing

No lamp comes on more than three times a second: the police car's twice, its grille's less than one and a half times, the truck's
twice, and with four on each side one and a quarter times. The light stays within two pixels of the lamp.

## Make it again

Source revision: the scripts are at REVISION, reachable through `refs/pull/2678/head`. Blender 5.2.5 LTS, with no window. From the root of the
repository, `DIR` a folder outside it:

```sh
here=docs/evidence/lilac-lemur-flashing-lights-2026-12-22
$here/render.sh DIR/renders        # skips what an earlier run finished
for one in "police-1.00 police_car 1" "police-1.90 police_car 1.9" "truck-2 fire_truck 1.9" "truck-4 fire_truck 1.9"; do
  set -- $one
  uv run --with numpy python $here/cut_lamps.py --renders DIR/renders/$1 --vehicle $2 --size $3 --out DIR/cuts/$1
done
uv run --with resvg_py python $here/compose.py --renders DIR/renders --cuts DIR/cuts police
uv run --with resvg_py python $here/compose.py --renders DIR/renders --cuts DIR/cuts truck
```

The police car in the game and its lamps are `tools/render-models.sh police-car`.
The lamps of the truck in the game are drawings, `art/events/fire_engine*_lamp_*.svg`.
