# sandy-penguin — The modelled fronts are a family of game pictures, with one table of where each part stands · 2026-12-22

The fronts of the bigger city were models and pictures in an evidence folder (the record azure-lynx). The player said yes to them (inbox #2439 in bouncy-llama) and asked to "build it for now anyway; I want to see everything we planned in game" (inbox #2451 in bouncy-finch). This is what was left of the plan's pull request M1 (`docs/todo/2026-12-14-sandy-penguin/plan.md`, section 5). No house is drawn from it: the step N does that.

**Built.** `art/illustrated/house-fronts/`, 164 pictures, rendered, installed and checked by `tools/render-models.sh house-fronts`, on an atlas page of their own (`house_fronts`); and `CityKit` (`src/city/city_kit.gd`), the table: each part's picture, ground point, bays, openings (where light comes out and a fire shows), the bare wall beside it at a sheet's height, and where a sheet and a sign go on it. `tests/test_city_kit.gd` holds that every part has its picture and every picture is a part's, that openings fit the bays and the floor, and that what the table calls bare wall is bare in the picture.

**Today's parts against the family's** are listed in the README of `docs/evidence/sandy-penguin-the-fronts-as-pictures-2026-12-22/`. Missing and modelled here, all small: the torn sheets (15 of 18), the signs on shutters and boards (21 of 24) and on paper (11 of 16), and a house window boarded up and one with broken panes, plain and behind bars. Behind bars the boards are cut to the opening, since the bars stand where planks nailed to the stone would. Left to other steps: the roofs (M3), the power station's front (M4) and the fire in the openings (N).

**Decided here, open to overturning:**
- **The half bay of blank wall is no picture**: the strips and the bricks are the same all along, so it is their first 32 px.
- **One picture of paint on paper serves all six sheets**; they differ only in the corner that came off.
- **The gardens' shadow is a picture**, as every other family's shadow is, on the family's own page.
- **Which house gets which part is not in the table**: that choice reads the district, the day and the house's rolls, which are the building's.
- **The ground point is told for each kind of part**, and a part is asked for by an enum. The trial branch `trial-new-house-fronts` looked the point up by the beginning of the picture's name, where a new name silently takes another part's.

**What the page takes.** 698 by 1220 px, 3.2 MB as the graphics card holds it and 0.5 MB as a file, against 390 by 608, 0.9 MB and 0.1 MB, of the `buildings` page, which also has the roofs and the power station. Nothing loads it until N; the download carries it from this change on. The pictures of signs and sheets are 76 of the 164 and small; the bricks are the largest one.

**Rejected:** tinting the signs and tearing the sheets while the game runs, as today: a sign's paint lies in the joints of what it is sprayed on and a torn sheet has its own shade, so each is a render; and putting the family on the `buildings` page, which is held from the start, for pictures nobody draws yet.
