# What the old game answers

The scripts that ask the old game, so that the new one can be held to it. They run in Godot, on the old game's own
classes, and change nothing of it.

- **`base/`** asks the functions the crate `base` answers for. `base/ask.sh --help` says how it is run. Its small set of
  answers stands in `crates/base/tests/old_game/answers/` and is part of that crate's tests; a large one goes to a folder
  outside the repository, and `base/large.sha256` holds its checksums.
- **`facts/places.gd`** asks what `facts` answers for ground a body shuts and for a picture's box beside a vehicle's,
  with the inputs of `base/asking.gd`. It is run from the repository's root as
  `godot --headless --path . --script res://game/recordings/facts/ask.gd -- places <file> <cases>`. The small set, of 40
  cases, is `crates/facts/tests/old_game/answers/places.answers`; the tests read another folder's with
  `OLD_GAME_ANSWERS` set to it. `facts/large.sha256` is the checksum of the answers to 20000 cases.
- **`facts/cities.gd`** makes cities, writes each as `city-<seed>.json` in the form of `facts` (`CITY_FORM`), which
  `CityMap::of_a_file()` reads for any proof that begins with a made city, and asks what the game asks of a city's map.
  It is run from the repository's root as
  `godot --headless --path . --script res://game/recordings/facts/cities.gd -- <folder> <first seed> <seeds> <cases>`;
  the folder has to be there. The small set, seed 4242 with 40 cases, stands beside the other answers of `facts`; the
  tests (`crates/facts/tests/the_city/`) read another folder's with `OLD_GAME_ANSWERS`. `facts/large-cities.sha256`
  holds the checksums of seeds 1 to 24 with 5000 cases.

- **`dawn/record.sh`** (with `record.gd`, `played_run.gd`, `dawn_file.gd` and `row_form.gd`) makes runs in the old game
  as `main` makes them and writes what each dawn gives, a file a result, in the forms of `facts/src/record/`:
  `<result>-<seed>.json` for the city and `<result>-<seed>-<day>.json` for the rest, the city by `facts/city_file.gd`.
  `dawn/record.sh --help` says how it is run. Each set is recorded twice and kept only where both are the same bytes.
  The small set is `crates/facts/tests/old_game_dawn/answers/`, three days of each of two seeds, one of them on streets
  of other sizes; the tests read another folder's with `DAWN_ANSWERS`. The large set is the cities of the 200 seeds of
  `tests/test_generator.gd` and all fourteen days of 20 runs, 14 on seeds of those and 6 on other sizes, outside the
  repository, with its checksums in `dawn/large.sha256`; `came.list` in it counts what its days hold. Both recordings of the large set
  took 101 minutes where several Godot runs shared the machine, those of the small set 12.

**What the files of `dawn/` hold that their names do not say:**

- `cities.list` gives each seed's sizes, as the settings a run is started with.
- `run` is the run before the day starts: before the calendar's photograph of the dawn and before the blocks' arcs are
  stepped to the day.
- `lesson-walk` is there for the days that have one and for no other.
- `today-painted` is the ground as `repaint()` leaves it: it still holds the day before's held streets, soft seals and
  tree pits, which the repaint clears none of; `today-closed` still holds its soft seals.
- A run is a day won after the other: she touches the resistance's steps on every day, on every other day or never,
  settles on calm ground and goes home. Nothing ticks, and every event of a day is put in the world at its start, which
  is where a mark on the city is left.

**A question is written twice**, in GDScript here and in Rust in `crates/base/tests/old_game/`, under one name. Both
sides draw the same inputs from that name, so only answers are kept. When a question changes, the small set is asked
again and never edited.

**An input is drawn in a line of its own where a call hangs on another call.** A script works out what a call is handed
before what it is called on: in `i.rect().grow(i.number())` the number is drawn first.

**What goes through a sine or its siblings** is compared only in a build with `old-game-angles`, on the machine that
answered: another machine's library may give another last digit.

- **`facts/ask_plans.gd`** asks what a plan of an event answers, with the ground of its body and the rules of placing, for
  plans put down over generated cities (it loads `plans.gd`). The pictures are baked first (`tools/bake-atlases.sh`), then
  `godot --headless --path . --script res://game/recordings/facts/ask_plans.gd -- <file> <cities> <plans in each>`. The
  small set is two cities of 30 plans, `crates/facts/tests/old_game_plans/answers.txt`; the large one is 20 of 1,500, whose
  checksum is `facts/plans.sha256`, and `PLAN_ANSWERS=<file>` hands it to the test `old_game_plans`. The plans are drawn by
  the script and are not those of a dawn.
