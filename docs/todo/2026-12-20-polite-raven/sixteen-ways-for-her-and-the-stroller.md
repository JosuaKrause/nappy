# Sixteen ways for her and the stroller

**What it is:** the mother, the father and the stroller are rendered in sixteen ways, and her facing is quantised to sixteen sectors, 22.5 degrees wide, in place of eight.

**Where:**
- The render, by the tool the entry fluffy-marten builds: the mother, the father and the stroller, standing, a walk of 32 pictures and a run of eight, now in sixteen headings, none mirrored. The new eight are those between the old ones; the old eight are not re-rendered unless a family's record says the render differs (then they are, so the sixteen are one set).
- `EightDirection` (`src/visuals/eight_direction.gd`, `SECTOR_DEGREES` 22.5 and `HYSTERESIS_DEGREES` 5) is the crowd's and the cars' and stays eight. The sixteen are a class of their own beside it (designing-classes: a thing that varies is a class, not a flag) taking the same hold, in proportion: a 5-degree hold in a 45-degree sector is about 11 percent, in a 22.5-degree one about 22 percent; the builder says what hold the sixteen use and why, so a float tremble cannot flicker the picture.
- `PushingFigure` and `Stroller` (`src/player/stroller.gd`, `FACING_TURN_SPEED` and the picture chosen from her facing): the picture and the stroller's place change together in one tick, as now, and the stroller stands where the view drawn has it, one place for each of the sixteen.
- The `mother` and `father` groups of `assets/atlases/membership.json` and the `stroller` group (resident): the pages grow, for the playing parent only, by about the size of the pushing pictures again (measure with `tools/bake-atlases.sh` and read the sheet sizes: with the walk in 32 pictures, sixteen ways comes to about 4 MB in memory and 1.1 MB on disk for each parent, an estimate from doubling the eight ways' sheets). The carrying pictures (`art/rig/<parent>_carrying_*`, drawn, in the escape) are not in this item: they are the entry bouncy-lark's.
- The long shadows of the parents and the stroller (`art/illustrated/long-shadows/`) are rendered from the same models and double with them; so does the wheels' rolling.

**The check:** a test that a turn through 90 degrees passes through the three in-between pictures in order and a walk at each of the sixteen headings picks its own; the hands meet the bar in every one of the sixteen (the way the eight are checked now: the builder reads how); the same run before and after puts her in the same places (no rule, speed or collision shape changes). A picture sheet of the sixteen for the pull request, and a short clip of a turn.

**What may not change:** the crowd's eight, her speed, her collision shape, and what the stroller blocks.

**What is judged:** by the player, in play: that her turn no longer jumps, and that the hands still meet the bar in every picture.

## What the player said of it

- 2026-12-20: "it kind of makes sense since now the hands actually connect precisely. how can we make it less jumpy, though? should we add more directions for the player only (not everything needs this treatment)?" (inbox #2485 in teal-ferret), and to sixteen for her alone "sgtm" (inbox #2485 in teal-ferret). Open.
- 2026-12-14: "the new parents look good" (inbox #2340 in amber-lemur), "the diagonal parent faces look good now" (inbox #2297 in tiny-lemur). Approvals: nothing of the two is made again, only seen from more sides; a chin in a new diagonal is looked at, since "only chin looks like a recessed chin in the diagonals" (inbox #2262 in sandy-heron).

**Rules of theirs that hold for it:**

- Of whoever walks, 32 pictures a walk: "it doesn't work without 32. with 8 it just doesn't look good" (inbox #2552 in fluffy-koala).
- Of every model: "in the end nothing in the game should be flat -- everything should have a blender model for it" (inbox #2736 in amber-marten); "but yeah don't skimp on models we don't need to worry about complexity of the model since it's rendered anyway" (inbox #2277 in sandy-heron). It goes in once it is built, reviewed and green, with no yes waited for (inbox #2785 in velvet-sparrow), and is shown beside new models alone: "why do you keep adding small things?" (inbox #2752 in calm-gecko).
