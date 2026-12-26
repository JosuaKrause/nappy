# What the old game answers

The scripts that ask the old game, so that the new one can be held to it. They run in Godot, on the old game's own
classes, and change nothing of it.

- **`base/`** asks the functions the crate `base` answers for, and every constant of it by name. `base/ask.sh --help` says how it is run. Its small set of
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
- **`facts/routes.gd`** grows the routes of days over cities it makes and asks what the game asks of them: the trees and
  their corridors, the grid they grow on and the floods over it, both lesson walks, and the bodies of a region's wall
  (`routes_questions.gd`). It writes each city, and each tree and walk in the form of `facts` (`routes_file.gd`). The
  pictures are baked first (`tools/bake-atlases.sh`), since a street tree's ground is asked of its picture, then
  `godot --headless --path . --script res://game/recordings/facts/routes.gd -- <folder> <seeds> <days> <cases>` from the
  repository's root, the folder being there. The small set is seeds 4245 and 4247 on days 0, 1 and 9 with 12 cases, beside
  the other answers of `facts`; the test `old_game` reads another folder's with `OLD_GAME_ANSWERS`.
  `facts/routes.sha256` holds the checksums of seeds 1 to 24 on days 0 to 14 with 40 cases, every third city on streets
  of other widths. The script says how long the old game took to grow each day's routes.
- **`facts/days.gd`** asks what `facts` answers for what a day changes in the city: the ground a dawn paints and shuts,
  the calm areas' edges and fences, closed streets, roads dug up and the flood round them, over cities it generates. Run
  from the repository's root as `godot --headless --path . --script res://game/recordings/facts/ask.gd -- days <file>
  <cities>`, on an imported project. The checked-in set of 8 cities is
  `crates/facts/tests/days_of_the_old_game/answers/days.answers`; `OLD_GAME_ANSWERS` names a folder with another, and
  `facts/days.sha256` is the checksum of the answers for 40.

**A question is written twice**, in GDScript here and in Rust in `crates/base/tests/old_game/`, under one name. Both
sides draw the same inputs from that name, so only answers are kept. When a question changes, the small set is asked
again and never edited.

**An input is drawn in a line of its own where a call hangs on another call.** A script works out what a call is handed
before what it is called on: in `i.rect().grow(i.number())` the number is drawn first.

**What goes through a sine or its siblings** is compared in every build, in two ways, since another library may give
another last digit. With `old-game-angles`, on the machine that answered, it is held to every bit. Without it, as the
check runs, each question in which `libm` differs says how many cases of the small set may have floats a last digit of
32 bits off; every other case and every byte that is no float is the same. A large set passes only with the feature.

- **`facts/ask_plans.gd`** asks what a plan of an event answers, with the ground of its body and the rules of placing, for
  plans put down over generated cities (it loads `plans.gd`). The pictures are baked first (`tools/bake-atlases.sh`), then
  `godot --headless --path . --script res://game/recordings/facts/ask_plans.gd -- <file> <cities> <plans in each>`. The
  small set is two cities of 30 plans, `crates/facts/tests/old_game_plans/answers.txt`; the large one is 20 of 1,500, whose
  checksum is `facts/plans.sha256`, and `PLAN_ANSWERS=<file>` hands it to the test `old_game_plans`. The plans are drawn by
  the script and are not those of a dawn.
