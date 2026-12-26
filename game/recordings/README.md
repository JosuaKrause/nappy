# What the old game answers

The scripts that ask the old game, so that the new one can be held to it. They run in Godot, on the old game's own
classes, and change nothing of it.

- **`base/`** asks the functions the crate `base` answers for, and every constant of it by name. `base/ask.sh --help`
  says how it is run. Its small set of answers stands in `crates/base/tests/old_game/answers/` and is part of that
  crate's tests; a large one goes to a folder outside the repository, and `base/large.sha256` holds its checksums.
  `cities.cuts` beside them holds what no question makes up: the outlines the old game cuts in cities it builds, with
  the engine's answers.
- **`rows/`** asks for the event rows, their pictures, the days, the city's kits and what stands in the street
  ([rows/README.md](rows/README.md)).
- **`facts/`** makes cities, days, routes, plans and runs and asks what the game asks of them
  ([facts/README.md](facts/README.md)).
- **`dawn/record.sh`** (with `record.gd`, `played_run.gd`, `dawn_file.gd` and `row_form.gd`) makes runs in the old game
  as `main` makes them and writes what each dawn gives, a file a result, in the forms of `facts/src/record/`:
  `<result>-<seed>.json` for the city and `<result>-<seed>-<day>.json` for the rest, the city by `facts/city_file.gd`.
  `dawn/record.sh --help` says how it is run. Each set is recorded twice and kept only where both are the same bytes.
  The small set is `crates/facts/tests/old_game/dawns/`, three days of each of two seeds, one of them on streets
  of other sizes; the tests (`tests/old_game/dawns.rs` of `facts`) read another folder's with `DAWN_ANSWERS`. The
  large set is the cities of the 200 seeds of `tests/test_generator.gd` and all fourteen days of 20 runs, 14 on seeds
  of those and 6 on other sizes, outside the repository, with its checksums in `dawn/large.sha256`; `came.list` in it
  counts what its days hold. Both recordings of the large set took 101 minutes where several Godot runs shared the
  machine, those of the small set 12.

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

**A question is written twice**, in GDScript here and in Rust in the crate's `tests/old_game/`, under one name. Where
both sides draw the inputs, they draw the same from that name, so only answers are kept. When a question changes, the
small set is asked again and never edited.

**An input is drawn in a line of its own where a call hangs on another call.** A script works out what a call is handed
before what it is called on: in `i.rect().grow(i.number())` the number is drawn first.

**What goes through a sine or its siblings** is compared in every build, in two ways, since another library may give
another last digit. With `old-game-angles`, on the machine that answered, it is held to every bit. Without it, as the
check runs, each question of `base` in which `libm` differs says how many cases of the small set may have floats a last
digit of 32 bits off; every other case and every byte that is no float is the same. A large set passes only with the
feature.
