# Sixteen ways for her and the stroller

**What it is:** the mother, the father and the stroller are rendered in sixteen ways, and her facing is quantised to sixteen sectors, 22.5 degrees wide, in place of eight.

**Where:**
- The render, by `tools/render_models.py` (the record fluffy-marten): the mother, the father and the stroller, standing, a walk of 32 pictures and a run of eight, now in sixteen headings, none mirrored. The new eight are those between the old ones; the old eight are not re-rendered unless a family's record says the render differs (then they are, so the sixteen are one set).
- `EightDirection` (`src/visuals/eight_direction.gd`, `SECTOR_DEGREES` 22.5 and `HYSTERESIS_DEGREES` 5) is the crowd's and the cars' and stays eight. The sixteen are a class of their own beside it (designing-classes: a thing that varies is a class, not a flag) taking the same hold, in proportion: a 5-degree hold in a 45-degree sector is about 11 percent, in a 22.5-degree one about 22 percent; the builder says what hold the sixteen use and why, so a float tremble cannot flicker the picture.
- `PushingFigure` and `Stroller` (`src/player/stroller.gd`, `FACING_TURN_SPEED` and the picture chosen from her facing): the picture and the stroller's place change together in one tick, as now, and the stroller stands where the view drawn has it, one place for each of the sixteen.
- The `mother` and `father` groups of `assets/atlases/membership.json` and the `stroller` group (resident): the pages grow, for the playing parent only, by about the size of the pushing pictures again (measure with `tools/bake-atlases.sh` and read the sheet sizes: with the walk in 32 pictures, sixteen ways comes to about 4 MB in memory and 1.1 MB on disk for each parent, an estimate from doubling the eight ways' sheets). The carrying pictures (`art/rig/<parent>_carrying_*`, drawn, in the escape) are not in this item: they are the entry bouncy-lark's.
- The long shadows of the parents and the stroller (`art/illustrated/long-shadows/`) are rendered from the same models and double with them; so does the wheels' rolling.

**The check:** a test that a turn through 90 degrees passes through the three in-between pictures in order and a walk at each of the sixteen headings picks its own; the hands meet the bar in every one of the sixteen (the way the eight are checked now: the builder reads how); the same run before and after puts her in the same places (no rule, speed or collision shape changes). A picture sheet of the sixteen for the pull request, and a short clip of a turn.

**What may not change:** the crowd's eight, her speed, her collision shape, and what the stroller blocks.

**What is judged:** by the player, in play: that her turn no longer jumps, and that the hands still meet the bar in every picture.

## What the player said of it

- 2026-09-05: "maybe create 8 directional sprite sheets for all assets" (PLAYTEST-30). Met on main; for her and the stroller replaced by the next.
- 2026-09-02: "when going diagonally the graphic flickers -- only change the graphic once it goes over 50 degrees or below 40 degrees and stick with the previous graphic otherwise." (the record `docs/decisions/2026-09-02-she-stops-flickering-on-the-diagonal.md`). Met on main by the hold of 5 degrees; **sixteen narrower sectors must not bring the flicker back**.
- 2026-09-12, of the pushing mother: "also the stroller needs to be closer now -- just draw it much closer so the hands actually connect" (PLAYTEST-65). Met on main; the hands meet the bar in the new eight ways too.
- 2026-09-19: "he should have a blue shirt to easily distinguish him from his wife. the style etc should match." (the record `docs/decisions/2026-09-19-M157-peregrine-may-be-the-father.md`). Met on main; it holds in every one of the sixteen.
- 2026-10-03: "the handle is shown in the south facing stroller when it should be hidden." (inbox #442 in minty-hedgehog). Met on main; look at it in the ways beside the south.
- 2026-12-20: "it kind of makes sense since now the hands actually connect precisely. how can we make it less jumpy, though? should we add more directions for the player only (not everything needs this treatment)?" (inbox #2485 in teal-ferret), and to sixteen for her alone "sgtm" (inbox #2485 in teal-ferret). Open.
- 2026-12-14: "the new parents look good" (inbox #2340 in amber-lemur), "the diagonal parent faces look good now" (inbox #2297 in tiny-lemur). Approvals: nothing of the two is made again, only seen from more sides; a chin in a new diagonal is looked at, since "only chin looks like a recessed chin in the diagonals" (inbox #2262 in sandy-heron).

**Rules of theirs that hold for it**, in the README of the entry [curly-walrus](../2026-12-23-curly-walrus/README.md): every model, whoever walks.
