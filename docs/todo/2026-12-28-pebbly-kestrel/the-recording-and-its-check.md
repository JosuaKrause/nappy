# The recording of walks and its check

- A walk given to `game/recordings/steps/record.sh` with neither `--route` nor `--no-title` waits at the title for two hours, until the script's time limit ends it (met building #2971). Done: the script's help says so, or it refuses such flags.
- `game/recordings/steps/test_seen.py`, the test of what a comparison passes over (#3004), is run by hand alone. Done: `tools/test_game.sh` or CI runs it.
