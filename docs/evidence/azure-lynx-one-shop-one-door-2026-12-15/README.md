# One shop and one house door, modelled in full

Pictures for one decision of the work in the record `docs/decisions/2026-12-15-azure-lynx.md`: whether a shop and a house door modelled like
this are what the fronts of the bigger city are to be. The bread shop and the green door of
`docs/evidence/sandy-penguin-the-corner-at-peoples-scale-2026-12-14/` stand beside them, whose glass, lights and sign are flat.

**Claim.** One looks into the shop through its window and its door, and into the house through the glass of its door and its windows:
what is seen there is a room, lit by lamps that hang in it. The sizes are the plan's: a floor and a bay of 64 pixels, a shop of two
bays, a door 54 high and 32 wide whose leaf ends at 48.

**Limits.** Nothing here is in the game, in `art/` or on an atlas page. The pictures are put together and not captured from a run. There
is one shop and one door, both shut and by day; no other goods, colors or states are made. `on-the-street.png` stands the people by
hand: the father on the sill, before the shut leaves, in the place he has when the door is open. The shop's room is 1.6 m deep, less
than a real shop's, so that its shelves show at all.

The camera looks down, so of every room one sees the floor and what stands low. The pixels of every single shape in `shop.png` and
`door.png` were counted. These things, and these parts of things, are modelled and have none:

- **in the shop's room:** the upper two boards of the wide shelves and the loaves on the upper three (of the third board a thin strip shows
  under the awning); the top board of the narrow shelves with its loaf; the second of the three lamps, the cords of all three, the plates
  they hang from and the collar of the third; the basket the baguettes stand in; the mat; the knob of the back door;
- **on the shop's front:** the bar across the window, the nine small panes over it and the six thin bars between them, the awning's roller
  and the short braces of its arms;
- **in the hall:** of the staircase's six steps the whole sixth one, the balusters of the third to the sixth, the rods of the first, the
  fifth and the sixth, the risers of the first and the fifth, and the foot of the post; the rings, the roof and the chain of
  the lantern; the upper half of the door at the far end and the wall and rail over the boards there; one leg of the table; the mat; the
  plaster of the opening behind the leaves;
- **behind the two windows:** the rods of the curtains, the roller and the cord of the blind, the bands of the lit room's curtains, the
  picture in the lit room and the foot of its table, the seat and the sides of the armchair in the dark room.

The rooms' side walls and ceilings do not show either. Left out of the list is what is hidden of a shape that shows: undersides, backs, the
ends of bars, and single ones of many that stand behind others, such as a loaf, a tile, a stem or a block under the molding.

## The pictures

| Picture | What it shows |
|---|---|
| `shop.png` | The shop eight times as large, which is finer than the game draws it, and under that the game's own pixels as large as on the screen |
| `door.png` | The house door with the floor above it, the same |
| `rough-and-new.png` | Both beside the rough ones, the game's pixels four times as large. The rough ones are the models of the first pictures, unchanged, in the same piece of wall |
| `on-the-street.png` | A piece of the planned corner as large as on the screen, with the rough fronts and with the new ones: her, a walker, and the father at the door |

## What is modelled

- **The shop's room:** floor tiles, walls with boards to knee height, a ceiling, two sets of shelves with loaves, a counter with a till,
  scales with two pans on chains, and rolls, a basket of baguettes, a wooden door at the back, a mat, three globes of milk glass on cords.
- **What it sells:** long and round loaves with their cuts, tin loaves, four croissants on a board that leans to the street, a tart, rolls
  and loaves in woven baskets, on two steps in the window.
- **Its front:** panes with a thickness in frames with their bars, a sill, three raised panels under it, posts with foot and head, the band
  and the molding over it.
- **Its door:** a leaf with a raised panel, beveled glass, three hinges, a handle, a keyhole, a brass plate at its foot and a card on a string;
  a narrow light beside it, a light over it, a step.
- **Its awning and sign:** cloth that sags between its seams, with a hem that hangs, from a box with a roller to a bar on two iron arms. A
  framed board with two carved ears of wheat, and a loaf hung out from it on chains. No word is on it, as on no shop of the game.
- **The house door:** two leaves with raised panels and beveled glass, knobs, a keyhole, a letter slot, hinges, a light over them; stones
  round it, a hood on two fluted brackets, a step, a boot scraper, five bells under a little roof.
- **The hall behind it:** floor tiles, a staircase with a square post, a rail, balusters and a carpet held by rods, a lantern, a table with
  mail, a stand with two umbrellas, a door at the far end.
- **The windows:** two sashes, one behind the other, with lifts and a catch; a sill on blocks, a lintel with a key; curtains in folds. Behind
  the lit one a blind half down, a table with a lamp, a cup and a book, an armchair, a picture. Behind the dark one a plant, an armchair, a
  picture.
- **The bricks,** each one a stone that stands a little more or less out of the mortar.
- **The light.** The lamps' light comes from inside the globes, the shade and the lantern and falls where nothing is in its way. It is day:
  a lamp counts in full for what is seen through a pane and a tenth for what is outside, so none of it shows on the sidewalk. The shine on
  the glass is a mirror image of the street in front, worked out by the renderer.

The house and its sidewalk run on past the edge of each picture, and a strip round it is rendered and cut away, so that the light on a
part does not change toward its edge. Nine bricks go to a bay, so their joints meet from one part to the next; their tones do not.

## What is still flat

- **The street in the glass.** What the panes mirror is a sidewalk and a road of plain strips with sun on them. It has no people, cars
  or houses, so she never shows in a window. The slanting shine is sun let through gaps between the houses; the gaps are made up.
- **The panes themselves.** They are in the models with a thickness and a bevel, but what is behind them is rendered with the panes taken
  away. So a pane shows as what it mirrors, in four strengths set by hand, and as an even slight dimming: its thickness does not show and
  its bevel bends nothing.
- **The glow of the lamps.** The globes, the lantern and the shade are drawn in set colors, two of them on a globe and on the shade.
- **Plain colors.** Wood has no grain, stone no grain and wallpaper only its stripes, as the game's pictures have it. Light comes in a few
  steps.
- **No writing.** The card in the door, the price tickets, the names at the bells and the mail are blank on purpose.
- **The sidewalk's shade** is the game's one even tone, laid over it.
- **The house above and beside** in `on-the-street.png`: the windows are these two again and again. The one on the ground floor is there
  because the rough picture has one there.
- **Behind the doors at the back** there is nothing, and nobody is in any room.

## What is busy at the game's size

- The shop's window is full. The loaves in front, the round ones, the croissants, the lit globe and the till read; the scales, the
  baguettes and the rolls on the counter are spots of color.
- The glass of the house door is 10 pixels wide: the umbrellas are a red and a blue spot under two crooks, and of the staircase one sees
  the red carpet with its dark steps, while the post and the balusters are stripes.
- The bells are a yellow strip with dots, the ears of wheat two yellow smears, the cup by the lamp a pale spot.

Nothing was taken out for it, since the player looks first.

## The files

- `fronts.py` models the two, and the piece of the corner with both. A shop is made from a `ShopLook`: the colors of its front and its
  awning, those of its room (`RoomLook`), and its `Goods`, a class that fills the window, the shelves, the counter and the place beside it,
  carves the sign's board and makes what hangs from it. Another bread shop is other settings; another kind of shop is another class of
  `Goods`, and nothing in `Shop` changes for it. `Bread` is the one there is. A house door is made from a `DoorLook`, its colors.
- `drawing.py` has the shapes, the camera, the light and how the renders become a picture.
- `rough.py` renders the rough two on the same canvases, and `compose.py` puts the pages together.
- `renders/` has what `compose.py` reads: each front at the game's size and the two fine ones.

## Make them again

Made from main at 1e2f155dffdbb4cee42a4a6a0a815aed7052297a with Blender 5.2.5 LTS, with no window. From the root of the repository:

```bash
here=docs/evidence/azure-lynx-one-shop-one-door-2026-12-15
blender --background --factory-startup --python-exit-code 1 --python $here/fronts.py -- --out $here/renders
blender --background --factory-startup --python-exit-code 1 --python $here/rough.py -- --out $here/renders
uv run python $here/compose.py
```

Two runs of the shop and of the door gave the same renders byte for byte. It takes a few minutes: 3 min 46 s on 24 threads. `compose.py`
needs the folders of the earlier pictures that `sheet.py` of the corner loads, and the people in `art/illustrated/`.
