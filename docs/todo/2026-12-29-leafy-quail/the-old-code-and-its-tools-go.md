# The old code and its tools go

**What the player gets:** nothing to open. The old game stays at `/old/`, built from its tag, until they let it go.

**What it is:** `src/`, `tests/`, `scenes/` and the tools that need Godot are deleted in one pull request, and each recording leaves the tests once the rule it stood in for has a test of its own. The skills about how to work here and `CLAUDE.md` turn to the new game alone with it: draft pull request #3074 has them ready.

**What stays:** `game/parts-of-the-old-game.tsv` and `game/suites.tsv`, though `tools/game_contracts.py`, which reads the first, goes: `docs/TODO.md` sends
whoever builds an older entry to them.

**What is still to do in the code:**

- **The names of a trial go:** `THE_NEW_GAME_HAS_TAKEN_OVER` (`game/crates/base/src/build_info.rs`), which is set, with `may_be_built()` and `Page::IS_A_TRIAL` (`game/crates/the-game/src/page.rs`), `names_begin_with()` (`game/crates/shell/src/kept.rs`) and what `tools/page-files.py` reads of it.
- **`--size-may-exceed`** of `game/crates/the-game/page/try.mjs` goes: nothing passes it.

**What is still to turn in the tools:**

- **`BAKER`** (`tools/bake-atlases.sh`) is turned from `godot` to `without-godot`. A plain call, and so every caller of the script, then bakes without Godot into `build/bake-without-godot/`, and `--check` asks about that folder. `tools/bake_atlases.gd`, the engine's half of the script, its cases in `tools/test_cli_help.sh` and `tools/test_disk_headroom.py`, and the `--without-godot` flag's reason go with Godot.
- **`tools/svg-preview.sh`** turns nothing: it draws with the baker's painter already. Its words about the old game, and the `note:` lines that name the paints Godot's reader does not read (`tools/bake-without-godot/src/bin/svg-preview/godot.rs`, its test `tools/bake-without-godot/tests/preview.rs`), go with `tools/svg_preview_render.gd`.
- **The tools that read the old play code** go: the checks of `src/` and `tests/` that `tools/lint.sh` and CI's `gates` job run (closure writers, lattice readers, tile arithmetic, ground lengths, overrides, test paths, layers, field reads, members only tests read), their lists, helpers and tests, `tools/mutation-run.py` and `tools/swap-street-picks.py`. `tools/check_doc_paths.py` and `tools/check_queue_layout.py` import `tools/check_test_paths.py`, and `tools/suites_table.py` imports `tools/layer_map.py`. What of their rules holds in `game/` is held by the compiler, the crates' manifests, `tools/lib_game_crates.py` and `tools/lib_game_members.py`. Not held there, and left to review: that one object never reads another's fields where the fields are `pub(crate)` or the two types share a module, and the ground rule.
- **`tools/dead_code.py`** is cut to its `tools` look, which reads Python and shell and stays; its other five looks read `src/`. The cut takes out its use of `tools/check_test_only_members.py` and its refusal of a root without `src/`.
- **`tools/compare-bakes.py`** goes: the two bakes are laid side by side in `docs/evidence/sandy-bunny-the-two-bakes-side-by-side-2026-12-28/`.

**What the new game has no tool for yet:** the recording of a run and of the trailer (minty-moose). The old one's stay in the tag `last-godot`. The bake of the drawn pictures without it, the preview of an SVG, and playing and photographing the new game (`tools/game.sh serve`, `shot` and `burst`) are there.

**What still names the closed entry's folder** is set right with it: the comment of `BAKER` in `tools/bake-atlases.sh`, and the second line of `game/recordings/moments.tsv`, which names the plan
(it is [plan.md](plan.md) now).

**The entries that wait for this one** (`tools/queue.sh` prints them with `after 2026-12-29-leafy-quail`) are gone through in the same pull request: each is closed with its record, or
rewritten for the new game where that has the same.

**Comments that are wrong and go with the code:** those of `src/player/camera_tick_place.gd`, `tests/test_camera_tick_place.gd` and `tests/test_camera_view_gap.gd` say that the day's events run before her in a tick. They run after her.

**Done when** nothing in the repository starts Godot.
