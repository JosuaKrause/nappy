# Sixteen ways for her and the stroller

**What it is:** the mother, the father and the stroller are rendered in sixteen ways, and her facing is quantised to sixteen sectors, 22.5 degrees wide, in place of eight.

**Where:**
- The render, by the tool the entry fluffy-marten builds: the mother, the father and the stroller, standing, a walk of eight pictures and a run of eight, now in sixteen headings, none mirrored. The new eight are those between the old ones; the old eight are not re-rendered unless a family's record says the render differs (then they are, so the sixteen are one set).
- `EightDirection` (`src/visuals/eight_direction.gd`, `SECTOR_DEGREES` 22.5 and `HYSTERESIS_DEGREES` 5) is the crowd's and the cars' and stays eight. The sixteen are a class of their own beside it (designing-classes: a thing that varies is a class, not a flag) taking the same hold, in proportion: a 5-degree hold in a 45-degree sector is about 11 percent, in a 22.5-degree one about 22 percent; the builder says what hold the sixteen use and why, so a float tremble cannot flicker the picture.
- `PushingFigure` and `Stroller` (`src/player/stroller.gd`, `FACING_TURN_SPEED` and the picture chosen from her facing): the picture and the stroller's place change together in one tick, as now, and the stroller stands where the view drawn has it, one place for each of the sixteen.
- The `mother` and `father` groups of `assets/atlases/membership.json` and the `stroller` group (resident): the pages grow, for the playing parent only, by about the size of the pushing pictures again (measure with `tools/bake-atlases.sh` and read the sheet sizes; at main 01e6d124f the parents' sheets are about 1 MB each and sixteen ways adds about 1 MB for the playing parent). **The carrying pictures get sixteen ways too (the filer's reading, open to the player's overturn):** the player asked for more directions "for the player only (not everything needs this treatment)", and she carrying the baby in the escape (`art/rig/<parent>_carrying_*`, where `Main` calls `use_carrying_rig()`) is the player too and jumps the same way. They are rendered and installed with the rest.
- The long shadows of the parents and the stroller (`art/illustrated/long-shadows/`) are rendered from the same models and double with them; so does the wheels' rolling.

**The check:** a test that a turn through 90 degrees passes through the three in-between pictures in order and a walk at each of the sixteen headings picks its own; the hands meet the bar in every one of the sixteen (the way the eight are checked now: the builder reads how); the same run before and after puts her in the same places (no rule, speed or collision shape changes). A picture sheet of the sixteen for the pull request, and a short clip of a turn.

**What may not change:** the crowd's eight, her speed, her collision shape, and what the stroller blocks.

**What is judged:** by the player, in play: that her turn no longer jumps, and that the hands still meet the bar in every picture.
