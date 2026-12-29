# The new game takes the old one's place

**Step 6 of the plan** ([plan.md](plan.md), sections 8, 11, 12 and 14).

**What the player gets:** the normal address shows the new game, and their run in progress is carried over, if that works (step 4 tries it). The old game stays at `/old/` until they let it go.

**What it is:** `/rc/` becomes the new game, then `/` with a release. The old save is read once: the release of the old game at the normal address writes its save in format 1, the candidate at `/rc/` in format 7, and the new game reads format 7. So a run at today's `/rc/` goes on and one at today's normal address starts anew in the new game, as with every version that builds the cities differently. The documents land that no longer name the old game's files. Then `src/`, `tests/`, `scenes/` and the tools that need Godot are deleted in one pull request, and each recording leaves the tests once the rule it stood in for has a test of its own.

**What the switch turns in the code**, all of it here and nowhere else. Until it does, the new page is a trial: it counts nothing and keeps everything under names of its own.

- **`THE_NEW_GAME_HAS_TAKEN_OVER`** (`game/crates/base/src/build_info.rs`) is set. It opens the counts' gate, has a page keep a run log only where a debug page's address asks for one, gives the page the released game's names in the browser in place of the trial's (`names_begin_with()`, `game/crates/shell/src/kept.rs`), so that nothing a trial kept is read. **It is set with or before the first build of a published page** (`NAPPY_CHANNEL` `release` or `rc`, the deploy's `/rc/` included): until it is, such a build does not compile (`may_be_built()`, `game/crates/the-game/src/page.rs`), since a run it took over from the old game would be kept under the trial's names, which the switched page never reads. The rules that hold the trial then fail by name and go or are turned. It also has `tools/page-files.py` put the visit counter's script into a page built as the release (`NAPPY_CHANNEL=release`), and has a published page, the release's or the candidate's, read its address as a release build reads it (`run_config_of_the_page()`, `game/crates/the-game/src/words.rs`): it takes the flags the old one takes and may count, and neither `?at=` nor `?tile=`, where a page built with no channel stays a developer's.
- **`SEED`** (`game/crates/the-game/src/page.rs`) gives every new run the city 4242. A player's new run draws its own.
- **A page left open is told only of another page of the new game.** `lookForANewerPage` (`game/crates/shell/page/index.html`) asks for its own address and looks for the element `names`, which the old game's page and the page that forwards `/rc/` to the root do not have. So after a going back, or a failed build of `main`, an open page of the new game says nothing. An answer that is fine and has no `names` should count as another page.
- **The tests' name for the save**: `SAVE` in `game/crates/the-game/src/page/tests/sittings.rs` is the trial's. With the switch turned it is the released game's.
- **A run saved in the old game is turned on by the channel, not by the constant**: a page built as `release` or `rc` looks for the old game's save of its own address (`save.json`, `save-rc.json`) while it has none of its own, and goes on with it; a page built with no channel, as `/rc/next/` is, never looks. A run at `/rc/` goes on. One at the front address, saved by v0.29.2 in the format 1, begins anew, since the new game does not build its city. One run of the old game goes on in each, the one that is there when the page first looks: a mark beside the page's save holds its seed, and says `none` once it has ended or was thrown away here, so that it does not come back out of the old file, which nothing here writes (`game/crates/saves-and-counts/src/keeper.rs`).

**What the switch turns at GitHub**, with the code above:

- **A fault of the new page holds `main`.** While the old game is the one played, a failing `page` job fails a pull request and only warns on a push to `main` (the job `test` in `.github/workflows/ci.yml`). From the switch on that page is the game, and a release tag asks only for `test`: a failing `page` fails `test` on a push to `main` too. The deploy publishes a push that only moves the root even so (`.claude/skills/committing/references/releasing.md`).
- **The job `browser` of `ci.yml` goes**, with its place in `test`, since the action it runs builds the new game's page, which `page` builds already; `tools/ci-local.sh`'s part of that name goes with it.

**What the switch turns in the tools:**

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
