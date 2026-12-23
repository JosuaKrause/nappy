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
the lamp that is on can be told from its neighbors from each of the eight directions. **Limits.** All but `police-car-two-runs-in-the-game.webp` are
put together from the pictures and not captured from a run; that one is captured headed one way only. Whether the two runs look right in clips that
play evenly is the player's to judge and not yet said.

| File | What it shows |
|---|---|
| `police-car-one-and-two-runs-<size>.webp` | A, one run of the lamps, above B, two runs half a round apart, which is in the game. In the game today and at the size to come, at the true speed, every picture 50 milliseconds |
| `police-car-one-and-two-runs-quarter-speed.webp` | The same at the size to come, at a quarter of the speed |
| `police-car-two-runs-lamps.png` | The lamps in the photographs, and the police car dark and at three moments, at both sizes |
| `police-car-ten-steps.png` | The ten steps of a round of the two runs in a row, each with the two lamps at full |
| `police-car-two-runs-in-the-game.webp` | A patrol car of a run drives up, stops for her, lets its man out and drives on |
| `police-car-fade-<size>-<speed>.webp` | One run with a short glow, and with the fade that lasts until the lamp comes on again |
| `police-car-fade-steps.webp` | That fade in steps of 0.05 and of 0.1 seconds |
| `fire-truck-lamps.png`, `fire-truck-turns.png` | The lamps of the truck in the game, dark and lit, and a round of its turns |
| `fire-truck-true-speed.webp`, `fire-truck-quarter-speed.webp` | That truck with a short glow, which is in the game, and with the long fade |
| `lamps-at-dusk.png` | Both vehicles of a run at dusk, before and with the shining lamps left out of the day's light, at the size on screen and three times it |
| `models/1.90/police_car/` | The police car's pictures at the size to come, 1.9 times today's: body, wheels in three steps, long shadow, and every lamp |
| `patrol-car-stops.json` | The scene of the patrol car's clip |
| `police_lamps.py`, `render.sh`, `cut_lamps.py`, `compose.py`, `recorded.py`, `at_dusk.py` | What makes them |

Footprint: 139 files.

## The police car

After `police-car-side-01.jpg` and the other `police-car-*` in `docs/reference/`.

- **A black rack on four feet, a caret whose tip points ahead**, as wide as the roof, with a low box under its back edge.
- **Five lamps along it**, blocks with sloped sides, where the real one has seven. They take nearly the whole rack, so there is less black
  between them than on the photographs.
- **Dark they are clear, red, clear, red, clear**, by turns as the seven are. The two red ones shine white in one round, which red
  glass could not; two halves, one of each color, were tried and ran together at the size in the game.
- **Two runs in the order 3, 2, 4, 1, 5** from the tip outward, a tenth of a second a lamp, the second half a round, two and a half turns,
  behind the first, so a lamp comes on every twentieth of a second somewhere on the bar, four times a second in each place. A lamp comes on at
  once and at full, and after its turn it fades evenly in steps of 0.05 seconds until the other run lights it, the last step dark. So four lamps
  are alight at every moment, two at full.
- **Colors by runs**: the first has 1 and 5 blue with 2 and 4 white, the second 1 and 5 white with 2 and 4 red, and 3 is red in both. So a lamp
  shows its two colors by turns.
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
- It is the drawn truck of the game. The larger one, which is in no day yet, has its plain red block still.

## Flashing and people it harms

**A lamp of the police car's bar comes on four times a second.** The guidance on seizures from flashing light (WCAG 2.3.1,
https://www.w3.org/WAI/WCAG22/Understanding/three-flashes-or-below-threshold.html) holds safe what flashes no more than three times a second, and
warns of red flashing above it. It holds safe as well a flash that covers no more than a quarter of a ten-degree field of view, which it estimates as
341 by 256 pixels of a 1024 by 768 screen: 2.8 in 100 of the screen. All the lamps of a car together, at the play zoom, cover about 0.07 in 100,
measured on their pictures by `tests/test_vehicle_lamps.gd`, the way that covers the most. The player chose the two runs over the one (inbox #2698)
after being told of this, and has not yet seen them in a clip that plays evenly. No other lamp on either vehicle comes on more than three times a
second: the police car's grille less than one and a half times, the truck's twice. The light stays within two pixels of the lamp.

## Make it again

Source revision: the scripts and the art are at 08e140f7f5bf7c465648a7349b73de9d498f355c, reachable through `refs/pull/2678/head`. Blender 5.2.5 LTS, with no window. From the root of the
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
uv run python $here/recorded.py --frames DIR/run --from 6 --to 396 --box 240 60 800 400 --out $here/police-car-two-runs-in-the-game.webp
```

**The dusk picture** is cut from two runs of each scene, `patrol-car-stops.json` for 150 pictures and `scene-recipes/fire-truck.json` for 450,
recorded as the clip above but at `--fixed-fps 30`, with `src/` at fe4c41302f94ce6293d069d557ebd159d0234c35 (before) and at
20acd97806fd55b2128925b9d0a58a4be232c811 (now). A scene recipe takes no day length, so for these runs alone the day's light was held near
dusk and the readouts hidden by lines that are not committed: `var fraction := 0.12` at the head of `City.set_daylight()` in place of its
argument, and `visible = false` at the head of the `_ready()` of the HUD and of the debug readout. Then
`uv run python $here/at_dusk.py --before DIR/before --now DIR/now --out $here/lamps-at-dusk.png`.

The police car in the game and its lamps are `tools/render-models.sh police-car`.
The lamps of the truck in the game are drawings, `art/events/fire_engine*_lamp_*.svg`.
