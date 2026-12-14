# golden-magpie: the modelled parents' heads, made after the large drawings, and her with a ponytail

Evidence for the queue entry golden-magpie: the mother and the father modelled in Blender, with new heads, hair and
necks. Nothing here is in the game, in `art/` or on an atlas page.

**Why.** The player's words on the models, direct quotes:

- "use the high res reference for both the mother and dad to create the model. don't try to match the low res in game
  reference pixel by pixel"
- "the father's hair is flat on his head -- compare to the reference"; "it shouldn't be flat I mean"
- "also let's go with the sideburn version"
- "move the head back a bit for both the father and mother. they can look at the baby without craning their neck"
- "the new eyes of the mother are now way too low"
- of her hair: "actually can you add the pony tail from the walking reference model?", "to the player -- just to see how
  it looks"

And earlier (inbox #2248 in busy-magpie): "SE and SW both look odd in both cases she looks like her chin is huge", "in
the original her bob was a bit more fluffy especially at the back of her head" and "the asymmetric hair split in the
front was more pronounced".

**Claim.** Each head is one shape in three dimensions, made after the large drawing of that person, so that it looks like that
person from every side. The heads sit over the shoulders on an upright neck and nod to the baby by 12 degrees. The
stroller is the same, and so are the bodies and the steps. **Limits.** The clips are put together from the pictures and not captured from
a run, and the player has not judged these heads.

## The drawings

- Her: `docs/evidence/comic-rig-2026-09-12/mother-atlas-generated.png`, the first row.
- Him: `docs/evidence/male-player-2026-09-19/raw/pushing.png`, and larger
  `docs/evidence/male-player-2026-09-19/b-contact/normalized-crop-2026-09-19/inputs/father-high-resolution-reference.png`.
- The ponytail: `docs/reference/person-walking-indoors-01.mp4` and `-02.mp4`, for the hair alone.

The heads' heights, widths and depths are read off the drawings. The pictures in the game are not measured: what the
render comes to at their size is looked at, and only what does not read there is made simpler, as the eyes, the brows
and the mouth are.

## What is in the folder

"Today" is the picture in the game. "Before" is the model with the head it had, from `bob.py` for her and `jaw.py` for
him, and "Now" is the model made after the drawing.

- `mother-drawing.png`, `father-drawing.png`: the large drawing's head over the model's, in the drawing's five
  directions, with the whole figures equally high.
- `mother-heads.png`, `father-heads.png`: the head in the eight directions, ten times the game's size.
- `mother-standing.png`, `father-standing.png`: the whole figure with the stroller in all eight, and below at the size
  on screen.
- `mother-street.png`, `father-street.png`: one street at the size on screen, once with each.
- `mother-nod.png`, `father-nod.png`: two sizes of nod.
- `mother-walk.webp`, `mother-run.webp`, `father-walk.webp`, `father-run.webp`: east and the three front
  directions at the game's speed, enlarged twice in hard pixels.
- `ponytail-heads.png`, `ponytail-standing.png`, `ponytail-street.png`, `ponytail-walk.webp`, `ponytail-run.webp`: the
  bob beside the ponytail; the clips go east and north, where the tail shows most.
- `frames-mother.png`, `frames-father.png`, `frames-ponytail.png`: the 136 pictures of each at the game's size, a row a
  view: standing, then eight of the walk and eight of the run.
- `heads.py`: what the heads are made of: a skull with a face, hair laid over it, locks, a neck. `her.py`, `his.py`: the
  measures and the rest of each. `bob.py`, `jaw.py`: the heads before. `show_heads.py`: the pictures and the checks.

The older folders' clips and their pictures of both parents show older heads and are not made again.

## Making it again

Source revision: `fe91099957745924c2dd51c0deaad3a0abd9bb9f` for today's pictures, the paving, the drawings and the
scripts of the older folders; the scripts here are reachable through `refs/pull/2261/head`. Blender 5.2.5 LTS, with no
window. From the repository root, with `$SCRATCH` a fresh folder:

```sh
HERE=docs/evidence/golden-magpie-front-diagonals-2026-12-14
BLENDER="blender --background --factory-startup --python-exit-code 1 --python"
$BLENDER $HERE/bob.py -- --out "$SCRATCH/her-before"
$BLENDER $HERE/jaw.py -- --out "$SCRATCH/him-before"
$BLENDER $HERE/her.py -- --out "$SCRATCH/her"
$BLENDER $HERE/his.py -- --out "$SCRATCH/him"
$BLENDER $HERE/her.py -- --gait stand --head-down 17 --out "$SCRATCH/her-lower"
$BLENDER $HERE/his.py -- --gait stand --head-down 17 --out "$SCRATCH/him-lower"
$BLENDER $HERE/her.py -- --set TAIL=1 --out "$SCRATCH/her-tail"
uv run python $HERE/show_heads.py --renders "$SCRATCH" --out "$SCRATCH/pictures"
```

Two runs into empty folders write the same bytes, renders and pictures both.

## The heads

Hers, in `her.py`:

- **The bob** reaches the jaw, is fullest at the back and ends in pointed strands at the nape. It is one shape with
  eight locks over it.
- **The parting** is over her left eye. A big lock sweeps from it across the forehead and falls past her right cheek.
  She is turned and never mirrored, so it stays on that side of her head. Today's drawing is mirrored, and there it
  changes sides.
- **The face** narrows from the cheekbones to a soft chin. The eyes are in its middle, with a brow over each.

His, in `his.py`:

- **The hair** is short and dark at the sides and the nape and thick on top. Five locks sweep up out of the crown into a
  raised front that stands over the forehead and juts a little ahead of it; two tufts break the round of the back.
- **The sideburn** is one piece with the hair and comes down before a free ear, as the player picked.
- **The face** has a squarer jaw than hers and stronger brows.

Both: the neck stands upright out of the collar and is in the shade of the jaw. The head nods at the top of it. The eyes
are held on whole pixels, so they do not shimmer as the body moves.

## The ponytail

`--set TAIL=1` in `her.py` changes her hair and nothing else. It is drawn back loosely over the ears, with the sweep over
the forehead kept, and gathered low at the nape. The tail is short, thick and curly, and lies on the hood. It hangs still
from the head and does not swing.

At the game's size the tail shows from the side and from behind: a dark shape that hangs from the head down over the
hood. Going south nothing of it shows, and with her cheeks bare she could be taken for a woman with short hair. The bob
is a frame round her face in every direction that shows the face, and looks like today's. **Picked, by the session and not by the player: the bob.**

## Two sizes of nod

- **A: 12 degrees.** The eyes are in the middle of the face and the neck is upright. The camera looks down on her, which
  by itself lowers the gaze. **Picked.**
- **B: 17 degrees.** The gaze to the baby is plainer from the side. Going south the eyes sink to the collar, which is what
  the player found wrong.

## Checked

`show_heads.py` stops where one of these fails:

- **The stroller is the same**: its pictures, the canvases and the offsets are the same bytes as before.
- **Both stand 45 pixels high** in all eight directions, and so does she with the ponytail.
- **No flicker over the eyes.** Over the 17 pictures of a view no pixel of the hair over the eyes may differ by more than
  4 of 255, and none of the brows and eyes by more than 12. They differ by 2, and by 3 for her, 5 with the ponytail and 11
  for him, where the tip of his collar comes near.
- **The eyes do not run into the hair.** Going south the pixel outside each eye has to be at least 120 of 255 bright in all
  17 pictures. The darkest is 155 for her, 167 with the ponytail and 126 for him, where the collar shades it. Hair is about
  40.
- **The bodies are the same.** Under 27 pixels over the ground, which is under the collar, no pixel of a parent differs by
  more than 4 of 255 from before.

The lower edge of the hair, the chin and the neck are outside of these checks: there the collar moves before a head that
is held still, as it did before.

## What is least like the drawings

- They smile in the drawings. At the game's size a mouth is two pixels, so the models have a plain line.
- Her ear, half covered in the drawing, is not modelled: the hair lies over it.
- From the side both profiles are softer than drawn: nose, lips and chin run into each other.
- Going east the hair comes down to her nearer brow, where the drawing leaves the temple free.
- His raised front goes to his left in the drawing. Seen from the front the model's stands up more than it sweeps aside.
- The strands are few and broad, where the drawings have many fine ones.

## Tried and not kept

- The heads before, made to agree with the game's pictures: her eyes sat low over the collar, her neck leaned forward,
  and his hair was a smooth cap.
- A face as narrow at the cheeks as the chin asks for: going south her eyes ran into the hair on both sides.
- Longer raised locks on him: a pompadour, and a pixel too high from behind.
- Two raised locks with a gap between them: two horns from the front.
- Wider strands at her sides: pigtails from behind.
- For the ponytail, hair that ends over the ears: going south a short cut like a man's.
