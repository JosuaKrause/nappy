# The new game takes the old one's place

**Step 6 of the plan** ([plan.md](plan.md), sections 8, 11, 12 and 14).

**What the player gets:** the normal address shows the new game, and their run in progress is carried over, if that works (step 4 tries it). The old game stays at `/old/` until they let it go.

**What it is:** `/rc/` is the new game, and `/` becomes it with a release, which waits for the player's word (`tools/root-release.txt`). The old save is read once: the release of the old game at the normal address writes its save in format 1, the candidate at `/rc/` in format 7, and the new game reads format 7. So a run at today's `/rc/` goes on and one at today's normal address starts anew in the new game, as with every version that builds the cities differently. The documents land that no longer name the old game's files. Then `src/`, `tests/`, `scenes/` and the tools that need Godot are deleted in one pull request, and each recording leaves the tests once the rule it stood in for has a test of its own.

**What is still to do in the code:**

- **`SEED`** (`game/crates/the-game/src/page.rs`) gives every new run the city 4242. A player's new run draws its own.
- **The names of a trial go**, once nobody would take the switch back: `THE_NEW_GAME_HAS_TAKEN_OVER` (`game/crates/base/src/build_info.rs`), which is set, with `may_be_built()` and `Page::IS_A_TRIAL` (`game/crates/the-game/src/page.rs`), `names_begin_with()` (`game/crates/shell/src/kept.rs`) and what `tools/page-files.py` reads of it.
- **`--size-may-exceed`** of `game/crates/the-game/page/try.mjs` goes: nothing passes it.

**What is still to turn in the tools:**

- **`BAKER`** (`tools/bake-atlases.sh`) is turned from `godot` to `without-godot`. A plain call, and so every caller of the script, then bakes without Godot into `build/bake-without-godot/`, and `--check` asks about that folder. `tools/bake_atlases.gd`, the engine's half of the script, its cases in `tools/test_cli_help.sh` and `tools/test_disk_headroom.py`, and the `--without-godot` flag's reason go with Godot.
- **`tools/svg-preview.sh`** turns nothing: it draws with the baker's painter already. Its words about the old game, and the `note:` lines that name the paints Godot's reader does not read (`tools/bake-without-godot/src/bin/svg-preview/godot.rs`, its test `tools/bake-without-godot/tests/preview.rs`), go with `tools/svg_preview_render.gd`.
- **The tools that read the old play code** go: the checks of `src/` and `tests/` that `tools/lint.sh` and CI's `gates` job run (closure writers, lattice readers, tile arithmetic, ground lengths, overrides, test paths, layers, field reads, members only tests read), their lists, helpers and tests, `tools/mutation-run.py` and `tools/swap-street-picks.py`. `tools/check_doc_paths.py` and `tools/check_queue_layout.py` import `tools/check_test_paths.py`, and `tools/suites_table.py` imports `tools/layer_map.py`. What of their rules holds in `game/` is held by the compiler, the crates' manifests, `tools/lib_game_crates.py` and `tools/lib_game_members.py`. Not held there, and left to review: that one object never reads another's fields where the fields are `pub(crate)` or the two types share a module, and the ground rule.
- **`tools/dead_code.py`** is cut to its `tools` look, which reads Python and shell and stays; its other five looks read `src/`. The cut takes out its use of `tools/check_test_only_members.py` and its refusal of a root without `src/`.
- **`tools/compare-bakes.py`** goes: the two bakes are laid side by side in `docs/evidence/sandy-bunny-the-two-bakes-side-by-side-2026-12-28/`.

**What has to be there before Godot leaves:** the rest of the tools and the documents. The bake of the drawn pictures without it, the preview of an SVG, and playing and photographing the new game (`tools/game.sh serve` and `shot`) are there.

**Right after it, the pull requests that waited** ("need to update the PRs later for after the migration", inbox #2897 in calm-ibis), each brought up to date for the new game:
- #2640, touching any moving car ends the day, but at its back (speckled-wombat);
- #2781, the escape's street with its craters, barricade and collapsed house (curly-walrus);
- #2762, what shuts a whole street, as models: the fallen tree and what is left of it (curly-walrus);
- #2748, lit windows shine at dusk (round-walrus), once the player has said whether they should.

Then the entries that wait with the line `after: 2026-12-25-sandy-bunny`, by their bands.

**Done when** the player has said that the new game takes the place, both addresses show it, and nothing in the repository starts Godot.
