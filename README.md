<p align="center">
  <a href="https://nappy.josuakrause.com/">
	<img src="art/logo.png" alt="Nappy — play it in a browser" width="640">
  </a>
</p>

A 2.5D top-down game about a mother pushing a stroller through a city, trying to get her
baby to sleep. **[Play it in a browser.](https://nappy.josuakrause.com/)**

- **Built with:** Rust, compiled to WebAssembly and drawn in the browser with WebGL 2
- **Genre:** Roguelike / route-planning
- **Core loop:** Walk a route → keep the baby calm → fill the sleepiness meter → return home.

The city is fixed for a whole run, so the map is knowledge you earn and keep. The noise in
it is not.

[Watch the gameplay trailer on YouTube.](https://youtu.be/cTB_woqjSMg)
[Download it in full quality (MP4).](https://github.com/JosuaKrause/nappy/releases/download/trailer-2026-10-18/nappy-trailer.mp4)

https://github.com/user-attachments/assets/778c4d35-5c7c-4d10-92aa-fccd4c434c10

> **Spoilers:** everything under `docs/` describes the game's full arc, including things a
> player should meet for the first time in play. This README deliberately does not.

## Documentation

| Doc | Contents |
| --- | --- |
| [CLAUDE.md](CLAUDE.md) | How to work on this repo — an index; the rules are in `.claude/skills/`. Codex reads it too, through `.codex/config.toml` |
| [docs/DECISIONS.md](docs/DECISIONS.md) | Where the history is — one file per decision under `docs/decisions/`, found with `tools/decisions.sh` |
| [docs/DESIGN.md](docs/DESIGN.md) | Pillars, core loop, win/lose conditions |
| [docs/MECHANICS.md](docs/MECHANICS.md) | Meters, movement, tuning constants |
| [docs/CITY.md](docs/CITY.md) | City generation, tile types, calm zones |
| [docs/EVENTS.md](docs/EVENTS.md) | Event catalogue, telegraphing, scheduling |
| [docs/GRAPHICS.md](docs/GRAPHICS.md) | Graphics assets, current runtime uses and prepared milestone parts |
| [docs/NARRATIVE.md](docs/NARRATIVE.md) | Act structure, side content, endings — **spoilers** |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | How the code is laid out: the crates, the order of a step, what draws the picture |
| [docs/TELEMETRY.md](docs/TELEMETRY.md) | What a run writes down, and how to read it |
| [docs/TODO.md](docs/TODO.md) | The queue: open work only; each entry is a folder under `docs/todo/` whose `README.md` opens with its priority band, each item a file, and `tools/queue.sh` prints the order |
| [docs/REVIEW.md](docs/REVIEW.md) | What waits on a person; each thing to try is a file under `docs/review/` |
| `docs/playtests/` | One file per playtest, a player's own words on a date. Primary sources, never rewritten |

## Running

To play, there is nothing to install: [open it in a browser](https://nappy.josuakrause.com/). That address
plays the release `tools/root-release.txt` names, [/rc/](https://nappy.josuakrause.com/rc/) beside it the build of
`main`, and [/old/](https://nappy.josuakrause.com/old/) the game as it was built with Godot. While the release
named is a Godot one, that is what plays at the address itself, and the game in Rust plays at `/rc/`.

To build it and run it on your own machine (Linux x86_64 or a Mac) you need git,
[uv](https://docs.astral.sh/uv/) and [Node](https://nodejs.org/):

```sh
tools/game.sh serve --open                        # build, serve to this machine alone, open the browser
tools/game.sh serve --open --seed 12345           # a specific city
tools/game.sh serve --open --day 9 --invincible   # look at a later act
```

The first start fetches the pinned Rust, its libraries and Python, about 1 GB on disk, and builds;
a later start builds only what changed. It serves until Ctrl-C. A run is saved at the plain address
alone: with any flag it is a day tried out. A Mac also needs Apple's command line tools for their
linker (`xcode-select --install`); `brew install uv node` installs the other two.

## Controls

| Input | Action |
| --- | --- |
| Arrow keys / WASD | Walk |
| Hold Shift | Run (raises excitement) |
| Space | Begin, on the title screen; continue, on the between-days screen and from the pause |
| Esc | Pause, and carry on again |
| R | Start the run again — from the pause screen |
| P (or F9) | Save a picture of the screen as a download and note it in the run log. A debug key, not a game feature — see `docs/TELEMETRY.md` |
| B | Capture a three-second animation burst targeting 12 fps, saved as downloads (debug only) |
| M | In a debug build: show the map of the day over the screen, and take it away again. A tap on the map takes it away too, and `?layers=map` starts it on for a phone (`docs/TELEMETRY.md`, "The debug view") |

The game also pauses itself, the same way Esc does, the moment the window loses focus — Alt-Tabbing
away, a browser tab going to the background, or a phone sending the app away — and getting focus
back does not carry on for you; press continue when you are back. See `--no-focus-pause` below for
the override.

The game opens on a title screen with the street outside your own front door running behind
it, and a finished run goes back to it. With a save on disk, pressing start brings up the day
brief instead of starting the day outright.

## Saving

The run is saved automatically, in the browser — when a day starts being played, and when the day brief or the
end-of-day message comes up — so closing the game and opening it again picks the run back up at
the title, ready to continue rather than losing anything. There is no save button, no slot and no
menu; a small symbol in the corner marks each write. A game closed in the middle of a day comes
back at that day's dawn and costs a nerve, the same as losing the day outright; a game closed
between days, or at the day brief before continuing past it, comes back at the same screen for
free. Holding restart, on the pause screen or the day summary, clears the save and starts over.
See `docs/MECHANICS.md`, "Saving and resuming".

## Dev flags

The flags go after `tools/game.sh serve`, `shot` or `burst`, which turn them into the words of
the page's address; the words themselves are taken too (`"day=6&seed=4711"`). A flag that is
unknown, lacks its value or has a value of another form is refused before anything is built. The
list of flags is one table in `game/crates/rows/src/dev_flags.rs`, which the three commands read, and
`--help` on any of them prints what it takes. A release build answers to no flag from its address but
those marked below, behind `?debug=1`.

`tools/game.sh shot OUT.webp [seconds]` keeps one still from a headless Chrome, `seconds` of the
game after she can walk, and `tools/game.sh burst FOLDER [seconds]` a row of pictures, which
`tools/clip.sh` makes a clip of; both at 1280x720 or at `RESOLUTION=WxH`, both needing Chrome and Node
22 or later, and both stepping the game rather than timing it, so the same words give the same pictures.
They alone take `--press KEY SECONDS` and `--walk north|south|east|west|<script>`, which moves her:
`2s3e` is two seconds south then three east, `1.5p` stands, a capital letter such as `2S` runs, and
`3@45@` is three seconds at a bearing, in eighths of a turn.

| Flag | Effect |
| --- | --- |
| `--seed N` | Regenerate a specific city (also reachable, for a positive integer only, as a release web build's own `?debug=1&seed=N`) |
| `--day N` | Start on a later day, to look at a later act (also reachable on a release web build's own `?debug=1&day=N`, clamped the same way) |
| `--daylight SHARE` | Start the day with this share of its light and its clock left, `1` at dawn, `0.05` near dusk; with `--invincible` the light stays there |
| `--day-length N` | Compress the day, for dusk and the timeout loss (also reachable on a release web build's own `?debug=1&daylength=N`) |
| `--meters S E` | Seed the two meters, to screenshot a UI state (also reachable on a release web build's own `?debug=1&meters=S,E`) |
| `--chargers W R` | A charger's warning of `W` seconds and every notice radius at `R` times the one its row is written with (also reachable on a release web build's own `?debug=1&chargers=W,R`). It is for trying other numbers by playing them (inbox #834 in minty-dolphin), which the game does not do yet: only the developer readout reads it, and every charger is played with the shipped timing |
| `--block WxD` | Lay the city out on blocks `W` tiles wide and `D` deep, 10 to 14 each way (the game's is `10x12`). This and the six flags below try the city's proportions by playing; they combine, `docs/CITY.md`, "The sizes are settings", has the ranges and three commands to try, and each is also reachable on a release web build's own `?debug=1&block=10x13` |
| `--tile WxH` | A tile inside a block, `W` px wide and `H` high, each an even number from 28 to 48 (the game's is `32x32`) |
| `--streets-up S,R` | A street running up the screen: sidewalks of `S` px and a road of `R` (the game's is `80,128`) |
| `--streets-across S,R` | The same of a street running across the screen (the game's is `72,96`) |
| `--house-rows N` | Buildings at least `N` rows of tiles deep: 2, 4 (the game's) or 6 |
| `--archways N` | The ways into a courtyard, 1 (the game's) or 2 |
| `--roof-reach N` | A roof drawn `N` px over the sidewalk behind its building, 0 to 32 (the game's is `16`) |
| `--up-the-screen S D` | How fast she goes (`S`) and how far reaches go (`D`) up and down the screen beside sideways, each from 0.4 to 1 (also reachable on a release web build's own `?debug=1&up-the-screen=S,D`). At `0.643 1` she is seen to walk 80 px a second up or down where she walks 124 across. Only her walk follows `S`, and nothing follows `D`; the shipped pair is `1 1`. A number outside the range is refused by the commands; in the address it is ignored, and the readout says so |
| `--force <event id> [seconds]` | Hand out **only** that row, over and over, every `seconds` (default 6) of walking — for looking at one encounter rather than one city. Bypasses `first_day` and the day's budget; `--seed` and `--day` still decide everything around it |
| `--pelican` | Draw every cyclist as the pelican that is otherwise about one rider in 400 — a picture only, nothing about the riders changes. `--force cyclist --pelican` sends one every few seconds |
| `--touch` | Force the touch control scheme, for a desktop screenshot of it |
| `--lead-grows ACROSS [DOWN]` | How much further the camera leads her the longer she keeps going one way, in px of the street: `ACROSS` the screen, from 0 (none) to 125, and `DOWN` it, from 0 to 45, the way up following the way down. The game's own reach where the flag is not given, and its own reach down where only `ACROSS` is. Whole numbers; any other is refused before anything is built |
| `--steady-camera` | Her camera looks from the tick's own place, with no easing and no physics interpolation: what a run without a screen plays, so a browser shows the camera such a run has; what she can see is decided from the place the camera held on the tick with or without it |
| `--controls joystick\|joystick-left\|joystick-right\|tap` | Force a control scheme, the command-line half of the page's own `?controls=` (which also reaches a release web build behind `?debug=1&controls=`); `joystick` and `joystick-left` steer from the left, `joystick-right` from the right, the way the title's two joystick buttons choose |
| `--layers 1,3,5,6,7` | Set which debug layers start on — `1` fields, `2` shadows, `3` bounding boxes, `5` the day's routes, `6` the spike view (the frame-time graph), `7` every live event's own route — for a reproducible still (also reachable on a release web build's own `?debug=1&layers=1,3,5,6,7`) |
| `--debug` | Turn the developer readout on, in a release build too (also reachable as a release web build's own `?debug=1`), and opens the door every "also reachable" flag above and below reads through — `?day=`, `?invincible=`, `?layers=`, `?controls=`, `?escape=`, `?meters=`, `?chargers=`, `?block=`, `?tile=`, `?streets-up=`, `?streets-across=`, `?house-rows=`, `?archways=`, `?roof-reach=`, `?up-the-screen=`, `?steprate=`, `?daylength=`, `?blackout=`, `?buildingflashgap=`, `?framerecord=`, `?seed=`, `?skip=` and `?dpr=` (a cap on the device pixel ratio, web only). Everything else that drives input, takes a picture or writes a file, `--force` among them, has no release-page door at all, except that `?framerecord=1`'s record reaches the visitor through the browser's download when they tap **Save the frames**. A fixed "DEBUG MODE ON" note stays on screen for the whole session, and nothing removes it |
| `--skip events\|crowd` (comma-separated, any order) | Leave the drawing of every live event (`events`) or of every walker and car (`crowd`) out, to read its cost on a device that has no probes of its own. Honoured only while the readout is on (`--debug` or a release web build's own `?debug=1&skip=events,crowd`), and the readout's own `skip` line names what is off. `shadows` and `motion` are refused |
| `--invincible` | Nothing ends the day — crying and a hard fail leave it running, the clock never moves and the excitement meter never rises; a won day still ends normally. Marked on the HUD and in the run log so no capture from it reads as a real run (also reachable on a release web build's own `?debug=1&invincible=1`) |
| `--no-focus-pause` | Turn off the pause the game otherwise opens when the window loses focus (also reachable on a debug build as `?nofocuspause=1`) |
| `--no-save` | Neither read nor write the player's save. Any flag or word of the address already does this, so this is the one to reach for when no other is wanted (also reachable on a debug build as `?nosave=1`) |
| `--spikes` | Start with the `6` debug layer on, the rolling bar graph of the last 240 frames' own lengths (`docs/TELEMETRY.md`, "The debug view"), independent of `4`, the readout's own key. The run log holds no `spike` line of this game |
| `--start-escape [stairwell:left\|stairwell:right\|lobby\|basement\|floor:1\|city]` | Start straight in the escape sequence instead of the title and a day: the building, optionally at one of its other five parts, or `city` for the second section on its own. A release web build takes `?debug=1&escape=1` (always the default start, her own floor) |
| `--blackout` | Treat the city as sabotaged for the blackout alone: every lit window, traffic light, street lamp and loudspeaker mast goes off in one frame once she is `BLACKOUT_DISTANCE`, 512px, from the power station (at once, from a start that far away), on whatever day `--day` names. No task, ending or save sees a sabotage (also reachable on a release web build's own `?debug=1&blackout=1`) |
| `--building-flash-gap S` | The least gap in seconds between two flashes of the escape building's windows, `0` (the default) for none, the building's own timing; `0.4` is the gap the city's flashes keep, so the two can be played side by side with `--start-escape`. Anything that is not a number of zero or more is ignored with a warning (also reachable on a release web build's own `?debug=1&buildingflashgap=S`) |
| `--escape-bag A\|B\|C\|D\|E\|F\|G` | Which marble bag the escape's city is drawn from (`ESCAPE_BAGS` in `game/crates/rows/src/day_spec.rs`), to play the measured bags against each other: `E`, the default, holds 11 trucks, 8 explosions, 3 vans, 2 roadblocks and 1 empty marble, drawn about two and a half times over the escape, the trucks and vans owed to the event director and not a street's marble; `F` is the 36, 26, 3, 2 and 1 whose plan draws less than one bag; `G` is `E` with 2 vans and 1 roadblock (11, 8, 2, 1 and 1), which holds as many empty marbles as roadblocks; `D` is the 14, 12, 3, 2 and 1 empty marble the default was; `A` is the bag the escape shipped with (10, 8, 3, 2 and 9 empty); `B` the player's order with the freed marbles spread over the other rows (13, 11, 4, 3, 1); `C` the bag of `A` drawn twice a street. Anything else is ignored with a warning (also reachable on a release web build's own `?debug=1&escapebag=X`) |
| `--title` | Open on the title screen even where it is skipped, as for a still from `shot` or `burst` |
| `--no-title` | Skip the title screen (`shot` and `burst` do unless `--title` asks for it) |
| `--no-telemetry` | Do not write a run log |
| `--frame-trace` | Keep the time of every picture and the counters beside it; **Save the frames**, a link in the page's bottom left corner, saves them as JSON. Independent of the log and debug layers; see `docs/TELEMETRY.md`, "Raw frame traces" |
| `--frame-record` | Keep every picture's time by system for the last few minutes of play, slow ones marked, and put the last slow one's three largest costs on the readout; **Save the frames**, a link in the page's bottom left corner, saves the record (also reachable on a release web build's own `?debug=1&framerecord=1`). See `docs/TELEMETRY.md`, "Per-system frame records" |
| `--step-rate S U` | How many times as quickly the parent steps as their own legs ask, walking with the stroller: `S` going sideways and `U` going up and down the screen, each from 0.25 to 4 (also reachable on a release web build's own `?debug=1&steprate=S,U`). `1 1` is the game as it ships: about 1.9 steps of each foot a second at a full walk, at which a foot going sideways stays where it is put down, and going up and down slides. `1 1.5` steps half as quickly again up and down. Only the drawing: nobody goes faster or slower, and running and carrying the baby are left as they are |
| `--player-view` | Draw the frame a player would see — the release build's own HUD — with the developer readout off unless `--debug` also asks for it; the debug layers, route lines and frame graph already default off. |
| `--parent mother\|father` | Force which parent's presentation the run shows, instead of the roll the run would otherwise make from its seed — an unrecognised word is refused with a warning and treated as not given, so a shot of the wrong parent never passes as silently the right one |
| `--hard` | Begin the fresh run in hard mode — no checkpoints, the last nerve is the bad ending, and the escape spends nerves — with the title's Hard Mode checkbox opening checked, so `--title --hard` photographs it; a start that never reaches the title plays hard mode too |
| `--nerves N` | Begin the fresh run with `N` nerves (1 to 5) instead of five, so the first loss reaches what the last nerve does: a normal run back at its checkpoint, a hard run at its bad ending. Anything else is refused with a warning and treated as not given |
| `--tasks N` | Begin the fresh run with `N` tasks of the resistance counted (0 to 8), so a late day can be looked at with any count. Five or more also offers the last night's sabotage, since that reads the same number. A lost day keeps the count, but a run whose last nerve sends it back before it has reached a checkpoint starts again with none. Anything else is refused with a warning and treated as not given |

The game does not act on these flags of the table yet, and the commands refuse them: `--spawn`,
`--follow`, `--route`, `--overview`, `--zoom`, `--zoom-out`, `--ending`, `--reloaded`,
`--ground-mode`, `--polygon-shadows`, `--web`, `--screenshot`, `--after`, `--smooth-walk`, `--flee`,
`--tap`, `--quit-when-still`, `--caption`, `--title-card`, `--recipe`, `--recipe-mode`,
`--recipe-validate`, `--recipe-manifest` and `--recipe-draft`; `serve` refuses `--walk` and `--press`
too. A walk recorded as a video, to watch a run (PLAYTEST-139 11), and a trailer rendered from the
game (PLAYTEST-139 1) are wanted and are not there yet. Staged scenes are played by
`tools/game.sh scenes`, see [Scene recipes](docs/SCENE_RECIPES.md).

A web page opened with `?starttimes=1` shows the seconds from the page's opening until its city
stood and until she could walk, with a button that saves them; it needs no `?debug=1`. See
`docs/TELEMETRY.md`, "The page's start, in seconds".

## Run logs

A run log is a plain-text trace of what happened, in order — what was shut, where the player went,
what came near, how the day ended. A page that is there to be tried keeps one, the one
`tools/game.sh serve` serves and the candidate at `/rc/` alike, and **Save the log**, a link in its bottom
left corner, saves it as a text file. The release's page keeps none.
[docs/TELEMETRY.md](docs/TELEMETRY.md) says what the entries mean.

For animation feedback, press **B** in debug play. The burst is downloaded as numbered pictures and a
file of their times; `./tools/clip.sh "path/to/burst-folder"` turns a folder that holds them under
the names `burst.json`, `frame-0001.png` and so on into an animated WebP beside it. P takes a single
picture.

The published page also counts anonymous GoatCounter events for how far a run gets — a day begun
and how it ended, a task done or skipped, the ending reached — never a seed, a position or
anything that could tell visitors apart, and nothing at all on a debug build or behind `?debug=1`.
See [docs/TELEMETRY.md](docs/TELEMETRY.md), "The page counts visits".

## Checking a change

```sh
tools/game.sh check               # the code's format and layering, the linter and every test
tools/game.sh check crowd         # the same for one crate, a folder under game/crates/
tools/game.sh test crowd          # that crate's tests alone
./tools/lint.sh                   # the docs, for sentences that go stale on their own
./tools/pycheck.sh                # the Python under tools/: ruff, mypy, its unit tests (needs uv)
```

## License

The **code** — `game/`, `src/`, `tests/`, `tools/`, the project configuration — is [MIT](LICENSE). The
**game** — the art under `art/`, the documents under `docs/`, the title, the narrative and its
characters — is [Creative Commons Attribution-NonCommercial-NoDerivatives 4.0 International (CC
BY-NC-ND 4.0)](LICENSE-ASSETS): read it, share it unmodified with credit, do not sell it, do not
publish a changed version. Build with the code freely; do not re-publish the game. See
[LICENSE.md](LICENSE.md) for how the two licenses fit together in plain language.
