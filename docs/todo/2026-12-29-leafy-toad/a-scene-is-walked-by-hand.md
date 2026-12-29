# A scene is walked by hand, or watched as its script walks it

**What the player gets:** a named scene opens in the browser as the normal game does, and they walk it themselves; with one more word it walks itself
by its file's script.

**The words it rests on:** the entry's quotes (mossy-swan; pebbly-bison).

**How it is today**, read from the code:

- The commands that serve and photograph the page refuse `--recipe` and `--recipe-mode` (`tools/game_run.py`, `NOT_YET`).
- The crate `scene-recipes` reads `--recipe-mode free` and `scripted`, and plays the script alone, without a screen (`cli.rs`).
- That crate names the root (`the-game`), which is what the page runs, so the page cannot reach it as the crates stand.
- The game in `src/` plays a scene by hand (`tools/run.sh --recipe FILE`), and that goes when `src/` is deleted.

**Proposed, not asked for**, each as the game in `src/` has it: by hand is what a scene opens as, with no word; neither way reads or writes the
save; continuing a day's summary loads the scene again, and so does trying the escape again; the release's page serves no scene.

**It covers:** `docs/SCENE_RECIPES.md`, "Running a scene", and the list of flags the commands refuse in `README.md`.

**What is judged:** the player walks a scene they know.
