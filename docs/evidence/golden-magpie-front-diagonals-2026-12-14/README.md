# golden-magpie: the modelled parents' heads, made after the large drawings, and her ponytail

Evidence for the queue entry golden-magpie: the mother and the father modelled in Blender, with new heads, hair and
necks. Nothing here is in the game, in `art/` or on an atlas page.

**Why.** The player's words on the models, direct quotes (inbox #2262 in sandy-heron):

- "use the high res reference for both the mother and dad to create the model. don't try to match the low res in game
  reference pixel by pixel"
- "the father's hair is flat on his head -- compare to the reference"; "it shouldn't be flat I mean"
- "also let's go with the sideburn version"
- "move the head back a bit for both the father and mother. they can look at the baby without craning their neck"
- "the new eyes of the mother are now way too low"
- of her hair: "actually can you add the pony tail from the walking reference model?", "to the player -- just to see how
  it looks", and then "I like the ponytail."
- of her head with it: "that player version looks good but her head on the sideview is still stretched out forward which
  looks like craning", "just set it back a bit"
- of him: "father hair looks good. head position looks good too. only chin looks like a recessed chin in the diagonals",
  and of her chin there: "yeah you can try correcting it on her model, too"

And earlier (inbox #2248 in busy-magpie): "SE and SW both look odd in both cases she looks like her chin is huge", "in
the original her bob was a bit more fluffy especially at the back of her head" and "the asymmetric hair split in the
front was more pronounced".

**Claim.** Each head is one shape in three dimensions, made after the large drawing of that person, so that it looks like
that person from every side. She has the ponytail, which the player chose over the bob of the drawing. The heads sit over
the shoulders on an upright neck and nod to the baby by 12 degrees. The stroller is the same, and so are the bodies and
the steps. **Limits.** The clips are put together from the pictures and not captured from a run. The player has not seen
her head set back, the two new chins or the third nod, and whether she still looks at the baby with the smaller nod is
open.

## The drawings

- Her: `docs/evidence/comic-rig-2026-09-12/mother-atlas-generated.png`, the first row.
- Him: `docs/evidence/male-player-2026-09-19/raw/pushing.png`, and larger
  `docs/evidence/male-player-2026-09-19/b-contact/normalized-crop-2026-09-19/inputs/father-high-resolution-reference.png`.
- The ponytail: `docs/reference/person-walking-indoors-01.mp4` and `-02.mp4`, for the hair alone.

The heads' heights, widths and depths are read off the drawings. The pictures in the game are not measured: what the
render comes to at their size is looked at, and only what does not read there is made simpler, as the eyes, the brows
and the mouth are.

## What is in the folder

"Today" is the picture in the game and "Now" is the model. "First" is the model with the first narrower chin, from
`bob.py` for her and `jaw.py` for him. "Before" is the state in between, which the player's last words are about; `last/`
keeps the six renders of it that are shown.

- `mother-side.png`: her head from the side, before and now, with a line through the middle of her shoulders.
- `mother-chin.png`, `father-chin.png`: the front diagonals beside the drawing: first, before and now.
- `mother-nod.png`, `father-nod.png`: three sizes of nod, large and at the size on screen.
- `mother-drawing.png`, `father-drawing.png`: the large drawing's head over the model's, in the drawing's five
  directions, with the whole figures equally high.
- `mother-heads.png`, `father-heads.png`: the head in the eight directions, ten times the game's size.
- `mother-standing.png`, `father-standing.png`: the whole figure with the stroller in all eight, and below at the size
  on screen.
- `mother-street.png`, `father-street.png`: one street at the size on screen, once with each.
- `mother-walk.webp`, `mother-run.webp`, `father-walk.webp`, `father-run.webp`: east and the three front
  directions at the game's speed, enlarged twice in hard pixels.
- `mother-swing.webp`: her walk going east and north, with the ponytail still and swinging by about a
  pixel to either side.
- `mother-bob.png`: the ponytail beside the bob that was turned down for it.
- `frames-mother.png`, `frames-father.png`: the 136 pictures of each at the game's size, a row a view: standing, then
  eight of the walk and eight of the run.
- `heads.py`: what the heads are made of: a skull with a face, hair laid over it, locks, a neck. `her.py`, `his.py`: the
  measures and the rest of each. `bob.py`, `jaw.py`: the first heads. `show_heads.py`: the pictures and the checks.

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
for nod in 17 22; do
  $BLENDER $HERE/her.py -- --gait stand --head-down $nod --out "$SCRATCH/her-$nod"
  $BLENDER $HERE/his.py -- --gait stand --head-down $nod --out "$SCRATCH/him-$nod"
done
$BLENDER $HERE/her.py -- --gait stand --set TAIL=0 --out "$SCRATCH/her-bob"
$BLENDER $HERE/her.py -- --gait walk --set SWING=1.0 --out "$SCRATCH/her-swing"
uv run python $HERE/show_heads.py --renders "$SCRATCH" --out "$SCRATCH/pictures"
```

Two runs into empty folders write the same bytes, renders and pictures both. The six renders in `last/` are the only
pictures that no script here makes again: they are what `her.py` with the ponytail and `his.py` wrote at
`5451f5393d44627752e696f9fcdce446bb1cbce1`, which the pull request's ref reaches too.

## The heads

Hers, in `her.py`:

- **The ponytail.** Her hair is drawn back loosely over the ears and gathered low at the nape. The tail is short, thick
  and curly, and lies on the hood. It shows from the side and from behind, and not going south, where she could be taken
  for a woman with short hair.
- **The parting** is over her left eye. A big lock sweeps from it across the forehead and back over her right ear, and
  leaves the temple and the eye free, as in the drawing. She is turned and never mirrored, so it stays on that side of
  her head. Today's drawing is mirrored, and there it changes sides.
- **Her head is over her shoulders.** From the side the middle of her head is on the line through the middle of her
  shoulders, 2 pixels further back than before.
- **The face** narrows from the cheekbones to a small chin, which stands below the nose and the mouth.
- **The bob**, `--set TAIL=0`, is the same head with the hair of the drawing: to the jaw, fullest at the back, with
  pointed strands at the nape.

His, in `his.py`:

- **The hair** is short and dark at the sides and the nape and thick on top. Five locks sweep up out of the crown into a
  raised front that stands over the forehead and juts a little ahead of it; two tufts break the round of the back.
- **The sideburn** is one piece with the hair and comes down before a free ear, as the player picked.
- **The chin** is square and stands straight below the nose and the mouth, and the jaw runs nearly level from under the
  ear to it. What bulged beside the far eye was the line round a brow wider than the face; the brows are shorter.

Both: the neck stands upright out of the collar and is in the shade of the jaw. The head nods at the top of it. The eyes
are held on whole pixels, so they do not shimmer as the body moves.

## Three sizes of nod

The picture the player picked has her head 28 degrees down, on a neck that leaned forward. On that neck the finding was
that at 11 she looks ahead over the hood, at 13 she begins to look down at it, and from 22 on she looks down (the records
golden-magpie and golden-magpie-woolly-osprey). These necks stand upright and the faces are new, so **whether she still
looks at the baby is open**, and only the player can say.

- **A: 12 degrees.** In every other picture. The eyes are in the middle of the face.
- **B: 17 degrees.** The gaze to the baby is plainer from the side.
- **C: 22 degrees.** The look down is plainest. Her eyes stay clear of the hair and the collar in every view. Going south his
  eyes come down to the tips of his collar, as they do with B, and he stands a pixel lower from the front and a pixel
  higher from behind. For him to nod that far, his collar and the height of his head have to be set anew.

## Checked

`show_heads.py` stops where one of these fails:

- **The stroller is the same**: its pictures, the canvases and the offsets are the same bytes as with the first heads.
- **Both stand 45 pixels high** in all eight directions, and so does she with the bob.
- **No flicker over the eyes.** Over the 17 pictures of a view no pixel of the hair over the eyes may differ by more than
  4 of 255, and none of the brows and eyes by more than 12. They differ by 2, and by 3 for her and 11 for him, where the
  tip of his collar comes near.
- **Every eye shows.** In every view that shows an eye, and in all 17 pictures, an eye has to be at most 75 of 255 bright
  and the pixel beside it at least 120. The darkest such pixel is 162 for her, the same with the bob, and 122 for him,
  going south, where the collar shades it; everywhere else it is 162 for him too. Hair is about 40.
- **The bodies are the same.** Under 27 pixels over the ground, which is under the collar, no pixel of a parent differs by
  more than 4 of 255 from the first heads.

The lower edge of the hair, the tail, the chin and the neck are outside of these checks: there the collar moves before a
head that is held still. All 136 pictures of each parent were looked at ten times as large. The sizes B and C of the nod
are not held to the checks.

## What is least like the drawings

- They smile in the drawings. At the game's size a mouth is two pixels, so the models have a plain line.
- She has a ponytail, and the drawing a bob.
- From the side both profiles are softer than drawn: nose, lips and chin run into each other.
- A little of the line round the far brow still stands out of both faces in the front diagonals.
- His raised front goes to his left in the drawing. Seen from the front the model's stands up more than it sweeps aside.
- The strands are few and broad, where the drawings have many fine ones.

## Tried and not kept

- Heads made to agree with the game's pictures: her eyes sat low over the collar, her neck leaned forward, and his hair
  was a smooth cap.
- A face as narrow at the cheeks as the chin asks for: going south her eyes ran into the hair on both sides.
- Chins narrowed toward the neck as well: from the front diagonals mouth and chin fell back behind the brow.
- Her hair down to the nearer brow: going east the eye read as the tip of the fringe.
- The tail of the head that stood further forward: set back with the head it stuck out behind the hood.
- Longer raised locks on him: a pompadour, and a pixel too high from behind.
- Two raised locks with a gap between them: two horns from the front.
- For the ponytail, hair that ends over the ears: going south a short cut like a man's.
