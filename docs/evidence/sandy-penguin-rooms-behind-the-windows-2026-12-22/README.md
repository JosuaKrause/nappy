# The rooms behind the houses' windows

For the record `docs/decisions/2026-12-22-silky-badger.md`: more kinds of rooms, several looks of each, every one with its
lamp on and off, and what a window that moves would look like. The player asked for "variation for each type as well (and maybe some
animation sometimes, too?)" (inbox #2619 in merry-alpaca).

**Claim.** Every window somebody lives behind is one room of 23, or one of two tall ones, with a picture for its lamp on and one for it off, so a window
keeps its room when the light goes; each but the tall ones also stands behind the bars of a ground floor. The pictures are in
`art/illustrated/house-fronts/`, and `WindowRooms` (`src/city/window_rooms.gd`) says which two are one room and of what kind.

**Limits.** The fronts and the clip are put together from the pictures by `sheet.py` and are no captures of a run; which window has which
room was set there by hand. No house of the game reads the table, and nothing in the game moves in a window. What a moving window
costs, below, is worked out and not measured.

| Picture | What it shows |
|---|---|
| `second-looks.png`, `second-looks-twice.png` | Every look by its kind, with its lamp on and beside it off, at the game's size and twice as large |
| `second-looks-behind-bars.png`, `second-looks-behind-bars-twice.png` | The same behind the bars of a ground floor |
| `second-front.png`, `second-front-twice.png` | A front of three floors, every lamp off, the house door's too, and under it with half its windows lit. The second column from the west is kitchens and the third bathrooms on every floor; the others change more |
| `front-moving.gif` | The half lit front for 12 seconds, twice as large: a television, curtains in a draft, a light that goes on, a cat's tail |

## Four rooms modelled whole, and how one looks into them

Three sheets, one after the other: `third-four-whole-rooms.png`, `third-flatter-look.png` and, the current one,
`fourth-back-walls.png`. **None of the four rooms is installed.**

### The back walls

The player took the look of 20 degrees and asked whether one would not see the back wall too (inbox #2645). `fourth-back-walls.png` has the four rooms
with their front walls taken away, each one's window lit and dark before and after, four times as large and at the game's size, the
second window of the two wide rooms, and a front of three floors before and after. The front is put together from the pictures and is no capture of a run.

At 20 degrees a window shows the back wall from the floor to between 1.1 and 1.6 m, by how deep the room is. What makes it read as a wall:

- **Light.** A room has finer steps of light than a front, with darker ones below, and weaker lamps, so that a wall is brighter near the lamp and
  falls off into its corners. Before, every wall in lamplight stood on the highest step.
- **Hallways nobody has lit**, darker than the room, so that a doorway has its frame.
- **Lines** where wall meets wall, where the skirting meets wall and floor, and a skirting 16 cm high in a color of its own; the shut door's panels are darker.
- **What a real room has on that wall**, all at true size. No photo found in `docs/reference/` shows the inside of an apartment, so these are what is usual in one:

| Room | What was added or moved, and why it is there | Seen through the window |
|---|---|---|
| Kitchen | boarding a meter high in the cupboards' paint; a low cupboard between door and refrigerator with three tins on it; a calendar and a clock over it. The door stands further west, where one walks in beside the table | the dark doorway and its frame, cupboard, tins, the calendar's lower edge; not the clock |
| Bathroom | the white tiles go round the back wall too, under a dark band; two towels on a rail a step from the sink, where one rail stood behind the tub. The door stands further west, past the tub's end | the door, the towels, tiles and band, over the frosted sash |
| Living room | a wide picture between the lamp in the corner and the shelves, and a small one by the door; the shelves stand 16 cm further west | the television's light on the wall, the skirting, the shelves; neither picture, they hang over what one sees |
| Bedroom | a low case of books behind the bed with a picture over it; the chest of drawers and its mirror stand nearer to the door | picture, books, bed; from the other window the doorway, the chest and an edge of the mirror's frame |

**One look for every floor.** `fourth-upper-floor.png` has the front once with 20 degrees everywhere and once with 10 on its upper floor, as from
further below. Side by side the 10 degrees lose the floor and the bed and look like another kind of house, so 20 stays for all.

**What looks weak:** with the lamps off the back walls are told by their furniture more than by themselves, least in the living room, and behind a ground
floor's bars little of any room is left.

`PartWithRoom` in `kit.py` of `azure-lynx-all-the-fronts-2026-12-19` renders a window this way for whichever room it is given. Three installed pictures rendered
again with that `kit.py` are the same bytes, and so are eight of the new windows rendered twice. Made from eae628f420f9befb88684d95395648045ac8a0bd (`refs/pull/2629/head`), and "before" from
b4d78857e96ebb2a89e7b605a79b7e2e76b25a0b by its `flatter.py`, its pictures renamed without their `_20`:

```bash
here=docs/evidence/sandy-penguin-rooms-behind-the-windows-2026-12-22
blender --background --factory-startup --threads 8 --python-exit-code 1 --python $here/proper_rooms.py -- --out /tmp/rooms --bars --card
blender --background --factory-startup --threads 8 --python-exit-code 1 --python $here/proper_rooms.py -- --out /tmp/ten --down 10 --windows --bars --samples 24 --card
uv run python $here/back_wall_sheet.py --before /tmp/before --rooms /tmp/rooms --out /tmp/sheet.png
uv run python $here/back_wall_sheet.py --before /tmp/before --rooms /tmp/rooms --higher /tmp/ten --out /tmp/upper.png
```

### The four rooms, first

The player turned down the rooms and the movements below, since things stood behind the glass to be seen, and asked for a proper room to be
modelled first (inbox #2633). `third-four-whole-rooms.png` shows four such rooms, for them to judge before more are made:
each room with its front wall, its curtains and its ceiling taken away, and beside it its window lit and dark, four times as large
and at the game's size. The pictures in `art/illustrated/house-fronts/` are those of `rooms.py`. What this
part and the next say of the rooms is how they stood on those two sheets, before their back walls were worked on.

| Room | Size | Where things stand | What the window shows |
|---|---|---|---|
| Kitchen | 2.5 by 3.6 m | sink under the window, counter, stove and refrigerator on the east wall, a table for two on the west one, a lamp at the ceiling | the sink and the tiled floor |
| Bathroom | 2.5 by 2.8 m | tub on the west wall, toilet and sink on the east one, a lamp over the mirror; the lower sash frosted | the frosted glass and the floor over it |
| Living room | 5 by 4.1 m, two windows | sofa on the west wall, the television on a chest on the east one, a rug and a low table between them, shelves | the television's light on the rug and the table, never its screen |
| Bedroom | 5 by 3.6 m, two windows | bed with its head on the east wall, a lamp beside it, wardrobe opposite, chest of drawers | the bed across, and a strip of the rug |

The rooms are 3 m high, since the window's head is 2.7 m over the floor. The camera looks down 40 degrees, so a window shows the floor
between about 1.2 and 3.2 m behind it and what stands there, and never a wall higher up, a ceiling or a lamp. For the same reason the
glass mirrors the street and no sky. The frosted pane has one color with the lamp on and another with it off, chosen by hand, since the
renderer gives a thing one color. The rooms seen whole are finer than anything the game draws.

Made with Blender 5.2.5 LTS from 379fa1b5fb5734cc06e3533c2da8598b99616e2b (`refs/pull/2629/head`); rendered twice, the eight windows were the
same bytes. The scripts are those of that commit.

```bash
here=docs/evidence/sandy-penguin-rooms-behind-the-windows-2026-12-22
blender --background --factory-startup --threads 8 --python-exit-code 1 --python $here/proper_rooms.py -- --out /tmp/rooms --card
uv run python $here/proper_sheet.py --rooms /tmp/rooms --out /tmp/sheet.png
```

### The same rooms with a flatter look in

`third-flatter-look.png` has the same four models, nothing in them moved, once as the game's camera sees them, 40 degrees down, and once with a
flatter look into the room: 20 degrees down, the pick, and 10. Wall, frame, sill, bars and what the glass mirrors are under the game's
camera everywhere; each point of a pane shows what lies behind it for the flatter eye. Under them is a front of three floors both
ways, put together by `flatter_sheet.py` and no capture of a run; the curtains over its door are the family's.

- **40 degrees** shows the floor and what stands on it, never a wall behind it.
- **20 degrees** shows the back wall over the furniture that stands before it: the television's light lies on the wall over the rug, the bed
  stands under its wall, the kitchen has its doorway and a strip of floor. The kitchen's sink is nearly out of sight.
- **10 degrees** shows mostly the back wall alone, so the bedroom and the kitchen are a plain lit field.
- 10 degrees up, as from the sidewalk to a higher floor, was rendered once and is not on the sheet: wall, and over it a strip of ceiling.

A flatter look than the camera's is not what the camera would see: it is a choice of the drawing. No lamp and no television's screen is seen at
20 or 10 degrees either. Made from e256c9ba2699299df9f0326fc6d38cd4e9638657 (`refs/pull/2629/head`), whose windows at 40 degrees are the
same bytes as those of the sheet before; `flatter.py` and `flatter_sheet.py` are in
that branch at b4d78857e96ebb2a89e7b605a79b7e2e76b25a0b and no longer here.

```bash
here=docs/evidence/sandy-penguin-rooms-behind-the-windows-2026-12-22
blender --background --factory-startup --threads 8 --python-exit-code 1 --python $here/flatter.py -- --out /tmp/flatter --down 20 10 --card
uv run python $here/flatter_sheet.py --rooms /tmp/flatter --out /tmp/sheet.png
```

## The looks

| Kind | Looks | Which are new |
|---|---|---|
| Kitchen | checked cloth on a table; white tiles, a blue counter and plates; copper pans over a half curtain in blue checks | the last two |
| Bathroom | white frosted glass with the shades of bottles; sea-green glass in lozenges with the shade of a towel; ribbed glass under a white valance | all |
| Living room | a red chair and a lamp; a blue sofa under a wide picture; a television; a plant and a green chair; the first with flowers outside | the sofa, the television |
| Bedroom | a bed with a blue blanket; thin white curtains nearly closed; a child's room with flags, a boat and a round lamp | all |
| Study, office | shelves of books; a map over a desk with a green lamp; a blind of slats, a cabinet and a typewriter | the last two |
| Covered | a blind; the cat; drawn curtains; the cat with flowers outside; shutters | none |
| Cooling machine | one, on these sheets; its pictures are now those of `curly-marten-cages-round-the-cooling-machines-2026-12-22` | none |
| Tall | the red chair and the lamp; the plant | none |

Of those that are not new, only one of the two lights was modelled, but for the shutters. **A dark picture is the lit room's model with its
lamps taken out, and nothing else is changed**; where only a dark room was there, its lit picture is that model with a lamp at the ceiling,
over what the window shows. So the slats of the shutters stand level with the lamp on and off, and the drawn curtains are one linen, lighter than the family's first: the renderer keeps a cloth's own color, and with a lamp behind them the darker
ones looked like brown wood. The render writes which model a window is of into `places.json`, and `tests/test_window_rooms.gd` holds the two
pictures of a room to one.

**Changed after looking at them:** a lamp in the office that read as a head with a hat (a typewriter now), and a bed between the thin
curtains that read as somebody standing there (a strip of wallpaper now). Nobody's face or figure is at a window, since the neighbor who
watches her is a danger the player has to find.

**What looks weak:** behind the bars most dark rooms look alike. The bed with the blue blanket is the least plain of the bedrooms. Five looks have a
red or an orange that the family had before: the chair, the table's cloth, the flowers, the pot, the cat.

## What a window that moves would cost

A house draws its front once and the engine keeps it, so a picture that changes inside that front would have the whole front drawn anew. A
moving window would be a node of its own over the front, which draws one picture; the front stays as it is.

| What | Pictures more, on an upper floor | On the page, about | Drawn anew | How often it would come |
|---|---|---|---|---|
| A light goes on or off, not with the power out | none | nothing | once: the house's front, or one picture where it is a node | now and then |
| Television, not with the power out | 3 | 0.05 MB | 1 to 3 times a second, uneven, while it is on | one lit television on a screen |
| Curtain in a draft | 7 | 0.12 MB | 8 times a second for about a second or four | one breath, then nothing for a long while |
| The cat's tail | 8 | 0.14 MB | 4 to 8 times a second for four seconds | the same |
| Steam in a kitchen, a shade that passes behind frosted glass | not made | | | a shade is the nearest to somebody at a window, so it is not proposed |

Where she puts the power out on the last night, every light goes out at once (PLAYTEST-119 16, PLAYTEST-119 17): from then on no window is lit, no television runs and no light goes on.
The page's figure is what the 70 pictures here added, 1.2 MB, by picture. Behind bars each has its pictures a second time. **Out of view it stops**:
the city would give one or two windows near the view such a node, and a window that leaves the view loses it, so nothing runs for the rest of
the city.

## Make them again

Made on the branch at 50b024cd19c4e29d69e033b791890866078282d4 (`refs/pull/2629/head`) with Blender 5.2.5 LTS; the dark pictures of the shutters, the
drawn curtains and the cooling machine, and the sheets, at b0a7d64192b32ad3a24deda4b7ab809d06a9e36e. From the root of the repository, with
`docs/evidence/` in the checkout:

```bash
here=docs/evidence/sandy-penguin-rooms-behind-the-windows-2026-12-22
tools/render-models.sh house-fronts    # renders the whole family, these with it, installs and bakes; --check compares
blender --background --factory-startup --threads 8 --python-exit-code 1 --python $here/rooms.py -- --out /tmp/moving --moving --card
uv run python $here/sheet.py --moving /tmp/moving --out /tmp/sheets
```

`rooms.py` builds the rooms in the window of `azure-lynx-all-the-fronts-2026-12-19` and is a step of the family's row in
`tools/render_models.py`; `places.py` of `sandy-penguin-the-fronts-as-pictures-2026-12-22` writes where they stand with the rest. Rendered a second
time from the committed script, 68 of the 70 were the same bytes; the two of the ribbed glass on an upper floor had been made before its last color, and the second
render's are installed and on the sheets. The clip has none of the pictures that were made again.
