# The litter bin as it fills and overflows

Pictures for the entry `docs/todo/2026-12-19-spotted-stork/`, whose item puts them into the game: the bin of the streets and parks nearly empty, half full,
full, and overflowing with trash on its rim and on the ground. They rest on the player's words "The garbage bin can be basically empty
in the beginning and once the city starts to fall apart we can have them overflow with trash" (inbox #2454 in bouncy-finch).

**Claim.** Each state is one model at 25 pixels a meter, in the camera and the light of the streets' furniture, and the four are told
apart at the game's size beside somebody who walks.

**Limits.** Nothing here is in the game, in `art/` or on an atlas page. The pictures are put together and not captured from a run, and
where things stand in them is picked by hand. That the states are told apart is judged by eye on these sheets, not measured.

## The pictures

| Picture | What it shows |
|---|---|
| `bin-states.png` | The bin as `sandy-penguin-the-streets-furniture-2026-12-19` has it ("Before"), then the four states, beside somebody who walks: as large as on the screen, and three times as large |
| `bins-on-a-sidewalk.png`, `bins-on-a-sidewalk-dusk.png` | One whole screen: the four along the lower sidewalk of a street running across, 72 deep, with her, two walkers and a parked van, by day and at dusk |
| `bin-in-a-park.png` | The bin beside a park's bench, nearly empty and overflowing |
| `overflowing.png` | The three lay-outs of the bin that overflows, with her over the trash, and the trash alone |

## The states

| State | Part in `renders/` | Size | What tells it at the game's size |
|---|---|---|---|
| Nearly empty | `bin_empty` | 22 by 33 | Dark between the slats and dark in the opening; a ball of paper and a cup at the bottom |
| Half full | `bin_half` | 22 by 33 | Pale and mixed colors behind the lower part of the slats, dark above, one paper in the dark opening |
| Full | `bin_full` | 23 by 33 | The same up to the ring, and the opening full of paper |
| Overflowing | `bin_over_a`, `_b`, `_c` | 25 by 37 or 38 | A heap over the ring that breaks the bin's outline, and trash on the ground |
| The trash on the ground | `bin_trash_a`, `_b`, `_c` | 43 to 48 by 25 to 29 | Small flat things round the foot |

- **What is thrown away:** paper cups, cans, a green bottle with a label, newspapers rolled and open, pizza boxes, bags of brown paper
  torn at the mouth, small tied bags of pale plastic, paper pressed into balls. What fills the bin is these things too, laid in layers and
  held in by the slats. Small things are about one and a half times their true size, since at its true size a can is 3 pixels long; the
  litter that lies in the streets is twice its size.
- **The foot is the bin's**: 14.8 pixels wide in every state, and 9.6 deep where the bin of the furniture has 9.4, since a slat stands at
  its very front. The place on the ground is the same point, and `renders/parts.json` has it for each picture.
- **The shadow** is worked out from the model with the can whole. That of the first three states reaches as far as the one of the furniture's
  bin, 21 pixels west and 18 south of the foot's middle; the heap's reaches 22 to 23 west and 21 south.
- **Colors:** nothing yellow or orange. The garbage sacks are dark blue-gray, and nothing in or round the bin is; the tied bag is
  nearly white. The red and the blue of cups and cans are dull. The box's print is brown: a red ring on white reads as a sign that forbids.

## The trash on the ground

- **It is a picture of its own**, and `bin_over_*` has no trash on the ground. Both are laid with the middle of the bin's foot, the
  trash with the ground, under everybody's feet, and its own small shadows under it.
- **Its reach from the middle of the foot**, as `sheets.py` prints it, its shadows within 2 pixels more to the south:

  | Lay-out | West | East | North | South |
  |---|---|---|---|---|
  | A | 22 | 22 | 14 | 11 |
  | B | 19 | 21 | 13 | 11 |
  | C | 21 | 20 | 11 | 10 |

- A bin whose foot is less than 14 pixels from the edge of the road has trash reaching over that edge, behind the bin; at 14, as here,
  all of it lies on the sidewalk.
- Nothing in it is higher than a cup on its side, 3 pixels on the picture. The ground shows between the
  things, but for the ball of paper and the green cup in A, and a corner of the newspaper and the red cup in C.
- **What is tipped over points more to the west or the east than up or down the picture**, where a bottle would look as if it stood.

## Lay-outs

A lay-out of the heap is a number, which picks what fills the bin, what lies on top and on which side (`HEAPS` in `bins.py`), and one of
the trash on the ground is another, which picks where each thing lies (`FALLEN`). Another number gives another lay-out with no other
work; one is looked at before it is taken, since chance can put two things together so that they read as one, as a brown bag under the
box's lid reads as a sign on a post. Any heap goes with any trash on the ground, so three and three are nine.

## What looks weak

- **Half full and full differ less than the others** when the opening is hidden by somebody who walks by: through the slats alone, both are a
  mixed gray.
- **Behind the slats no single thing can be named**; it reads as trash in a bin, not as a cup or a can.
- **The brown paper bag and the box's lid are close to the sidewalk's color**, so they show less than the newspaper and the cups.
- **The things on the ground lie on all sides of the foot** rather than blown to one.
- **The bin hides part of them**: in A the green cup, the ball of paper and some of the can, in B the bottle, in C the can.
- **There is no photograph of a litter bin in `docs/reference/`.** `trash-pile-at-entrance-01.jpg` and `trash-pile-on-sidewalk-01.jpg` gave the
  cardboard and the pale, half clear bags among the brown, `trash-bags-along-wall-01.jpg` the dark sacks this keeps apart from; the cups, cans
  and the rest are made from knowledge of them.

## What nobody asked for

- **Two changes to the bin**, in all four states, so that what is in it shows: its steel can has the back half alone, and it has twelve
  slats where it had eighteen. With the whole can nothing shows between the slats. With no can at all, the pale sidewalk shows through
  an empty bin, and it looks as full as a full one.
- **The shadow of a shut bin.** The sun through an open one draws bright stripes on the ground that read as a drain in the sidewalk.
- **The dusk picture**, and the row with her over the trash.

## Make them again

Everything was made at fdc08132d69515e094d96fd6e196e8de29fa3989 of `main`, with the scripts of this folder and Blender 5.2.5 LTS, with no
window, and made twice with the same result to the byte. From the root of the repository, `DIR` a folder outside it:

```bash
here=docs/evidence/spotted-stork-the-bin-filling-2026-12-20
blender --background --factory-startup --threads 8 --python-exit-code 1 --python $here/bins.py -- --out $here/renders --card
tools/svg-preview.sh --scale 1 --scale 4 --out DIR art/buildings/*.svg art/events/posters/*.svg art/props/door.svg \
    art/props/civic_portico.svg art/props/chalk_mark.svg
uv run python $here/sheets.py --today DIR
```

`--card` renders on an NVIDIA card through CUDA; without it the processor does. `--only NAME ...` makes some parts or pages alone.

- `bins.py` has the models. It takes the bin from `square.py` and the rendering from `make.py` of
  `sandy-penguin-the-streets-furniture-2026-12-19`, run from there.
- `sheets.py` stands them in the four blocks of `town.py` of `sandy-penguin-the-ground-2026-12-19`. For the pictures it clears the lower
  sidewalk and parks the van there, and in the park it leaves out the birch and the lamp beside the bin.
