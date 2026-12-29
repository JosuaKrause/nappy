# leafy-quail — The old game's code is out of main · 2026-12-29

**The player's words:** "also let's start removing the old version. we have proven that both are equivalent. everything else is now just regular bug reports / tasks to do" (inbox #3109 in breezy-llama).

`src/`, `tests/`, `scenes/`, `project.godot`, the export presets, the engine's patch and shaders, the tools that started Godot or read the old code, and the jobs
`game`, `plan`, `shards` and `costs` at GitHub are gone from `main` (#3118). **Which commit holds which game** is a table in `docs/ARCHITECTURE.md`, as the player asked: "keep track of which commits have the old / main version if not already done" (said on 2026-12-29, in no playtest).

## What stays

- **`/old/` and the front address**, each built from its tag, with that tag's own scripts; no step of either reads a file of `main` that this changed.
- **What the old game answered**, under `game/recordings/` and beside the crates' tests: it is what holds the new game to what it does.
- `game/parts-of-the-old-game.tsv` and `game/suites.tsv`, since `docs/TODO.md` sends whoever builds an older entry to them.
- `tools/trailer/` and `scene-recipes/`, for the recording of the new game (minty-moose).

## What is lost

- **A comparison with the old game, or a new recording of it, needs a checkout of the commit before this one**: most of the recorders were written after the tag
  `last-godot` and are not in it. `game/recordings/README.md` has the two commands. The tables of the moments (`game/recordings/moments/`) stay as they were counted.
- **No recording of a run and no trailer** until minty-moose. The entry had them come first; the player's later word went before it.
- `tools/scene-draft.sh`, `tools/split-scenes.py` and `tools/telemetry.sh`, which have nothing in their place.
- **A start beside a thing (`--spawn`) or in a staged scene (`--recipe`)**: 32 of the review items ask for one. The page has neither (leafy-toad has the scenes), and `docs/REVIEW.md` says so. The other items that began with `tools/run.sh` give the page's
  address, or `tools/game.sh serve` where a published page does not take what they ask.
- **Checks of the code that nothing holds now, left to review:** that one object never reads another's fields where both are `pub(crate)` or stand in one module, and the ground rule. The rest is held by the
  compiler, the crates' manifests, `tools/lib_game_crates.py` and `tools/lib_game_members.py`.

## What the tests at GitHub take

A push to `main` took 25 minutes from the first job to the last test and about 5 hours of machine time (99ceb6818). Reckoned from the jobs that stay it is about 20 minutes, set by the
check of the game in Rust, and about 55 minutes of machine time.

**Rejected:** taking a file of the recorders into a crate to keep it running, since each needs the old game's classes; and rewriting the closed records and playtests that name old
files, which say what was true then.

What is left of the entry: the rules' words, the entries about the old game's own tools, the pull requests that waited, and a test that notices when events stand elsewhere.
