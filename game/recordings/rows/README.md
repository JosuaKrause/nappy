# What the old game answers for the crate `rows`

- `kits_body.gd` (run by `kits.gd`) writes the city's kits, every value and answer: with the baked atlases there
  (`tools/bake-atlases.sh`), `godot --headless --path . -s res://game/recordings/rows/kits.gd -- --no-save` from the
  repository's root. It writes `kits.sums`, checked in, and `kits.txt`, not checked in, which the test
  `city_kit/tests/recorded.rs` compares line by line where it is there. A number is written as its own bits, the
  bytes of a `float` in hex and four bytes for each part of a place.
- `asking.gd` (run by `days.gd`, run by `days.sh`) writes the days' specs, the run's settings and dev flags, the
  tutorial's lessons, the resistance's steps and the texts: `game/recordings/rows/days.sh`, after the project has been
  imported (`GODOT` names Godot). It writes `tests/old_game_days/answers.txt`, checked in, which
  `tests/old_game_days.rs` and `dev_flags`' word readers compare line by line.
