# amber-tapir: the mother's torso upright from the side, before and after

Evidence for the queue entry amber-tapir: what makes the modelled mother pushing the stroller look bent backwards from
the side, and the same model with it corrected. Nothing here is in the game: no picture under `art/` is changed.

**Why.** The player's words, direct quotes: "I think the issue with the player wasn't that the head was too far forward
it might have been that the torso is arching backwards." (inbox #2363 in silver-rabbit). Before it: "that player version
looks good but her head on the sideview is still stretched out forward which looks like craning" and "just set it back a
bit" (inbox #2262 in sandy-heron).

**Claim.** Her pose was never bent back; the outline of her clothes was. With her hood flat on her back, her coat cut
straighter and a little more lean into the push, her back runs nearly straight from the hem to the shoulders from the
side, and her head is still over her shoulders. **Limits.** The clips are put together from the pictures and not captured
from a run. Whether she reads as upright is the player's to say, and they have not seen these.

## What is in the folder

- `side.png`: from the side, before and after next to each other, six times the pictures' size, which is three times the
  size on screen: standing, two pictures of the walk and two of the run. Below, the same five at the size on screen.
- `walk.webp`, `run.webp`: before and after side by side at the game's own speed and step rate, three times as large as on
  screen and, under it, at the size on screen.
- `directions.png`: the eight directions standing, before and after, three times as large as on screen.
- `cause.png`: the model's render from the side, finer than anything the game draws: before, after and the father. White goes
  from the hips by the shoulders to the head, and yellow along the back from the hem by the waist to the shoulder blades.
- `upright.py`: the corrected model. `measure.py`: the leans below. `show.py`: the pictures and the checks.

"Before" is the game's own picture, and "After" is made from the render as the game's pictures are made.

## The cause

A lean is in degrees from straight up, and more than nothing is forward. The walk and the run are means of their eight
pictures. The father's back looks straight, so he is the yardstick.

| | | Her before | Her after | The father |
|---|---|---|---|---|
| The spine of the pose, hips to shoulders | standing | 2.8 | 6.3 | 2.1 |
| | walking | 3.9 | 9.6 | 3.2 |
| | running | 9.5 | 16.1 | 8.3 |
| Her back's outline, hem to waist | standing | 9.1 | 6.5 | 3.8 |
| | walking | 15.6 | 14.1 | 12.5 |
| | running | 12.1 | 10.4 | 7.6 |
| Her back's outline, waist to shoulder blades | standing | **-4.1** | 7.4 | 4.1 |
| | walking | **-2.2** | 11.2 | 5.4 |
| | running | 2.9 | 16.4 | 9.3 |
| The same without her hood | standing | 3.5 | 10.7 | 4.1 |
| | walking | 5.7 | 14.3 | 5.4 |
| | running | 9.4 | 18.5 | 9.3 |
| The middle between her back's outline and her front's | standing | 0.1 | 4.5 | 1.5 |
| | walking | -0.6 | 3.8 | 1.1 |
| | running | -0.3 | 4.1 | 0.6 |
| How far the hem in front is ahead of the chest, in pixels | standing | 0.6 | -0.7 | 0.1 |
| | walking | 2.3 | 1.4 | 1.3 |
| | running | 2.3 | 1.4 | 1.4 |
| How far her head is ahead of her shoulders, in pixels | standing | 0.0 | 0.5 | 0.5 |
| | walking | -0.2 | 0.1 | 1.4 |
| | running | 1.1 | 1.2 | 1.8 |

- **The pose is not the cause.** Her spine leaned forward, and a little more than the father's.
- **The hood is the first cause.** It stood off her back and turned the outline from the waist up by 6 to 8 degrees
  backwards. Without it her upper back leans as the father's does.
- **The coat is the second.** It was drawn in behind at the waist and flared under it, so that the outline went forward to
  the waist and back again above it: a bend of 13 degrees standing and 18 walking, where the father's is at most 7 with
  his back never turning backwards. In front the hem stood ahead of the chest, most in the steps, which puts the belly
  before the chest.
- Together they took away all of the pose's lean: the middle of her body went straight up, at a run as well.

## What is changed in the model

`upright.py` runs `her.py` of `docs/evidence/golden-magpie-front-diagonals-2026-12-14/` with four things changed:

- **The hood** lies flat on her back. Over the shoulders and in front it is as it was.
- **The coat's cut**: less of a hollow behind at the waist, a flatter back over it, the chest a little further ahead and
  the hem in front 0.8 pixels further back. Its length, its width from the front and its marks are the same.
- **Her lean**: 2 degrees more standing and 3.5 more walking and running, from a place 1.5 pixels lower, nearer her hips.
- **Her head** keeps its place over her shoulders and its nod, so it comes forward with them, by a pixel from the side.

Her arms are bent more for it, since her shoulders are nearer the bar: 60 degrees standing where they were 52, 71 for 59
walking and 85 for 73 running.

`show.py` stops where one of these fails: the stroller's pictures are the same bytes; she is 45 pixels high standing in all
eight directions; her legs and shoes up to 9 pixels over the ground, in all 136 pictures, and her hands from the side are
the same pixels; her eye with the face and the hair round it differs by at most 4 of 255. `mother.py` stops
where a hand is off the bar or a standing foot slides. All 136 pictures were looked at before and after, five times as
large. Her head steps aside in no gait now, where it went a pixel to the side and back walking up the diagonals and running down them.

## What is least sure

- In the long steps the hem in front still reaches ahead of the chest, over the thigh that comes forward.
- From the side she is a pixel lower than before in four of the eight pictures of the walk and three of the run, as she
  leans further. In the others she is as high.
- The hood shows less from the side, and from behind its edge is a pixel or so higher.
- Running south there is a faint darker row across her coat between the hands, where the cloth turns from the light. The
  stroller's hood begins there and covers it in part.

Tried and not kept: a hem that follows the forward thigh by less, where the leg came through the coat; and her
feet set further back so that her arms stay as straight as they were, which moved her shoes off their pixels.

## Making it again

Source revision: `4143896961fecc2ea60909f4d27a154289fafc80` for the game's pictures, the paving and the older folders'
scripts. Blender 5.2.5 LTS, with no window. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/amber-tapir-her-torso-upright-2026-12-15
HEADS=docs/evidence/golden-magpie-front-diagonals-2026-12-14
BLENDER="blender --background --factory-startup --python-exit-code 1 --python"
$BLENDER $HEADS/her.py -- --out "$SCRATCH/before"
$BLENDER $HERE/upright.py -- --out "$SCRATCH/after"
$BLENDER $HEADS/his.py -- --view side --out "$SCRATCH/him"
$BLENDER $HERE/measure.py -- --of $HEADS/her.py --out "$SCRATCH/before.json"
$BLENDER $HERE/measure.py -- --of $HERE/upright.py --out "$SCRATCH/after.json"
$BLENDER $HERE/measure.py -- --of $HEADS/his.py --out "$SCRATCH/him.json"
uv run python $HERE/show.py --renders "$SCRATCH" --out "$SCRATCH/pictures"
```

Two runs write the same bytes, renders and pictures both. `show.py` reads the game's pictures out of the repository's
history, so it needs a checkout that has it. The game's own pictures would be made from `$SCRATCH/after` by
`pictures.py` of `docs/evidence/golden-magpie-parents-in-game-2026-12-14/`, given as `--her`; the canvases stay as they are.
