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
