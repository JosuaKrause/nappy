# The houses' fronts as pictures of the game

For the record `docs/decisions/2026-12-14-sandy-penguin-sunny-otter.md`: the modelled fronts as a family of game pictures,
`art/illustrated/house-fronts/`, and the parts that were missing for it.

**Claim.** Every part a front of the game draws today has a modelled part of the bigger city's size, but for those the list
below names, and `CityKit` (`src/city/city_kit.gd`) puts a house together from them.

**Limits.** No house of the game is drawn from the family yet, and the player's yes (inbox #2608 in dappled-stork) was given to the first 164
pictures: the four burnt ones and the side line made after them, and the 18 with the power out, have been looked at by the
builder alone. The pictures here are put together from its files and are no
captures of a run.

| Picture | What it shows |
|---|---|
| `the-family.png` | Every part of the family beside today's drawings, as large as on the screen |
| `the-family-large-1.png` to `-4.png` | The same three times as large |
| `power-out.png`, `power-out-large.png` | Every door and open shop beside itself with its lamps off, by day and in the color the last night's evening multiplies the city by; the second twice as large |
| `assembled.png` | Put together from what `CityKit` answers alone: a house, a late house and her front; under them, burnt, a house of one floor, one with a shop, a door and tall windows, a public building of one floor and one of three; and at the bottom the first house and her front with the power out, in that color. The first two and the one of one floor are five bays and a half wide, so the half bay of blank wall is at their east end |

## Today's parts and the family's

| Today | In the family |
|---|---|
| Four shops, open (two pictures each, with an awning and without), shut, burnt | five, under an awning, under a board, shut, boarded up; burnt; the ten open ones also with the power out |
| House door in one color, workshop door, burnt door | three colors, steel, burnt; the first four also with the power out |
| Window dark, lit, shuttered, tall, burnt, the neighbor's boarded one | four rooms through twelve windows, dark and lit (`sandy-penguin-rooms-behind-the-windows-2026-12-22`), a blind, flowers, a cooling machine, shutters; tall; burnt, also under the roof's ledge, plain, barred and tall; the neighbor's |
| Ground floor windows, bare | each of those behind bars, but the tall ones and the neighbor's; the one with a cooling machine has one of three cages instead, and a boarded one's boards hide its bars |
| Fire escape, two kinds of a floor and of a platform | a flight and a lowest landing, each with a pot or none, and a ladder to the roof |
| Portico, whole on a burnt building too | portico; burnt portico, with soot on the floor above it and without |
| Wall, its foot, its two edges, the roof's south edge burnt | bricks, foot, band, ledge and rain pipe, each whole and burnt but the bricks; the dark line down a house's side |
| Her door in four states | the same four, in the light of her steps and gardens, each also with the power out |
| Two low houses beside her doorstep | two gardens with their gates, and their shadow; the steps between them are the ground's (`art/illustrated/ground/her_steps.png`) |
| Six sheets, three tears laid over any of them while the game runs | six sheets, each whole and torn three ways |
| Three signs in four pairs of colors, tinted while the game runs | the same twelve, on bricks, on a shutter, on boards and on paper; the small sprout on paper |
| none | a house window boarded up, and one with its panes broken |

**Modelled here** (`missing.py`), since the first folder had them not or in part: the torn sheets (it has 3 of 18), the signs on
shutters and boards (3 of 24) and on paper (5 of 16), the window boarded up, and the one with broken panes plain and behind
bars; the burnt windows whose soot ends on the ledge behind bars and tall; the burnt portico, a second time without soot, for a public building
of one floor, where the ledge and the roof are behind its pediment; and the line down a house's side, which the first folder's
`sheets.py` draws and has no picture of. **With the power out** (`unlit.py`): the models of the two folders with their lamps taken
out and the glass of a lamp seen unlit, nothing else changed. `unlit.py -- --lamps` lists every part with a light in it: besides the
windows, which have dark rooms, the ten open shops, four house doors and her four, and no other. **The gardens' shadow** (`gardens_shadow.py`) is the outline the first folder measured, drawn as the long shadows are.

**The cooling machine in these sheets** is the one there was before its cages: `the-family*.png` show it on an upper floor
and behind one box of bars. The windows with cooling machines that the family holds, their model and their sheets are in
[curly-marten-cages-round-the-cooling-machines-2026-12-22](../curly-marten-cages-round-the-cooling-machines-2026-12-22/README.md).

**The paper of a sign over a sheet is one picture for all six sheets.** The sheets lie nearly alike; what differs is the corner
that came off.

**A boarded window has one picture for every floor**, its boards nailed on from outside, before a ground floor's bars, so that a
sheet pasted on it hangs on boards and never on iron. The boarded window behind bars that `the-family*.png` show is not in the family.

**The half bay of blank wall has no picture.** The strips and the bricks are the same all along, so the first 32 pixels of
each are it, and `assembled.png` shows it at the end of two houses.

**Where each part stands** (`places.py`) is written from the models: the ground point `make.py` and `graffiti.py` give, the wall a
part is built in and the holes of that wall, and for a window which model of a room is behind it. It is installed as `places.json` beside the pictures, and `tests/test_city_kit.gd`
compares the game's table with it and with the pixels.

**How the parts are laid** is in the plan (`docs/todo/2026-12-14-sandy-penguin/plan.md`, section 13), and `assembled.gd` does it.

**Not in the family:** the roofs and what stands on them, the power station's front, and the fire in the windows, the door and the
shops, which are other steps of the plan (`docs/todo/2026-12-14-sandy-penguin/plan.md`, section 5: M3, M4 and N).

## Make them again

Made from main at 645ce428f89b71dca3258171f2aad130b3a9a0d6, what is burnt under the ledge, the burnt portico and the side line
on the branch at 07210119463630ceaad3d5f7c9eb837f8d0fa708, and what has the power out, the burnt portico without soot and `places.json`
on the branch at 07e9729454fa7d09f1166ce4ee16c80aa07006f7 (both `refs/pull/2606/head`), with Blender 5.2.5 LTS. From the root of the repository, with
`docs/evidence/` in the checkout:

```bash
tools/render-models.sh house-fronts           # renders, installs and bakes; --check compares and changes nothing
here=docs/evidence/sandy-penguin-the-fronts-as-pictures-2026-12-22
tools/svg-preview.sh --scale 1 --out /tmp/today art/buildings/*.svg art/events/posters/*.svg art/props/door.svg art/props/civic_portico.svg \
    art/graffiti/*_wall_*.svg
uv run python $here/sheet.py --today /tmp/today
cp $here/assembled.gd tests/test_zz_assembled.gd
ASSEMBLED=$PWD/$here/assembled.png tools/test.sh test_zz_assembled.gd
rm tests/test_zz_assembled.gd*
```

The family's row in `tools/render_models.py` names its scripts: `make.py` of `azure-lynx-all-the-fronts-2026-12-19` (the shops with
96 rays to a point, the rest with 24, and `unlit.py` the same), `missing.py`, `unlit.py`, `gardens_shadow.py` and `places.py` of this folder, and `make_front.py` of
`sandy-penguin-the-ground-2026-12-19` for her gardens, and `her_door.py` of `her-lobby-behind-the-door-2026-12-23` for her door in all its states, lit and unlit. All but `places.py`, which renders nothing, and what is hers (`make_front.py` and `her_door.py`) run on the graphics card; `--no-card` renders them on the processor. Rendered again, 161 of
the first 164 pictures are the same bytes and three shops differ in one pixel by 1 of 255, other shops from one run to the next: the card
leaves that, and the tool counts it as noise and exits 0.
