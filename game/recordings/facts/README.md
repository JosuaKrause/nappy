# What the old game answers, for `facts`

- `ask_blocks.sh` (with `ask_blocks.gd` and `asking_blocks.gd`) records the block arcs and their run, the parks,
  their playgrounds and furniture, the tutorial's ground and the fixtures. `game/recordings/facts/ask_blocks.sh --help`
  says how it is run; `facts`'s test `old_game_blocks` reads it, and `blocks.sha256` is the checksum of the large
  set of 20 seeds and 200 invented parks.
- `ask_plan_rules.sh` (with `ask_plan_rules.gd` and `plan_rules.gd`) records what the day's plan asks of the city's
  map (the calm areas, the day's targets, legal ground, masts, what blocks her) and plans of rows changed as seals
  and walls change them. `game/recordings/facts/ask_plan_rules.sh --help` says how it is run; `facts`'s test
  `old_game_plans` reads it, and `plan-rules.sha256` is the checksum of the large set's answers, 24 cities. The old
  game's script errors in such a run are its own: it gives no narrow target where it has no region plan.
- `ask_plans.sh` (with `ask_plans.gd` and `plans.gd`) records what a plan of an event, the ground of its body and the
  rules of placing answer, on plans put down over generated cities. `game/recordings/facts/ask_plans.sh --help` says
  how it is run; `facts`'s test `old_game_plans` reads it, and `plans.sha256` is the checksum of the large set's
  answers, 30,000 plans over 20 cities.
