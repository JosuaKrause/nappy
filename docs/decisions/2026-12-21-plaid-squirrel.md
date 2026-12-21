# plaid-squirrel — The atlas bake imports when its class cache is stale · 2026-12-21

plaid-squirrel's one item, pull request #2513. Found by the orchestrating session; the player asked for nothing here. `tools/bake-atlases.sh` ran Godot's import pass only when the class cache was missing, so a cache built before a `class_name` was added let the bake fail partway and leave pages out.

**The cause**, reproduced with a cache built without `src/tile_grid.gd`: a script that fails to parse makes one group's bake end in a runtime script error with no failure recorded. The group loop stops there, Godot still exits 0, and the manifest names 8 of the 12 pages. The other four were then reported as "pages no group names", and on a checkout that held no older pages the short manifest passed the staleness check, so pages were missing in silence.

**Built:**
- The import pass runs first, with one line saying so, when the cache lacks a class some script declares. The question is `godot_missing_classes` in `tools/lib_godot_import.sh`, moved out of `tools/run.sh`, and both ask it.
- When no pass ran and the bake fails with a script error, it runs the pass and bakes once more. That covers a class script that moved, which its name does not show.
- A group with no page in the manifest counts as stale, so a bake that stopped partway fails.

**Decided:** the cache is compared by class names and not by file times, which the item had asked for. Every edit to a script with a `class_name` is newer than the cache, so each would start a pass, and a file that arrives with an older time would be missed.

**Checked** with Godot on a stale cache, a current one, none, and a moved script: 12 pages each time, the same to the byte as a bake from no cache. `tools/test_cli_help.sh` holds five cases with a stand-in for Godot.

**Left as it is:** `tools/bake_atlases.gd` run by hand still exits 0 when a group's bake dies of a script error; the wrapper catches it. A change to that file makes every checkout bake again.
