# A mailbox, hydrants and six more things at the curb, modelled in full

The player, of the new things on the streets: "we need to be careful about placing them. we can also do mailbox, hydrants, etc." (inbox #2445).
They belong to step M4, "furniture", of the plan `docs/todo/2026-12-14-sandy-penguin/plan.md`, as the folder
`sandy-penguin-the-streets-furniture-2026-12-19` (pull request #2433) does.

**Claim.** Each thing is a model at 25 pixels a meter, seen by the game's camera in the light of the new fronts, roofs and street things, from
every side it can stand, and each shadow is worked out from its model. With any one of them at the curb she can pass.

**Limits.** Nothing here is in the game, in `art/` or on an atlas page. The pictures are put together and not captured from a run, by day, and
where things stand in them is picked by hand: no rule places any of them.

| Picture | What it shows |
|---|---|
| `things.png` | Everything from every side beside her, a walker and the mail truck, as large as on the screen |
| `street.png` | One street running across and one running up, with a few of them at the curb, as large as on the screen |
| `street-across-large.png`, `street-up-large.png` | The two streets, three times as large |
| `hydrants-large.png`, `hydrants-posts-large.png` | The hydrants and their posts, three times as large |
| `mailboxes-large.png`, `mailbox-and-truck-large.png` | The two boxes, and the mailbox beside the truck, three times as large |
| `papers-telephone-large.png`, `meter-alarm-sign-large.png`, `bicycles-large.png` | What nobody asked for, three times as large |

`renders/` has each thing alone at the game's size. `renders/parts.json` has where the middle of its foot is on its picture, the ground its foot and
all of it cover, its height, and its shadow as outlines.

## What was asked for

- **The hydrant** is the one of the four photographs `docs/reference/hydrant-*.jpg`: black, with a silver head and a nut on it, a ring of
  iron with bolts at its foot, a wide mouth and a narrow one, each with a cap on a chain. Three of them show both mouths aslant to the
  road, so "faces the road" means that here. It is whole, or the wide mouth's cap is missing (as in `hydrant-missing-cap-bollards-curb-01.jpg`), or both
  (as in `hydrant-missing-caps-bollards-cobbles-01.jpg`). Open, one sees the thread of worn brass and the hole.
- **Its two posts** are pictures of their own, so that she, a walker or the hydrant can stand between them: a silver pipe with a flat cap, and
  the one in the photograph that has lost its cap and rusts. They stand 88 cm to each side and 32 cm nearer to the road, as in the photographs.
- **The mailbox** is of the mail truck's service (pull request #2440): its blue, its white, and its envelope on all four sides, with a drawer one pulls down by
  a bar. No eagle, no name and no letter of the alphabet.
- **`mailbox-pole-alley-01.jpg` shows another kind**: a dark green box of the same shape on four legs at a curb, with a door that has a lock and **no slot**. The
  carriers find the bags for the rest of their round in it; nobody can mail a letter there. It is here as the second kind. Beside it the photograph
  has a pole with a red sign and three posts, black with yellow tops. Those are not made: yellow and black would look like a warning here.

## What nobody asked for

Any of these can go alone.

1. Three newspaper boxes in a row, each with a window and a paper.
2. A parking meter.
3. A stand for bicycles, empty and with a bicycle locked to it.
4. A street sign with the names of two streets. The city's streets have no names, so there are pale strokes for letters.
5. A post to call the firemen from.
6. A public telephone under a hood.

## Sizes, and what is left of a sidewalk

In pixels of the game, as `sheets.py --only sizes` prints them. Width is first, then depth, as it shows on a street running across. "Free" is what is left between the
thing and the house on a street running up (sidewalk 80 wide) and on one running across (72 deep), when the thing stands 6 pixels behind the edge of the road.
**She needs 28.**

| Thing | Picture | High, m | Foot | All below her head | Free of 80 | Free of 72 |
|---|---|---|---|---|---|---|
| Hydrant | 17 by 24 | 0.86 | 8 by 5 | 12 by 7 | 63 | 59 |
| One of its posts | 10 by 23 | 0.78 | 5 by 3 | 6 by 4 | 68 | 62 |
| Hydrant and its two posts | | | | 50 by 10 | 59 | 56 |
| Mailbox | 20 by 39 | 1.31 | 15 by 9 | 15 by 10 | 58 | 56 |
| Box with no slot | 20 by 39 | 1.31 | 15 by 9 | 15 by 9 | 60 | 57 |
| Three newspaper boxes | 40 by 32 | 1.16 | 34 by 5 | 36 by 7 | 63 | 59 |
| Parking meter | 12 by 35 | 1.41 | 5 by 3 | 7 by 4 | 68 | 62 |
| Bicycle stand | 30 by 23 | 0.84 | 24 by 3 | 24 by 3 | 70 | 63 |
| The same with a bicycle | 49 by 28 | 0.98 | 37 by 4 | 44 by 8 | 62 | 58 |
| Street sign | 30 by 74 | 3.22 | 5 by 3 | 5 by 3 | 69 | 63 |
| Fire alarm | 16 by 39 | 1.48 | 10 by 6 | 10 by 6 | 64 | 60 |
| Telephone | 22 by 49 | 2.08 | 9 by 4 | 17 by 6 | 65 | 60 |

**Beside a parked van or truck only four of them just fit.** It leaves 10 pixels toward the road on a street running across, and 12.5 (the van) or
12.8 (the truck) on one running up (`golden-pelican-a-van-fills-its-sidewalk-2026-12-19`, `brisk-toad-a-mail-truck-2026-12-19`). Standing 6 pixels
behind the edge of the road, the empty bicycle stand reaches 8.8 and 10.2 from it, the street sign 9.0 and 10.8, the parking meter 9.6 and 11.5, a
hydrant's post alone 9.8 and 12.0. The other seven reach further, so a stretch of curb has the one or the other.

## Colors

- The hydrant is black and silver, as photographed. The red or yellow ones of other cities would come near the marks.
- **No yellow or orange anywhere.** The one red is the fire alarm's, as dull as the playground's of #2433; the mark that ends a day is darker (8f2f38) and a chevron.
- The greens and blues are flat paint on boxes. The graffiti are two-colored signs on walls.
- A bicycle on its stand has nobody on it. The cyclists who are dangerous always have a rider.

## What looks weak

Looked at as large as on the screen first.

- **A hydrant reads as one from the road's side and from behind.** From the east and the west one mouth hides the other, and it is a dark post with a silver
  head and a lump.
- **That a cap is missing shows as two or three pixels of brass.** One sees it if one looks for it. The hydrant's chains do not show.
- **On a street running up, the nearer post hides a little of the hydrant.**
- **The box with no slot is a plain green slab from its sides.** Without its door it could be a garbage box.
- **The newspapers are gray patches**, and from the sides the row is a tall stack of three colors.
- **The street sign's second name shows as a thin line**, since one looks along it. Its pole is as high as a street tree.
- **The fire alarm looks a little like a birdhouse**, and few would know what it is.
- **The parking meter makes little sense**: here vans park on the sidewalk and nobody at the curb.
- **The bicycle's shadow** is a tangle of thin lines.
- The mailbox's blue is the strongest color on the sidewalk.

## Picked without being asked

- The mailbox's drawer faces the sidewalk, where she walks, so on the near side of a street running across one sees its front and on the far side its back.
- Every thing at its true size, 6 pixels (24 cm) behind the edge of the road.
- In `street.png`: one hydrant with posts on each street, one bicycle, one mailbox, one row of newspaper boxes, one telephone, and one sign at one of the four
  corners. The alarm, the meter and the box with no slot are left out, which is what we would do in the game too.

## Make them again

Made from main at abef9498ca7ed88bf4fff8421ae31378a5573bca, with Blender 5.2.5 LTS and no window. The light, the camera, the shadows and the streets are those of
5bd3ebdc0a9c27af24e8b0cd01adaea6bad4f2ad (`refs/pull/2433/head`), the ground of a09b67948439167e75b9d21fbd4bdd4375fd849f (`refs/pull/2410/head`) and the mail truck of
ffb63f9685556b8880aa592f219db6ed98ffd56b (`refs/pull/2440/head`), run from a copy and changed in nothing. From the root of the repository, `DIR` a folder outside it:

```bash
here=docs/evidence/sandy-penguin-mailbox-and-hydrants-2026-12-19
git fetch origin main refs/pull/2433/head refs/pull/2410/head refs/pull/2440/head
take() { git archive "$@" | tar -x -C DIR; }
take abef9498ca7ed88bf4fff8421ae31378a5573bca docs/evidence/{azure-lynx-all-the-fronts-2026-12-19,azure-lynx-one-shop-one-door-2026-12-15} \
    docs/evidence/{golden-pelican-a-van-fills-its-sidewalk-2026-12-19,quiet-gecko-roofs-and-water-tower-2026-12-19} \
    docs/evidence/{brisk-toad-blender-delivery-van-2026-12-14,brisk-toad-blender-police-car-2026-12-14,how-big-the-vehicles-are-2026-12-14} \
    docs/evidence/{quiet-puffin-blender-policeman-2026-12-14,sandy-penguin-the-corner-at-peoples-scale-2026-12-14} \
    docs/evidence/{sizes-at-example-places-2026-12-14,tiny-badger-blender-car-parts-2026-12-13}
take 5bd3ebdc0a9c27af24e8b0cd01adaea6bad4f2ad docs/evidence/sandy-penguin-the-streets-furniture-2026-12-19
take a09b67948439167e75b9d21fbd4bdd4375fd849f docs/evidence/sandy-penguin-the-ground-2026-12-19
take ffb63f9685556b8880aa592f219db6ed98ffd56b docs/evidence/brisk-toad-a-mail-truck-2026-12-19
blender --background --factory-startup --threads 8 --python-exit-code 1 --python $here/render.py -- --evidence DIR/docs/evidence --out $here/renders --card
uv run python $here/sheets.py --evidence DIR/docs/evidence
```

`--card` renders on an NVIDIA card through CUDA; without it the processor does. `--only NAME ...` makes some things or pages alone. Two runs into empty folders wrote
the same pictures byte for byte.

- `curbside.py` has the models, `render.py` renders each with its shadow, `sheets.py` puts the pictures together and prints the sizes.
