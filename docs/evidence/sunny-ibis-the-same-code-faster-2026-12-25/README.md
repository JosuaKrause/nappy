# The same game, run faster: the engine's side

**Why it is here:** the lag on the player's phone is nearly all GDScript. These figures say what the engine under the scripts can
give, with no change to the game.

**The claim and its limits.** All of it was measured in headless Chrome on one desktop, with other work running beside it, on
day 1 alone. **Nothing was measured on a phone.** The runs with the patch below played the two walks to their end; no suite was
run on it.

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
- **Tail calls** are no build switch: the interpreter would have to be written anew as one function for each instruction.

## A template that can load extensions

Godot's stock template with extension support is 7 in 100 slower a tick with the cars in than the stock one without (runs 1.10 and
1.05), and 1.27 MB more to download, before any native code runs (`results/stock-with-extensions.txt`).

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

- `kept-method-lookup/`: the patch. `pieces/`: the small scene that times the pieces of a script, best of 15 rounds of 200,000.
- `probe/`: `table.py` (the harness's `ratio.py` beside it), `bench.py`, `prof.py`, which print what is in `results/`.
