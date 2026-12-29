# A still of a scene, at the time its file sets

**What the player gets:** one command that keeps a picture of a named scene at the moment its file names, with everything in it already moving.

**The words it rests on:** the entry's quotes (gentle-marten).

**How it is today**, read from the code: a scene's file has the moment (`playback.capture_at`, 0.5 s by default) and the new game checks it;
`tools/game.sh shot` refuses `--recipe`, so it takes no picture of a scene.

**Proposed, not asked for:** `tools/game.sh shot OUT.webp --recipe FILE` takes it at that moment, by the scene's script. A manifest of what stood
in the scene, which `tools/scene-recipes.sh` writes, is not asked for and not part of this.

**It covers:** `docs/SCENE_RECIPES.md`, "Running a scene".

**What is judged:** the stills of the trailer's scenes, by the player.
