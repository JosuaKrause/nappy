# The page's engine keeps which function a method's name means

**Why it is here:** the release page's build of Godot carries a patch (`tools/web-template/patches/`). These files say that the game
does the same with it, that a wrong answer would be found, and what it saves.

**The claim and its limits.** Every figure is from headless Chrome 159 on one desktop, with other work running beside it. **Nothing was
measured on a phone.** "The same" is what five replays and the cases compare, and nothing beyond them.

## The game does the same

**On every tick of five replays, the engine with the patch and the one without gave the same**: the place, heading and speed of
everybody in the crowd, the cars' carets, each event's place, caret and landed points, every rim, her place and her excitement
(`results/same.txt`: 0 ticks differ in each of the five kinds). Both pages load the same pack.

| Replay | ticks | how far it carries |
|---|---|---|
| day 1, walk a and walk b | 2150 and 1918 | the whole walk, the cars in |
| day 3, walk a | 2150 | about 300 ticks; then the day is lost and the crowd stands |
| day 9, walk a | 2150 | about 900 ticks |
| day 13, walk b | 1918 | about 580 ticks |

The walks were made on day 1, so on the later days she walks into what ends the day. How far a replay carries is read from how many
different ticks it has (`distinct`). The page ran with `--fixed-fps 60`, so that pictures and ticks alternate the same way in both.
The three errors a replay counts are the test page's own, which has no icon and no audio worklets; both engines have them.

## A wrong answer would be found

`tools/web-template/patches/cases/` asks for the known ways a method's name can come to mean another function.

- **The stock engine and the patched one give the same answers**, 30 of 30 right (`results/answers.txt`, the patched one's; the
  stock one's is the same to the byte).
- **The patch as the investigation first measured it gives six wrong ones** (`results/answers-of-the-first-form.txt`), of three kinds: a
  script that no longer compiles went on answering; an object whose script has a `free()` of its own that had been used as a setter was
  not freed; and a class of Godot's that answers its own calls (a script, a native class as a value, an object of the page) was passed
  over for the script on it, in four cases. The third was found by the review of pull request 2862, in this patch too, and mended. The
  game does none of the three.

## What it saves

**With the cars in a tick is about 10 in 100 cheaper, 8 without the one disturbed pair.** Eight pairs of runs of day 1 with the patch as it is
built in, each walk twice with either engine first (`results/times.txt`, `results/runs.txt`), ms, the machine's load 6 to 12:

| | today's engine | with the patch | share | the eight pairs |
|---|---|---|---|---|
| a tick, 200 people and 34 cars | 16.63 | 15.01 | 0.90 | 0.77 to 0.98 |
| a picture, with the cars | 6.67 | 6.37 | 0.95 | 0.79 to 1.09 |
| a tick, 200 people alone | 11.51 | 10.31 | 0.90 | 0.85 to 0.96 |
| a picture, without the cars | 6.38 | 6.77 | **1.06** | 0.97 to 1.13 |

- **One pair is disturbed** (walk a, second round): today's engine ran slower than in any other run with the cars, 18.36 ms a tick. Without
  that pair a tick with the cars is 0.92 and a picture 0.98.
- **Without the cars a picture is 0.4 ms longer.** The page's wait after a picture grows from 0.40 to 1.11 ms, and the scripts' part is
  shorter. Work and picture together then end inside a 60th of a second, so it reads as idle time until the browser's next picture. That was
  not looked into.
- **Before the mend** eight other pairs, on a quieter machine, gave 16.14 to 14.38 ms for a tick with the cars (0.89), 11.65 to 10.13
  without (0.87, and 0.90 without a pair in which today's engine was slowed by something else), and 6.47 to 5.93 and 6.47 to 6.82 for a
  picture (`results/times-before-the-mend.txt`). The mend adds one look at a flag to a kept call. Whether it costs anything was not
  measured apart: the two sets of runs do not tell it from the machine.
- **The investigation's 13 in 100 is not reached here** (`docs/evidence/sunny-ibis-the-same-code-faster-2026-12-25/`: two pairs, the
  patch first in both, on an earlier commit of the game). Its patch and this one before the mend cost the same (`results/times-first-form.txt`: 1.00).
- **The download stays as large**: 1,136 bytes more unpacked, 752 fewer packed (`results/sizes.txt`).

## The interpreter built for speed, not built in

`gdscript_vm.cpp` alone with `-O3` in place of `-Os`, on top of the patch before its mend: 2 in 100 off the tick with the cars in and 3 without, four
pairs, for 7,107 bytes more to download (`results/times-interpreter-for-speed.txt`). A picture gains nothing. It needs a second change
to the engine's source, in its build file.

## How to run it again

The harness is `docs/evidence/sunny-ibis-phone-time-2026-12-25/probe/`; `probe/replay.gd` here takes the place of its own, with a digest
for each kind in place of one for all.

1. In a copy of the game: `python3 probe/patch.py <copy> --bare`, `tools/check.sh`, `godot --headless --path <copy> --export-pack Web game.pck`.
2. For each engine a page with its `godot.js` and `godot.wasm` as `index.js` and `index.wasm`, and the same `index.pck`. For the
   comparison `"args":["--fixed-fps","60"]` in the page's `GODOT_CONFIG`; for the times no arguments.
3. The comparison: `node run.mjs --site <page> --query "?way=a&day=1&force=0&plain=1" --out out/<name>.json --dpr 1 --nodraw --plan "until:[pt] done;wait:500"`,
   then `python3 probe/samedigest.py <name> <name>`. The times: the same with `"?way=a&plain=1"`, then `docs/evidence/sunny-ibis-the-same-code-faster-2026-12-25/probe/table.py`.
4. The cases: `tools/check-web-engine.sh --browser <chrome> --output <new folder>`, with `--template <zip>` for another engine.

## Commits

- The game in the replays: `3a72a0cf107b0d8dc4468c3093925213f34284af`. The engine: Godot 4.7.2 at `ed1daf0bf001b61586d9930840f2f1394092c079`,
  Emscripten 4.0.20, SCons 4.9.1.
- Today's engine was built from the pins without the patch and is, to the byte, the one the page serves.
- The first form of the patch: `aaf59730803ec3d8c6ca89e47706635d895fd88a` of pull request 2861 (`refs/pull/2861/head`).
