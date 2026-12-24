# The fire engine at its real size

For golden-pelican, the fire engine's part (`src/events/data/vehicle_kit.gd`, `src/crowd/long_turn.gd`,
`src/events/model/roads_to_a_front.gd`).

- `collect_fire_truck.py` lays the accepted model's pictures out for the game (its `--help` says how).
- `long_turns.py` looks for the circles its back wheels go round a corner on; the ones it found are `LongTurn`'s.
- `four-turns.png`: the four turns on the game's streets, with the ground it covers. Look at the curbs: none of it is over one.
- `turns-up-the-screen-left.webp`, `turns-down-the-screen-right.webp`: two of them in the running game, 50 ms a picture, made
  from a recording with `turn.json` (the scene), `for-the-recording.patch` (what sends the engine that way and leaves the
  crowd and the street trees out) and `cut.py`.

The two clips and the sheet were made at commit c53611b72c1cc659c695ac4097c98bc009d042b3 of the branch of the fire engine at its real size, on main
bcdb7b3cfe57bc5629e60d49c5ffb8fb555ddd50.
