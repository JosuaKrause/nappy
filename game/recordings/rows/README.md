# What the old game answered for the crate `rows`

The scripts that asked left with the old game ([../README.md](../README.md)). What they wrote:

- `kits_body.gd` asked for the city's kits, every value and answer. Its answers were `kits.txt`, too large to be checked in,
  which the test `city_kit/tests/recorded.rs` compares line by line where it is there, and `kits.sums`, checked in.
  A number is written as its own bits, the bytes of a `float` in hex and four bytes for each part of a place.
- `street.gd` asked for every value and answer of what stands and burns in the street, numbers as their bits:
  `tests/street_answers.txt` of the crate, which `tests/old_game_street/` compares.
- `days.gd` asked for the days' specs, the run's settings and dev flags, the tutorial's lessons, the resistance's steps and
  the texts: `tests/old_game_days/answers.txt`, which `tests/old_game_days.rs` and `dev_flags`' word readers compare
  line by line.
- `event_rows.gd` asked every row of the catalogue, and every row made out of one, all its parts' questions, and what
  stands beside the rows, the pictures' names and boxes, the density, the stances: `tests/event_rows/answers/` of the
  crate, which `tests/event_rows` compares, and `figure_boxes.json` here. A number that is not whole is written as the
  hex digits of its 64 bits.

**One script is here and in use:**

- `picture_sizes.py` writes `data/picture_sizes.json` of the crate, how big every picture is, and the outlines of
  what stands on a roof. **When a picture was added, taken away or changed**, run
  `python3 game/recordings/rows/picture_sizes.py`, which bakes the sheets itself (`tools/bake-atlases.sh`) and reads
  them. `--check` says whether the file is what it would write, and names the pictures where it is not. The boxes of a
  figure rendered from a model come from `figure_boxes.json` here: the crate `picture-tables` works them out from the
  way he walks (`figure_boxes()`), and its test (`src/figures/tests.rs`) fails with both where the file has others,
  so that the new ones are copied from what it says.
