# What the old game answers for the crate `rows`

- `kits_body.gd` (run by `kits.gd`) writes the city's kits, every value and answer: with the baked atlases there
  (`tools/bake-atlases.sh`), `godot --headless --path . -s res://game/recordings/rows/kits.gd -- --no-save` from the
  repository's root. It writes `kits.sums`, checked in, and `kits.txt`, not checked in, which the test
  `city_kit/tests/recorded.rs` compares line by line where it is there. A number is written as its own bits, the
  bytes of a `float` in hex and four bytes for each part of a place.
- `street.sh` (which runs `street.gd` and `street_asking.gd`) writes every value and answer of what stands and burns in
  the street, numbers as their bits: `game/recordings/rows/street.sh` from the repository's root, on a checkout whose
  project is imported. It writes `tests/street_answers.txt` of the crate, checked in, which `tests/old_game_street/`
  compares.
- `asking.gd` (run by `days.gd`, run by `days.sh`) writes the days' specs, the run's settings and dev flags, the
  tutorial's lessons, the resistance's steps and the texts: `game/recordings/rows/days.sh`, after the project has been
  imported (`GODOT` names Godot). It writes `tests/old_game_days/answers.txt`, checked in, which
  `tests/old_game_days.rs` and `dev_flags`' word readers compare line by line.
- `event_rows.gd` (run by `ask.gd`, run by `ask.sh`) asks every row of the catalogue, and every row made out of one, all
  its parts' questions, and what stands beside the rows: the pictures' names and boxes, the density, the stances. With
  the sheets baked and the project imported, `game/recordings/rows/ask.sh event_rows`. It writes
  `tests/event_rows/answers/` of the crate, checked in, which `tests/event_rows` compares, and `figure_boxes.json`
  here. A number that is not whole is written as the hex digits of its 64 bits.
- `picture_sizes.py` writes `data/picture_sizes.json` of the crate, how big every picture is, and the outlines of
  what stands on a roof. **When a picture was added, taken away or changed**: where it is one of a figure rendered
  from a model, run `ask.sh event_rows` for its boxes; then `python3 game/recordings/rows/picture_sizes.py`, which
  bakes the new game's sheets itself (`tools/bake-atlases.sh --without-godot`) and reads them. `--check` says whether
  the file is what it would write, and names the pictures where it is not.
