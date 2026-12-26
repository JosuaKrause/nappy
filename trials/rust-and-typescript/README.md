# The walking people in Rust and in TypeScript

A test page of its own, at `https://nappy.josuakrause.com/rc/trial/`, that measures on a phone what leaving Godot would
bring: how soon something is seen, and what the same step costs. It is a trial and no part of the game.

## What runs

People walk the sidewalks of a generated city round a camera that goes round four blocks at her walking pace, 30 steps a
second: 200, 400 and 800 of them, beside twelve figures that keep their course and are walked round, as an event's figure is.
The step is the crowd's own: `LaneMover.step()` and `goes_on_quietly()` with `WalkerStrategy`, `LanePlan`,
`WaitAtTheCurb`, `CurbPlaces`, `CrowdLanes`, `CrowdField`, `ClearGround` and `SeparationPass`, in the order of
`Crowd.step()`. Cars, events, closures, red lights, her, the meter, the shadows and the marks are not in it.

`data/slice.bin` holds the ground, the people's start, the figures and the camera's way; `data/truth-*.bin` where Godot's own
classes have everybody at each of 60 seconds. Both ports give the same places, compared bit for bit (a place is 32 bits wide
as Godot's `Vector2`, every other number 64). `build.sh` refuses to build pages of a port that does not.

## The folders

- `godot/`: the slice on the game's classes, which gives the places the ports are held to, and `make_slice.tscn`, which writes `data/`:
  `godot --headless --path . res://trials/rust-and-typescript/godot/make_slice.tscn`
- `rust/`, `typescript/`: the two ports. Rust uses no crate.
- `shared/`: loading, WebGL, the measuring and the start page. `pages/`: the HTML.
- `built/`: what is published. It is committed, so that no deploy needs a Rust toolchain; `check_built.py`, which CI runs,
  fails when it is not of these sources.

## Building

`./build.sh` fetches the pinned tools into a folder of their own in the home directory, proves both ports, and writes
`built/`. The tools are Rust 1.101.0 (MIT or Apache 2.0), esbuild (MIT) and TypeScript (Apache 2.0); nothing of the last two is
in the pages, and of Rust only its standard library.

## Removing all of it

Revert the pull request that brought it. By hand: delete `trials/`, the `--trial` line in `.github/workflows/deploy.yml`, the step
"The trial's built pages belong to their sources" in `.github/workflows/ci.yml`, and `--trial` with its tests in
`tools/assemble-site.py` and `tools/test_assemble_site.py`.

`measured/` holds four runs in Chrome on a PC, drawn by software: two without limit (`free`) and two at 10 Mbit/s with the
processor slowed four times (`slow`), each pair in both orders of the pages.
