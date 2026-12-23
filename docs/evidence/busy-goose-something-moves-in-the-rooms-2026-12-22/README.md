# What moves behind the houses' windows now and then

For the record `docs/decisions/2026-12-22-busy-goose.md`: a clip of six things that move in the rooms behind the windows. Three are the player's (the television, the
pot, the shadow on the shower's curtain) and three were proposed to them (the cat, the light, the curtains), and they accept all six (inbox #2687 in azure-sparrow).
In play A, B, C, D and F loop without a break and only the light waits for random moments; how long each rests in the clips is the clips' own.

**Claim.** Each is made in the rooms of `docs/evidence/sandy-penguin-rooms-behind-the-windows-2026-12-22/`, with one thing in the model moved, and seen as those windows are.
With nothing moving, the windows of the television, the pot and the cat are the installed pictures, byte for byte.

**Limits.** The front is put together from pictures by `clip.py` and is no capture of a run; which window has which room was set there by hand. The
pictures of the game are cut out of such frames by `cut.py`, all made by `tools/render-models.sh moving-rooms`.

| File | What it shows |
|---|---|
| `first-front.webp` | A front of three floors at the game's size and twice as large, 12 seconds, one or two movers at a time, the television's two windows counting as one |
| `first-each-alone.webp` | Each of the six alone, five times as large and beside it at the game's size, with its letter |
| `cut.py` | Cuts the part that moves out of each frame: `art/illustrated/moving-rooms/` |
| `frames/` | The frames as rendered, each a whole window; `clip.py` lays only the part that moves over the window at rest. Those behind bars, and the television and the curtains of the other home, are not kept here |

## What moves, and how

- **A, the television.** The living room lit by its television alone. The room is rendered at five moments of a film: its usual blue, a night, a bright day, a room in
  lamplight, a gray street. What changes is how strong the light is and a little its color, by cuts 0.1 to 1.1 seconds apart and in no beat; the clip then ends on its usual blue for 3.5 seconds, which with the first cut after it stands for 4.4. No red is among them. Both windows of
  the room change together. No screen is in sight.
- **B, the pot.** Steam rises from the rim, 24 frames that begin again where they end, three seconds. Each puff has its place in the room: it is lit white, stands before
  the tiles, widens, and is gone where the hood draws it in. Twice in the three seconds the lid lifts at one side, by up to 7 cm: 2 cm would not show at the game's size.
- **C, the shower.** Somebody washes their hair. The figure is a plain shape, 1.6 m tall, and is never drawn: for each point of the curtain a ray to the lamp says whether the figure
  stands between them. Head, raised arms and shoulders are over the frosted sash, the rest is behind it. What had to change in the room, in this window alone: the tub has a
  lamp of its own on the wall over it, 1.9 m up, and the one at the mirror is off; the curtain is drawn along the whole tub, nearly flat, and is of plain cream in place of the broad
  stripes, on which one could not make out the head. The curtain glows a little and reads as a curtain still. The window at rest that the
  player has seen, with its striped curtain, is not changed.
- **D, the cat** (proposed). It turns its head aside and lifts the end of its tail, two seconds, once in the clip.
- **E, the light** (proposed). The window's lit picture and its dark one, which the houses have already.
- **F, the curtains** (proposed). The lower sash stands open by 60 cm, the bedroom's curtains are let down from their ties, and a breath of air blows them into the room for 1.4 seconds.

**What none of them does:** no face or figure is at a glass; no blue beside red, as on a police car; no orange light and no dark smoke, as in a burning window. The steam is
white, over a lit kitchen, and ends inside the window.

**With the power out**, on the last night and in the escape (PLAYTEST-119 16, PLAYTEST-119 17), the television, the lamps and with them the shadow are off, and no light goes on. The
stove burns gas and could go on, but it stops too (proposed): gray steam in a dark window would look like the smoke of a fire. The cat and the curtains need no light, and
could go on.

## What each costs

`clip.py` prints the first four columns. A picture on the graphics card takes four bytes a pixel; the house fronts' page takes 7.5 MB there.

| Mover | Frames | The part that moves | On the graphics card | As a file, about | Changes |
|---|---|---|---|---|---|
| A, television | 4 for each of its two windows | 22 by 28 px | 20 kB | 6 kB | 1 to 8 times a second, uneven; in the clip, then at rest to its end |
| B, pot | 24 | 14 by 10 px | 13 kB | 5 kB | 8 times a second |
| C, shower | 6, one of them a whole window | 16 by 9 px | 19 kB | 5 kB | 4 times a second |
| D, cat | 5 | 11 by 9 px | 2 kB | 1 kB | in the clip 8 times a second for two seconds, then at rest |
| E, light | none | the whole window | nothing | nothing | once |
| F, curtains | 11, one of them a whole window | 24 by 29 px | 44 kB | 11 kB | in the clip 8 times a second for one breath of 1.4 seconds, two in a row where it is alone, then at rest |

**Per frame.** A moving window would be a node of its own over the front, which draws one part of one picture, and draws it again when the frame changes. `cost.gd` measured
4000 such nodes that change eight times a second in an empty project, at 1280 by 720, three times in turn with none: about 5 µs of a frame for each, of it 0.25 µs of drawing on the
processor and 4 µs on the graphics card. A frame at 60 a second has 16,667 µs, so two windows take less than a thousandth of it. The machine was busy with other work (load 24), and
its graphics card is not a phone's. Nothing was measured in the game. Out of view a window gets no such node and costs nothing.

Behind a ground floor's bars, and in the home across the stairs, each mover has its frames again (`barred_`, `mirrored_`, `straight_`). The table is for one window on an upper floor; the television has two.

## Make them again

The rooms are those of 3b9dbda91e2b1deb487391ead854491bf5c7de6e (`refs/pull/2629/head`), the scripts are the ones beside this file, and Blender is 5.2.5 LTS. From the root of
the repository, with `docs/evidence/` in the checkout:

```bash
here=docs/evidence/busy-goose-something-moves-in-the-rooms-2026-12-22
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/moving.py -- --out /tmp/frames --card
uv run python $here/clip.py --frames /tmp/frames --out /tmp
```

`mirrored_` frames are the pot and the shower of the home the other way round, and `_dark` the shower's and the open window with the light
off. `--only pot` renders one mover alone. Of the shadow's frames the one with nobody has to be rendered with them (`--only shadow`), since they are laid on it. How `cost.gd` is run stands in its first lines.
