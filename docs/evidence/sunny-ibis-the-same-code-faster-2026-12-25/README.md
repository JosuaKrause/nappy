# The same game, run faster: the engine, and one question of the crowd without its calls

**Why it is here:** the lag on the player's phone is nearly all GDScript. These figures say what the engine under the scripts can
give, and what one piece of the crowd costs in native code and as a script with its calls taken out, with no change to the game.

**The claim and its limits.** All of it was measured in headless Chrome on one desktop, with other work running beside it, on
day 1 alone. **Nothing was measured on a phone.** The runs with the patch below played the two walks to their end; no suite was
run on it, nor on the two forms of the car question. **The car question was measured with timers in the game, the templates
without.** The order in which two templates took their turns is not balanced everywhere, said with each lever.

## Each lever, alone and together

With 200 people and 34 cars, ms. Here: the desktop page, where a tick is 17.6 and a picture 7.3. The phone: 26.7 and 22.3
(the medians of its record of 2026-12-25); **its savings are reckoned**, each system's share here laid on its cost there
(`results/levers.txt`).

| Lever | here: tick, picture | phone, reckoned | download, packed | price in upkeep |
|---|---|---|---|---|
| **kept method lookup** | -2.3, -0.9 | -3.6, -2.0 | 0.5 KB | 70 lines of patch, put on again at every Godot update |
| engine built for speed (-O3) | -0.9, -0.2 | -1.3, -0.6 | 1.93 MB | none |
| **the car question as one flat script** | -0.5, not measured | -0.7, not measured | engine: none | one class written longer; every suite still runs it |
| the car question in native code | -0.7, not measured | -0.9, not measured | 12 KB | the same rule in two languages |
| lookup and flat question | -2.8, -0.9 | -4.3, -2.0 | 0.5 KB | as the two |
| lookup and native question | -3.0, -0.9 | -4.6, -2.0 | 12 KB | as the two |
| a template that loads extensions (1) | +1.4, +0.8 | +2.0, +1.1 | 1.27 MB | before any native code runs |

(1) Against Godot's own template without extensions, where a tick is 19.5 and a picture 8.8, not the 17.6 and 7.3 above.

- **A picture on the phone is reckoned over four of its six parts.** The renderer and the browser's own time, 9.5 of the 22.3, are
  left out. Counted in as well, the lookup would save 2.5, the build for speed 0.5, and extensions would cost 1.5.
- **The question's rows are what the crowd's tick loses in turns inside one run**, 4.1 and 5.5 in 100 of it, laid on the phone's
  crowd tick of 17.0. Those runs have timers in, with which the crowd's tick is 12.4 ms here against 11.0 in the lookup's runs.
  A tick is all the turns time.
- **The two "lookup and" rows are sums, not runs**: the question's saving added to the lookup's own, before rounding (3.625 and
  0.935 make 4.56 on the phone). Their picture is the lookup's alone. For the pair the crowd's tick was also measured in turns
  on both templates, each with the module and the timers: 12.4 ms without the lookup, 10.4 with lookup and flat question, 10.1
  with lookup and native question.

**None of it reaches 30 pictures a second.** The report of the phone's time (`docs/evidence/sunny-ibis-phone-time-2026-12-25/`)
reckons that after all its planned steps the phone takes about 23 ms a tick and 23 a picture, 13 or 14 pictures a second at full
speed. Laid on that, the lookup makes 19 and 21: **about 20 pictures at full speed in place of 13 or 14.**

## The kept method lookup

**The tick is 13 in 100 cheaper with the cars in, 11 without; a picture 12 with them.** The download grows by 484 bytes
packed. Two pairs of runs, both walks (`results/kept-method-lookup.txt`).

| Desktop page, 200 people and 34 cars, ms | today's template | with the patch | runs |
|---|---|---|---|
| a tick | 17.58 | 15.25 | 0.88, 0.86 |
| of it the crowd | 11.01 | 9.52 | 0.87, 0.85 |
| of it the events | 3.84 | 3.33 | 0.89, 0.85 |
| a picture | 7.26 | 6.37 | 0.90, 0.85 |

Without the cars a picture shows no saving in the sum (1.07 and 0.96), because the browser's own wait after it varied; its script
parts are 14 to 17 in 100 cheaper there too.

**The patched template ran first in both walks, so the order is not balanced out of the 13 in 100** (`results/loads.txt`). The
machine's load, averaged over five minutes, fell through the four runs from 14.2 to 11.6, so by that measure the patched run of
each pair had the busier machine, which would make the saving look smaller and not larger. What else going first may do was
not looked into, and no run of this table had today's template first. The car question's eight turns runs below had the order
the other way round, today's settings first each time, and the crowd's tick was again 13 in 100 cheaper with the lookup (10.8
against 12.4 ms); there the falling load favoured the lookup, and both templates carry the module and the timers. **The pull
request that builds the lookup in, from branch `perf-the-pages-engine-remembers-its-methods`, measures it again in both
orders.**

**What it does.** Where a script calls a method, the engine looks the name up in the script and then in every script above it,
at each call. The patch remembers the function by script and name. A call of an own method falls from 78 to 60 ns, one written
two classes up from 94 to 65 (`results/pieces-of-a-script.txt`).

**The patch** is `kept-method-lookup/godot-4.7.2-kept-method-lookup.patch`, against the source `tools/web-template/pins.env` pins.
It applies with `patch -p1` in the source's root. It is the code that was measured, and it is off unless `CALLS=1` is in the
environment of the build. All else was today's template: size optimization, thin LTO, the same module profile.

**Its licence is Godot's, not this folder's.** It is a change to Godot Engine, which is MIT licensed, Copyright (c) 2014-present
Godot Engine contributors, Copyright (c) 2007-2014 Juan Linietsky, Ariel Manzur; the notice stands at the head of the file. The
CC BY-NC-ND 4.0 license of `docs/` does not cover it, and the added lines are offered under the same MIT terms.

**What whoever builds it in has to look at:**

- **When it forgets.** The whole table is emptied when a script is cleared, freed or compiled again. **One place is not
  covered:** `~GDScriptFunction()` takes its own name out of its script's list, and whether a function is ever freed outside those
  three was not looked into. Nothing here is proven by a test.
- **It is for one thread.** The table is a plain static array. The template is built without threads.
- **The shortcut in `gdscript_vm.cpp` is left out of debug builds**, and there `GDScriptInstance::callp()` alone uses the table.
  It takes every instance whose language is GDScript for a script's own, which a placeholder is not; a release has none.
- **`_ready` is never kept**, since the engine does more than call it.
- Calls of static functions still search (80 ns).

**In Godot itself** it is not in 4.7.2 nor in 4.8, whose `GDScriptInstance::callp()` is the same search. Pull request 122088
there, an open draft that calls itself a proof of concept, **is another design that aims at the same cost**: a cache at each
place in a script that makes a call, for one type of receiver, which also covers engine and built-in calls, in some 470 added
lines. This patch is one table keyed by script and name; no line of 122088 is in it.

## The engine built for speed

**-O3 in place of -Os takes 5 in 100 off the tick with the cars in and 7 without, for 1.93 MB more to download** (7.18 to
9.11 MB packed, 29.1 to 40.9 MB unpacked). A picture is 1 to 3 in 100 cheaper. Four pairs of runs (`results/built-for-speed.txt`);
the build for speed went first in the first pass over both walks, today's in the second.

- **Starting** (`results/downloads-and-starts.txt`, four runs each): the engine's first line comes 0.1 s later, at 1.37 s, and day 1
  is started 0.9 s sooner, at 11.12 s (of it the day's own setup 0.75 s). The page was served from the same machine, so the
  larger download's time is in neither. **The time to the first picture was not measured.**
- **What it gives back:** the record breezy-tapir made the download smaller, and its trimmed engine is 2.9 MB smaller packed than
  Godot's stock one. -O3 adds 1.93 MB.
- **Already on today:** SIMD (`wasm_simd`, Godot's own default).
- **Full LTO** was not measured: its link was stopped (`SIGTERM`, after 20 minutes of the build). It is said to need more than
  7 GB; no file kept holds that figure.
- **The interpreter alone for speed**, with the core's own values and objects, was not measured: its link was stopped too, after 18
  minutes. It is said to need more than 4 GB, the most a build step here was allowed; no file kept holds that either.
- **Tail calls** are no build switch: the interpreter would have to be written anew as one function for each instruction.

## A template that can load extensions

Godot's stock template with extension support is 7 in 100 slower a tick with the cars in than the stock one without (runs 1.10 and
1.05), and 1.27 MB more to download (the engine and its script; 0.98 MB the engine alone), before any native code runs
(`results/stock-with-extensions.txt`). Its first line came at 1.87 s against 1.41, two runs each. It ran first in both walks.

## One question of the crowd, three ways

**Which:** `WayPastHer.of()` and `ask_to_set_off()`, what she means to the way a car will drive. It is the dearest piece of the
crowd's pass over the cars: about 5 cars a tick, and nearly all sums.

| Desktop page, us | the classes as they are | one flat script | native code |
|---|---|---|---|
| the question, a car | 160 | 52 | 8.6 |
| the same with the kept lookup | 142 | 47 | 8.0 |
| `Crowd._tell_the_cars_of_her()`, a tick | 1507 | 904 | 649 |
| the crowd's tick | 12,384 | 11,870 | 11,703 |

Turns of 24 ticks inside each run, four runs a template (`results/car-question-in-turns.txt`), **with the timers in**: they are
what times the question, and they make every figure in this table and the two lists below higher than without them. In all
four runs on today's template (with the module) both forms are under the classes in every row of this table.

**The runs that are less clear:**

- **Four earlier turns runs**, with a build beside them: the question and the crowd's pass over the cars show the same order, but
  **the crowd's whole tick was dearer with the flat form than with the classes in three of the four, and in their mean** (16.59
  against 16.40 ms). The native form was dearer than the classes in one of them.
- **Whole runs with one form each** (`results/car-question-whole-runs.txt`), with the cars in: **the flat form came out dearer or
  equal in all four**, a tick 1.00, 1.09, 1.02 and 1.02 of the classes' and a picture 1.04, 1.19, 1.07 and 1.04 (20.65 to 21.38 ms
  and 9.24 to 10.13 ms in the mean). That is more than the saving claimed, the other way. The events, which none of this
  touches, differ from the classes' run by up to 7 in 100 there, and by up to 12 without the cars.

The saving of the flat form rests on the turns, which time both forms inside one run.

- **About two thirds of the question is calls and small objects, a quarter is the interpreter doing sums, a twentieth is the
  sums.** A crowd's tick with the cars in makes 24,000 script calls and 200,000 instructions (`results/what-a-crowd-tick-asks.txt`).
- **The answers are the same to the bit** in all 12,685 questions of both walks, on the page
  (`results/car-question-same-answers.txt`): pace, room, the hold and whether it sets off.
- What is left of a car's asking in native code, 50 of 59 us, is the script around it: laying the way, choosing the crosswalks.

**The whole crowd's tick**, if all of it gained as this does: from 11 ms to about 3.5 without its calls and to under 1 in native
code. **That is a bound and no forecast.** This question is nearly all sums; the walkers' steps read the map and write to the
engine's nodes, and none of them was tried.

## What native code would take

- **As an extension (GDExtension).** The editor knows the class, so scripts call it typed. It takes a library for the page, one for
  Linux and one for the Mac, each built again for every change, before anybody can run a branch. The page's template is the slower
  one above, and Godot's guide asks for cross-origin isolation headers, which GitHub Pages does not let a site set; the runs here
  were served with them, so whether it runs without was not tried.
- **As a module of our own template, with a script twin.** Only the page has it. The stock editor does not know the class, and a script
  that names it does not load there (seen here), so it has to be called by name and handed in. The suites and the player's Mac
  play the twin; the page plays the other. What holds the two equal is a check on the page that asks both, as the runs here did.
- **Where the line would run.** Below the cars and not through them: the question and what it asks (`WayPastHer`, `VehicleTouch`,
  `HerGround`, `DrivenWay`), handed numbers and answering numbers, in the world layer where it is. The cars, the queues and every
  decision stay in script. The whole crowd would be 6,500 lines of code that changed in 68 commits in the last month, each of
  them then in two languages.
- **What a design debate would have to settle:** the question belongs to the fairness contract, so `tests/probes/plush_lark_table.gd` has
  to come out as on `main`. The flat form here is for the crowd's brakes alone; the events' cars, which stand at once, ask the
  same question and need it too. And whether one flat class still reads as the rules it holds.

## Where the page is busy

44 in 100 of the busy time is inside the interpreter and 10 in 100 in `Object::callp()`, which has the search for the method in
it (`results/where-the-page-is-busy.txt`). One run of walk `b` on today's template linked again with its function names kept.
The profiler was on for 20 s, from 50 s after she begins to play: the walk's last 14 s, with all 34 cars in, and then about 6 s
of the game going on after the replay had ended.

## Commits and tools

- The game: `422763e0e7a497f527de8e357dd5a6215426b492`. The engine: Godot 4.7.2 at `ed1daf0bf001b61586d9930840f2f1394092c079`,
  Emscripten 4.0.20, SCons 4.9.1. **The template built here from the pins has the same `.wasm` as the page serves, byte for
  byte** (`results/downloads-and-starts.txt`).
- The harness: `docs/evidence/sunny-ibis-phone-time-2026-12-25/probe/`. **For the templates' runs, the profile and the count** its
  replay was put into the game with `patch.py --bare`, so with none of its timers, and the systems' times are the game's own
  frame record. **The car question's runs** (turns, whole runs, same answers) had `patch.py`'s timers in. Chrome 159, 412 by
  860, draw calls dropped.
- `results/loads.txt`: every run on a page in the order made, with the machine's load.

## How to run it again

The raw runs and the built templates are not in the repository. The commands below are what printed each file under `results/`;
headings inside those files were added by hand.

**The engines.** The command lines of the builds were not kept. This is the line of the repository's builder
(`tools/build-web-template.sh`), whose `.wasm` came out byte for byte as the page's; the changes are read from each build's log and
output name:

```sh
scons -j4 platform=web target=template_release arch=wasm32 threads=no production=yes optimize=size lto=thin \
  debug_symbols=no <the options in tools/web-template/profile.args>
```

| Site name | Engine |
|---|---|
| `size` | the engine files the page serves; `sizethin` is the line above with `extra_suffix=sizethin` |
| `speedthin` | `optimize=speed` |
| `sizecalls` | the patch applied and `CALLS=1` in the environment |
| `native` | `custom_modules=DIR/modules`, where `DIR/modules/nappy_crowd/` holds `car-question/`'s `SCsub`, `config.py`, `register_types.*` and `way_past_her.*`; the directory has to have that name |
| `callsmod` | the patch with `CALLS=1`, and the module |
| `count` | the module with `COUNT=1`, **and counters in the interpreter that were not kept**, so `what-a-crowd-tick-asks.txt` cannot be made again |
| `names` (profile) | today's linked again with function names kept (34.0 MB); the option was not recorded |
| `stock`, `dlink` | not built: Godot's own 4.7.2 export templates `web_nothreads_release.zip` and `web_dlink_nothreads_release.zip` |

**The pages.** A site folder holds the page's `index.html` (the release candidate's, its engine folder renamed to `e`), and in
`e/` the template's `godot.js` and `godot.wasm` as `index.js` and `index.wasm`, and the pack as `index.pck`. How the extension
template's side module was laid beside them was not kept.

**The packs.** A clean checkout of the game commit with `tools/check.sh` run once. `HARNESS` is a copy of the harness's `probe/`
with this folder's `probe/way-a.json` and `way-b.json` (the two phone records' walks) put in, and `patch -p1 <
replay-fix.patch` run inside it (it adds `&fix=N`, one form of the question for a whole run).

```sh
python3 HARNESS/patch.py CHECKOUT --bare      # templates and profile
python3 HARNESS/patch.py CHECKOUT             # car question; then:
python3 car-question/native.py CHECKOUT
python3 HARNESS/patch.py CHECKOUT --bare      # count; then:
python3 car-question/counts.py CHECKOUT
godot --headless --path CHECKOUT --import
godot --headless --path CHECKOUT --export-pack Web SITE/e/index.pck
```

The stock editor prints script errors naming `NativeWayPastHer` while it imports and packs the car question; the pack runs on a
template with the module. The pieces are `pieces/` as a project of its own with `bench.tscn` as its main scene and a Web export
preset; its project files were not kept.

**A run**, one at a time, from a folder that holds `out/`:

```sh
node HARNESS/run.mjs --browser CHROME --site SITE --dpr 1 --nodraw --query 'QUERY' \
  --plan 'until:[pt] done;wait:500' --out out/TAG-SITE-WALKn.json
```

For the profile the plan is `until:[pt] plays;wait:50000;profile:on;wait:20000;profile:off;until:[pt] done;wait:500`.
`table.py`, `reckon.py` and `levers.py` want the harness's `ratio.py` beside them.

| `results/` file | Runs: `QUERY`, file names, and which went first | Printed by |
|---|---|---|
| `kept-method-lookup.txt` | `?way=a&plain=1` and `b`; `c-size-*`, `c-sizecalls-*`, `a1 b1`; the patch first | `table.py c size sizecalls` |
| `built-for-speed.txt` | the same query; `t-size-*`, `t-speedthin-*`, `a1 b1 a2 b2`; speed first, then today's | `table.py t size speedthin` |
| `stock-with-extensions.txt` | the same query; `d-stock-*`, `d-dlink-*`, `a1 b1`; extensions first | `table.py d stock dlink` |
| `phone-reckoned.txt` | the three rows above | `reckon.py c size sizecalls`, `reckon.py t size speedthin`, `reckon.py d stock dlink` |
| `car-question-whole-runs.txt` | site `native`, `&plain=1&fix=0` (classes), `1` (native), `2` (flat); `f-native0-*` to `f-native2-*`, `a1 b1 a2 b2`; the order of the three varied | `table.py f native0 native1 native2` |
| `car-question-in-turns.txt` | `&plain=1&builds=3`; `turns-native-*` then `turns-callsmod-*` in turns, `a3 a4 b3 b4`; the earlier four, `three-*`, `a1 a2 b1 b2`, on site `native` | `three.py` with each set's four files |
| `car-question-same-answers.txt` | site `native`, `&plain=1&timed=1`; `same-native-a`, `-b` | `same3.py` with the two files |
| `what-a-crowd-tick-asks.txt` | site `count`, `?way=b&plain=1`; `count-b` | `counted.py out/count-b.json OPCODES`, the names of the `Opcode` enum of `gdscript_function.h`, one a line |
| `where-the-page-is-busy.txt` | site `names`, `?way=b&plain=1`; `prof-size-b` | `prof.py out/prof-size-b.cpuprofile 40` |
| `pieces-of-a-script.txt` | the pieces' pages, no query; one run each, the best of 15 rounds | `bench.py` with `out/bench-{size2,sizecalls,size,speedthin,stock-nothreads_release,stock-dlink_nothreads_release}.json` |
| `levers.txt` | the runs of the rows above | `levers.py` |
| `downloads-and-starts.txt` | the built templates' folders and `out/` | `downloads.py TEMPLATES out` |

## Files

- `car-question/`: the flat script, the engine module, `native.py`, which puts both into a patched checkout and has a car ask
  one by turns, or all three and compare, and `counts.py`, which counts what a tick asks.
- `kept-method-lookup/`: the patch. `pieces/`: the small scene that times the pieces of a script, best of 15 rounds of 200,000.
- `probe/`: what prints `results/`, the two walks and the replay's one added switch.
