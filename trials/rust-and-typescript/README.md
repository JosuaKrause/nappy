# The walking people in Rust and in TypeScript

A test page of its own, at `https://nappy.josuakrause.com/rc/trial/`, that measures on a phone what leaving Godot would
bring: how soon something is seen, and what the same step costs. It is a trial and no part of the game.

## What runs

People walk the sidewalks of a generated city round a camera that goes round four blocks at her walking pace, 30 steps a
second: 200, 400 and 800 of them, beside twelve figures that keep their course and are walked round, as an event's figure is.
The step is the crowd's own: `LaneMover.step()` and `goes_on_quietly()` with `WalkerStrategy`, `LanePlan`,
`WaitAtTheCurb`, `CurbPlaces`, `CrowdLanes`, `CrowdField`, `ClearGround` and `SeparationPass`, in the order of
`Crowd.step()`. Cars, events, closures, red lights, her, the meter, the shadows and the marks are not in it.

`data/slice.bin` holds the ground, the people's start, the figures and the camera's way. `data/busy.bin` is a second start for the
proof alone: another city, with fifty figures that walk over every corner round the camera. `data/truth-*.bin` say where Godot's own
classes have everybody at each of 60 seconds, and how long each one's plan (`LanePlan`) still holds. `build.sh` refuses to build pages of
a port that differs in one of them, compared bit for bit (a place is 32 bits wide as Godot's `Vector2`, every other number 64).

**What that holds:** these places and plans, from these two starts, for a minute each. So the ports do the same work in the runs
that are timed, which is what the comparison needs. It does not hold every rule in them: a number that only matters in a rare moment can
be off by a little and nothing differs. The gap somebody at the curb leaves behind another when he makes room (14 px) taken as 15 px
is one such change it does not catch.

## The folders

- `godot/`: the slice on the game's classes, which gives the places the ports are held to, and `make_slice.tscn`, which writes `data/`:
  `godot --headless --path . res://trials/rust-and-typescript/godot/make_slice.tscn`
- `rust/`, `typescript/`: the two ports. Rust uses no crate.
- `shared/`: loading, WebGL, the measuring and the start page, which opens each part in a frame of its own. `pages/`: the HTML.
- `built/`: what is published. It is committed, so that no deploy needs a Rust toolchain; `check_built.py`, which CI runs,
  fails when it is not of these sources.

## What is measured

- **Every file of every page comes over the net**: its address has the run and the page in it and is used once. The record names each
  file and where the browser says it came from, and the table says so where a figure mixes the two. The connection to the server is already
  open from the start page, so the time for that is in no figure.
- A figure of a part during which the page was hidden, or the phone slept, does not count and the table says so.
- A file that does not load is asked for once more. Without the ground or the code the part ends and says why; without a sheet of
  pictures it goes on without the people of that sheet.
- The step is timed in measurements of about 12 ms (600 steps at the most), since a phone's clock may tell only whole milliseconds. Its
  "longest" is the longest measurement, not a single step.
- The canvas is the window in the screen's own px, as the game's is (1008 by 1824 on the player's phone), with the game's view of 640 by 360
  as large as fits it, turned a quarter on a phone held upright as the game turns its own. The record holds the size.
- The time of the drawing is the processor's part alone, for the people in view.
- All runs stay in the browser's own store and are saved in one file.

## Building

`./build.sh` fetches the pinned tools into a folder of their own in the home directory, proves both ports, and writes
`built/`. The tools are Rust 1.101.0 (MIT or Apache 2.0), esbuild (MIT) and TypeScript (Apache 2.0); nothing of the last two is
in the pages, and of Rust only its standard library.

## Removing all of it

Revert the pull request that brought it. By hand: delete `trials/`, the `--trial` line in `.github/workflows/deploy.yml`, the step
"The trial's built pages belong to their sources" in `.github/workflows/ci.yml`, `--trial` with its tests in
`tools/assemble-site.py` and `tools/test_assemble_site.py`, and the words on it at `assemble-site.py` in `docs/ARCHITECTURE.md`.

`measured/` holds four runs at the size of the player's phone in Chrome on a PC, drawn by software: two without limit (`free`) and two at 10 Mbit/s with the
processor slowed four times (`slow`), each pair in both orders of the pages. Each file holds both runs of its pair.
