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

## The looks

| Kind | Looks | Which are new |
|---|---|---|
| Kitchen | checked cloth on a table; white tiles, a blue counter and plates; copper pans over a half curtain in blue checks | the last two |
| Bathroom | white frosted glass with the shades of bottles; sea-green glass in lozenges with the shade of a towel; ribbed glass under a white valance | all |
| Living room | a red chair and a lamp; a blue sofa under a wide picture; a television; a plant and a green chair; the first with flowers outside | the sofa, the television |
| Bedroom | a bed with a blue blanket; thin white curtains nearly closed; a child's room with flags, a boat and a round lamp | all |
| Study, office | shelves of books; a map over a desk with a green lamp; a blind of slats, a cabinet and a typewriter | the last two |
| Covered | a blind; the cat; drawn curtains; the cat with flowers outside; shutters | none |
| Cooling machine | one | none |
| Tall | the red chair and the lamp; the plant | none |

Of those that are not new, only one of the two lights was modelled, but for the shutters. **A dark picture is the lit room's model with its
lamps taken out, and nothing else is changed**; where only a dark room was there, its lit picture is that model with a lamp at the ceiling,
over what the window shows. So the slats of the shutters stand level with the lamp on and off, and the drawn curtains, those over the cooling
machine too, are one linen, lighter than the family's first: the renderer keeps a cloth's own color, and with a lamp behind them the darker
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
