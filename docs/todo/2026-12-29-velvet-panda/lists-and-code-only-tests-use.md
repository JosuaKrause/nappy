# Lists, and code only tests use

- **What only tests call** is used by the game or taken out: `EventDef::validate()` (`rows`), `everything_at()` (`ports`), `room_around()` (`facts`), `tuning::calm_areas_needed()` (`base`) and `CrowdLanes::arterial_index()` (`facts`), named by the review of #3037. The first needs a choice: the old game checked its events for fairness as it started, the new one leaves that to its tests.
- **The group `[meeting]` of `tools/game_test_only_members.txt`** was made for the pull requests open beside the list. Once those have landed, each line goes, or moves to the group above it where only tests name the item still; then the group goes (review of #3063).
- **`MEETING` in `tools/lib_game_crates.py`** lets go of the files it names, `the-game/src/escape.rs` and `rigs/src/cost_table.rs`, which are there; and the row of `game/README.md` on who may make a street lattice names the cost table (review of #3061).
- **The row of `test_masts.gd` in `game/suites.tsv`** names the root's test of where the masts stand (review of #3068).
- **The old game's two sweeps of the picture sheets** (`tests/test_atlas_leaf_consumers.gd`, `tests/test_atlas_loading.gd`) pass over the page `street_signs` whole, since only the new game draws from it. A picture of the old game's moved onto that page would be missed (review of #3094). They go with the old game's code; whoever moves a picture there before that looks.
- **`pyproject.toml`** counts thirteen scripts that run on Python 3.9 and lists them; `tools/game_run.py` is a fourteenth (review of #3064).
