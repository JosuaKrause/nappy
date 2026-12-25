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

`tools/web-template/patches/cases/` asks for every way a method's name can come to mean another function.

- **The stock engine and the patched one give the same answers**, 26 of 26 right (`results/answers.txt`, the patched one's; the
  stock one's is the same to the byte). Godot's own Linux release gives them too.
- **The patch as the investigation first measured it gives two wrong ones** (`results/answers-of-the-first-form.txt`): a script that no
  longer compiles went on answering, and an object whose script has a `free()` of its own that had been used as a setter was not
  freed. The game does neither. The patch that is built in gets both right.

## What it saves

**With the cars in a tick is about 11 in 100 cheaper and a picture 8; without them a tick is about 9.** Eight pairs of runs of day 1,
both walks, each walk with either engine first (`results/times.txt`, `results/runs.txt`).

| 200 people and 34 cars, ms | today's engine | with the patch | the eight pairs |
|---|---|---|---|
| a tick | 16.14 | 14.38 | 0.85 to 0.92 |
| of it the crowd | 10.64 | 9.44 | 0.84 to 0.91 |
| of it the events | 2.90 | 2.52 | 0.84 to 0.89 |
| a picture | 6.47 | 5.93 | 0.87 to 0.97 |

- **The order does not matter**: the tick's four pairs with the patch first give 0.85 to 0.92, the four with today's engine first 0.87 to 0.90.
- **Without the cars** the pairs give 0.86 to 0.92, but for one of 0.70 in which today's engine was slowed by
  something else (walk a, fourth round). The table's mean of 0.87 has that pair in it.
- **Without the cars a picture shows no saving in the sum**: its script parts are cheaper, and the wait after it is about 1 ms longer in every
  pair. Work and picture together then end inside a 60th of a second, so it reads as idle time until the browser's next picture. That was
  not looked into.
- **The investigation's 13 in 100 is not reached here** (`docs/evidence/sunny-ibis-the-same-code-faster-2026-12-25/`: two pairs, the
  patch first in both, on an earlier commit of the game). Its patch and this one cost the same (`results/times-first-form.txt`: 1.00).
- **The download grows by 866 bytes** packed, 928 unpacked (`results/sizes.txt`).

## The interpreter built for speed, not built in

`gdscript_vm.cpp` alone with `-O3` in place of `-Os`, on top of the patch: 2 in 100 off the tick with the cars in and 3 without, four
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
