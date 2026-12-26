# What the old game answers, for `facts`

- `ask_blocks.sh` (with `ask_blocks.gd` and `asking_blocks.gd`) records the block arcs and their run, the parks,
  their playgrounds and furniture, the tutorial's ground and the fixtures. `game/recordings/facts/ask_blocks.sh --help`
  says how it is run; `facts`'s test `old_game_blocks` reads it, and `blocks.sha256` is the checksum of the large
  set of 20 seeds and 200 invented parks.
- `ask_streets.sh` (with `streets.gd` and `street_questions.gd`) records the street net, the route cells, the crowd's
  lanes, who may stand where, the chalk marks (those of the days after the first too), the lights, the through roads
  and the list of moves with what passes over it. `game/recordings/facts/ask_streets.sh --help` says how it is run;
  `facts`'s test `the_streets` reads it beside the tests, on the city of `the_city`, and `large-streets.sha256` has the
  checksums of the large set of 24 cities.
- `ask_plan_rules.sh` (with `ask_plan_rules.gd` and `plan_rules.gd`) records what the day's plan asks of the city's
  map (the calm areas, the day's targets, legal ground, masts, what blocks her) and plans of rows changed as seals
  and walls change them. `game/recordings/facts/ask_plan_rules.sh --help` says how it is run; `facts`'s test
  `old_game_plans` reads it, and `plan-rules.sha256` is the checksum of the large set's answers, 24 cities. The old
  game's script errors in such a run are its own: it gives no narrow target where it has no region plan.
- `run.sh` (with `run.gd` and `asking.gd`) records long random sequences of the calls made on a run: its days,
  nerves, save and checkpoint, clocks and loss causes. `game/recordings/facts/run.sh --help` says how it is run;
  `facts`'s test `run_old_game` reads it, and `run.sha256` is the checksum of the large set of 40 runs of 400 calls.
- `ask.gd -- days FILE CITIES` (with `days.gd`) records what a day changes, over eight cities or as many as asked: the
  ground a dawn paints and shuts, calm edges, closed streets, trenches and barriers' bodies, then the holds, seals,
  bodies, gates, fire streets, an escape's walk and the siting round the regions' bodies. It is started as
  `godot --headless --path . --script res://game/recordings/facts/ask.gd -- days FILE 8`, needs the baked atlases
  (`tools/bake-atlases.sh`), and `facts`'s test `days_of_the_old_game` reads it (`OLD_GAME_ANSWERS` names another
  folder). `days.sha256` is the checksum of the large set of forty cities.
