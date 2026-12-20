# The lamp and the lights are game art

**Step P1 of the plan** (section 5, "Step P1, for a brief"). **She sees:** nothing; the pictures are installed and no step has laid one yet.

**The player's words:** the lamps, the traffic light and the light for people on foot are among the "new additions" the player likes (inbox #2445 in plush-yak), and "I want to see everything we planned in game" (inbox #2451 in bouncy-finch). Those words are read as the yes that lets the pictures in.

**What it is:** 31 PNGs rendered from the models in `docs/evidence/sandy-penguin-the-streets-furniture-2026-12-19/renders/`, direct, with no SVG, as **illustrated-png** has it under "Rendered from a model": `street_lamp_<south, east, north, west>` and each with `_lit`; `signal_<south, east, west>_<dark, red, amber, green>` and `signal_north_dark`; `walk_<south, east, west>_<dark, stop, walk>` and `walk_north_dark`. Each picture's foot, ground point, `covers` and `high` are read from that folder's `renders/parts.json`.

**Files:** new `art/illustrated/street-fixtures/` (each PNG committed alone, no `.import`); `assets/atlases/membership.json` (one line a picture in the group `street_kit`, and `src/city/fixture_sprite.gd` among that group's consumers if a consumer may be named before its file exists, otherwise step 2 adds that one line); `docs/GRAPHICS.md`. A picture with no line is baked nowhere, so the game is unchanged until the lines are in; the lines and the bake are a second commit when `membership.json` is free. **Waits for:** nothing. **illustrated-png**, **svg-art** and **verify** govern the files.

**Checks:** each PNG equal to its render, byte for byte; `tools/bake-atlases.sh` bakes with no error and `AtlasTable.has_region()` answers true for each name; the game boots with no resource error; the pull request carries the sheet (every picture in the game's own pixels, the new traffic light beside today's) and lists each picture's foot and ground point.
