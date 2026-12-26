# What the old game answers, for `facts`

- `ask_blocks.sh` (with `ask_blocks.gd` and `asking_blocks.gd`) records the block arcs and their run, the parks,
  their playgrounds and furniture, the tutorial's ground and the fixtures. `game/recordings/facts/ask_blocks.sh --help`
  says how it is run; `facts`'s test `old_game_blocks` reads it, and `blocks.sha256` is the checksum of the large
  set of 20 seeds and 200 invented parks.
- `ask.gd -- days FILE CITIES` (with `days.gd`) records what a day changes, over eight cities or as many as asked: the
  ground a dawn paints and shuts, calm edges, closed streets, trenches and barriers' bodies, then the holds, seals,
  bodies, gates, fire streets, an escape's walk and the siting round the regions' bodies. It is started as
  `godot --headless --path . --script res://game/recordings/facts/ask.gd -- days FILE 8`, needs the baked atlases
  (`tools/bake-atlases.sh`), and `facts`'s test `days_of_the_old_game` reads it (`OLD_GAME_ANSWERS` names another
  folder). `days.sha256` is the checksum of the large set of forty cities.
