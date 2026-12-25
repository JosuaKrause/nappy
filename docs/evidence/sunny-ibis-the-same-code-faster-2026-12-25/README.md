# The same game, run faster: the engine, and one question of the crowd without its calls

**Why it is here:** the lag on the player's phone is nearly all GDScript. These figures say what the engine under the scripts can
give, and what one piece of the crowd costs in native code and as a script with its calls taken out, with no change to the game.

**The claim and its limits.** All of it was measured in headless Chrome on one desktop, with other work running beside it, on
day 1 alone. **Nothing was measured on a phone.** The runs with the patch below played the two walks to their end; no suite was
run on it, nor on the two forms of the car question.

## Each lever, alone and together

With 200 people and 34 cars, ms. Here: the desktop page, where a tick is 17.6 and a picture 7.3. The phone: 26.7 and 22.3
(the medians of its record of 2026-12-25); **its savings are reckoned**, each system's share here laid on its cost there.

| Lever | here: tick, picture | phone, reckoned | download, packed | price in upkeep |
|---|---|---|---|---|
| **kept method lookup** | -2.3, -0.9 | -3.6, -2.0 | 0.5 KB | 70 lines of patch, put on again at every Godot update |
| engine built for speed (-O3) | -0.9, -0.2 | -1.3, -0.6 | 1.93 MB | none |
| **the car question as one flat script** | -0.5, 0 | -0.8, 0 | none | one class written longer; every suite still runs it |
| the car question in native code | -0.7, 0 | -1.1, 0 | 12 KB | the same rule in two languages |
| lookup and flat question | -2.8, -0.9 | -4.3, -2.0 | 0.5 KB | as the two |
| lookup and native question | -3.0, -0.9 | -4.6, -2.0 | 12 KB | as the two |
| a template that loads extensions | +1.4, +0.8 | +2.0, +1.1 | 1.27 MB | before any native code runs |

The question's rows are what the crowd's tick loses in turns inside one run; the two rows together are that added to the lookup's
own runs, not a run of its own. For the pair the crowd's tick alone was measured in turns on both templates: 12.4 ms on
today's, 10.4 with lookup and flat question, 10.1 with lookup and native question.

**None of it reaches 30 pictures a second.** Laid on what pull request 2857 reckons for the phone after all its steps (a tick
22, a picture 23), the lookup makes 19 and 21: about 20 pictures at full speed in place of 15.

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

**What it does.** Where a script calls a method, the engine looks the name up in the script and then in every script above it,
at each call. The patch remembers the function by script and name. A call of an own method falls from 78 to 60 ns, one written
two classes up from 94 to 65 (`results/pieces-of-a-script.txt`).

**The patch** is `kept-method-lookup/godot-4.7.2-kept-method-lookup.patch`, against the source `tools/web-template/pins.env` pins.
It applies with `patch -p1` in the source's root. It is the code that was measured, and it is off unless `CALLS=1` is in the
environment of the build. All else was today's template: size optimization, thin LTO, the same module profile.

**What whoever builds it in has to look at:**

- **When it forgets.** The whole table is emptied when a script is cleared, freed or compiled again. **One place is not
  covered:** `~GDScriptFunction()` takes its own name out of its script's list, and whether a function is ever freed outside those
  three was not looked into. Nothing here is proven by a test.
- **It is for one thread.** The table is a plain static array. The template is built without threads.
- **The shortcut in `gdscript_vm.cpp` is left out of debug builds**, and there `GDScriptInstance::callp()` alone uses the table.
  It takes every instance whose language is GDScript for a script's own, which a placeholder is not; a release has none.
- **`_ready` is never kept**, since the engine does more than call it.
- Calls of static functions still search (80 ns).

**In Godot itself** it is not in 4.7.2 nor in 4.8, whose `GDScriptInstance::callp()` is the same search. It is proposed there as
pull request 122088, a draft that calls itself a proof of concept.

## The engine built for speed

**-O3 in place of -Os takes 5 in 100 off the tick with the cars in and 7 without, for 1.93 MB more to download** (7.18 to
9.11 MB packed, 29.1 to 40.9 MB unpacked). A picture is 1 to 3 in 100 cheaper. Four pairs of runs (`results/built-for-speed.txt`).
The page's engine starts 0.1 s later and its day about 0.8 s sooner.

- **Already on today:** SIMD (`wasm_simd`, Godot's own default).
- **Full LTO** needs more than 7 GB to link, not measured.
- **The interpreter alone for speed**, with the core's own values and objects, needs more than 4 GB to link with thin LTO, the most
  a build step here was allowed: not measured.
- **Tail calls** are no build switch: the interpreter would have to be written anew as one function for each instruction.

## A template that can load extensions

Godot's stock template with extension support is 7 in 100 slower a tick with the cars in than the stock one without (runs 1.10 and
1.05), and 1.27 MB more to download, before any native code runs (`results/stock-with-extensions.txt`).

## One question of the crowd, three ways

**Which:** `WayPastHer.of()` and `ask_to_set_off()`, what she means to the way a car will drive. It is the dearest piece of the
crowd's pass over the cars: about 5 cars a tick, and nearly all sums.

| Desktop page, us | the classes as they are | one flat script | native code |
|---|---|---|---|
| the question, a car | 160 | 52 | 8.6 |
| the same with the kept lookup | 142 | 47 | 8.0 |
| `Crowd._tell_the_cars_of_her()`, a tick | 1507 | 904 | 649 |
| the crowd's tick | 12,384 | 11,870 | 11,703 |

Turns of 24 ticks inside each run, four runs a template (`results/car-question-in-turns.txt`). In all four on today's template
both forms are under the classes in every row. In four earlier ones, with a build beside them, the question and the
crowd's pass over the cars show the same, and the crowd's whole tick does not in each. **Whole runs with one form each do not show it** (`results/car-question-whole-runs.txt`): there the
events, which none of this touches, differ by up to 12 in 100 from run to run, and the flat form came out dearer.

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

With the cars in, 44 in 100 of the busy time is inside the interpreter and 10 in 100 in `Object::callp()`, which has the search for
the method in it (`results/where-the-page-is-busy.txt`).

## Commits and tools

- The game: `422763e0e7a497f527de8e357dd5a6215426b492`. The engine: Godot 4.7.2 at `ed1daf0bf001b61586d9930840f2f1394092c079`,
  Emscripten 4.0.20, SCons 4.9.1. A template built here from the pins is as large to the byte as the one the page serves.
- The harness: `docs/evidence/sunny-ibis-phone-time-2026-12-25/` of pull request 2857, its replay put into the game with
  `patch.py --bare`, so with none of its timers; the systems' times are the game's own frame record. Chrome 159, 412 by 860, draw
  calls dropped. The templates took turns, and the order was turned round for the second walk.
- `results/loads.txt`: the machine's load at every run.

## Files

- `car-question/`: the flat script, the engine module, and `native.py`, which puts both into a patched checkout and has a car ask
  one by turns, or all three and compare. `counts.py` counts what a tick asks; its counters in the interpreter are not kept.
- `kept-method-lookup/`: the patch. `pieces/`: the small scene that times the pieces of a script, best of 15 rounds of 200,000.
- `probe/`: what prints `results/`. `table.py` and `reckon.py` want the harness's `ratio.py` beside them.
