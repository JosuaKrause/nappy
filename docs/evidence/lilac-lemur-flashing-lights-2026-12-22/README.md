# The flashing lamps of the police car and of the fire truck

The player, of the first try (`../lilac-lemur-siren-lights-after-the-photos-2026-12-22/`): its bars were after toys; "the real police has the
caret shape with alternating white and red and the sirens also alternate like this", and "since this is not a real flash we can do two
frames and alternate between them". Then, from footage they looked at, the lamps, their colors and their order, and "we could simplify and do
5 only? blue/white red/white red red/white blue/white"; of the truck "on the top there are four lights on each side diagonally and two in the
middle (we can simplify this, too)", and "at the back of a fire truck there are rear light pairs on each side with red (outer) blue
(inner) just alternating on both sides" (all inbox #2681 in fluffy-chipmunk).

Of the police car's first clips: "let the lights fade out so slow that they just turn off completely before they get activated again", and then
"can we try one more thing? have two runs run in parallel (shifted by a half run) and adjust the fadeout accordingly (so it just turns off
before the next one starts)" (inbox #2698).

**Claim.** Both vehicles' lamps are the real ones' in place, number and color, but for what is simplified below, and at the size in the game
the lamp that is on can be told from its neighbors from each of the eight directions. **Limits.** All but `police-car-in-the-game.webp` are put
together from the pictures and not captured from a run. The `police-car-two-runs-*` clips change their picture after 10 to 50 milliseconds, by turns,
so they do not play evenly.

| File | What it shows |
|---|---|
| `police-car-two-runs-<size>-<speed>.webp` | A, one run of the lamps, which is in the game; B, two runs half a round apart; C, two slower ones. In the game today and at the size to come, at the true speed and at a quarter of it |
| `police-car-fade-<size>-<speed>.webp` | The one run with a short glow, as it was first, and with the fade that lasts until the lamp comes on again |
| `police-car-fade-steps.webp` | That fade in steps of 0.05 and of 0.1 seconds |
| `police-car-lamps.png` | The lamps in the photographs, and the police car dark and at three moments, at both sizes |
| `police-car-ten-turns.png` | The ten turns of two rounds in a row, each with the number of its lamp |
| `fire-truck-lamps.png`, `fire-truck-turns.png` | The same of the truck in the game |
| `fire-truck-true-speed.webp`, `fire-truck-quarter-speed.webp` | That truck with a short glow, which is in the game, and with the long fade |
| `police-car-in-the-game.webp` | A patrol car of a run drives up, stops for her, lets its man out and drives on |
| `models/1.90/police_car/` | The police car's pictures at the size to come, 1.9 times today's: body, wheels in three steps, long shadow, and every lamp |
| `patrol-car-stops.json` | The scene of the patrol car's clip |
| `police_lamps.py`, `render.sh`, `cut_lamps.py`, `compose.py`, `recorded.py` | What makes them |

Footprint: 138 files.

## The police car

After `police-car-side-01.jpg` and the other `police-car-*` in `docs/reference/`.

- **A black rack on four feet, a caret whose tip points ahead**, as wide as the roof, with a low box under its back edge.
- **Five lamps along it**, blocks with sloped sides, where the real one has seven. They take nearly the whole rack, so there is less black
  between them than on the photographs.
- **Dark they are clear, red, clear, red, clear**, by turns as the seven are. The two red ones shine white in one round, which red
  glass could not; two halves, one of each color, were tried and ran together at the size in the game.
- **In the order 3, 2, 4, 1, 5**, a tenth of a second each. A lamp comes on at once and at full, and after its turn it fades evenly over the
  four turns until its next, in steps of 0.05 seconds, the last of them dark. So there are four or five alight, each fainter than the one after it.
- **Colors by rounds**: 1 and 5 blue with 2 and 4 white, then 1 and 5 white with 2 and 4 red, and 3 always red. So neighbors differ and every
  round has white in it.
- **Two runs** (B and C, not in the game): the second is half a round, two and a half turns, behind the first. The first has the ends blue with 2 and 4
  white, the second the ends white with 2 and 4 red, so a lamp shows its two colors by turns. It fades over one and a half turns, in three steps, until
  the other run lights it. At 0.1 seconds a turn a lamp comes on four times a second, at 0.14 seconds 2.9 times.
- **Two small red ones in the grille**, left and right by turns, 0.35 seconds each.

**What is lost at the size in the game today**: a lamp is two or three pixels each way. Which one is lit, and in which color, can be told
from every side; the shape of a lens cannot, and from the side a lamp that fades covers part of the next. White light that fades over red glass turns
pink. At the size to come each is a
block of its own.

## The fire truck

After `fire-trucks-from-above-01.jpg` and `-02.jpg` and the player's footage. No bar: on each front corner of the cab's roof a row of lamps at
an angle, its inner end ahead.

- **Two on each side, where the real one has four**, for want of room: counted from left to right as one looks at its front, 1 red, 2 white, the two in
  the middle, 3 white, 4 red; in the order 3, 2, 4, 1, an eighth of a second each. It is the rule of the eight: the white ones from the inside outward,
  then the red ones.
- **The lamp before still glows** at 40 in 100, the one before that at 15. The long fade is the second row of the clip.
- **By turns, a quarter of a second each**: the two in the middle, two red ones over the headlights, and at the back a pair on each
  corner, the red outer ones of both sides and then the blue inner ones.
- It is the drawn truck of the game. The larger one, which is in no day yet, has its own (`../lilac-lemur-the-larger-trucks-lamps-2026-12-23/`).

## No harm from the flashing

In the game no lamp comes on more than three times a second: the police car's twice, its grille's less than one and a half times, the truck's
twice. Of the two runs that are only shown, B is above it and C below. The light stays within two pixels of the lamp.

## Make it again

Source revision: the scripts and the art are at f46d6aa0d8156d5dd606d99ac6695e73051839cd, reachable through `refs/pull/2678/head`. Blender 5.2.5 LTS, with no window. From the root of the
repository, `DIR` a folder outside it:

```sh
here=docs/evidence/lilac-lemur-flashing-lights-2026-12-22
$here/render.sh DIR/renders        # skips what an earlier run finished
for one in "police-1.00 1" "police-1.90 1.9"; do
  set -- $one
  uv run --with numpy python $here/cut_lamps.py --renders DIR/renders/$1 --vehicle police_car --size $2 --out DIR/cuts/$1
done
for what in police runs truck; do
  uv run --with resvg_py python $here/compose.py --renders DIR/renders --cuts DIR/cuts $what
done
mkdir -p DIR/run
godot --path . --resolution 1280x720 --write-movie DIR/run/f.png --fixed-fps 60 -- --recipe $here/patrol-car-stops.json \
  --recipe-mode scripted --no-save --no-telemetry
uv run python $here/recorded.py --frames DIR/run --from 6 --to 396 --box 240 60 800 400 --out $here/police-car-in-the-game.webp
```

The police car in the game and its lamps are `tools/render-models.sh police-car`.
The lamps of the truck in the game are drawings, `art/events/fire_engine*_lamp_*.svg`.
