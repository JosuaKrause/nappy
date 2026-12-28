# Dev flags, and why a plain picture is useless

Part of **verify**. Read it before planning a capture, a walk script or a rig run: it says what
the flags do to a run and which trap each one has. `game/crates/rows/src/dev_flags.rs` declares them
and `README.md`'s "Dev flags" section documents them; this file is about using them to verify.

`tools/game.sh serve` and `shot` take them and turn them into words of the page's address, and the words
themselves are taken too (`day=6&seed=4711`). `--help` of each lists the flags it takes; one the page does
not act on is refused by name (`NOT_YET` in `tools/game_run.py`), so a run is the one that was asked for.

**A picture of a standing player is a picture of almost nothing.** The crowd and the events
are built around her, and the director only puts something in front of her while she is going
somewhere.

- **`--walk north|south|east|west`**, which `shot` alone takes, holds a direction down for the whole time.
  **From the doorstep, north goes nowhere**: the home is a notch two tiles deep, cut into the south edge of
  its lot, and the doorstep is the sidewalk tile just south of it, so walking north climbs the front step,
  reaches the door within a second and stands there for the rest of the run, and its log looks exactly like
  a run. East and west walk along the sidewalk in front of the home toward the junction corners, a few tiles
  each way; south crosses that sidewalk straight into the carriageway of the street outside her door, where
  the crowd's cars drive. If a walk is meant to meet something, check she actually travelled before reading
  anything else off the run.
- **`--walk 1s5e` and `--walk 3@45@2e`** walk a script of timed steps instead, left to right: one
  second south then five east, or three seconds at a bearing of 45° then two east. Degrees run clockwise
  from north, and the pair of `@`s is a delimiter rather than decoration. The walk is made by the page's
  keys, so a bearing is one of eight. A duration may carry a decimal point (`1.5s`); `p` stands still
  for its duration (`0.5p`); and an uppercase letter is that direction at a run (`2S`) rather than a walk.
  A malformed step fails the whole script.
- **A walk script is blind**: a step that presses into a curb, a wall or a body holds her still while the
  script's clock runs on. The run log says where (`without moving`).
- **A still's seconds are counted in the game's own steps**, from when she can walk, so a busy machine
  walks her as far as a quiet one.
- **`--seed N`** fixes the city, so a capture or a fault can be made again: every capture names it.
  **`--day N`** starts on a later day.
- **`--daylight SHARE`** starts the day with that share of its light and clock left, so a capture at dusk
  needs no wait: `--daylight 0.05 --invincible` keeps the light there and nothing ends the day.
- **`--meters SLEEPINESS EXCITEMENT`** starts the baby at those two numbers.
- **`--invincible` keeps the day running so the capture can wait for its moment** (woolly-finch 17).
  A mother standing still at a busy junction pushes the meter to a hundred in seconds, and a late picture
  lands on the summary screen. Under the flag nothing ends the day, the clock never moves and the excitement
  meter never rises, so the light stays where the day started and no alarm flashes over the capture; a car
  or a hard fail does not end it either. So **any capture whose timing is hard to hit adds `--invincible`**
  and waits as long as it needs to. The HUD shows `INVINCIBLE` and the run log says so in its day header,
  which is what stops the picture being mistaken for a real run; a capture meant to show *cost* or a *loss*
  leaves the flag off, since a meter that cannot end the day answers nothing about either.
- **`--force <row> [seconds]`** hands her that row of the events and nothing else, again and again: the flag
  for checking one row rather than one city.
- **`--start-escape [word]`** opens the last night's escape at the place the word names (`--help` lists them).
- **`at=700,1000` and `tile=97,107`**, words of the address, put her down at a place of the ground, or in the
  middle of a tile, as the run log names a place.
- **`--touch` and `RESOLUTION=WIDTHxHEIGHT`** make a phone's page and its shape.
- **`--chargers` changes what the readout says and nothing else**: the rows keep their shipped timing.
- **A key or a tap is pressed by `look.mjs --walk`** (`Escape`, `Space`, `Enter`, the debug view's keys,
  `Tap@640@300`, each with its milliseconds); `shot` itself holds only the walking keys. The debug view's
  layers are `docs/TELEMETRY.md`, "The debug view".

**Where a cue cannot be triggered on demand, relax its condition, look, and put it back.** The
screen-edge badge needs a warning of something lethal or fast coming from off screen, which is not
something a six-second picture can be asked for. Forcing it on for one shot is the only thing that finds a
badge colliding with the excitement meter or an icon squashed by a square box.
