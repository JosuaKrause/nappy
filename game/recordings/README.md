# What the old game answers

The scripts that ask the old game, so that the new one can be held to it. They run in Godot, on the old game's own
classes, and change nothing of it.

- **`base/`** asks the functions the crate `base` answers for, and every constant of it by name. `base/ask.sh --help`
  says how it is run. Its small set of answers stands in `crates/base/tests/old_game/answers/` and is part of that
  crate's tests; a large one goes to a folder outside the repository, and `base/large.sha256` holds its checksums.
  `cities.cuts` beside them holds what no question makes up: the outlines the old game cuts in cities it builds, with
  the engine's answers.
- **`controls/`** plays sessions of touches, clicks and keys to the old touch controls and writes down what her step would
  read after each; `controls/ask.sh --help` says how it is run. What happens stands in the file beside the answers. Its small set is
  `crates/controls/tests/old_game/controls.answers`, and `controls/large.sha256` the sum of the large one.
- **`rows/`** asks for the event rows, their pictures, the days, the city's kits and what stands in the street
  ([rows/README.md](rows/README.md)).
- **`facts/`** makes cities, days, routes, plans and runs and asks what the game asks of them
  ([facts/README.md](facts/README.md)).
- **`crowd/`** walks the walkers of a day's crowd and writes each down after every step: his place, his lane, his pace,
  the state of his draws and what his picture has of him; with it what they are given by others, the cars' gaps, the
  figures and the bodies of the day. `crowd/ask.sh --help` says how it is run, and the heads of `crowd/walks.gd` and of
  `crates/crowd/src/walkers/body/tests/old_game.rs` what is asked. Its cities are those of `facts/`.
  `crowd/day.sh` asks the whole crowd: a day of it as it is made, and her walk through it with the opening shot
  (`crowd/day.gd`, `crowd/her.gd`).
- **`her/`** walks her with held keys. `walks.gd` goes through city 4242: past houses, into corners, between two parked
  cars, into a park, running until the baby's meter is full. `made.gd` goes past things put up for it: a fence of poles, a
  trunk, cars at an angle, a fountain, an inner corner, a gap, and through a shove, a hold, her door and a hut. The answers
  stand in `crates/the-game/tests/her_walks/answers/`, since holding them takes her step and her slide together. The large
  set is twenty walks of two minutes with drawn keys through two cities; `her/large.sha256` has its checksums.
  `her/ask.sh --help` says how it is run.
- **`atlas-and-ground/`** asks for the ground the old game lays in a recorded city, piece by piece
  (`atlas-and-ground/ask.sh --help`). Its small set stands in `crates/atlas-and-ground/tests/old_game/answers/` and is
  part of that crate's tests; a large one goes to a folder outside the repository, `atlas-and-ground/large.sha256` holds
  its checksums, and `OLD_GAME_ANSWERS` points the tests at it.
- **`water-and-edge/`** builds real cities and writes down every call the city's edge draws through a recording drawer,
  what hangs over the street, what the water and the splash lay over every cell of the shore, and which picture a
  fountain's water shows. `water-and-edge/ask.sh --help` says how it is run; the small set stands in
  `crates/water-and-edge/tests/old_game/answers/` and `water-and-edge/large.sha256` holds the large set's checksums.
- **`city-dressing/`** makes three cities and asks what is laid on them on four days, and asks for houses' windows
  and rooms' lights. `city-dressing/ask.sh --help` says how it is run; its answers stand in
  `crates/city-dressing/tests/old_game/`, and the crate's tests write the same lines.
- **`houses/`** has every house of three made cities drawn into a list on four days, and asks for the rooms that run, the
  shade on roofs and ground, the outlines of what stands on a roof, and the walls that can fall into a street with every
  house drawn without them, which the large set asks of the facts' cities too. Its small set stands in
  `crates/houses/tests/old_game/answers/` and is read by the tests of `houses` and of `shadows`.
- **`city-making/`** makes cities and writes down every try at one, with what the routes and the regions answered while it
  was made. `city-making/ask.sh --help` says how it is run. Its small set stands in `crates/city-making/tests/answers/`.
- **`finding-the-way/`** builds city days with their closures, seals and bodies and her walking, and asks for steps,
  walks, ways, chases, sweeps and their repairs, the way past her and where a thing may start.
  `finding-the-way/ask.sh --help` says how it is run. The small set and the grounds it was asked on stand in
  `crates/finding-the-way/tests/old_game/answers/`, `finding-the-way/large.sha256` holds the large set's checksums, and
  `OLD_GAME_ANSWERS` points the test at it.
- **`bake/`** asks for the pictures the old game puts together as it starts, the grass with its clumps and the curbs
  in the route's yellow, which the bake without Godot makes, and for the engine's outlines of made pictures, which
  that bake traces itself. `bake/ask.sh --help` says how it is run; the answers stand in
  `tools/bake-without-godot/tests/fixtures/`, the pictures as PNGs in `composed/`, the outlines in
  `made_outlines.txt`.

**A question is written twice** (but in `controls/`), in GDScript here and in Rust in the crate's `tests/old_game/` or
beside the module that answers it, under one name. Where
both sides draw the inputs, they draw the same from that name, so only answers are kept. When a question changes, the
small set is asked again and never edited.

**An input is drawn in a line of its own where a call hangs on another call.** A script works out what a call is handed
before what it is called on: in `i.rect().grow(i.number())` the number is drawn first.

**What goes through a sine or its siblings** is compared in every build, in two ways, since another library may give
another last digit. With `old-game-angles`, on the machine that answered, it is held to every bit. Without it, as the
check runs, each question of `base` in which `libm` differs says how many cases of the small set may have floats a last
digit of 32 bits off; every other case and every byte that is no float is the same. A large set passes only with the
feature.

## What the old page kept

- **`shell/`** has the form of the database in which the old game's web page keeps its save (`old-database.json`: the
  names, the paths and what a record holds, no bytes), which `old-database.mjs` reads off a web build of the old game
  played to its first save. `crates/shell/page/check.mjs` builds its old database from it.

## Pictures

- **`painter/`** has ten lists of what is drawn (`scenes.json`), which `draw.gd` draws with the old game's own sheets, shaders,
  halo, caret, shade and harbor, and `tools/painter-page/` with the crate `painter` in a headless Chrome. It draws the
  buttons of the touch controls in the states of `controls/buttons.json` too, beside `controls/draw.gd`. `painter/compare.sh`
  runs both by software, or with `--card` both by the graphics card as a player sees them, and lays them side by side; it says
  how many px differ and nothing passes or fails by it, since where a px of the canvas lies on the line between two of a sheet
  each machine takes the one or the other.
- **`paint/`** asks how the old game cuts shade, draws a caret and eases a halo; its answers stand in
  `crates/paint/tests/old_game/` and are part of that crate's tests.
