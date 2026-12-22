# silky-badger — The windows have rooms of five kinds, three to five looks each, and keep their room when the light goes · 2026-12-22

The windows of the modelled fronts showed four rooms with a lamp on and three without, and few had both. The player said of a house's windows that they "are all the same. We need more variation" (inbox #2616 in merry-alpaca), and, once homes over each other are laid out alike, "What would be needed in that case would be variation for each type as well (and maybe some animation sometimes, too?)" (inbox #2619 in merry-alpaca).

**Built.** 70 pictures in `art/illustrated/house-fronts/`: twelve new rooms (two kitchens, three bathrooms, two living rooms, three bedrooms, two studies), each lit and dark, and the other light of what the family had in one alone; each a second time behind the bars of a ground floor, but for two tall ones. `CityKit.WindowLook` names them. `WindowRooms` (`src/city/window_rooms.gd`) is the table a house deals from: the kinds of room, each kind's looks as a lit and a dark picture, and how strongly a kind keeps to its column. `tests/test_window_rooms.gd` holds that every window somebody lives behind is one look's, that both its pictures may stand in the same places, that the lit one is the brighter, and that water holds a column strongest. No house reads the table yet: that, and which windows move, are what the entry still holds (`docs/todo/2026-12-22-silky-badger/`).

**How strongly a kind keeps to its column.** "Actually kitchen and bathrooms would be stronger since they need water access which is defining the line. Bedrooms and living rooms and offices would be weaker" (inbox #2619 in merry-alpaca): kitchen and bathroom 0.8, living room and bedroom 0.5, study 0.4, a cooling machine 0.75, and what a tenant hangs before the window 0. The numbers are ours, open to overturning.

**Decided here, open to overturning:**
- **A dark picture is the lit room's model with its lamps out**, nothing else changed, so a window keeps its room when the light goes and with the power out.
- **A window behind a blind, drawn curtains or shutters is a kind of its own**, `COVERED`: its room does not tell. So is one with a cooling machine.
- **A bathroom is frosted glass**: its light, and at most the shade of a bottle or a towel.
- **Nobody is at a window**, since the neighbor who watches her is a danger the player has to find. Two things that read as a person were changed for it: a desk lamp like a head with a hat, and a bed seen between two curtains.

**Shown and not built: windows that move.** A clip has a television, a curtain in a draft, a cat's tail and a light that goes on. A moving window would be a node of its own over the front, for one or two windows near the view, since a front is drawn once and kept. Pictures and costs are in the README of `docs/evidence/sandy-penguin-rooms-behind-the-windows-2026-12-22/`; the costs are worked out and not measured. A shade that passes behind frosted glass was left out, as the nearest thing to somebody at a window.

**What the page takes.** 1032 by 1354 px, 5.3 MB as the graphics card holds it and 0.76 MB as a file, against 1014 by 1064, 4.1 MB and 0.6 MB, before.

**Rejected:** a table of the rooms inside `CityKit`, which says where a picture stands and not what it means to a house; and the deal itself in the table, since it reads the house's rolls, what is beside a window and its fire escape.
