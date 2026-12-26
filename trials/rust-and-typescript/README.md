# The walking people in Rust, in TypeScript and in Godot

A test page of its own, at `https://nappy.josuakrause.com/rc/trial/`, that measures on a phone what leaving Godot would
bring: how soon something is seen, and what the same step costs. It is a trial and no part of the game.

## What runs

People walk the sidewalks of a generated city round a camera that goes round four blocks at her walking pace, 30 steps a
second: 200, 400 and 800 of them, beside twelve figures that keep their course and are walked round, as an event's figure is.
The step is the crowd's own: `LaneMover.step()` and `goes_on_quietly()` with `WalkerStrategy`, `LanePlan`,
`WaitAtTheCurb`, `CurbPlaces`, `CrowdLanes`, `CrowdField`, `ClearGround` and `SeparationPass`, in the order of
`Crowd.step()`. Cars, events, closures, red lights, her, the meter, the shadows and the marks are not in it.

**Rust and TypeScript** run it as ports, each on a page that holds nothing else. **Godot** runs it on the game's own classes in the
game's own page: the start page opens `/rc/?debug=1&trial=walking`, the game loads as always, and once its title is seen the
scene is taken off the tree and the same people are stepped alone (`src/dev/walking_trial.gd`, `src/dev/walking_slice.gd`). So its figure is the published
engine's, on the build of `main` that is up.

`data/slice.bin` holds the ground, the people's start, the figures and the camera's way. `data/busy.bin` is a second start for the
proof alone: another city, with fifty figures that walk over every corner round the camera. `data/truth-*.bin` say where Godot's own
classes have everybody at each of 60 seconds, and how long each one's plan (`LanePlan`) still holds. `build.sh` refuses to build pages of
a port that differs in one of them, compared bit for bit (a place is 32 bits wide as Godot's `Vector2`, every other number 64).

**What that holds:** these places and plans, from these two starts, for a minute each. So the ports do the same work in the runs
that are timed, which is what the comparison needs. It does not hold every rule in them: a number that only matters in a rare moment can
be off by a little and nothing differs. The gap somebody at the curb leaves behind another when he makes room (14 px) taken as 15 px
is one such change it does not catch.

**Godot's places are looked at in every run**, since the game's walking can change after the ports were made: after its timed steps it
goes on to the next full second, or for the whole minute anew where it was timed past one, and the start page compares where all stand
with `built/places.json`, the sums of the proofs' places. Where they differ the page says that the time does not compare.
Then the data and both ports have to follow the game.

## The folders

- `godot/`: `make_slice.tscn`, which writes `data/` with the slice on the game's classes, which gives the places the ports are held to:
  `godot --headless --path . res://trials/rust-and-typescript/godot/make_slice.tscn`
- `rust/`, `typescript/`: the two ports. Rust uses no crate.
- `shared/`: loading, WebGL, the measuring and the start page, which opens each part in a frame of its own. `game.ts` is what the
  start page does for the game's page. `pages/`: the HTML.
- `built/`: what is published. It is committed, so that no deploy needs a Rust toolchain; `check_built.py`, which CI runs,
  fails when it is not of these sources.

## What is measured

- **Every file of every page comes over the net**: its address has the run and the page in it and is used once. The record names each
  file and where the browser says it came from, and the table says so where a figure mixes the two. The connection to the server is already
  open from the start page, so the time for that is in no figure. Of the game's page the start script and the picture (0.08 MB of 29.5)
  keep their address and may come from the cache.
- A figure of a part during which the page was hidden, or the phone slept, does not count and the table says so.
- A file that does not load is asked for once more. Without the ground or the code the part ends and says why; without a sheet of
  pictures it goes on without the people of that sheet. The game's page asks for its own files as it always does.
- **A game's page that does not come ends Godot's part with the reason, gives the screen back and leaves the other two figures**: at once
  where the browser or the game's page says that something did not load, after 60 seconds where no page comes, after 300 without a sign while it loads
  and after 100 once it steps.
- **Godot's part fetches 29.5 MB anew with every run**, which the page says before the tap; a tick leaves it out. The order then turns among the runs with
  the same parts.
- The step is timed in measurements of about 12 ms (600 steps at the most), since a phone's clock may tell only whole milliseconds. Its
  "longest" is the longest measurement, not a single step. All three take it by the same numbers (`HOW_TO_MEASURE`), each count from its start,
  after 60 steps that are not counted, with nothing drawn. The limits are the same and so the steps are not: six seconds held 480 to 2100 of
  Godot's here (80 to 388 slowed) and the ports always came to their 6000, and a measurement is 1 to 5 steps long in Godot and 10 to 520 in the ports, so Godot's middle is nearer to that
  of a single step. In the editor's build no stretch of the slice's first 6060 steps stood out from what two runs differ by anyhow.
- The canvas is the window in the screen's own px, as the game's is (1008 by 1824 on the player's phone), with the game's view of 640 by 360
  as large as fits it, turned a quarter on a phone held upright as the game turns its own. The record holds the size.
- The time of the drawing is the processor's part alone, for the people in view. Godot's is not measured: the game draws its crowd
  its own way.
- The parts run in the order Rust, TypeScript, Godot, and the other way round in every second run.
- All runs stay in the browser's own store and are saved in one file.

**Godot's start is the whole game's, the others' is this slice's**, so the two do not compare. The page shows it in lines of its own, from the
moment the page is asked for: its own first picture, the engine and the game downloaded, the engine ready (its line about the graphics), the game's
scripts read and its city built (the game's line about it), and the title seen.

## How far the step's figure carries

**The slice is 43 to 50 in 100 of what the game's crowd costs in a step without cars, and 27 to 29 in 100 with 34 cars**: 2.7 to 2.9 ms
against 5.8 to 6.4 and 9.8 to 10.2, medians for 200 people on day 1, the game's frame record and the slice in turns in one Chrome on a PC, four times, at a
load of 11 to 15 on 24 threads (`measured/share-of-the-crowds-step.json`). In a fifth try, at a load of 19, it was 55 and 32.
On the player's phone the crowd costs 5.8 to 6.9 ms a step without cars and 11.0 to 14.4 with 34 cars (records of 2026-12-26). So of a step
with cars at least two thirds is work this trial says nothing about, and the events, the baby's meter, the halo, the scenery and the renderer come on top.
**The ratio of the table is no ratio of the whole game.**

**A person is a few numbers in the ports and a node of the scene tree in Godot**, and moving the node is in Godot's step.

## What it costs the game

A page without `?debug=1&trial=walking` loads neither script and reads nothing for it but the page's query, which it reads anyway. The
download grows by 10 KB of 22.2 MB. The ground and the way of measuring come from the start page. A page opened by hand with that query is the
game as always, without its save.

## Building

`./build.sh` fetches the pinned tools into a folder of their own in the home directory, proves both ports, and writes
`built/`. The tools are Rust 1.101.0 (MIT or Apache 2.0), esbuild (MIT) and TypeScript (Apache 2.0); nothing of the last two is
in the pages, and of Rust only its standard library.

## Removing all of it

Revert the pull requests that brought it. By hand: delete `trials/`, the `--trial` line in `.github/workflows/deploy.yml`, the step
"The trial's built pages belong to their sources" in `.github/workflows/ci.yml`, `--trial` with its tests in
`tools/assemble-site.py` and `tools/test_assemble_site.py`, and the words on it at `assemble-site.py` in `docs/ARCHITECTURE.md`. Of Godot's part:
`src/dev/walking_trial.gd`, `src/dev/walking_slice.gd` and `tests/test_walking_trial.gd`; what `rg 'walking_trial|trial=walking'` finds in `src/main.gd`,
`src/run_config.gd`, `src/dev/dev_flags.gd` and its word `"trial"` in the list of the page's flags, `tests/test_run_config.gd`,
`docs/ARCHITECTURE.md` and `docs/TELEMETRY.md`.

## Measured

`measured/chrome-pc-free.json` (four runs without limit) and `chrome-pc-slow.json` (two at 10 Mbit/s with the processor slowed four times), in Chrome 159 on a
PC with 24 threads at a load of 11 to 15, at the size of the player's phone, drawn by software, each order of the parts equally often. `the-tables.webp` is the page after
the last run of the first.

| Middle of a run, over the runs | Rust | TypeScript | Godot |
|---|---|---|---|
| 200 people one step | 0.022 to 0.026 ms | 0.042 to 0.047 ms | 2.74 to 2.98 ms |
| 400 people | 0.044 to 0.076 ms | 0.069 to 0.073 ms | 5.43 to 6.00 ms |
| 800 people | 0.084 to 0.132 ms | 0.139 to 0.148 ms | 11.1 to 11.5 ms |
| 200 / 400 / 800, slowed | 0.10 / 0.19 to 0.21 / 0.40 to 0.57 ms | 0.18 to 0.20 / 0.35 to 0.42 / 0.61 to 0.83 ms | 14.7 to 15.7 / 31 to 34 / 60 to 70 ms |

The start, from the moment the page is asked for: the ports show their ground after 0.05 to 0.23 s, slowed after 0.4 to 0.7 s. The whole game:

| Whole game in Godot | without limit | 10 Mbit/s, slowed |
|---|---|---|
| downloaded | 0.3 to 3.8 s | 24 to 25 s |
| engine ready | 0.7 to 4.1 s | 25 to 26 s |
| scripts read, city built | 6.9 to 9.3 s | 52 to 54 s |
| title seen | 12.7 to 15.0 s | 79 to 80 s |
