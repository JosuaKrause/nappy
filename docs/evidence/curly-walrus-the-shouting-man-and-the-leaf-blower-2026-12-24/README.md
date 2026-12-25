# The man who shouts and the man with the leaf blower, modelled

For the queue entry curly-walrus, step 7: "in the end nothing in the game should be flat -- everything should have a blender model for it"
(inbox #2736). Both men are made anew. The drawings the game had said only what each does and which ways he is seen. The first pictures
and "For the install" are from before the game drew them; "In the game" is from after.

**Claim.** Two men on the body and the walk of the crowd's modelled people. One walks up and down and one sees that he shouts; the other
sweeps his blower's tube over a heap of leaves. **Limits.** The street, the houses, her and the light are the running game's, day 1, seed 4242; the
pictures are laid into it by a probe that moves them as the game would, and nothing collides with them. The crowd, the cars, the day's
events and the drawn street trees are taken off. The clips were looked at picture by picture, on a computer and not on a phone.

| Picture | What it shows |
|---|---|
| `shouting-man-in-the-street.webp`, `leaf-blower-in-the-street.webp` | Four moments of each on the four kinds of sidewalk, she beside him, as large as on the screen |
| `shouting-man-*-sidewalk.webp`, `leaf-blower-*-sidewalk.webp` | The same moving, a picture every 50 ms |
| `*-close.webp` | The same three times as large as on the screen |
| `shouting-man-all-eight-ways-close.webp` | His whole round in every way he can walk, three times the size of its files |
| `pictures/` | Every picture and every long shadow at the game's size, with their canvases and ground points in `*.json` |

## Their size

The crowd's people are 42 pixels from the sole to the hair at 25 pixels a meter, 1.68 m, seen from 40 degrees above: about 39 pixels on the
picture (`walker.py` of `speckled-magpie-blender-walker-2026-12-13`). Both men have that body, its hips, shoulders, head and shoes, and that
camera. She is drawn from 25 degrees and so is 45 pixels high, as beside everybody of the crowd. Their arms are longer than the crowd's,
as long as a real body's, since both do what they do with their arms.

## The man who shouts

- **What the game has him do** (the row `homeless_yeller`): he walks up and down one side of a block at 30 pixels a second and shouts at nobody,
  loudest every five seconds, heard as far as 210 pixels. Nothing in the row has him stand. Given the note, he shouts on for 2.5 seconds and leaves at 60 a second.
- **How one sees it:** he leans into it with his head thrust forward and up and his mouth wide open. One arm flies up and shakes, then he spreads
  both and throws them down, twice. From behind it is the arms that say it. From the side he turns his face and his spread arms a little toward the
  viewer.
- **Who he is:** a man in a bad way. A long rust-brown coat too large for him hangs open over an undershirt, his hair is uncombed and his chin
  unshaven. He is nobody in particular.
- **His round is two walks of the crowd's 32 pictures**, 64 in all over 69.8 pixels of ground, 2.3 seconds at his pace. Going sideways a standing foot keeps
  its spot, which `render.py` checks before it renders; up and down the screen it slides as the crowd's do.
- **Five ways are rendered and the three western ones are mirrored.** Nothing on him is on one side alone, so mirrored he shouts with the other
  arm. When he turns he goes on in the same picture.

## The man with the leaf blower

- **What the game has him do** (the row `leaf_blower`): he stands on one spot, and his noise beats every four seconds.
- **What he does:** his feet stay planted and he sweeps the tube 30 degrees to each side, his chest, hips and head with it. A sweep
  there and back is 40 pictures of 50 ms, so two go to a beat. On the way back he is in the pictures of the way there: 21 pictures a way.
- **What he has:** a blower on his back with the fan's grille, motor and tank, a ribbed hose round his right hip, the tube with its grip; cap, red
  ear protectors, yellow work jacket, gloves, boots. The blower is on his right, so no way is a mirrored one.
- **The heap is what he has blown together.** Where the air hits it leaves fly up on the way the tube points, tumble and come down on the heap
  again, and dust rolls off. So the 40 pictures of the air go round with no first and no last. A leaf is 30 cm long, larger than life, or it would not be
  one at the game's size.

## For the install

Pixels of the game from the ground point: left, up, right, down.

| What | Canvas | Ground point | Covers at most |
|---|---|---|---|
| Shouting man | 46 by 51 | 23, 44 | -22, -44 to 23, 7 |
| His shadows | 52 by 37 | 41, 6 | |
| Man with the blower | 58 by 52 | 29, 37 | -29, -37 to 29, 15 |
| His shadows | 57 by 41 | 31, 16 | |
| Heap | 140 by 90 | 70, 46, the man's | east 26, -14 to 70, 14; south -22, 15 to 20, 44; west -70, -15 to -26, 12; north -20, -46 to 22, -17 |
| Its shadows | 139 by 89 | 70, 44, the man's | |
| Leaves and dust in the air | 122 by 91 | 61, 54, the man's | |

| What | Pictures | Files, bytes | In memory, bytes |
|---|---|---|---|
| Shouting man, 5 ways of 64 | 320 | 702,453 | 1,782,868 |
| His shadows, 8 ways of 32 | 256 | 227,302 | 1,165,984 |
| Man with the blower, 4 ways of 21 | 84 | 211,078 | 510,172 |
| His shadows, 4 ways of 11 | 44 | 42,037 | 239,248 |
| Heap and its shadow, 4 ways | 8 | 17,053 | 42,528 |
| Leaves and dust, 4 ways of 40 | 160 | 320,924 | 879,732 |
| All | 872 | 1,520,847 | 4,620,532 |

Memory is each picture cut to what is not empty with a pixel round it, 4 bytes a pixel (`sheets.py measure`); the pages' own fill comes on top.

- **The shouting man fits `ModelledFigure`**, which draws the policeman and the robber: a walk of 64 pictures and 32 shadows over 69.8 pixels.
  Mirrored, it goes half its pictures on, a whole walk here, and his other arm would jump at each turn; he wants the same picture. A western
  shadow has the number of the eastern picture it belongs to.
- **The man with the blower faces east wherever he stands today**, since nothing turns a row that stands. On a street running up the heap would
  then lie on the road or in the wall. So he has to be turned along his street; the four ways are for that.
- **The heap lies 26 to 70 pixels ahead of him and has no body.** She can walk through it. His own circle of 11 pixels is what stops her.
- In front of or behind her: he is sorted at his feet, the heap and the air at the heap's (24 pixels further down facing south, 40 further up facing north).
- **Code that reads the old pictures:** `event_pictures.gd` (`YELLER`, `YELLER_BY_VIEW`, `YELLER_BY_VIEW_B` and the same three of
  `LEAF_BLOWER`: the lookup, `icon_for()` and the list of sources), `figure_look.gd` (`_draw_figure()`), and `assets/atlases/membership.json`. The files are
  `art/events/yeller*.svg` and `leaf_blower*.svg`, 22 of them. The unsuffixed two are the badge's pictures as well.

## Tried and left

- The arm nearer the viewer raised: from the side it hid his mouth. The far one stands clear of his head.
- A mouth painted on his face alone: from the side it was a notch in his profile. It is hollow and wraps round.
- Hair with light spots, which looked like a net, and a heap of a hundred small leaves in six colors, which was noise.
- Dust as clouds that fade, one through the other: they looked like bubbles. Now they are one cloud that shrinks away.
- The cap's peak as long as a real one: from above it hid his face.

## In the game

`in-game/` is the running game, day 2, seed 4242, with its crowd and its cars; the day's other events are taken off, and each man is put
down by the game itself (`tests/probes/curly_walrus_two_men_shots.gd`, `AT=1`, on 9cfada7b7 and what followed it on the branch). The cuts leave out
the roofs' tanks and pipes, which are still old drawings.

| Picture | What it shows |
|---|---|
| `shouting-man-in-game-*.webp` | He walks 70 pixels up and down on each kind of sidewalk and turns round, a picture every 50 ms |
| `leaf-blower-in-game-*.webp` | One sweep on each kind of sidewalk, and on a corner, where the leaves are laid out beside his own line |
| `*-in-game-at-dusk.webp` | Both on the four kinds of sidewalk with 12 percent of the daylight left |
| `thoughts-of-the-two-men.webp` | Their pictures in her thoughts, twice as large as on the screen, the pigeons' beside them |

**Measured** beside main (bcdb7b3cf):

- **What each does in play is the same number for number:** the body (none, and 11 pixels), the noise at every distance, how far it reaches, the
  box that is seen of him (26 by 44, and 34 by 42), what a pass at eight distances costs her awake and asleep.
- **Where they stand:** three cities over fourteen days place 5018 things for 5019 on main, a market stall fewer, and 708 men with a leaf blower on both.
  Fifteen of those men and six other things stand on another tile. Nothing that stands still stands on a heap of leaves, a parked van included.
- **On her walks** the same: day 1 in eight cities along the route and across the street, every line of the log but the picture's name; and two runs of eight
  days, 20 minutes each, 133 thoughts, 41 of them about these two, all the same.
- **Where the leaves lie:** on every tile of three cities he may stand on, none on a road, in a wall, round a tree of a street or a park, or on a park's bench,
  trash can or other solid thing; 214 to 396 of about 14,500 tiles are refused him, most of them in parks (`tests/probes/curly_walrus_leaves_on_the_ground.gd`).
- **The shouting man's standing sole**, going east at the game's size, is drawn within one pixel of where it was put down.
- **The atlas** grows by 5.9 MB in memory (men 1371 by 1448 to 1800 by 1688, shadows 1489 by 1592 to 1504 by 1871, events a little smaller) and
  1.1 MB as files.

## Make it again

From the root of the repository, with Blender 5.2.5 as `blender`; `DIR` is a folder outside it. Made on main at
a96c7c50b9a3eb4db0d1beddc6cb41189e906c54. `body.py` runs `policeman.py` of `quiet-puffin-blender-policeman-2026-12-14` from its own folder.

```bash
here=docs/evidence/curly-walrus-the-shouting-man-and-the-leaf-blower-2026-12-24
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/render.py -- --out DIR/pictures
cp $here/shots.gd tests/probes/  # taken away again afterwards
SHOTS=DIR/shots PICTURES=DIR/pictures godot --path . --resolution 1280x720 --fixed-fps 60 res://tests/tests.tscn -- probes/shots.gd
uv run python $here/sheets.py stills --shots DIR/shots --out $here
uv run python $here/sheets.py clips --shots DIR/shots --out $here
uv run python $here/sheets.py rounds --pictures DIR/pictures --out $here
uv run python $here/sheets.py measure --pictures DIR/pictures --out $here
```

`body.py` is the body both have, `shouter.py` and `sweeper.py` the two men, `leaves.py` the heap and what flies. Three of the close clips that `clips`
writes are not kept.
