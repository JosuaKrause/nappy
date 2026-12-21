# The sheets are split by what a day can use

**What it is:** a day's boot holds only the sheets that day can draw from. A day with the stroller does not hold the carrying pictures and a day carrying the baby does not hold the pushing ones; the events sheet is split by the days its rows can appear on; and a report lists every sheet held at boot against what each day can use, so a sheet no day needs is found by reading it and not by memory. The sheets are chosen at daybreak and not changed during the day.

**Where:**
- `assets/atlases/membership.json` (the groups and each group's `lifetime` text), `tools/bake_atlases.gd` and `tools/bake-atlases.sh` (the bake: which members land on which page, the region table `assets/atlases/baked/regions.json`), `src/visuals/atlas_library.gd` (`hold_for_the_process()`, `stop_holding()`, `acquire()`, `release()`: the library already counts references and has loading moments).
- `src/main.gd` `_hold_every_page_a_day_draws()` and `RESIDENT_GROUPS`, `NO_FURTHER_GROUPS`, `ESCAPE_ONLY_GROUPS`: what a boot holds, now the same for every day but for the escape and the parent. The kind of day (the stroller days, and the escape, where `Main` calls `use_carrying_rig()`) and the day number are what the new choice reads, through the run's own header as the parent's choice is read now; a held restart rerolls the parent and reloads into the same process, which `stop_holding()` of the other parent already handles and a day's other sheets will too.
- `src/player/stroller.gd` (`parent_atlas()`, `_parent_atlas`, `acquire` and `release` of the parent's group) for the pushing pictures; the carrying pictures' consumer (the escape's carrying mother and father, and the escape; the builder finds the readers of `art/rig/<parent>_carrying_*`).
- `src/events/**` for the events sheet: the rows of `EventCatalogue` and the days their `max_per_day` and gates allow (**events** skill), and every reader of an events region (the badge in `src/ui/danger_edge.gd`, `EventInstance`, the warning board).

**The check:** a test that the sheets held at a day's boot are those the day can use and nothing a day can draw from is missing (a day that can place a row whose picture is not held is a failed draw, and the test drives every row of the catalogue for the day it can appear on); the run log's line of pages held at boot lists the names, and the memory a day holds, before and after, is measured in the pull request (the page sizes are in the bake manifest).

**What may not change:** that nothing starts loading in the frame that needs it (the library's rule, `claim_the_loading_moments()` and `close_loading_window()`: an acquire that has to read from disk raises an engine error the test gate is red for), the pictures themselves, and that the pages are held before the first frame the player sees. No sheet is built or replaced during a day.

**The report the builder owes:** the list of every sheet held at boot, what each day can use of it, and every case besides the two the player named (the other parent, the carrying versus the pushing pictures) where a sheet is held that a day cannot draw from; and the measured memory saved per day.

**What is judged:** by the player, that nothing a day draws is missing and that a boot of a day holds less than today.
