# The trailer's city scene fits its time limit

**Seen:** the recipe `scene-recipes/trailer-city.json` takes 120 to 235 seconds on a loaded machine, and `tools/scene-recipes.sh` ends a scene after 90, so the scene fails with nothing wrong in it.

**What it takes:** the scene runs in less time, or a recipe that is known to be long is given more.

**What is judged:** all saved scenes pass on a loaded machine, and a scene that never ends is still ended.
