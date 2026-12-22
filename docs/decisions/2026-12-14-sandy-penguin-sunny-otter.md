# sandy-penguin — The modelled fronts are a family of game pictures, with one table of where each part stands · 2026-12-22

The fronts of the bigger city were models and pictures in an evidence folder (the record azure-lynx). The player said yes to them (inbox #2439 in bouncy-llama) and asked to "build it for now anyway; I want to see everything we planned in game" (inbox #2451 in bouncy-finch). This is what was left of the plan's pull request M1 (`docs/todo/2026-12-14-sandy-penguin/plan.md`, section 5). No house is drawn from it: the step N does that.

**Built.** `art/illustrated/house-fronts/`, 168 pictures, rendered, installed and checked by `tools/render-models.sh house-fronts`, on an atlas page of their own (`house_fronts`); and `CityKit` (`src/city/city_kit.gd`), the table: each part's picture, ground point, bays, openings (where light comes out and a fire shows), the bare wall beside it at a sheet's height, where a sheet and a sign go on it, and what the parts themselves settle about laying them: what lies over the roof's ledge, where a pipe and a house's edge stand, what of a picture a house shows between its ends, and which windows stand behind a fire escape. `tests/test_city_kit.gd` holds that every part has its picture and every picture is a part's, that openings fit the bays and the floor, and that what the table calls bare wall is bare in the picture.

**A ground point, a width and an opening are held twice.** The review moved ground points by 6 to 30 px and the suite passed. The render now writes the models' own numbers beside the pictures (`places.json`), and the suite compares the table with them, and each picture's solid pixels with the table, so neither a number nor a picture moves alone.

**The table is written by hand**, where the signed plan has the kit's script write it, with each part's height and shadow outline. What a caller asks (bare wall, places for sheets, what stands behind a landing) is in no model, and a front's parts cast no outline of their own but the gardens' shadow, which is a picture. The model's own numbers are generated, and checked.

**Today's parts against the family's** are listed in the README of `docs/evidence/sandy-penguin-the-fronts-as-pictures-2026-12-22/`. Missing and modelled here, all small: the torn sheets (15 of 18), the signs on shutters and boards (21 of 24) and on paper (11 of 16), a house window boarded up and one with broken panes, plain and behind bars; and, for a burnt house, the window of a one floor house and the tall window with soot that ends on the ledge, and a portico; and the line down a house's side, a picture since a picture is never drawn in code. Behind bars the boards are cut to the opening, since the bars stand where planks nailed to the stone would. Left to other steps: the roofs (M3), the power station's front (M4) and the fire in the openings (N).

**Decided here, open to overturning:**
- **The half bay of blank wall is no picture**: the strips and the bricks are the same all along, so it is their first 32 px.
- **One picture of paint on paper serves all six sheets**; they differ only in the corner that came off.
- **A burnt public building has a burnt portico**, where today's stays whole. A burnt door and a burnt shop have no picture for a house of one floor, which has neither (`Building`).
- **The line at a shop's foot stays in its pictures**, 8 px past the shop's bays on each side: it is the shade the approved fronts have on the wall beside a shop. The kit says what of a picture a house shows (`Part.piece_on_a_house()`), and N cuts everything at the house's ends by it. The portico's line ends inside its bays.
- **`tools/render-models.sh` counts up to five pixels one step of 255 apart as a renderer's noise**, in every family, names them and leaves the installed picture; anything more is a difference and exits 1.
- **The gardens' shadow is a picture**, as every other family's shadow is, on the family's own page.
- **Which house gets which part is not in the table**: that choice reads the district, the day and the house's rolls, which are the building's.
- **The ground point is told for each kind of part**, and a part is asked for by an enum. The trial branch `trial-new-house-fronts` looked the point up by the beginning of the picture's name, where a new name silently takes another part's.

**The player has said yes to the looks** of the first 164 pictures, shown at 98e170ec7: "All yes, I might add some comments later but they can go in as is for now" (inbox #2608). The four made after that sheet (the two burnt windows, the burnt portico and the line at a house's side) were not on it.

**What the page takes.** 798 by 1092 px, 3.3 MB as the graphics card holds it and 0.5 MB as a file, against 390 by 608, 0.9 MB and 0.1 MB, of the `buildings` page, which also has the roofs and the power station. Nothing loads it until N; the download carries it from this change on. The pictures of signs and sheets are 76 of the 168 and small; the bricks are the largest one.

**Rejected:** tinting the signs and tearing the sheets while the game runs, as today: a sign's paint lies in the joints of what it is sprayed on and a torn sheet has its own shade, so each is a render; and putting the family on the `buildings` page, which is held from the start, for pictures nobody draws yet.
