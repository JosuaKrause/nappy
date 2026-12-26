# What the old game answers, for `facts`

- `run.sh` (with `run.gd` and `asking.gd`) records long random sequences of the calls made on a run: its days,
  nerves, save and checkpoint, clocks and loss causes. `game/recordings/facts/run.sh --help` says how it is run;
  `facts`'s test `run_old_game` reads it, and `run.sha256` is the checksum of the large set of 40 runs of 400 calls.
