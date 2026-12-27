# What the old game answers, for `facts`

**`game/recordings/facts/ask.sh` asks everything, in one of two sets**, and `--help` says how the tests are held to it:

- **the small set**, with no word after it, stands in `crates/facts/tests/old_game/answers/` and is part of the crate's
  tests;
- **the large set** goes to the folder named, outside the repository, and `large.sha256` here has its checksums.

Each is asked twice and kept only when both times give the same. It needs a checkout with the project imported and the
sheets baked (`tools/check.sh` does both), and asks nothing without them: a tree or a car whose picture is not baked has
no body, and the old game says nothing of it.

`ask.gd` is what Godot is started with. Each subject is a script beside it that writes its own files, and has a test of
the same name in `crates/facts/tests/old_game/` (`cities.gd` has `the_city.rs`, `scenes.gd` has `the_scenes.rs`, `plan_rules.gd` has `plans/rules.rs`):

| Script | What the old game is asked | Small set | Large set |
|---|---|---|---|
| `places.gd` | the ground a body shuts; a picture's box beside a vehicle's; the walls that can fall into a street | 40 cases | 20,000 |
| `cities.gd`, `city_questions.gd` | all the game asks of a city's map, on its first day, with seals and bodies on the ground, and on day 13 | city 4242, 40 cases | cities 1 to 24, 5,000 |
| `scenes.gd`, `scene_file.gd` | the same of the city of an authored scene, built from its recipe (`scene-recipes/`), with what the scene shows: as it is built, painted and on the scene's day, its edges on and off | one stretch (`task-12-swing`) and one window (`trailer-park-circle`), 20 cases | every recipe that shows less than its city, 1,500 |
| `streets.gd`, `street_questions.gd` | the street net, route cells, the crowd's lanes, who may stand where, chalk marks on days 1 to 13, lights, through roads, who means to step where | city 4242, 12 cases | cities 1 to 24, 200 |
| `routes.gd`, `routes_questions.gd` | each day's routes and their corridor, the ground they grow on, the lesson days' walks, how a region's walls stand | cities 4245 and 4247 on days 0, 1 and 9, 12 cases | cities 1 to 24 on days 0 to 14, 40 |
| `days.gd` | what a dawn paints and shuts, calm edges, closed streets, trenches, barriers, holds, seals, gates, fires, an escape's walk | 8 cities, each on one day | 40 |
| `blocks.gd` | the blocks' run through 14 days, parks and what stands in them, the tutorial's ground, the fixtures | 1 seed on each of two sizes, 2 parks drawn freely | 20 and 4 seeds, 200 parks |
| `plans.gd` | what a plan of an event answers, with the ground of its body | 2 cities of 30 plans | 20 of 1,500 |
| `plan_rules.gd` | what the day's plan asks of the city: calm areas, targets, legal ground, masts, what blocks her; rows changed as seals and walls change them | city 4242 on 5 days | cities 1 to 24 |
| `run.gd` | long random rows of the calls made on a run: days, nerves, save, checkpoint, clocks, loss causes | 6 runs of 25 calls | 40 of 400 |

**A city is written once**, as `city-<seed>.json` in the form `CITY_FORM` (`city_file.gd`), and every subject that makes
that seed's city has to have made the same one. `CityMap::of_a_file()` reads it, for these tests and for any other proof
that begins with a made city. Every third seed stands on streets whose tiles differ in size from its blocks'. Trees and
walks are written to `routes-<seed>.json` in the forms `ROUTES_FORM` and `LESSON_WALK_FORM` (`routes_file.gd`). A day
0 there is the run's reference tree grown on the finished city. The tree the city was made against is another: the
maker asks for it midway, before it places a dead end or a big building.

`plans.gd`, `plan_rules.gd` and the closures and gates of `days.gd` draw what they ask about; none of it is a dawn's own.

**The old game reports errors of its own while it is asked**: a day with no region plan has no narrow target, where a
script of it stops, and on a small lawn it draws the lawn in by more than its width. Its answers are what they are then,
and `facts` gives the same.
