# The new game takes the old one's place

**Step 6 of the plan** ([plan.md](plan.md), sections 8, 11, 12 and 14).

**What the player gets:** the normal address shows the new game, and their run in progress is carried over, if that works (step 4 tries it). The old game stays at `/old/` until they let it go.

**What it is:** `/rc/` becomes the new game, then `/` with a release. The old save is read once: the release of the old game at the normal address writes its save in format 1, the candidate at `/rc/` in format 7, and the new game reads format 7. So a run at today's `/rc/` goes on and one at today's normal address starts anew in the new game, as with every version that builds the cities differently. The documents land that no longer name the old game's files. Then `src/`, `tests/`, `scenes/` and the tools that need Godot are deleted in one pull request, and each recording leaves the tests once the rule it stood in for has a test of its own.

**What the switch turns in the code**, all of it here and nowhere else. Until it does, the new page is a trial: it counts nothing, keeps everything under names of its own and leaves the old game's save alone.

- **`THE_NEW_GAME_HAS_TAKEN_OVER`** (`game/crates/base/src/build_info.rs`) is set. It opens the counts' gate, has a page keep a run log only where a debug page's address asks for one, gives the page the released game's names in the browser in place of the trial's (`names_begin_with()`, `game/crates/shell/src/kept.rs`), so that nothing a trial kept is read, and has a page with no run of its own take up the old game's save. A run that ended does not come back out of that save: the end of a run, a restart among them, leaves a mark beside the page's own save, and the old file is asked for no more. The rules that hold the trial then fail by name and go or are turned, and `game/crates/the-game/page/kept.mjs` names the trial's save.
- **`BUILD`** (`game/crates/the-game/src/page.rs`) names the build. Its channel says which save the release candidate keeps and which of the old game's files it takes up, and shuts the counts' gate for a candidate.
- **`run_config()`** (`game/crates/the-game/src/words.rs`) reads every address as a debug build's, which takes every flag and never counts. The released page takes the flags the old one takes.
- **`?at=` and `?tile=`** put her down at any place of the city, in the player's real run too, which is saved and counted. `Play::begin` (`game/crates/the-game/src/play.rs`) reads them past `run_config()`, through `words::place()`. The released page takes neither.
- **`SEED`** (`game/crates/the-game/src/page.rs`) gives every new run the city 4242. A player's new run draws its own.
- **A page left open is told only of another page of the new game.** `lookForANewerPage` (`game/crates/shell/page/index.html`) asks for its own address and looks for the element `names`, which the old game's page and the page that forwards `/rc/` to the root do not have. So after a going back, or a failed build of `main`, an open page of the new game says nothing. An answer that is fine and has no `names` should count as another page.
- **The counter's script** is not loaded by `game/crates/shell/page/index.html`. Without it every name waits and none is sent. It belongs on the release's page and not on the candidate's, where not even the visit is counted.
- **The line under the picture** in the same `index.html` calls the page a first look at the new game, and it holds the links "Save the figures" and "Save the log". None of it stands on the old game's page.
- **The tests' name for the save**: `SAVE` in `game/crates/the-game/src/page/tests/sittings.rs` and in `game/crates/the-game/page/kept.mjs` is the trial's. With the switch turned it is the released game's.

**What the switch turns at GitHub**, with the code above:

- **A fault of the new page holds `main`.** While the old game is the one played, a failing `page` job fails a pull request and only warns on a push to `main` (the job `test` in `.github/workflows/ci.yml`). From the switch on that page is the game, and a release tag asks only for `test`: a failing `page` fails `test` on a push to `main` too. The deploy publishes a push that only moves the root even so (`.claude/skills/committing/references/releasing.md`).
- **The job `browser` of `ci.yml` goes**, with its place in `test`, since the action it runs builds the new game's page, which `page` builds already; `tools/ci-local.sh`'s part of that name goes with it.

**What the switch turns in the tools:**

- **`BAKER`** (`tools/bake-atlases.sh`) is turned from `godot` to `without-godot`. A plain call, and so every caller of the script, then bakes without Godot into `build/bake-without-godot/`, and `--check` asks about that folder. `tools/bake_atlases.gd`, the engine's half of the script, its cases in `tools/test_cli_help.sh` and `tools/test_disk_headroom.py`, and the `--without-godot` flag's reason go with Godot.
- **`tools/svg-preview.sh`** turns nothing: it draws with the baker's painter already. Its words about the old game, and the `note:` lines that name the paints Godot's reader does not read (`tools/bake-without-godot/src/bin/svg-preview/godot.rs`, its test `tools/bake-without-godot/tests/preview.rs`), go with `tools/svg_preview_render.gd`.
- **`tools/compare-bakes.py`** goes: the two bakes are laid side by side in `docs/evidence/sandy-bunny-the-two-bakes-side-by-side-2026-12-28/`.

**What has to be there before Godot leaves:** the rest of the tools and the documents. The bake of the drawn pictures without it and the preview of an SVG are there.

**Right after it, the pull requests that waited** ("need to update the PRs later for after the migration", inbox #2897 in calm-ibis), each brought up to date for the new game:
- #2640, touching any moving car ends the day, but at its back (speckled-wombat);
- #2781, the escape's street with its craters, barricade and collapsed house (curly-walrus);
- #2762, what shuts a whole street, as models: the fallen tree and what is left of it (curly-walrus);
- #2748, lit windows shine at dusk (round-walrus), once the player has said whether they should.

Then the entries that wait with the line `after: 2026-12-25-sandy-bunny`, by their bands.

**Done when** the player has said that the new game takes the place, both addresses show it, and nothing in the repository starts Godot.
