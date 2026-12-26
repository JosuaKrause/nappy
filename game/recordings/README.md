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
  the folder has to be there, and the atlases baked (`tools/check.sh` does it): the script refuses without them, since
  the trees would have no body. The small set, seed 4242 with 40 cases, stands beside the other answers of `facts`; the
  tests (`crates/facts/tests/old_game/the_city.rs`) read another folder's with `OLD_GAME_ANSWERS`. `facts/large-cities.sha256`
  holds the checksums of seeds 1 to 24 with 5000 cases.
- **`facts/scenes.gd`** builds the cities of authored scenes from their recipes (`scene-recipes/`), writes each as
  `scene-<name>.json` with the window or the stretch the scene shows, and asks what `cities.gd` asks and what a scene makes
  of the ground: as the city is built, after a city's first repaint and after that of the scene's day, each with the
  scene's edges on and off. It is run from the repository's root as
  `godot --headless --path . --script res://game/recordings/facts/scenes.gd -- <folder> <cases> [<recipe> ...]`, with no
  recipe named for every one that shows less than its city; the atlases have to be baked here too. The small set, one
  stretch (`task-12-swing`) and one window (`trailer-park-circle`) with 20 cases, stands beside the other answers and is
  read by `crates/facts/tests/old_game/the_scenes.rs`. `facts/large-scenes.sha256` holds the checksums of all of them with
  1500 cases.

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
