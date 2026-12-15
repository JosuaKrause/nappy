# One shop and one house door, modelled in full

Pictures for one decision of the queue entry `docs/todo/2026-12-15-azure-lynx/`: whether a shop and a house door modelled like
this are what the fronts of the bigger city are to be. The bread shop and the green door of
`docs/evidence/sandy-penguin-the-corner-at-peoples-scale-2026-12-14/` stand beside them, whose glass, lights and sign are flat.

**Claim.** One looks into the shop through its window and its door, and into the house through the glass of its door and its windows:
what is seen there is a room, lit by lamps that hang in it. The sizes are the plan's: a floor and a bay of 64 pixels, a shop of two
bays, a door 54 high and 32 wide whose leaf ends at 48.

**Limits.** Nothing here is in the game, in `art/` or on an atlas page. The pictures are put together and not captured from a run. There
is one shop and one door, both shut and by day; no other goods, colors or states are made. `on-the-street.png` stands the people by
hand. The camera looks down, so of every room one sees the floor and what stands low: of the dresser's five shelves two show, and the
awning covers the rest. The shop's room is 1.6 m deep, less than a real shop's, so that its shelves show at all.

## The pictures

| Picture | What it shows |
|---|---|
| `shop.png` | The shop eight times as large, which is finer than the game draws it, and under that the game's own pixels as large as on the screen |
| `door.png` | The house door with the floor above it, the same |
| `rough-and-new.png` | Both beside the rough ones, the game's pixels four times as large. The rough ones are the models of the first pictures, unchanged, in the same piece of wall |
| `on-the-street.png` | A piece of the planned corner as large as on the screen, with the rough fronts and with the new ones: her, a walker, and the father at the door |

## What is modelled

- **The shop's room:** floor tiles, walls with boards to knee height, a ceiling, a dresser of five shelves with loaves, a counter with a
  till, scales and rolls, a basket of baguettes, a door at the back, a mat, three lamps on cords.
- **What it sells:** long and round loaves with their cuts, tin loaves, croissants, a tart, rolls and loaves in woven baskets, on two
  steps in the window.
- **Its front:** panes with a thickness in frames with their bars, a sill, three raised panels under it, posts with foot and head, the band
  and the molding over it.
- **Its door:** a leaf with a raised panel, beveled glass, three hinges, a handle, a keyhole, a brass plate at its foot and a card on a string;
  a narrow light beside it, a light over it, a step.
- **Its awning and sign:** cloth that sags between its seams, with a hem that hangs, from a box with a roller to a bar on two iron arms. A
  framed board with two carved ears of wheat, and a loaf hung out from it on chains. No word is on it, as on no shop of the game.
- **The house door:** two leaves with raised panels and beveled glass, knobs, a keyhole, a letter slot, hinges, a light over them; stones
  round it, a hood on two fluted brackets, a step, a boot scraper, five bells under a little roof.
- **The hall behind it:** floor tiles, a staircase with its post, rail, balusters and a carpet held by rods, a lantern, a table with mail, a
  stand with two umbrellas, a door at the far end.
- **The windows:** two sashes, one behind the other, with lifts and a catch; a sill on blocks, a lintel with a key; curtains in folds. Behind
  the lit one a blind half down, a table with a lamp, a cup and a book, an armchair, a picture. Behind the dark one a plant, an armchair, a
  picture.
- **The bricks,** each one a stone that stands a little more or less out of the mortar.
- **The light.** The lamps' light comes from inside the shades and the lantern and falls where nothing is in its way, out on the sidewalk
  too. The shine on the glass is a mirror image of the street in front, worked out by the renderer.

## What is still flat

- **The street in the glass.** What the panes mirror is a sidewalk and a road of plain strips with sun on them. It has no people, cars
  or houses, so she never shows in a window. The slanting shine is sun let through gaps between the houses; the gaps are made up.
- **Plain colors.** Wood has no grain, stone no grain and wallpaper only its stripes, as the game's pictures have it. Light comes in a few
  steps.
- **No writing.** The card in the door, the price tickets, the names at the bells and the mail are blank on purpose.
- **The sidewalk's shade** is the game's one even tone, laid over it.
- **The house above and beside** in `on-the-street.png`: the windows are these two again and again. The one on the ground floor is there
  because the rough picture has one there.
- **Behind the doors at the back** there is nothing, and nobody is in any room.

## What is busy at the game's size

- The shop's window is full. The loaves in front, the round ones and the baguettes read; the till, the scales and the rolls on the
  counter are only spots of color.
- The glass of the house door is 10 pixels wide: the staircase's post and carpet and the umbrellas are spots of color there.
- The bells are a yellow strip with dots, the ears of wheat two yellow smears.
- The croissants read as a row of small buns at every size.

Nothing was taken out for it, since the player looks first.

## The files

- `fronts.py` models the two, and the piece of the corner with both. A shop is made from its colors and the name of what it sells, a
  house door from its colors; bread is the one kind of goods there is.
- `drawing.py` has the shapes, the camera, the light and how the renders become a picture.
- `rough.py` renders the rough two on the same canvases, and `compose.py` puts the pages together.
- `renders/` has what `compose.py` reads: each front at the game's size, what its lamps add on the sidewalk (`_glow`), and the two fine ones.

## Make them again

Made from main at 24f2663177b3d55eb3b001a1f188c66ca6921b46 with Blender 5.2.5 LTS, with no window. From the root of the repository:

```bash
here=docs/evidence/azure-lynx-one-shop-one-door-2026-12-15
blender --background --factory-startup --python-exit-code 1 --python $here/fronts.py -- --out $here/renders
blender --background --factory-startup --python-exit-code 1 --python $here/rough.py -- --out $here/renders
uv run python $here/compose.py
```

Two runs into empty folders gave the same renders byte for byte. It takes under two minutes on 24 cores. `compose.py` needs the folders of
the earlier pictures that `sheet.py` of the corner loads, and the people in `art/illustrated/`.
