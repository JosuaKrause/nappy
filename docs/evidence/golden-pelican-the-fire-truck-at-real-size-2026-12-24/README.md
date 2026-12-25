# The fire truck at its real size

For golden-pelican, the fire truck's part (`src/events/data/vehicle_kit.gd`, `src/crowd/long_turn.gd`,
`src/world/road_share.gd`, `src/events/model/roads_to_a_front.gd`).

**Claim.** The fire truck at its real size, recorded from the running game on day 3 with the crowd's cars and people: it
comes down a street, waits at the line, turns over the whole junction, stops before the burning windows, and its lamps go on
flashing there.
**Limits.** The scenes are staged: one city, a fire put where the scene names it, the truck sent by one of the roads it may
come by, and the day not ended by the noise (`--invincible`), since she stands beside it the whole time. Nobody gets out: the
firefighters are the entry crisp-toad. The two clips of the four turns were made with no crowd.

| File | What it is |
|---|---|
| `arrives-across.webp` | It comes round the corner and stops before the fire, she on the sidewalk between |
| `arrives-at-dusk.webp` | The same scene at dusk, with `fraction = 0.12` as the first line of `City.set_daylight()` that uses it |
| `comes-down-and-turns.webp` | She beside the street running up: it comes down past her, waits at the line, and turns |
| | When it turns in the game: on day 3, the one day with a fire, where no way straight along the fire's own street is open to it. That is about one truck in six or seven, and she nearly always sees it turn (the record golden-pelican-crisp-dolphin) |
| `lamps-close.webp`, `lamps-close-at-dusk.webp` | The lamps of the first two recordings, twice as large |
| `arrives-across.json`, `comes-down-and-turns.json` | Their scenes, played with `NAPPY_ROAD=2` and `--recipe FILE --recipe-mode scripted --no-save --no-telemetry --invincible` under `--write-movie` at 60 pictures a second |
| `for-the-recording-with-traffic.patch` | On top of the game's code, for these recordings alone: which road the truck comes by (`NAPPY_ROAD`); and hidden, the meters, the touch controls, the developer's text, and the garbage sacks and litter, which are still old pictures |
| `cut.py` | What cut the clips, every picture 50 ms |
| `four-turns.png` | The four turns on the game's streets, with the ground it covers. Look at the curbs: none of it is over one |
| `turns-up-the-screen-left.webp`, `turns-down-the-screen-right.webp` | Two of them in the running game, made with `turn.json` and `for-the-recording.patch`, which leaves the crowd and the street trees out |
| `long_turns.py` | What looks for the circles its back wheels go round a corner on; the ones it found are `LongTurn`'s |
| `collect_fire_truck.py` | What laid the accepted model's pictures out for the game (its `--help` says how) |

The cuts: `--from 423 --to 675 --box 0 10 930 526` across, `--from 423 --to 660` with the same box at dusk,
`--from 129 --to 372 --box 300 50 1180 690` for the one that comes down, and `--times 2` close, `--from 474 --to 600 --box 0
260 860 500` by day and `--from 600 --to 700 --box 380 270 880 500` at dusk.

The clips with the crowd were made at commit f9f24c23dddf74cabe2e8fd7ad00e074a11de76c, the sheet and the two clips of the turns
at c53611b72c1cc659c695ac4097c98bc009d042b3, both of the branch of the fire truck at its real size.
