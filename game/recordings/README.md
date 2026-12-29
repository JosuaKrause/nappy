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
- **`the-run-log/`** plays short runs and walks and writes down what the old run log's observer reads in each step and
  every line of the log; `the-run-log/ask.sh --help` says how it is run. Its small set is
  `crates/the-run-log/tests/old_game/answers/`, and `the-run-log/large.sha256` holds the sums of the longer one.
- **`rows/`** asks for the event rows, their pictures, the days, the city's kits and what stands in the street
  ([rows/README.md](rows/README.md)).
- **`day-flow/`** asks the opening shot, the beat on a loss and the morning fade: the shot's way and which cars it lets
  drive, the beat's view step by step and the fade's cover. It asks in which order a walk is started too, and plays whole
  short days through the game, step by step, won, lost and begun again. `day-flow/ask.sh --help` says how it is run; its
  small set is `crates/day-flow/tests/old_game/answers/`, and `day-flow/large.sha256` holds the sum of the large one.
- **`saves-and-counts/`** asks the old save for what it writes of runs some days in and what it reads back out of those
  texts and of broken ones, and the old page counter which names it sends for what is told to it.
  `saves-and-counts/ask.sh --help` says how it is run; its small set is `crates/saves-and-counts/src/old_game/`, and
  `saves-and-counts/large.sha256` holds the sums of the large one.
- **`facts/`** makes cities, days, routes, plans and runs and asks what the game asks of them
  ([facts/README.md](facts/README.md)).
- **`crowd/`** walks the walkers of a day's crowd and writes each down after every step: his place, his lane, his pace,
  the state of his draws and what his picture has of him; with it what they are given by others, the cars' gaps, the
  figures and the bodies of the day. `crowd/ask.sh --help` says how it is run, and the heads of `crowd/walks.gd` and of
  `crates/crowd/src/walkers/body/tests/old_game.rs` what is asked. Its cities are those of `facts/`.
  `crowd/day.sh` asks the whole crowd: a day of it as it is made, and her walk through it with the opening shot
  (`crowd/day.gd`, `crowd/her.gd`).
- **`frame-figures/`** hands the old frame record, graph, run log lines, trace, bursts and shots the same drawn times
  twice over, and stops three walked days to write down every line the old debug view draws of them and the readout's
  text. `frame-figures/ask.sh --help` says how it is run; its whole set is
  `crates/frame-figures/tests/old_game/answers/`.
- **`steps/`** says what both games write of each step of a walked day and how two such walks are compared, and has the
  script by which the old game writes one ([steps/README.md](steps/README.md)).
- **`sittings/`** plays the old game from its title on, by what a table says is pressed in which picture, and writes a line
  for each picture: the screen, the view, her, the day and who is out. The root's page is pressed the same and held to it.
  A sitting with a run in the table's last column is played with a save, which may be there before, and the page may be
  closed and opened again in it: each change of the save and each name that is counted are written down too (`.kept.gz`).
- **`event-looks/`** has the old looks of events draw, for a stand-in of the event, each in its states, the ways of eight
  and several moments: of people and animals, walking through steps what they keep between frames too, and of vehicles,
  barriers, wreckage, what fills a street and fire. `event-looks/ask.sh --help`
  says how it is run. Its small set stands in `crates/event-looks/tests/old_game/answers/`, and
  `event-looks/large.sha256` holds the large set's checksum.
- **`her/`** walks her with held keys. `walks.gd` goes through city 4242: past houses, into corners, between two parked
  cars, into a park, running until the baby's meter is full. `made.gd` goes past things put up for it: a fence of poles, a
  trunk, cars at an angle, a fountain, an inner corner, a gap, and through a shove, a hold, her door and a hut. The answers
  stand in `crates/the-game/tests/her_walks/answers/`, since holding them takes her step and her slide together. The large
  set is twenty walks of two minutes with drawn keys through two cities; `her/large.sha256` has its checksums.
  `her/ask.sh --help` says how it is run.
- **`rigs/`** has the old route rig (`--route`) walk days of several cities (`walks.tsv`) and writes down at each step what
  it was lent (the ground, the plans, the live events, her place and what her slide met, the tasks) and what it did: how she
  is steered, the places it walks to, its lines in the log; beside the walk its planner is asked for ways and places of
  drawn ones. It asks too what the old game presses for words of `--walk`, and which it refuses. `rigs/ask.sh --help` says
  how it is run. The small set stands in `crates/rigs/tests/old_game/answers/`, `rigs/large.sha256` holds the large set's
  checksums, and `OLD_GAME_ANSWERS` points the test at it.
- **`slide/touches.gd`** asks the engine for where and off which side single steps of a slide met a thing; the answers
  stand in `crates/slide/src/tests/old_touches.rs`.
- **`hints/`** plays walks of the old game (`walks.tsv`) and writes down at each step what its hints were lent (her,
  the view, the live events and what their noise is where it was asked) and what they said: the bubble, what was told
  and the run log's lines. `hints/ask.sh --help` says how it is run. The small set stands in
  `crates/hints/tests/old_game/answers/`, and `hints/large.sha256` holds the large set's checksums.
- **`atlas-and-ground/`** asks for the ground the old game lays in a recorded city, piece by piece
  (`atlas-and-ground/ask.sh --help`). Its small set stands in `crates/atlas-and-ground/tests/old_game/answers/` and is
  part of that crate's tests; a large one goes to a folder outside the repository, `atlas-and-ground/large.sha256` holds
  its checksums, and `OLD_GAME_ANSWERS` points the tests at it.
- **`screens/`** has the old screens drawn in each of their states, plays sessions of presses to the title, the pause and
  the summary, and asks their pure rules. `screens/ask.sh --help` says how it is run; the small set stands in
  `crates/screens/tests/old_game/answers/` and `screens/large.sha256` holds the large set's checksums.
  `screens/pictures.sh` takes pictures of the old screens, to be looked at beside those of the new game
  (`tools/painter-page/draw.mjs --screens`).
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
- **`street-judge/`** plays runs through their dawns and writes down every question put to the day's street rules, every
  plan built and the ground of every row, in the order asked. It stands on the dawn recorder's run in `dawn/`
  (`played_run.gd`, `dawn_file.gd`, `row_form.gd`), and reads the day planner's own text to put its judge there. Its
  small set holds the escape's city of one seed too, on a run that has played no day.
- **`dawn-draws/`** plays runs of the dawn recorder's sets once more and writes down what the draws of a day's units ask
  and are answered: each bag with every marble that came up, the rows' own ground, each plan built and judged. It
  draws the units of a few days on a walk besides, ahead of their turn and round what her walk lays. The city, the places
  and what each unit drew are read from the recorder's files. It stands on `dawn/` and on the judge and the builder of
  `street-judge/` that say what they are asked.
- **`city-making/`** makes cities and writes down every try at one, with what the routes and the regions answered while it
  was made. `city-making/ask.sh --help` says how it is run. Its small set stands in `crates/city-making/tests/answers/`.
- **`sent-to-her/`** asks in what order each day hands her what it owes and how long it waits between two, for the
  tests of `the-event-manager`.
- **`dawn-phases/`** runs the phases of a dawn one by one in the dawn recorder's runs (`dawn/`) and writes down what each
  asks of the street's rules, the ground and the places, what it is answered, and the plans and places it leaves.
  `dawn-phases/ask.sh --help` says how it is run. Its small set stands in `crates/dawn-phases/src/order/tests/answers/`,
  beside the test that reads it, and `dawn-phases/large.sha256` holds the large set's checksums.
- **`mast-sites/`** asks where the loudspeaker masts stand in the cities of the 200 seeds of `tests/test_generator.gd`,
  on the game's streets. `mast-sites/ask.sh --help` says how it is run; its whole set is
  `crates/the-game/src/city/tests/mast_sites.txt`.
- **`the-cordon/`** closes day 12's park with the old `ParkCordon` in cities with parks of the three sizes, with her in
  the park, at its edge, walking out in time and outside, and writes down every question the cordon asks of the rest of
  the game and, after each step, all it is and draws. `the-cordon/ask.sh --help` says how it is run. Its small set stands
  in `crates/the-cordon/tests/old_game/answers/`, `the-cordon/large.sha256` holds the large set's checksums, and
  `OLD_GAME_ANSWERS` points the test at it.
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
- **`dawn/record.sh`** (with `record.gd`, `played_run.gd`, `dawn_file.gd` and `row_form.gd`) makes runs in the old game
  as `main` makes them and writes what each dawn gives, a file a result, in the forms of `facts/src/record/`:
  `<result>-<seed>.json` for what a run has once (the city, by `facts/city_file.gd`, and the places of its tags) and
  `<result>-<seed>-<day>.json` for the rest.
  `dawn/record.sh --help` says how it is run. The small set is recorded twice; the large one once, and then ten of its
  dawns again. What is recorded twice has to be the same files with the same bytes, or no set is written.
  The small set is `crates/facts/tests/old_game/dawns/`, three days of each of two seeds, one of them on streets
  of other sizes; the tests (`tests/old_game/dawns.rs` of `facts`) read another folder's with `DAWN_ANSWERS`. They
  hold that every day has every file, that each file is the one recorded under its name (`files.list`) and that its
  fields are its form's. The large set is the cities of the 200 seeds of `tests/test_generator.gd` and all fourteen
  days of 20 runs, 14 on seeds of those and 6 on other sizes, outside the repository, with its checksums in
  `dawn/large.sha256`; `came.list` in it counts what its days hold.

- **`seals/ask.sh`** (with `ask.gd` and `escape.gd`) asks for the seals of the last night of the city of seed 1000,
  which no run of `dawn/` reaches: what the seals are handed, the escape's walk and the walls that can fall into each
  street, and what they answer, every seal and fallen front and the number drawn next. Its answer is
  `crates/seals/tests/old_game/escape/`, part of that crate's tests; the city is `dawn/`'s recorded one, and the script
  stops where the one it makes is not.

**What the files of `dawn/` hold that their names do not say:**

- `cities.list` gives each seed's sizes, as the settings a run is started with.
- `run` is the run before the day starts: before the calendar's photograph of the dawn and before the blocks' arcs are
  stepped to the day.
- `lesson-walk` is there for the days that have one and for no other.
- `today-painted` is the ground as `repaint()` leaves it: it still holds the day before's held streets, soft seals and
  tree pits, which the repaint clears none of; `today-closed` still holds its soft seals and its seals' tree pits.
- `house-doors` and `upper-windows` are what the houses say once they stand, as the walls and doors and the seals are
  handed them.
- `falls` is every wall that can fall into each street, as the standing houses offer them to the seals, and empty on a
  day no front may fall on, when the old game does not ask the houses. `fallen` is the walls the seals let fall, which
  the houses are then shown without. Each lies in `day-plan` as a seal of `collapsed_frontage` at the wall's `middle`,
  whose row's `heap` names the heap, and is null for a north wall of bricks 1: a row has a body before any wall is
  chosen, the catalogue's is that wall's heap (`EventCatalogue._collapsed_frontage()`), and `SealPlanner._heap_of()`
  makes the same body again for such a wall, so nothing of the row differs.
- `locations` is what the draw of the day's units starts from. `draws` is every unit's draw: the recorder's walk has no
  end to its reach, so all of them draw as the day starts. A unit's rows are the same in whatever order they draw.
- `dressing` is what lies on the city once the day is planned and every unit drawn. The plans it gives way to are the
  `day-plan`'s and then each unit's rows of `draws`, in the order of `order`; the recorder stops where they and the
  kept ground do not make the same sacks again. In a game she plays, far units draw later and the garbage gives way to
  each as it does.
- A run is a day won after the other: she touches the resistance's steps on every day, on every other day or never,
  settles on calm ground and goes home. Nothing ticks, and every event of a day is put in the world at its start, which
  is where a mark on the city is left.

**What of a dawn has no file of its own.** `seals`: its answer is the plans of `day-plan` that are seals, and `fallen`.
`street-judge` and the bags of `dawn-phases`: what they answer shows in `day-plan` and `draws` alone, and question by
question in `street-judge/` and `dawn-draws/`. The resistance's dawn: its wishes
and the ground of its narrow target are handed to the planner and written nowhere; the area they set aside is
`day-plan`'s `besides`. The mast sites (`mast-sites/` asks them) and the sidewalks before the walls a poster may go
up on: not written. The escape's dawn: no run here goes past the last day, so its seals have an asking of their own
(`seals/`). The crossing of the first day's cars: what the crowd is handed for it follows from `lesson-walk`.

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
- **`old-runs.json`** beside it has whole databases, saves and all, of runs made for it: the release v0.29.2 closed on
  day 1 (format 1), and the release candidate closed on day 1, and in the middle of day 10 with three of the resistance's
  tasks done, in normal and in hard mode, each with what the old page itself made of it when it was opened again.
  `old-runs.mjs` plays them; no save of a player's is in it. `crates/the-game/page/kept.mjs` builds the browser of
  somebody who played the old game from it, and the page's rules
  (`crates/the-game/src/page/tests/from_the_old_page.rs`) hold what is taken up to what the old page made of it.

## Pictures

- **`painter/`** has ten lists of what is drawn (`scenes.json`), which `draw.gd` draws with the old game's own sheets, shaders,
  halo, caret, shade and harbor, and `tools/painter-page/` with the crate `painter` in a headless Chrome. It draws the
  buttons of the touch controls in the states of `controls/buttons.json` too, beside `controls/draw.gd`. `painter/compare.sh`
  runs both by software, or with `--card` both by the graphics card as a player sees them, and lays them side by side; it says
  how many px differ and nothing passes or fails by it, since where a px of the canvas lies on the line between two of a sheet
  each machine takes the one or the other.
- **`paint/`** asks how the old game cuts shade, draws a caret and eases a halo; its answers stand in
  `crates/paint/tests/old_game/` and are part of that crate's tests.
- **`picture-tables/`** asks which picture each row's look shows, whom it draws from a model, its thought, the layers of
  the partly animated pictures, the pose of a man who comes after her, which pictures are held whole, and on a city what
  each placement covers and which way a hut's doorway looks. `picture-tables/ask.sh --help` says how it is run; its small
  set is `crates/picture-tables/tests/old_game/answers/`, and `picture-tables/large.sha256` holds the large one's sums.
- **`the-event-manager/`** asks what no recorded walk reaches of the live events: whether a plan may set off, what comes
  again, how the escape and a scene's recipe begin, what the opening shot stands, which rider is the pelican, and on four
  cities which tiles a tag may stand on and which sheets hang after a morning. `the-event-manager/ask.sh --help` says how
  it is run; its answers stand in `crates/the-event-manager/src/manager/tests/old_game/`.
