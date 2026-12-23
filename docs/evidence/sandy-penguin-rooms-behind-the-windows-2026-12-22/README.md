# The rooms behind the houses' windows

For the record `docs/decisions/2026-12-22-silky-badger.md`: four rooms of an apartment modelled whole, a kitchen, a bathroom, a living room and a
bedroom, and what one sees of each through windows at several places of its walls, with its lamp on and off, and with what people have at a window: curtains,
a blind, a box of flowers, a plant, a cat.

**Claim.** Every window somebody lives behind shows one of these rooms, or a blind, curtains, shutters or a cooling machine; and its lit and its dark picture are
one model. The pictures are in `art/illustrated/house-fronts/`, and `WindowRooms` (`src/city/window_rooms.gd`) says which belong together.

**Limits.** The houses are put together from the pictures by `sheet.py` and are no capture of a run; which window has which room was set there by hand. No house of
the game reads the table, and nothing moves in a window.

| Picture | What it shows |
|---|---|
| `sixth-houses-before-and-now.png` | Two houses with the windows the family had before, and with these, at the game's size and twice as large |
| `sixth-every-room.png` | Each room opened, its windows numbered, and beside it what each window shows, lit and dark, in one home and in the one across the stairs, four times as large, at the game's size and behind bars |

## What each window shows

One looks into a room by 20 degrees (inbox #2645 in dappled-toad), a choice of the drawing: the front has the game's camera, 40 degrees. Each window stands
where one thing is seen whole, judged at the game's size.

| Room | Window | What one sees | At the window, and across the stairs |
|---|---|---|---|
| Kitchen, 2.5 by 3.6 m | in the front, over the table | the laid table with its bowl of fruit, a chair | orange curtains tied back; a blind and red flowers |
| | in the west wall, before the refrigerator | the refrigerator with its handles and two notes, the end of the counter | a low blind and yellow flowers; curtains and a plant |
| | in the west wall, over the table | the stove with a pot and a kettle, the tiles | a low blind; curtains and violet flowers |
| Bathroom, 2.5 by 2.8 m, lower sash frosted | in the front | two towels, the tiles and their band | nothing; curtains |
| | in the west wall | the mirror over the sink | nothing; a low blind |
| | in the east wall | the striped shower curtain and the tiles beside it | nothing; a low blind |
| Living room, 5 by 4.1 m | two in the front | the bookshelf; the doorway to the hall | red-brown curtains and a plant; pale curtains and a gray cat |
| | two in the back wall | the floor lamp before the sofa; the bookshelf | orange curtains and a white cat; green ones and white flowers |
| Bedroom, 5 by 3.6 m | two in the front | the chest of drawers; the bed with the lamp on its far table | violet curtains; a blind, and yellow flowers at one |

**One room, another wall.** Where a wall gets a window, what stood or hung on it moves as it would in life: the tub stands along the front where the side wall has the
window; the kitchen's door opens into the hallway where its leaf would stand before the pane; and where the living room's windows are in its back wall, the shelves and
the door are in the wall opposite, the shelves next to the door. A room two bays wide has its two windows at once.

**What changed in the four rooms** since the player saw them, each at true size, on its own place, and in every window: a pot on the stove, a cloth and a bowl of fruit
on the table, two notes on the refrigerator, which is white, lower and has dark handles; a frame of wood round the bathroom's mirror; the shower curtain half drawn and
striped, on a rod 8 cm lower; the bedroom's lamp on the far table with a wider shade, where there were two lamps; brass knobs on the drawers; warmer paint in the bedroom and
the living room; colored tiles behind the stove; brighter books and cushions. The toilet's tank ends under a window's sill.

**Light.** Kitchens and bedrooms are lit warm. One home's living room has its floor lamp on, the one across the stairs the television, whose light alone one
sees; with the windows in the back wall both have the lamp.

**Not kept,** since one could not tell them at the game's size: the kitchen's doorway and low cupboard, the bathroom's door, the sofa from its end, the television's
chest, the bedroom's mirror alone and the pillows alone. A stove with four dark knobs over its door looked like a face, and the bedroom's lamp with a round shade right
over the pillow like somebody's head: no face or figure is at a window in these pictures, since the neighbor who watches her is a danger the player has to find.

**Lamps off.** An eye that looks into an unlit room is used to its little light, so `kit.py` has steps of light of its own for a room with no lamp on
(`UNLIT_ROOM_STEPS`). Before that a dark window showed next to nothing.

**What looks weak:** behind a ground floor's bars a dark room is still mostly a grid with some color. The bars are the family's and stand on the same pixels; nothing in
the rooms was changed for them. The doorway is the least telling of the windows; its plant and its cat are what one sees.

## Make them again

Made from e385168ea8d4e315955e288de119dbf1ec73202a (`refs/pull/2629/head`) with Blender 5.2.5 LTS. A room is changed in its class in `homes.py`, and what is at its windows in
the `HANGS` of that class. From the root of the repository, with `docs/evidence/` in the checkout:

```bash
here=docs/evidence/sandy-penguin-rooms-behind-the-windows-2026-12-22
tools/render-models.sh house-fronts    # renders the whole family, these with it, installs and bakes; --check compares
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/rooms.py -- --out /tmp/rooms --card    # the windows alone
blender --background --factory-startup --threads 4 --python-exit-code 1 --python $here/rooms.py -- --out /tmp/opened --opened --card
uv run python $here/sheet.py --opened /tmp/opened --before /tmp/before --out /tmp    # before: the family's windows at 30afb539fea
```

`rooms.py` is a step of the family's row in `tools/render_models.py`; `places.py` of `sandy-penguin-the-fronts-as-pictures-2026-12-22` writes where the
windows stand, which room each is of and which of its windows from the west. Fourteen of the 104 pictures, one or more of every window, were rendered
a second time: the same bytes.

## How the rooms came to be

Three earlier sheets, one after the other: `third-four-whole-rooms.png`, `third-flatter-look.png` and `fourth-back-walls.png`. The scripts of each
are in the branch at the commit named with it; `proper_rooms.py` there is what `homes.py` and `rooms.py` are now. The player saw the
last one and said "the apartment models look good" (inbox #2656 in silky-bison). A fourth, with fifteen bare windows into them, is at 845f3d0def6f of the
same branch: most of its windows were patches of color at the game's size, and its houses had lost the flowers, cats and curtains the old ones had.

### The back walls

The player took the look of 20 degrees and asked whether one would not see the back wall too (inbox #2645 in dappled-toad). `fourth-back-walls.png` has the four rooms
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

The player turned down the first rooms and their movements (last below), since things stood behind the glass to be seen, and asked for a proper room to be
modelled first (inbox #2633 in sunny-walrus). `third-four-whole-rooms.png` shows four such rooms, for them to judge before more are made:
each room with its front wall, its curtains and its ceiling taken away, and beside it its window lit and dark, four times as large
and at the game's size. What this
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

## The rooms that were turned down

`second-looks-twice.png`, `second-looks-behind-bars-twice.png`, `second-front-twice.png` and `front-moving.gif` show twelve rooms, each lit and dark, and four things that move. The player turned them down:
pans hung behind a kitchen's glass, a television stood in front of the window with its screen to the street, curtains moved in a closed window, and
the bathroom could not be told (inbox #2633 in sunny-walrus). They were built to be seen, which is what is wrong with them. Their script is `rooms.py` at
b89b5ab580bdb42bbee8da724cf6617553079fd0 (`refs/pull/2629/head`). Five further whole rooms, a second kitchen, bathroom, living room and bedroom and a study, were
modelled before the player asked for more windows in place of more rooms; they are in `homes.py` at 3ed45ada6 of the same branch.

## What a window that moves would cost

A house draws its front once and the engine keeps it, so a picture that changes inside that front would have the whole front drawn anew. A
moving window would be a node of its own over the front, which draws one picture; the front stays as it is.

| What | Pictures more, on an upper floor | On the page, about | Drawn anew | How often it would come |
|---|---|---|---|---|
| A light goes on or off, not with the power out | none | nothing | once: the house's front, or one picture where it is a node | now and then |
| Television, not with the power out | 3 | 0.05 MB | 1 to 3 times a second, uneven, while it is on | one lit television on a screen |
| Curtain in a draft | 7 | 0.12 MB | 8 times a second for about a second or four | one breath, then nothing for a long while |
| The cat's tail | 8 | 0.14 MB | 4 to 8 times a second for four seconds | the same |
| A pot boiling on a stove, a silhouette on the shower curtain | not in this clip; their figures are in `busy-goose-something-moves-in-the-rooms-2026-12-22/` | | | the player's (inbox #2679 in fluffy-chipmunk), the entry busy-goose's |

How often each comes in play is not as the last column has it: the player has all but the light loop without a break (inbox #2687 in azure-sparrow; the entry busy-goose).

Where she puts the power out on the last night, every light goes out at once (PLAYTEST-119 16, PLAYTEST-119 17): from then on no window is lit, no television runs and no light goes on.
The figure for the page is worked out from the first rooms' 70 pictures, 1.2 MB, by picture. Behind bars each has its pictures a second time. **Out of view it stops**:
the city would give one or two windows near the view such a node, and a window that leaves the view loses it, so nothing runs for the rest of
the city.
