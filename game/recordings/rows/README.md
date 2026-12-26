# What the old game answers about `rows`

Each script asks the old game (Godot, without a window) and writes its answers beside the tests of `rows`, which give the
same. A script is run from the repository's root, after the project has been imported, with `GODOT` naming Godot
(`godot` by default).

- `days.sh`: the days' specs, the run's settings and dev flags, the tutorial's lessons, the resistance's steps and the
  texts, into `game/crates/rows/tests/old_game_days/`, read by `tests/old_game_days.rs` and by `dev_flags`' word
  readers.
