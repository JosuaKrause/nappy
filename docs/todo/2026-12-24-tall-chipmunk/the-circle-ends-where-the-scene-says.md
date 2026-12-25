# The circle among the park's trees ends where the scene says

**Seen** (on `main`): the recipe `scene-recipes/trailer-park-circle.json` fails its last observation. At tick 251 she is at (1404, 2742), 24 px from (1416, 2721), where 10 px is allowed. The other observations pass.

**How often:** every run, since pull request #2755.

**Replay:** `tools/scene-recipes.sh --recipe scene-recipes/trailer-park-circle.json`, on a checkout that `tools/check.sh` has imported.

**To find out:** what stands in her way now, and whether the trailer's shot still shows a circle among the trees.

**Done when:** the scene passes, and the clip cut from it has been looked at.

**Proposed, not asked for:** the scene's walk is written anew round what is there now, rather than the park being changed for it.
