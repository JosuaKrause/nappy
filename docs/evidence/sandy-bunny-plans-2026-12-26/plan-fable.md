# The whole game moves to Rust: the plan (the Fable planner's)

For sandy-bunny, "whether Godot and the game's code are replaced by Rust or TypeScript" (inbox #2865, #2866, #2890,
#2893, #2897). Every count in it is in `design-probes/` beside this file, with the script that made it; the last
section says what I could not find out.

## For the player: what happens, in which order, what you can try when, and what it costs

**What is built.** The game is written again in Rust, without Godot, as a page that starts with a small file of code
and fetches each sheet of pictures when a day needs it. It looks and plays as it does now: the same city for the same
seed, the same people, cars and events, the same pictures. The pictures, the models, the texts and the docs are kept
as they are; only the program is new.

**My pick: the new game grows beside the old one, at an address of its own, and takes its place when it plays the
same.** The old game stays at `/` and `/rc/` and keeps working the whole time. The new one is at `/next/` from the
first stage that has something to show, and you open it on your phone at each stage. It cannot be done piece by piece
inside Godot: Rust inside Godot's page needs a kind of web server the site does not have, is called experimental by
its own makers, and would leave the minute of loading as it is until the very end. One cut in one go would give you
nothing to open until everything is done.

**The order, and what you can open at each stage** (all at `/next/`, on the phone):

| Stage | What you can try | What it tells you |
|---|---|---|
| 0. Groundwork | Nothing new. The trial page stays where it is. | Nothing yet: the shared rules of the new code are fixed, and the old game is made to write down what it does, so the new one can be held against it. |
| 1. A city to walk in | The city of a seed, drawn with its houses, streets and parks; she walks it with the stroller, by touch and by keys, and stops at walls. | **How long the start takes on your phone and how smoothly it draws.** This is the stage to stop at if it does not pay. |
| 2. A street that lives | The people on the sidewalks, the cars, the lights, the baby's meter, the marks that warn, dusk. A car can end the walk. | Whether a full street runs smoothly on the phone, where the old game draws 22 to 33 pictures a second. |
| 3. One whole day | Day 1 to day 3 from the doorstep to the nap and home again, with their events, the summary, and a save that is kept. | Whether a day feels the same. |
| 4. The whole run | All fourteen days, every event, the resistance and its tasks, the building at the end, the title, the pause and the settings. | Whether anything is missing or off. Your own run through it is the last check. |
| 5. The change of address | `/rc/` is the new game; then a release puts it at `/`. The old game stays at `/godot/` for a while, to compare. | Nothing new to learn: this is the switch. |

**What it costs you.** While it runs, the old game gets no new behavior, only a fix where it is broken for somebody
playing: every change there would have to be built twice, and would move the yardstick the new game is measured
against. Pictures, models, sounds to listen to, plans and the inbox go on as today, since all of them carry over.
New features wait until the part of the new game they touch plays the same; then they are built there. It is a
large work: about 85,000 lines of game and, by my count, 137,000 lines of tests are written again (section 9). I
have only a thin basis for how long that takes: four to eight weeks at the pace the repository merged work in the
last two weeks, if nearly all of that pace goes into the move.

**How you know it plays the same.** The old game is the yardstick. Before anything is written, it is made to record
what it does: every table, the city of many seeds, the plan of each day, and where every walker, car and event is on
every step of recorded walks. The new game has to give the same answers, to the last bit wherever that can be asked.
Three things cannot be the same to the bit and are held to the same rule and to pictures side by side instead: how
she slides along a wall, how text is laid out, and the exact color of a pixel (section 5).

**What only you can decide** is at the end (section 10): whether the old game stands still meanwhile, whether a run
somebody has in progress is carried over, how much has to be there before the address changes, and what result at
stage 1 would make you stop.

**The three greatest risks.** That the new game drifts from the old one in a hundred small places nobody can list in
advance (the proof by recordings is there to find them, and it is the largest piece of work after the writing itself).
That the shared rules fixed at the start turn out wrong once thirty builders work against them (so they are fixed by
few, from counts of who asks what, and changed in one place by one keeper). And that the last tenth, everything put
together and looked at, takes as long as the rest (which is why each stage is a whole thing you can open, not a
layer).

---

## 1. Progressively or at once

Three ways were weighed.

| | Rust inside Godot, part by part | **A Rust game beside the old one (the pick)** | One cut in one go |
|---|---|---|---|
| What the player can play on the way | The old game, with parts of it in Rust, on the page as today | The old game untouched at `/` and `/rc/`; the new one at `/next/`, more of it at each stage | The old game; the new one only when it is all there |
| What can be measured on the way | The step time of each ported part inside Godot | Start time and frame time of the real new page on the phone, from stage 1 | Nothing until the end |
| What is thrown away | Every line that passes Godot's types across the border (each ported class's wrapper), and the build for it | Nothing of the Rust. The old GDScript at the end, as in every way | Nothing of the Rust; the old GDScript at the end |
| The start time | Unchanged until Godot is gone, which is the last step: the engine's file (7.2 MB compressed), the game's one file and the wait for Godot stay (`docs/todo/2026-12-25-sandy-bunny/README.md`: 28.5 s download, 1.5 s Godot, 13 s to the first own line, 11 s atlas and city) | Measured at stage 1 on the page that will ship | Known only at the end |
| What speaks against it | See below | Two games in the repository for some weeks; the old one has to stand still (section 7) | A fault found late is found with every other; nothing to stop at |

**Why not inside Godot.** Three facts, each from the makers' own pages, read on 2026-12-26:

- godot-rust's book, "Export to Web": "Web support in godot-rust is experimental and should be understood as such
  before proceeding." It asks for a nightly compiler, the target `wasm32-unknown-emscripten` and a rebuilt standard
  library.
- Godot's manual, "Exporting for the Web": "If your project uses GDExtension, Extension Support needs to be enabled",
  and "Like thread support, enabling this feature requires the use of cross-origin isolation headers." The site is
  published by GitHub Pages (`.github/workflows/deploy.yml`, the steps `upload-pages-artifact` and `deploy-pages`),
  which sends no such headers, and the page's engine is built without extensions and without threads
  (`export_presets.cfg`: `variant/extensions_support=false`, `variant/thread_support=false`).
- It does nothing for the reason the player named, the start: "Godot must be loaded before anything is down" (inbox
  #2866 in gentle-lynx).

**Why not one cut.** The player asked for a plan to look at and for something to try; a cut in one go gives a single
moment at which everything is found out at once, with no point to stop at.

**Why beside it.** The player can open the real thing from stage 1, the start time is measured on the page that
ships, the old game is the yardstick for as long as it is needed, and a release of the old game stays possible until
the change of address. It is also what the trial already is: a page of its own (`/rc/trial/`) whose Rust was held to
Godot's own places bit for bit (`trials/rust-and-typescript/README.md`).

## 2. What is carried over, what is written anew, what is dropped

### Carried over as it is

- **Pictures and atlases**: `assets/atlases/baked/` (26 pages, 13.1 MB of PNG, with `regions.json` saying where each
  picture lies) and everything under `art/` with the tools that bake it (`tools/bake-atlases.sh`, the Blender
  renders). The browser decodes a PNG itself, so no decoder is shipped. The pages are fetched when a day needs them
  (the item "pictures are loaded only when a day needs them" of sandy-bunny, and spotted-hare, "a day holds only the
  picture sheets it can use", name the split).
- **Models, the review of looks, the sound auditions**: untouched; none of them is read by the engine at run time.
  **The game plays no sound today**: no script under `src/` names an audio class (`count_engine.out` has none), so
  there is nothing to port, and sound at run time is a new feature for after the move.
- **Texts**: every on-screen text (`src/ui/texts.gd` and the briefs) is dumped from the old game and generated into
  Rust, then compared letter by letter (section 5, rung 2).
- **The data of the events**: the catalogue is code (`src/events/data/event_catalogue.gd`, 1,109 lines; **events**:
  "events defined in code rather than `.tres`"). Its rows are written again as Rust rows and held to a dump of every
  row's every answer from the old game. `Tuning`'s numbers the same way.
- **Docs, decisions, playtests, the queue, the inbox, the board and their tools**: of the 117 tools under `tools/`
  (their tests left out), 55 name neither Godot nor a script of the game and stay as they are; 46 name Godot
  (17,700 lines) and are ported, replaced or dropped (section 8); 16 read the game's scripts without running it.
- **The save's form** (`src/autoload/game_save.gd`, a JSON object with `format_version` 7), **the run log's lines**
  (`docs/TELEMETRY.md`) and the names GoatCounter receives: all three are read by something outside the program, so
  they stay to the letter.

### Written anew: the game (85,549 code lines in 648 scripts, `count_src.out`)

By layer (`count_layers.out`, the layers of `tools/layer_map.py`): data 10,817, model 20,899, world 11,042,
simulation 27,979, run flow 1,522, observers 3,741, view 2,652, the composition root and the developer's rigs 6,897.
**Only 109 of the 648 scripts are engine nodes** (24,688 lines); 423 extend `RefCounted` directly and hold no engine
object but vectors, rectangles, arrays and dictionaries. That is why this can be done part by part: seven tenths of
the code is rules over plain values.

### Every service of the engine the game uses, and what takes its place

Counted over `src/` by `count_engine.py` and `count_order_traps.out` (comments and strings stripped).

| Service | What the game uses of it (counted) | What takes its place |
|---|---|---|
| Places and boxes | `Vector2` in 390 scripts (5,598 uses), `Vector2i` 248, `Rect2` 197, `Rect2i` 98, `PackedVector2Array` 91, `Transform2D` 11 | The crate `base`: a place is two 32-bit floats with Godot's own arithmetic, as the trial did (`trials/rust-and-typescript/rust/src/keepers.rs`, `V`) |
| Floats of 32 bits | Every `Vector2` component; a plain number is 64 bits | The same split, typed: `f32` in a place, `f64` elsewhere. WebAssembly's arithmetic and `sqrt` give the same bits on every device, but for the bits of a NaN (webassembly.org, "Nondeterminism"). Rust's own `sin`, `cos`, `atan2`, `powf`, `exp` and `ln` are documented as non-deterministic in precision (doc.rust-lang.org, `f32`), so they go through one module over the crate `libm` (below): the same code on the phone and in a test |
| Random numbers | `RandomNumberGenerator` in 66 scripts (220 uses): `randf` 112, `randi_range` 104, `randf_range` 37, `randi` 13, one `shuffle` | `base::Rng`, Godot's generator written out; the trial has it (`ground.rs`, `Rng`) |
| Hashes that seed | `hash()` 80 uses in 47 scripts, of numbers, texts, places and lists (`"street:%d" % seed`, `[roll, "pose"]`) | `base::hash`, Godot's hash of each of those kinds written out and held to recorded answers |
| Order | `sort_custom` 62 uses in 40 scripts, `sort` 20; dictionaries walked in the order they were filled (`.keys()` 94 uses) | Godot's sort is not stable, so where two things compare equal its own order decides: `base::sort` is that sort written out. A dictionary becomes a map that keeps the order of filling. Rust's `HashMap`, whose order changes from run to run, is forbidden in the game by a lint |
| Moving and sliding bodies | One `CharacterBody2D` (her: two circles of 14 and 8 px, `scenes/player/stroller.tscn`), one `move_and_slide` and one `move_and_collide` (`src/player/stroller.gd`); the solids are `StaticBody2D` in 9 scripts, with rectangles (7 scripts), convex polygons, capsules and circles (2 each) | A slide of a circle along rectangles, polygons, capsules and circles, written for this (about 500 lines). Everything else that moves (walkers, cars, events) already moves by the game's own arithmetic, not the engine's |
| Polygon work | `Geometry2D` 26 uses in 15 scripts: closest point on a segment 9, convex hull 3, cutting and joining polygons 5, point in polygon 3, others 6 | Written out in `base`; cutting and joining polygons is a library of the engine's and is held to the same rule, not the same bits |
| Timers | `create_timer` 1 use, `create_tween` 2; every other wait counts ticks or the world's seconds | Counters on the world's time |
| The tick | 30 ticks a second, at most two a frame, pictures drawn between two ticks (`project.godot`: `physics_ticks_per_second=30`, `max_physics_steps_per_frame=2`, `physics_interpolation=true`); 24 scripts with `_physics_process`, 40 with `_process` | One loop in the page: the browser's frame callback, a fixed step of a thirtieth, at most two a frame, and every drawn place taken between the last two ticks (the trial's `fill(into)`) |
| Pausing | `process_mode`, inherited through the tree (**godot**: "a node added under `Main` needs `main._pauses_with_the_game()`") | The loop does not step the world while paused. That whole class of fault goes away |
| Drawing order | One list of layers, `DrawLayer`, and y-sorting inside two of them (`docs/ARCHITECTURE.md`, "Rendering / 2.5D") | A draw list: every part adds pictures with a layer, the y of the feet and a running number; one stable sort; one batch per sheet |
| Drawing | 43 scripts with `_draw`: `draw_colored_polygon` 17 uses, `draw_texture_rect_region` 12, `draw_rect` 12, `draw_texture_rect` 11, `draw_polyline` 11, `draw_set_transform` 9, `draw_circle` 7, `draw_string` 7 and a few more; `RenderingServer` in 10 scripts | One small interface, `Draw` (stand a picture on its feet, lay one in a box, a band of one, a polygon, a line, a text), which fills the draw list. The events already paint through such a thing (`src/events/simulation/views/event_drawer.gd`) |
| Shaders | 10 shaders and 3 shared pieces, 522 lines (`assets/shaders/`): colors by number, the doorway, the halo, the drain at a loss, the sea wall (5), the south water; `set_shader_parameter` 53 uses in 6 scripts | The same ten written in the browser's shader language (GLSL ES 3.0, which Godot's is close to), on WebGL 2: what the page's Godot draws with today (`project.godot`: `gl_compatibility`) and what the trial drew with on the player's phone (`trials/rust-and-typescript/shared/page.ts`) |
| Shadows, dusk, lamp light | Shadows are pictures from the shadow page or polygons (`GroundShadow`); dusk is one `CanvasModulate`; a lamp's light is a picture | Pictures in the draw list; dusk a color the world's layers are multiplied by |
| Camera | One `Camera2D` with smoothing and a look-ahead (`src/player/stroller.gd`); decisions read the place it held on the tick (`CameraTickPlace`) | The same arithmetic on the tick, written out; the drawn camera taken between two ticks |
| Text and fonts | `Label` in 11 scripts, `draw_string` 7 uses, `RichTextLabel` 2, the engine's built-in font measured in 5 places (`ThemeDB.fallback_font`); **the repository holds no font file** | A sheet of the font's letters baked by a tool, with a table of their widths, drawn through `Draw`. The text is the same on every device and is in every capture |
| Menus and settings | 8 scenes, 545 lines (`scenes/`); 34 scripts under `src/ui/` (3,079 lines); 61 `@onready` lookups | A small kit of boxes, labels and buttons laid out in code (about 800 lines), and the screens on it |
| Touch and keys | 8 named actions (`project.godot`); touches in 6 scripts, keys in 6, the mouse in 5, a gamepad button in 1 | The browser's pointer and key events, turned into one plain record of what is held, handed to the tick. A recorded walk is that record played back |
| Sound | None | None (above) |
| Saves | `user://save.json` through Godot's file system into the browser's store, with a flush that is watched (`src/autoload/game_save.gd`, 669 lines, most of them about the flush) | The same JSON written straight to the browser's own store; the watched flush is dropped. Old saves: section 10, fork 2 |
| Captures and clips | The snapshot keys, `FrameRecorder`, `BurstRecorder`, Godot's `--write-movie`, the scene recipes (`src/dev/`, 5,872 lines) | A snapshot is the canvas saved by the browser. A clip and the page of pictures are taken by a headless browser that steps the page tick by tick (section 8) |
| Telemetry and logs | GoatCounter through the page's script (`JavaScriptBridge` in 7 scripts); the run log through `RunTrace` (38 scripts name it) | GoatCounter by the browser's own request; the run log as today, line for line, kept in the browser and downloadable |
| The scene tree itself | `add_child` 156 uses, `queue_free` 35, `is_instance_valid` 114, 93 signals, `await` 22 | Nothing. Things are owned by one owner (section 4); what happened is told by a list of happenings the step fills |

### Dropped with Godot

- The scenes and the engine's project files; the custom engine build (`build/web-template/`, `web-template.yml`).
- What only works round the engine: the watched flush of the save, pausing by `process_mode`, node names, leak hunts
  at exit, `is_instance_valid` guards, the residency that frees and rebuilds nodes off screen (a draw list has
  nothing to free), the typing rules for arrays, the import cache.
- The checks that hold what Rust holds by itself (section 8): `check_field_reads.py`, `check_layers.py`,
  `check_test_only_members.py`.
- Of the developer's rigs (`src/dev/`, 22 scripts): each is asked for by name in stage 4 and ported only if a tool or
  a skill still uses it. The route rig and the scene recipes are used and stay.

### Crates from outside

The game's own parts use **none**, as the trial did. Two places use one:

| Crate | Where | Why | How large (measured, `probe_web.out`) |
|---|---|---|---|
| `wasm-bindgen` 0.2.131, `js-sys` 0.3.108, `web-sys` 0.3.108 (MIT or Apache 2.0) | The page's crate only: the canvas, WebGL 2, input, the store, fetching | The standard bridge from Rust to the browser; without it the bridge is hand-written script, which the player's "replacing all godot and game code we use with rust" speaks against | A page of a few lines with one WebGL 2 draw: 29 KB of code (12 KB compressed) and 11 KB of generated script (3 KB compressed); 26 s to build from nothing; 20 packages in the lock file, most used only while building |
| `libm` 0.2.16 (MIT, from the Rust project's own `compiler-builtins` repository) | `base`, for `sin`, `cos`, `atan2`, `pow`, `exp`, `log` | The same bits in a test on the PC and on the phone, which Rust's own functions do not promise | Not measured; a few functions of plain arithmetic |
| None for JSON, PNG, fonts, physics, or a framework | | The browser reads PNG; the save and the three small data files are read by a reader of about 250 lines in `base`; the font sheet is baked by a tool. A framework (Bevy, macroquad, wgpu) brings a loop of its own and megabytes of code to a game that draws sorted pictures | |

The alternative to `wasm-bindgen` is the trial's way: a hand-written script of a few hundred lines that owns WebGL and
is handed numbers. It is proven on the player's phone and needs no crate at all, and it stays the fallback if the
bridge costs start time at stage 1.

## 3. The cut into parts that need no other part

### What a part is

**A part is a crate of its own whose `Cargo.toml` names only the shared crates**: `base`, `contracts`, and the
foundations of wave A that are plain data (the settings, the event rows, the map's record). A script reads every
`Cargo.toml` and fails a part that names another part, so "no cross dependencies" (inbox #2897) is something the
compiler holds, since Rust refuses a crate that is not listed and refuses rings between crates altogether. Wherever
an old script calls a class of another part, the questions it asks are a **trait** in `contracts`; the part is handed
something that answers them, its tests hand it a fake, and only the composition root puts the real parts together.
That is **designing-classes**' "a component is handed what it depends on" with the compiler behind it, and
**writing-tests**' "a suite tests the one module it is named for and mocks every other real object".

### The contracts come first

**What is fixed before anybody starts**, in three crates:

1. **`base`: the engine's arithmetic the game relies on** (new, about 1,800 lines): the place of two 32-bit floats
   and its operations, boxes, colors, Godot's random numbers, its hash, its sort, its float helpers (`snappedf`,
   `move_toward`, `is_equal_approx`, `fposmod` and the rest of the 40 global functions `count_engine.out` lists), the
   polygon helpers, a map that keeps the order of filling, a small JSON reader.
2. **`contracts`: the names every part shares.** Three kinds:
   - *Numbers in place of references*: `EventId`, `RowId`, `WalkerId`, `CarId`, `LotId`, `StreetId`, `PictureId`.
   - *Records*, plain types written out whole, since "plain values and data are built as they are"
     (**writing-tests**): the event row (`EventDef`, 172 public methods today), an event's plan (`EventPlan`, 113), the
     day's spec, the lattice and its street sections (`StreetLattice`, 38), ground shapes (`GroundShape`, 27), the
     closure records, the small types the city and the routes name out of the day plan today (`RectBuckets`,
     `StandingPiece`, `ShutGround`), and the three records of a tick: what she is now (`HerNow`), what is held on
     the controls (`Input`), and what happened (`Happened`, the event bus as a list).
   - *Traits*, for every collaborator that does something, each with a fake that answers from a table and records
     what it was asked: the ground (`Ground`, from `WorldMap`'s 50 methods, with the city's further questions in
     groups by asker: streets, lots, calm ground, closures, parks, home), the day's writes on the ground
     (`GroundRecord`: what is obstructed, which moves are listed, who shares a road), the routes, the closure plans,
     a street rule and a dawn phase with what each is handed, a live event in two halves (what it is now, what it can
     be told), a behaviour, a look, the kits that make them, the live events as a whole (from `EventManager`'s 82),
     her (from `Stroller`'s 61), the crowd's seams (`PassersBy`, `RoadShare`), the run's state, the run log's sink
     (`RunTrace`, 5 methods), the draw surface (`Draw`) and the clock.
3. **`fakes`** beside them, so that no part writes its own fake of a shared trait.

**How large.** The 21 hubs behind those contracts have 1,159 public methods between them (`hub_surface.out`); the
part of them asked across parts is smaller, and counting it method by method is the contract builders' first task.
`CityMap` shows the shape: 200 public methods, of which other folders ask 54 (routes), 38 (the day plan), 30 (the
resistance), 24 (the hints), 21 (the crowd) and 21 (the live events).

**By whom, in what form.** By three builders and no more, so that one mind holds each side: one for `base`, one for
the model's side (the ground, the routes, the plans), one for the simulation's side (events, crowd, her). Each works
from the table of who asks what (`hub_surface.py` run on its hubs) and from the old tests' fakes, which already show
what a reader wants out of each object (**designing-classes**: "a state object's interface is chosen from what its
readers want out of it"). The form is the crate itself: compiling Rust with a doc comment on every method saying what
it answers, reviewed adversarially like any pull request, and tried before it is fixed by writing one real part
against each side (the crowd's walkers, which the trial has, and one dawn phase).

**How a contract changes afterwards.** It will. One keeper (one builder for the whole move) owns `contracts`; a part's
builder who needs a question added asks for it in a pull request that touches `contracts` alone, which is reviewed and
merged within the hour, and adding a question breaks nobody. Taking one away or changing its meaning waits for the
boundary between two waves.

### How the rings are cut

A ring is a set of scripts that name each other, directly or round a corner. My count finds 261 of the 648 scripts
in rings: one of 103 (the task's figure is 116; my script counts a name only in code, never in a comment), one of 79,
then 20, 12, 11, 5 and fifteen pairs (`count_src.out`). **Each ring hangs on a handful of hubs**: taking eight
scripts out of the largest leaves no ring at all, and eight out of the second the same (`ring0_greedy.out`,
`ring1_greedy.out`).

**The ring of 103: how a day is planned** (the events' model 71 scripts, the routes 19, the city 11;
`rings_by_folder.out`). Its eight hubs and the cut at each:

| Hub (old file) | Why it holds the ring | The cut |
|---|---|---|
| `src/city/city_map.gd` (1,060 lines; 56 scripts of the ring name it) | Everybody asks the map, and the map names the closures and fixtures it holds | The map's record and its questions are a foundation (wave A, part A8) behind the trait `Ground`; what it holds of others (a closure, a calm edge, a fixture) are records in `contracts` |
| `src/events/model/event_scheduler.gd` (173 lines; names 30 of the ring) | It names every dawn phase to run them in order | It is handed its phases as a list (`Vec<Box<dyn DawnPhase>>`); the composition root builds the list. The phases become a part of their own |
| `src/events/model/dawn_context.gd` (189 lines; 16 name it, it names 18) | What every phase is handed | Its questions are the trait `Dawn` |
| `src/routes/tutorial_route.gd` (730 lines) and `closure_planner.gd` (302) | The generator asks them while it builds, and they ask the map | The generator is handed `Routes` and `ClosurePlans`; they are handed `Ground` |
| `src/events/model/body_stance.gd` (292), `src/routes/corridor.gd` (104), `src/city/city_fixtures.gd` (165), `src/routes/reachability_flood.gd` (35) | Small types named from all three folders | `Corridor` is a record in `contracts`; the other three are asked through a trait |

The 18 street rules (1,211 lines) and the 16 dawn phases (799 lines) each implement one small interface today
(`StreetRule`, `DawnPhase`) and name the plan's core 54 and 61 times while the core names them 23 and 15 times
(`parts.out`): with the two traits in `contracts` they are two parts that need nothing of the core.

**The ring of 79: what an event does while it lives** (the events' simulation 26, its looks 25, its behaviours 20,
the resistance 7, the poster walls). Its hubs and the cut:

| Hub (old file) | Why it holds the ring | The cut |
|---|---|---|
| `src/events/simulation/event_instance.gd` (1,249 lines, 170 public methods) | It names its behaviours and its look; they ask it back (the behaviours 45 names, the looks 15) | The trait `LiveEvent` in two halves. A behaviour and a look are handed the instance as that trait; the instance holds them as boxes |
| `behaviours/event_behaviours.gd` and `views/event_looks.gd` | The two places that make one thing out of every other: they name every behaviour and every look | They become **kits**: a trait in `contracts` (`BehaviourKit`, `LookKit`), the real kit put together in the composition root, a fake kit in the core's tests |
| `views/event_pictures.gd` (719 lines; 29 scripts name it) | A table of which picture a row shows, kept among the looks and read by the core | It is data: it moves to the art pages (wave A) |
| `event_manager.gd` (520), `event_spawner.gd` (255), `behaviours/event_departure.gd` (226), `behaviours/event_car_driving.gd` (320) | Making an event and sending it off pass through all of them | The traits for the live events as a whole; the spawner is handed the kits |
| `src/resistance/happenings.gd` (398), `cordon_stringer.gd` (101) | The resistance makes events, and the day planner names its director once | The resistance asks the events through their traits; the events' one name for it is the trait `DayTasks` |

**The smaller rings.** The crowd's 20 scripts hang on four (`crowd_agent.gd`, `lane_mover.gd`, `car_strategy.gd`,
`crowd.gd`; `rings_small_greedy.out`): a mover is handed its strategy as a trait, as today (`LaneStrategy`), and the
crowd becomes three parts on those seams. The ring of 12 (parks and the draw layers) breaks at `draw_layer.gd`, which
is a list of numbers and goes to `contracts`. The ring of 11 is the event row and the day's spec, both records. The
ring of 5 is the scene recipes, one part.

**Laid out in parts, 12 pairs of parts still name each other today** (`parts.out`), and on the thinner side each is a
short list of names: for instance the map's interface names the city once (`world_map.gd` names `city_fixtures.gd`),
and the settings name the event rows six times (`tuning.gd` names `pursuit_spec.gd`). Every one of those names is a
record or a trait above.

### The parts

Sizes are the old scripts' code lines (`parts.out`); "new" has no old file. What proves a part equal names the rung
of section 5.

**Stage 0, the contracts (4 parts, 4 builders):**

| Part | What it is | Proof |
|---|---|---|
| K1 `base` | Godot's arithmetic, random numbers, hash, sort, helpers (new, about 1,800 lines) | Rung 1: answers recorded from Godot, to the bit |
| K2 `contracts`, `fakes` | Ids, records, traits (above) | It compiles; two real parts are written against it |
| K3 the workspace | `game/` with its crates laid out, the lints, the checks, CI, the rules (section 8) | CI runs it |
| K4 the recorder | Scripts in the old game that write down what it does (section 5), in GDScript | Its recordings are the same on two runs |

**Wave A, the foundations (22 parts, need only stage 0):**

| Part | What it is, its old files | Lines | Unit tests | Proof |
|---|---|---|---|---|
| A1, A2 settings; specs and texts | `Tuning`, `GameEnums`, `RunConfig`; the day's specs, `Texts` (`src/autoload/tuning.gd`, `src/day/`, `src/ui/texts.gd`, root files) | 2,967 | Relationships between settings (**writing-tests**) | Rung 2: every constant and text dumped |
| A3, A4 the event row; the catalogue | `src/events/data/`: `EventDef` and its parts; the rows | 5,138 | `EventDef.validate()`'s refusals | Rung 2: every row's every answer |
| A5 city data | `src/city/`, data layer: sizes, kinds, tiles | 2,067 | As today | Rung 2 |
| A6 art pages | `src/visuals/`, `sprites.gd`, `palette.gd`, the pictures table | about 1,400 | Every picture named is on a page | Rung 2: `regions.json` read alike |
| A7 the lattice | `street_lattice.gd`, `street_section.gd`, `tile_grid.gd`, `tile_axis.gd`, `ground_rule.gd` | about 700 | On the player's streets, whose tiles are not 32 px (**city**) | Rung 1: swept inputs |
| A8 the map's record | `src/world/world_map.gd` and the model under `src/world/` (1,021), `src/city/city_map.gd` (1,060), `city_state.gd` | about 2,300 | Hand-drawn maps | Rung 3: a city dumped by the old game is loaded and asked every question |
| A9 shapes on the ground | `ground_shape.gd`, `vehicle_footprint.gd`, `field.gd`, `her_ground.gd` and the other root files | about 1,400 | As today | Rung 1 |
| A10 the renderer | new: the draw list, batches by sheet, the ten shaders, WebGL 2 | about 2,000 | The draw list's order, with no browser | Rung 6: pictures |
| A11 the page | new: the loop, input, pages fetched on demand, the store, a hidden tab, the turned phone (`src/ui/screen_orientation.gd`, `src/web_display.gd`) | about 1,200 | The loop's steps on a fake clock | The start time on the phone |
| A12 the slide | new: her circle along solids | about 500 | Each shape, corners, a narrow gap | Rung 4, within a bound |
| A13 text | new: the font sheet's tool, lines and widths (`src/ui/sentence_lines.gd`) | about 600 | Line breaks | Rung 6 |
| A14 the kit for menus | new: boxes, labels, buttons, focus | about 800 | Layout at four screen shapes | Rung 6 |
| A15 the runner without a screen | new: runs the game natively, reads recordings, compares, names the first difference | about 1,000 | It finds a planted difference | It is the yardstick's reader |
| A16 captures | new: a headless browser steps the page; stills, clips | about 800 | A clip runs at the game's pace | A clip of a recorded walk |
| A17 to A20 the recordings | Run K4's recorder: functions and tables; plans; ticks; pictures (section 5) | GDScript | | Two runs give the same files |
| A21 the tests' table | Every one of the 571 suites: its part, and whether it is carried over, rewritten, or gone, with its reason | a table | | Reviewed |
| A22 the rules | The skill for Rust, the hook's rows (section 8) | text | | `tools/test_rules_hooks.sh` |

**Wave B, the game (36 parts, need stage 0 and wave A's data and map record, and nothing of each other):**

| Part | What it is, its old files | Lines | Proof |
|---|---|---|---|
| B1 the city's generator | `src/city/city_generator.gd` (1,194), block and street layout, through roads | about 2,200 | Rung 3: the city of each seed |
| B2 parks and fixtures | `park_layout.gd`, `park_furniture.gd`, `park_paths.gd`, `playground.gd`, `street_trees.gd`, `street_fixture_plan.gd`, `city_fixtures.gd` | about 2,000 | Rung 3 |
| B3 what lies on a street at dawn | `garbage_sacks.gd`, `litter.gd`, `graffiti*.gd`, `chalk_marks.gd`, `taken_ground.gd`, `window_deal.gd` | about 1,100 | Rung 3 |
| B4 routes | `src/routes/`: `street_network.gd`, `route_tree.gd` (869), `tutorial_route.gd` (730), reachability | about 2,400 | Rung 3: routes and counts per seed |
| B5 closures | `closure_planner.gd`, `region_planner.gd`, the closure kinds, `fire_streets.gd` | about 1,300 | Rung 3 |
| B6 seals | `seal_planner.gd` (1,049) | about 1,100 | Rung 3 |
| B7, B8 the day's plan: grounds and locations; the scheduler, units and bags | `src/events/model/` but for the two below | 4,977 | Rung 3: the plan of every day of each seed |
| B9 street rules | `src/events/model/street_rules/` (18 scripts) | 1,211 | Rung 3, and each rule on a hand-drawn street |
| B10 dawn phases | `src/events/model/dawn_phases/` (16 scripts) | 799 | Rung 3 |
| B11 the run's state | `src/run/`, `src/autoload/`, model layer | 1,138 | Rung 2: the save's round trip on a real old save |
| B12 the building's and the finale's plans | `src/interior/`, `src/finale/`, model layer | 997 | Rung 3 |
| B13 the navigator and the world's context | `src/world/`, world layer | 2,967 | Rung 3: ways found on dumped cities |
| B14 the city's ground | `ground_tiles.gd`, `ground_paving.gd`, `scenery_ground.gd`, the regions | about 2,500 | Rung 5: what is drawn where; rung 6 |
| B15 buildings | `building.gd` (1,497), roofs, windows, doors | about 2,500 | Rung 5, rung 6 |
| B16 scenery and furniture | The props, the closure markers, the park's people, the lamps | about 2,500 | Rung 5, rung 6 |
| B17 the building's world | `src/interior/`, world layer | 585 | Rung 6 |
| B18 the crowd's walkers | `lane_mover.gd` (1,015), `walker_strategy.gd` (625), `wait_at_the_curb.gd`, the curb, the plan | about 2,600 | Rung 4: the trial's proof, with cars, closures and her added |
| B19 the crowd's cars | `car_strategy.gd` (801), `car_turn.gd`, the turns and holds | about 1,600 | Rung 4 |
| B20 the crowd itself | `crowd.gd` (1,058), pockets, the signals, the index, its excitement, its looks | about 2,200 | Rung 4 |
| B21 a live event | `event_instance.gd` (1,249), its body, footprints, excitement, sources | about 3,000 | Rung 4 |
| B22 the director | `event_director.gd` (939), `events_ahead.gd` (561), `day_planner.gd` | about 2,000 | Rung 4 |
| B23 events through a day | `event_manager.gd`, `event_spawner.gd`, `event_streaming.gd`, the warnings | about 2,000 | Rung 4 |
| B24, B25 behaviours: on foot; vehicles | `src/events/simulation/behaviours/` (22 scripts) | 2,234 | Rung 4 |
| B26, B27 looks: figures and spreads; the looks of single rows | `src/events/simulation/views/` (32 scripts, less the pictures table) | about 3,100 | Rung 5: what each event is drawn with |
| B28 her and the baby | `src/player/stroller.gd` (639), `baby.gd`, the camera | 1,109 | Rung 4: the meter to the bit, her walk within a bound |
| B29 hints and thoughts | `src/player/hints/` (30 scripts) | 2,237 | Rung 4 |
| B30, B31 the resistance: director and tasks; the cordon and the posters | `src/resistance/` (`resistance_director.gd` 2,082, `park_cordon.gd` 1,124), `poster_walls.gd` | 5,161 | Rung 4 |
| B32 the run's flow | `src/day/`, `src/run/`, flow layer | 1,522 | Rung 5: the recorded logs |
| B33 the run log | `src/telemetry/`, `src/autoload/telemetry.gd` | about 2,200 | Rung 5: `tests/fixtures/observed_run_log.txt`, line for line |
| B34 the save, GoatCounter, readouts | `game_save.gd`, `visit_counter.gd`, the GoatCounter files | about 1,500 | An old save read; the names sent, as text |
| B35, B36 the screen: HUD, badges and edge marks; title, pause, summary, settings, controls | `src/ui/` | 2,652 | Rung 6 |

**Each part's interface and its unit tests.** A part's interface is the traits of `contracts` it answers; what it
asks, it is handed. Its unit tests are the old suites of its files carried over (section 5), run against `fakes`
alone, with a hand-drawn map where a street is needed, so they pass while every other part is still unwritten. The
trait names below are this plan's proposals, not names in the repository; the contract builders fix them.

| Parts | Answer (their interface) | Are handed |
|---|---|---|
| B1 generator | Makes the map's record from a seed and the sizes | `Routes`, `ClosurePlans`, the makers of fixtures and parks |
| B2 parks and fixtures, B3 what lies on a street | `Fixtures`, the parks' layouts and furniture, the dawn's lay-outs | `Ground`, a random stream |
| B4 routes | `Routes` (the network, the route tree, the tutorial's route) | `Ground` |
| B5 closures, B6 seals | `ClosurePlans`, the seals' plans | `Ground`, `Routes`, the maker of plans |
| B7, B8 the day's plan | The maker of plans, `Dawn`, the day's plans for a seed and a day | `Ground`, `Routes`, the rows, the lists of rules and phases |
| B9 street rules, B10 dawn phases | `StreetRule`, `DawnPhase` | What a rule asks (`RuleAsk`), `Dawn` |
| B11 the run's state | The run's state, read and written, and its saved form | Data only |
| B12, B17 the building | `Ground` for the building, its plan, its drawing | `Draw`, the art pages |
| B13 navigator | `Navigator`, the world's context | `Ground` |
| B14 to B16 the city's drawing | The ground, the buildings and the scenery put on the draw list | `Ground`, `Draw`, the art pages |
| B18 to B20 the crowd | A lane's strategy for walkers and for cars, the crowd as a whole, `PassersBy`, `RoadShare` | `Ground`, `GroundRecord`, `HerNow`, `Draw` |
| B21 a live event | `LiveEvent`, both halves | The kits, `Ground` |
| B22, B23 the director; events through a day | The live events as a whole | `LiveEvent`s, the kits, the crowd's seams, `HerNow`, the box her camera shows, `DayTasks` |
| B24, B25 behaviours | `EventBehaviour`, the kit of behaviours | `LiveEvent`, `Ground`, `Navigator`, the crowd's seams |
| B26, B27 looks | `EventLook`, the kit of looks | `LiveEvent` (what it is now), `Draw` |
| B28 her and the baby | Her, the baby's meter, the camera | `Input`, the slide, `Ground`, the sources of excitement |
| B29 hints | The hint watchers | The live events (to read), `Ground`, `HerNow` |
| B30, B31 the resistance | `DayTasks`, the cordon, the poster walls | The live events (to tell), `Ground`, the run's state |
| B32 the run's flow | A day started and finished, the screens' order | The traits of everything it starts |
| B33, B34 observers | The run log's sink, the save, GoatCounter's sender | The list of what happened, the run's state, the browser's store |
| B35, B36 the screen | The HUD and the screens put on the draw list | The run's state, the live events (to read), `Draw`, the kit for menus |

**Wave C, putting it together (5 parts; these are the ones that wait for others):**

| Part | What it is | Waits for |
|---|---|---|
| C1 the composition root | `src/main.gd` (1,570), `src/simulation_builder.gd`: the one crate that names every part | The parts of each stage |
| C2 the replays | Recorded walks and runs played through the whole game and compared (rungs 4 and 5) | C1, stage by stage |
| C3 the rigs that are kept | The route rig, the scene recipes (`src/dev/`, 4,462 lines today) | C1 |
| C4 the tools | The 46 tools that name Godot (section 8) | A15, A16, C3 |
| C5 pictures side by side | Rung 6, and the review of looks for the player | C1, A16 |

### The order, as a picture

```
stage 0     K1 base   K2 contracts   K3 workspace   K4 recorder        4 builders
               |           |              |              |
wave A      A1..A9 data and map record | A10..A16 engine services | A17..A20 recordings | A21 A22
            22 parts, none waits for another; the recordings share one Godot at a time
               |
wave B      B1 ...................................................... B36
            36 parts, none waits for another; those of stage 1 are started first
               |             |               |               |
wave C      C1 root ---- stage 1 ------- stage 2 ------- stage 3 ------- stage 4 ---- stage 5
            C2 replays, C3 rigs, C4 tools, C5 pictures follow C1 stage by stage
```

**Parts in all: 67.** Parts that wait for another part: the five of wave C; and each wave waits for the one before.

### How many builders at once

The player lifted the cap of twelve (2026-12-26: "for the rewrite you can probably go beyond the 12 subagent cap"),
so the number comes from four limits, measured where I could:

- **Compiling** (`builders_at_once.out`, measured on this machine while other work held it at load 14): a part of
  about 7,000 lines, built from nothing with its tests, takes 1.3 s alone, 6.5 s with 6 builders doing the same at
  once, 14 s with 12, 50 s with 24 and 55 s with 36, each in a target folder of its own; the memory in use rose by
  1 to 2 GB over what the machine already held. A rebuild after one changed file takes under half a second alone
  (`compile_times_trial.out`). So compiling carries 36 builders: a minute's wait at the worst is small beside the
  writing.
- **Godot**: one at a time through the machine's gate, and a run of many suites grows to 2.5 GB. Only the recorder
  (K4, A17 to A20) needs it, so it limits those five parts and nothing after wave A.
- **Disk**: a builder's checkout is 2.4 GB of which `docs/` is 2.1 GB; a checkout without `docs/evidence`, with a
  target folder (181 MB for the 7,000-line part), is about half a gigabyte, so 36 builders need about 18 GB of the
  156 GB free.
- **Review and merging**: every part is one pull request with one adversarial review. `main` took between 5 and 82
  commits a day in the last three weeks, about 30 on a middling day (`git log`), so 36 pull requests in a wave are
  within what the process already carries, as long as a reviewer is started for each as it is handed in. What I
  cannot measure is how many reports the orchestrating session can read at once without losing one; that is the
  true cap, and it is the one I would raise step by step.

**The number, stage by stage:** stage 0: 4 builders. Wave A: 20 (the five recorder parts take turns at Godot).
Wave B: 30, the six parts left over starting as a builder frees. Wave C: 8, since putting together is one thing after
another by its nature. Reviewers come on top: up to one for each part handed in.

### How the parts land: rollups

The player: "use roll ups to merge rust rewrite prs together to avoid ci delays" (inbox #2893). GitHub runs about
twenty jobs at once for the whole repository and one push of a pull request asks for about twenty, so thirty-six
parts tested one by one would stand in a line for hours.

- **A part's own check is run by its builder, here**: the same commands GitHub runs, on the part's crate alone
  (format, lints, its tests, the check that it names no other part, its recordings), which take seconds. A part is
  handed in only with that check green, and its report says so with the commands' last lines.
- **A part's pull request is opened against the rollup's branch, not against `main`**, and asks for no tests at
  GitHub. It gets its adversarial review there, against its head, as every pull request does. When the review says
  ready it is squashed into the rollup's branch: one commit for each part, so a part can be taken out again as one
  commit.
- **The rollup is one pull request from that branch to `main`.** GitHub's tests run once, on it. It is merged so
  that the parts' commits stay apart (not squashed into one), and `main`'s own run follows as for every merge. Its
  review is one check by a script: that it holds the reviewed parts' commits and nothing else.
- **How large: up to eight parts.** Parts are crates of their own and cannot conflict in a file, so the size is set
  by how many suspects a red run has, not by merging. **How often: one is closed every two hours while parts are
  being handed in**, or sooner when eight are ready, and the next one is opened at once, so no reviewed part waits
  longer than that. For wave A that is three or four rollups, for wave B five to eight.
- **When a rollup is red, the part at fault is named by the run itself in most cases**: a failing test or lint
  names its crate, and a crate is a part. Where only the whole fails (the workspace's build, the page's build, a
  replay), the parts' commits are tried one after another here, which takes seconds each. **That part's commit is
  taken out of the rollup, the rollup runs again and merges with the others, and the part comes back in the next
  rollup with its fix.** Nobody waits for a builder to mend a part inside a rollup.
- **Wave C's work** names every part and is not independent; it lands in rollups of what is ready on the day, or
  alone when it is the only thing ready.

"Also use roll ups in general" (inbox #2893) reaches past this plan; the rule is written into **committing** by the
part that sets up the workspace (K3), since a rule that lives only in a plan is not a rule.

## 4. Ownership

**The rule: every thing has one owner, and everybody else is handed it for the length of one call, or holds its
number.** The player's "I thought our architecture overhaul fixed the ownership issue already" (inbox #2897) is right
for most of it: since the overhaul a part is handed what it reads instead of fetching it, which is the shape Rust
asks for. What is left is that GDScript lets 79 objects *keep* the map they were handed, and Rust lets them only
*borrow* it while they work.

| Thing | Held by how many places today | Its one owner in Rust | How the others reach it |
|---|---|---|---|
| The city's map | 79 | The world (one per world: the city, the building). The map as built is not changed during a day; a new day's closures and purposes are written by the run's flow between two days | **Plain borrowing**: every step is handed `&dyn Ground` in the record of the tick and keeps nothing of it. What a part remembers of the map is a tile or a number |
| What the day writes on the ground (what is obstructed, listed moves, who shares a road) | written by the events and the crowd in turn | The world, beside the map | Handed as `&mut dyn GroundRecord` to one step at a time, first the events, then the crowd, in the tick's fixed order |
| Her | 27 | The run (she stands outside every world, as today) | **A copy**: at the start of a tick her place, way, pace and what she carries are copied into `HerNow`, and every part reads that. The events already read her place of the tick before (`docs/ARCHITECTURE.md`, "Determinism"), so a copy changes nothing |
| One event | 25 | The live events' manager, in a list of slots | **A number**: `EventId`, a slot and a count of how often the slot was reused, so a number kept too long answers "gone", where GDScript needs `is_instance_valid` (114 uses today) |
| The live events as a whole | 23 | The world's simulation | Borrowed through its traits, for a call |
| The crowd | a few | The world's simulation | The events reach it only through the two seams the composition root wires today (`PassersBy`, `RoadShare`), handed for a call |
| An event's behaviours and its look | the instance | The instance, as **boxes** (`Box<dyn EventBehaviour>`): 16 behaviours, 11 looks, 17 street rules, 14 dawn phases, 10 hint watchers and 8 run sub-states each implement one interface today, and a boxed trait is that shape | A behaviour is handed its instance as `&mut dyn LiveEvent` for the step |
| The catalogue's rows, the art's tables | 84 scripts name the row | The composition root, built once at the start and never changed | **A shared box that is only read** (`Rc<Catalogue>`), or a `RowId` where a plan names its row |
| The run log, the frame's timing | 38 and 25 scripts name them | The observers | Handed in the record of the tick as `&mut dyn Trace`; a part with nothing to say is handed a silent one, as today |
| What happened (the event bus, 93 signals) | | The tick | Each step pushes onto a list (`Vec<Happened>`) it is handed; the flow and the observers read the list after the step. This is "a lower layer tells a higher one what happened by an event", with no callback to hold |

**Where a shared box that can be written (`Rc<RefCell<..>>`) is allowed** (the player: "you can always fall back to
boxing"): in the page's crate, once, because the browser's callbacks must own what they call; and in a part only
when its builder shows in the pull request's architecture answers that a borrow cannot do it. None is planned in
the simulation. **No type of a part carries a lifetime that outlives a call**: only the record of a tick does. That
one rule keeps thirty builders out of the hardest corner of the language.

**What of designing-classes changes in Rust, and what stays:**

- *Stays as it is*: the layers and which way a dependency may point; a lower layer telling a higher one by a
  happening; a component handed what it depends on; a mode as a configuration; an event asked through one interface
  and an ability as a part it is composed of; derived state held by one object; an interface judged by its callers
  and named for what a caller gets; code nothing reaches deleted; the architecture questions in every pull request.
- *Held by the compiler from now on*: "Fields are not API" (a field is private to its module unless it says `pub`;
  the rule becomes "no `pub` field on anything but a record of `contracts`", held by a small check). A layer naming
  one above it (a crate cannot name a crate it does not list). A receiver whose class nobody can tell (there is
  none). A read left behind without its parentheses (it does not compile), so the rule that a yes-or-no method
  takes a new name, and the search every conversion owes, have nothing left to catch.
- *New, because Rust differs*: there is no inheritance, so the 62 calls of `super` in 33 scripts become composition
  or a trait's default; the 401 casts with `as` and 173 tests with `is` become an enum or a question of the trait; a
  `Dictionary` (1,132 uses) becomes a record with named fields, or the ordered map where it is a lookup; no state
  in a `static` outside the page's crate (41 `static var` today).

## 5. The proof that it plays the same

### The yardstick

**The old game at one tagged commit is the yardstick**, and it is made to write down what it does before anything is
written in Rust (part K4, in GDScript, beside the old game and changing none of its behavior; the trial's
`godot/slice.gd` and `make_slice.gd`, 409 lines, are the first of its kind). What it writes are the **recordings**.
A recording is made twice and has to come out the same both times before it counts. The recordings are the old
game's answers and are never edited by hand; after the change of address they stay as tests the new game keeps
passing until a rule is changed on purpose, which records them anew from the new game, as `test_observers`' log is
recorded anew today.

**Why the same to the bit is asked wherever it can be.** It is the one comparison a machine can make with nobody
judging: a difference of one bit is a fault of the port or a named exception, and the runner (part A15) names the
first tick and the first thing that differs. "Close enough" needs a person for every difference. The trial showed it
can be had: 132,000 places of walkers over four minutes, none off by a bit
(`trials/rust-and-typescript/README.md`). It is a tool, though, and no goal: where it cannot be had the rule is held
instead, and the player's own words set the tone for numbers that carry no promise ("The original numbers weren't
that good and are certainly not gospel", inbox #2890, said of how many of each event come in the escape).

### Six rungs, each resting on the one below

| Rung | What the old game records | What the new one must give | Equal how |
|---|---|---|---|
| 1. Functions | Godot's answer to each function of `base` over swept and random inputs: the place's arithmetic, the random draws from many seeds, the hash of numbers, texts, places and lists, the sort of lists with ties, the float helpers | The same answers | **To the bit** |
| 2. Tables | Every constant of `Tuning`, every text, every row of the catalogue asked every one of its questions (`EventDef`'s 172 methods), every page's regions | The same tables | **To the letter** |
| 3. Plans | For many seeds and each day: the city (tiles, lots, the lattice, fixtures, parks), the routes and their counts, the closures and seals, the day's plan (which event, where, its path, its times), the ways the navigator finds | The same plans | **To the bit**: nearly all of it is whole numbers and places |
| 4. Ticks | Recorded walks and runs: on every tick her place and the camera's, and a fingerprint of every part's state (every walker and car; every live event with its age and phase; the baby's meter; what was written on the ground); every second the state in full | With her place **led** from the recording, the same state on every tick | **To the bit**, for everything but her own slide. **With her place free** (worked out by the new slide from the same held keys): her path within a bound, the same events met, the same end of the day |
| 5. What is drawn and what is logged | Through the recording drawers the old tests already use (`EventSurroundings.drawing_through()`): which picture every event, walker and car is drawn with on each tick, where, turned which way. The run log of the recorded runs | The same pictures named at the same places; the same log lines | **To the bit and to the letter**, but for a number printed in a line, which is compared as a number |
| 6. Pictures | Frames of fixed scenes from the old game: the 28 scene recipes (`scene-recipes/`), every row of the catalogue forced onto a street (`--force <id>`), every screen at four window shapes | The same scenes from the new page, taken by the headless browser | **By the same rule**: compared by a measure of difference first, and only the pairs over the bound go to a person, the worst first |

A seventh thing is no rung and cannot be recorded: **the player's own run** through the whole game at stage 4.

**The recorded walks and runs of rung 4 and 5** are the ones the old tests already trust: the three full runs of
fourteen days (`tests/test_full_run_a.gd`, `_b`, `_c`, one seed each, through `tests/full_run_rig.gd`), the scripted
run whose whole log is kept (`tests/test_observers.gd`, `tests/fixtures/observed_run_log.txt`, 105 lines), the route
rig's recorded walk (`tests/test_route_rig.gd`, the one recording kept by the player's choice, inbox #2491 in
mossy-lark), the trial's four slices, and a crowd with cars and lights on three cities.

**How a part is proven before the others exist.** A part's unit tests run against fakes and need nothing. Its proof
against the old game needs the ground under it, and takes it from the recording instead of from another part: a
city dumped by the old game is loaded into the map's record (part A8), exactly as the trial loaded its ground from
`data/slice.bin`. So the generator is proven by producing that dump, and the crowd, the events and the plans are
proven standing on it, each alone. Only the replays of whole runs (part C2) need the parts together.

### Where the same to the bit is asked, and where the same rule is enough

**To the bit:** the city for a seed, the routes, the closures, the plan of a day, every walker and car, every event's
state, the baby's meter, which picture is drawn where, the log. This is the bulk of the game: the code under it uses
whole numbers, places, and the four basic operations and the square root, which give the same bits everywhere.

**The same rule, other numbers, each a named exception with its own bound:**

| What | Why it cannot be the same to the bit | What is held instead |
|---|---|---|
| Her slide along a wall | Godot's own solver, with its margins and its order of contacts | The same to the bit while she touches nothing; touching, her place within a bound measured in stage 1; a walk into every kind of corner |
| Cut and joined polygons (5 uses) | A library inside the engine | The same shape within a hair, asked at swept points |
| `sin`, `cos` and their kind (42 and 27 uses; of the files that use them, 10 are looks and most of the rest draw) | The page's Godot, the Linux Godot the recordings come from, and `libm` may differ in the last bit. **I do not know how often**; K1 counts it on a million inputs | Where one feeds only a picture: nothing. Where one feeds a decision: the recording is taken with the function's answer written down beside it |
| Text | The engine's text layout | The same line breaks and the same widths within a pixel |
| Pixels | Blending, filtering and a shader's precision differ by graphics card | Rung 6 |
| The escape's counts of events | The player: not a reference to hold (inbox #2890) | That it can be walked through and is fair, by the old suites' own checks |
| What the player approved by feel | It is a behavior, not a number (**writing-tests**, "a number the player approved") | The seconds the player met, measured through the new game's own walk, as the old tests do |

### Which of the 571 suites are carried over

Counted by `count_tests.py`: 571 suites of 137,066 code lines, and 508 other files of 61,302 lines (165 rigs, fakes
and fixtures; 343 measuring scripts under `tests/probes/`). 317 suites neither wait for a frame nor add a node to
the tree; 254 do. By the highest layer a suite names: data 32, model 106, world 75, simulation 219, flow 18,
observers 17, view 47, root 28, none 29.

| Group (by that count) | Suites | What happens |
|---|---|---|
| Data, model and simulation, no scene | 245 | **Carried over as they are**, check for check, into the part they test. They hold rules of the game: the fairness contracts, the generator's guarantees, the scheduler, the meters |
| World and simulation, with a scene | 155 | **Carried over as the rule, without the scene.** What they hold is the game's; the tree was only how it was reached |
| World, no scene | 31 | Carried over |
| View, observers, flow, root | 110 | **Written anew** against the new screens and the new loop, keeping what each holds for the player (a badge comes down at the same moment on every screen shape; the save's round trip; the log's order) |
| Suites that hold a fact of Godot | not yet known | **Fall away**, each with its reason: the scan for a stray `z_index`, pausing by inheritance, leaks at exit, typed arrays, the runner's own fixtures. The 29 suites that name no class of `src/` are the first to look at |
| The measuring scripts | 343 | Not carried over; one is written again when its figure is asked for |

These are counts by what a suite names, not a reading of each. **Part A21 reads each of the 571 and writes the
table** (its part, and carried over, rewritten or gone with the reason), and a suite falls away only by a line of
that table that a reviewer has read: "what a removal needs before it is made" is **test-audit**'s.

## 6. The way there in stages

Each stage ends with something at `/next/` and with figures. The site's layout already takes a further page beside
the two games (`tools/assemble-site.py --trial`), so `/next/` is published the same way from `main`.

**Stage 0. Groundwork** (stage 0's four parts and wave A). Nothing new to open. It ends when the workspace builds,
the recordings exist twice the same, and two real parts are written against the contracts.

**Stage 1. A city to walk in.** The parts: the generator, parks and fixtures (B1, B2), the navigator (B13), the
ground, the buildings and the scenery (B14 to B16), her and the camera (B28), on the renderer, the page and the slide
(A10 to A12). **A picture stands as soon as the page's code is there**, before any city: the trial showed its first
picture after 0.3 to 0.6 s on the player's phone. What is measured on the phone and written down by the page itself,
as the trial does: the time to the first picture, the time until she can walk, the pictures a second while walking,
the size of what was fetched. What I expect, as an estimate and no more: the code grows from the trial's 97 KB for
1,770 lines to somewhere near 2 MB compressed for the whole game if it grows in a straight line, and day 1 needs
only its own sheets of the 13.1 MB of pictures. **This is the point to stop at** (fork 4).

**Stage 2. A street that lives.** The crowd's three parts (B18 to B20), the baby's meter, the HUD and the marks
(B35), dusk and the lamps. It ends when a recorded minute of a full street, with cars and lights and her place led,
is the same to the bit (rung 4), and the phone's figures for a full street are written down beside the old game's
22 to 33 pictures a second. **The second point to stop and think**: if the crowd with cars cannot be brought to the
same bits as the old one within this stage, the proof's foundation is wrong, and the plan for stages 3 and 4 is made
again before events are put together.

**Stage 3. One whole day.** The day's plan (B7 to B10), routes, closures and seals (B4 to B6), the events (B21 to
B27), the hints (B29), the run's flow and state (B32, B11), the summary screen, the save (B34). It ends when days 1
to 3 of the three recorded runs are the same on rungs 3 to 5.

**Stage 4. The whole run.** The resistance (B30, B31), the building and the finale (B12, B17), the title, pause,
settings and controls (B36), the run log and GoatCounter (B33, B34), the rigs and tools (C3, C4). It ends when the
three full runs and the scripted run are the same on rungs 3 to 5, the pictures of rung 6 have been looked at, and
the player has played it.

**Stage 5. The change of address.** In this order: `/rc/` becomes the new game and the old one moves to `/godot/`;
after the player's go-ahead a release puts the new game at `/`; then, in pull requests of their own, Godot leaves the
repository (`src/`, `tests/`, `scenes/`, `project.godot`, the engine's build) and the record of this decision
replaces jolly-lynx, "the game stays on Godot rather than three.js".

**Releases meanwhile.** The old game is released as today, from `main`, by the same workflow; nothing of the new
game is in a release before stage 5. `main` always runs both: the old game's tests when the old game changes, the
new game's on every change to it.

**A fault found late.** Before the change of address, the old game is there to ask: the scene in which the fault
shows is recorded from it, the recording fails in the new game, the fix makes it pass, and the recording stays as a
test. After it, the old game is still at `/godot/` and at its tag, and the recorder still runs from that tag for as
long as its engine can be started; the fix is made in Rust alone. `/godot/` is taken down when the player says so
(fork 3).

**Where one would stop if it does not pay.** At stage 1, on the phone's own figures (fork 4), with the least thrown
away; at stage 2, if the proof does not hold. After stage 2 the remaining risk is the amount of work, not whether it
works.

## 7. The old game meanwhile

**Finished first** (the player: "let's wrap up the current PRs and then start rewriting", inbox #2897): the open pull
requests that change the game's code are merged or closed before the yardstick is tagged, since each is otherwise
built twice. Eighteen are open on 2026-12-26; those that change code under `src/` are among them #2898 (the fallen
house front), #2894 (the men at the barriers move), #2892 (her thought when the baby falls asleep), #2891 (cars at
the second crossing on day 1), #2889 (sixteen directions), #2888 (the child on the swing), #2867 (the fence round
street works), #2838 (the harbor's water), #2640 (touching a moving car) and #2341 (men out of a vehicle). #2896,
which makes a branch's tests at GitHub run only when asked for, is wanted before thirty builders push.

**Then the yardstick is tagged and the old game stands still** (fork 1): a change under `src/`, `tests/` or
`scenes/` is refused unless it is a fix for somebody playing the released game, and each such fix is followed by the
recordings it moves, made again.

**What goes on as today:** models and pictures that take the place of a picture under the same name (the atlas is
carried over, and the recordings name a picture by its name, not its place on a page); the sound auditions; plans,
the inbox, the board, playtests of the old game; the review of looks.

**What waits:** a picture or a model that needs new code to be shown, and every new behavior. **A queue entry is
built straight in Rust once the part it touches is proven equal**, never before: a change of behavior in a part not
yet proven cannot be told from a fault of the port. Two entries are built in as part of the move itself: sandy-bunny's
item "pictures are loaded only when a day needs them" and spotted-hare, "a day holds only the picture sheets it can
use", both in the page (part A11).

## 8. Tooling and rules

**The toolchain** is the trial's, pinned: Rust 1.101.0 with the target `wasm32-unknown-unknown`, fetched by a script
into a folder outside the checkout (`trials/rust-and-typescript/build.sh` does this today), a `rust-toolchain.toml`
and a committed `Cargo.lock`. The new code lives in one workspace, `game/`, a crate per part.

**Compile times with many builders** are in section 3 (`builders_at_once.out`): a minute at the worst for a part
built from nothing with 24 to 36 builders compiling at the same moment; under a second for a rebuild alone.
**One target folder for each builder, never a shared one.** Cargo locks a target folder for the length of a build, so
builders sharing one would wait on each other; finer locks are being worked on (the Rust blog's call for testing of
2026-03-13, "Build Dir Layout v2"), and I could not confirm they are in 1.101. A part names no crate from outside, so
a shared folder would save nothing anyway. The folder is under the builder's work folder in the home directory, never
in a small temporary folder held in memory, and never on the slow disk. A builder's checkout leaves out `docs/evidence`, which is 2.1
of the checkout's 2.4 GB. **What I have not measured** is the whole game built at once with full optimization, which
wave C's builders do: in a straight line from the trial it is about a minute and a half and some gigabytes of memory,
so those builds take turns at the machine's gate as Godot runs do today.

**Linting and checks**, all run by `tools/check.sh` in seconds, so that "CI can be run locally so builders can
verify" (inbox #2893) holds:

- `cargo fmt --check` and `cargo clippy` with every warning an error, the standing of "no warning the engine prints
  is left standing" (**godot**, woolly-finch 19).
- Clippy's lists of forbidden types and methods (`clippy.toml`): `HashMap` and `HashSet` in the game's crates (their
  order changes from run to run), the float functions of unpromised precision outside `base`, the machine's clock
  outside the page.
- `#![forbid(unsafe_code)]` in every part.
- A script over the `Cargo.toml` files: a part names only the shared crates, and a crate names nothing of a layer
  above its own. It takes the place of `tools/check_layers.py`, with `tools/layer_map.py`'s table as its input.
- A script that fails a `pub` field outside `contracts`' records, in the place of `tools/check_field_reads.py`.
- `tools/check_test_only_members.py`'s rule is the compiler's own warning for code nothing reaches, with test code
  not counted as a reach.

**The tests at GitHub.** `cargo test` of the workspace needs no engine and no browser; the old suites take a shard
500 to 600 s on a loaded machine (the record minty-quail, "the test runner lets frames pass and resets globals
between suites"), and the trial's proof, four simulated minutes for 2,200
people compared place by place, takes 1.6 s with its build (`builders_at_once.out`). On every pull request: the checks above, the tests of the crates it
touches, and the build of the page with its size written down. On `main`, always: everything, the recordings of
rungs 1 to 5, and the page opened in the headless browser CI already has (the `browser` job of
`.github/workflows/ci.yml`). The player's "Main should always run. Only branches should get on demand" (inbox #2893)
is kept: a branch's long proofs run when asked for. The parts reach `main` in rollups (section 3, "How the parts land"). The old game's jobs stay until stage 5 and run
only when the old game changes, so a rollup of Rust alone starts no Godot.

**The hooks and the skills.** 22 of the 29 skills speak of Godot or of a `.gd` file (counted). Three kinds:

- *The rules of the game* (**city**, **events**, **crowd-traffic**, **cues**, **balance**, **telemetry**): the
  fairness contracts, the guarantees, the vocabulary. They are about the game and stay; the class and file names in
  them are corrected in the pull request that moves each area, since "a skill found wrong is fixed".
- *The rules of the language*: **godot** is replaced by a skill for Rust (part A22), which holds the traps of this
  port and no general advice: order (the sort, the map), floats (which width where, which function from where),
  what a part may own and borrow (section 4), how a recording is made again. It starts short and grows by the
  mistakes made, as **godot** did. **designing-classes** and **writing-tests** are changed as section 4 says.
  **verify** gets the new commands.
- *The hook* (`.claude/hooks/project-rules.sh` and the table in `CLAUDE.md`): rows for `game/**` beside the rows
  for `src/**`, by the same areas, until stage 5 removes the old rows. The adapter for Codex stays frozen as
  `CLAUDE.md` says.

**The capture tools.** Of the 117 tools, 46 name Godot (17,700 lines). The page of pictures, the scene recipes and
the clips need three things, which parts A15 and A16 give: the game run without a screen for anything that is
counted (natively, in milliseconds); the page stepped tick by tick in a headless browser for anything that is looked
at, so that a clip "runs at the game's own pace" by construction; and the dev flags, which become the page's address
parameters and the runner's arguments under their present names (**cli-tools**). The repository already starts a
browser for checks (`tools/check-web-engine.sh --browser`, `tools/web-template/browser-check.mjs`). Pictures for
evidence are always taken with the browser's software drawing, so that two of them can be compared.

## 9. Size and risk

**The lines to be written.**

| What | Old | New, estimated | Basis |
|---|---|---|---|
| The game | 85,549 code lines | 75,000 to 95,000 | The trial: 1,770 lines of Rust for classes that are 3,424 lines of GDScript with the cars', the events' and the closures' branches left out, so about one for one; less what is dropped with Godot, which I could not count |
| The engine's services, written for this | none | about 8,700 | The sum of parts K1 and A10 to A16, each a guess |
| The tests | 137,066 lines of suites, 61,302 of rigs, fakes and probes | 80,000 to 110,000 | 541 of 571 suites are carried over or rewritten (section 5); the probes are not; nothing firmer until A21 |
| The recorder | none | a few thousand lines of GDScript | The trial's is 409 lines for one part |
| The tools | 17,700 lines name Godot | perhaps half of that | A guess |
| **In all** | | **about 170,000 to 220,000 lines** | |

**A length of time, and its basis.** In the two weeks from 2026-12-12 `main` gained 57,077 lines under `src/` and
101,129 under `tests/` (`git log --shortstat`, comments and moved lines counted), about 11,000 lines a day, built and
reviewed. At that pace 170,000 to 220,000 lines are 15 to 20 days, if all of it went into the move and every part
were as independent as a feature. The putting together, the proofs and the looking do not go side by side, so I say
**four to eight weeks**, and say that the basis is thin: one fortnight's pace, and one trial of 1,770 lines that took
a builder about a day. It leaves out the player's own time for looking and playing, and what the work costs in
tokens, for which I have no figure.

**What may go wrong, the likeliest first.**

1. **Drift in small places.** The order of two equal things in a sort, a whole number divided, a float printed into
   a log line, a dictionary walked in another order, a value that was a number in one branch and a text in another.
   None is hard; there are thousands of chances. The rungs find each at the first tick it shows, which is why the
   recorder comes before the writing. Old faults are ported as they are and fixed afterwards, or the proof cannot
   tell a fix from a fault.
2. **Contracts that turn out wrong** under thirty builders, each working round a missing question in its own way.
   Three builders fix them from counts; two real parts are written against them first; one keeper changes them.
3. **The last tenth.** Everything put together, 28 scenes and every row looked at, text and shaders by eye. The
   stages are whole things for that reason, and the pictures are compared by a measure first so that a person sees
   only the pairs that differ.
4. **A yardstick that is wrong**: a recorder that changes what it records, or records the wrong thing. Every
   recording is made twice and compared, and the recorder's own pull requests may change no line of the old game's
   behavior, which the old suites hold.
5. **Her feel.** The slide is the one thing she touches that is written anew by rule; a corner she sticks on is felt
   at once. It is in stage 1 so that the player meets it first.
6. **The phone.** A browser can take the drawing surface away and give it back; 26 sheets decoded at once are
   several hundred megabytes of memory. Sheets are fetched and held by the day, and losing the surface is handled in
   the page from the start. Neither is measured yet.
7. **The machine and the gate.** Thirty builders, a Godot for the recorder and the old game's own tests on 16 GB.
   The recorder's work is all in stage 0 and wave A; after that Godot is rarely started.
8. **The speed is not what the trial promises** once a whole city is drawn. Stage 1 and 2 measure it; it is the
   reason for the points to stop.

**What it costs the player:** for the length of the move, no new behavior in the game they can play, no new event,
no change to how a day goes; a share of their time for the looks and for one run through the whole game; and two
addresses to keep apart.

## 10. For the player

Only what only you can decide. Each is built on the pick unless you say otherwise; the first blocks the start.

**Fork 1. Does the old game stand still while the new one is written?**
*Context.* You said "let's wrap up the current PRs and then start rewriting" (inbox #2897). Nothing in your words
says what happens to the old game after that. The new game is proven by comparing it with recordings of the old
one; every change to the old game's behavior moves those recordings and has to be built a second time in Rust.
*Stand still* (my pick): after the open pull requests are in, the old game gets only fixes for something broken in
the released game. You get no new behavior for the length of the move, which I put at four to eight weeks on a thin
basis. Pictures and models that replace a picture under the same name still go in.
*Keep building in both*: you keep getting features, each costs about twice, and the day the two games play the same
moves away with every one.

**Fork 2. Is a run somebody has in progress carried over?**
*Context.* A save holds one run in progress: its seed, its day and what has happened in it; a day is planned again
from the seed when it is loaded (the record golden-pelican-teal-alpaca, of the police car at its real size: "a day
is planned again from its seed when it is loaded"). Today a save from an older form of the file
is not resumed (`src/autoload/game_save.gd` refuses a `format_version` it does not carry, and the form is at its
seventh), so runs in progress have been dropped before. I found no words of yours on old saves. The new game is on
the same site, so it can read the old save out of the browser's store; that is not tried yet.
*Carry it over* (my pick): the new game reads the old save once and goes on from it. It costs a small reader and a
test with a real old save, and it asks that the city and the day's plan come out the same for the same seed, which
the plan asks anyway.
*Start fresh*: nothing to build; whoever is in the middle of a run finds the title screen.

**Fork 3. How much has to be there before the address changes?**
*Context.* You asked whether it can be done progressively (inbox #2897). The new game is at `/next/` from stage 1,
so nothing forces the main address to change early.
*The whole game* (my pick): `/rc/` and then `/` change only at stage 5, when all fourteen days, the resistance and
the building play the same and you have played it through. Until then everybody who opens the game gets the old one
with its minute of loading. The old game then stays at `/godot/` until you say it can go.
*As soon as a day can be played* (stage 3): the fast start reaches players weeks earlier, and they get a game that
ends after day 3, or two games joined by a link.

**Fork 4. What at stage 1 would make you stop, and does the rest wait for your look?**
*Context.* The trial showed the first picture after 0.3 to 0.6 s on your phone, and a step of 200 to 800 walking
people in 0.035 to 0.131 ms, where the game's whole crowd step takes 11 to 14 ms today (not the same work: Godot's
own figure for the trial's slice is still being measured). It did not show a whole city drawn, nor the start with
real sheets of pictures; stage 1 does.
*Go on while you look* (my pick): the rest is started as soon as the contracts stand, the parts of stage 1 first, and
is stopped if stage 1 on your phone takes longer than 5 s to the first street she can walk on a good connection, or
draws fewer than 50 pictures a second with nothing but the city. Those two numbers are my proposal; they are yours
to set. If it is stopped then, what was written of the other parts is thrown away.
*Wait for your look*: after the foundations only the seven parts of stage 1 are written; the other twenty-nine
start when you have opened the page and said yes. Nothing is thrown away if you say no, and the move is longer by however
long the look takes.

## What I could not find out

- **Whether Godot's `sin`, `cos` and their kind give the same bits as the crate `libm`**, on the page and on Linux,
  and how many of their uses feed a decision and not a picture. Part K1 counts both.
- **Godot's hash, sort and random draws** are to be written out from Godot's own source and held by recordings; I
  read none of that source for this plan. The random numbers are proven by the trial.
- **How large the page's code will be.** A straight line from the trial (97 KB, 38 KB compressed, for 1,770 lines)
  gives about 4.7 MB, 1.8 MB compressed; that is a guess until stage 1.
- **Which sheets of pictures day 1 needs**, and so the start on a slow connection; and the pictures a second with a
  whole city drawn on the phone.
- **Godot's own figure for the trial's slice** on the page, which is being measured on another branch.
- **How many of the hubs' 1,159 methods are asked across parts**, which is the true size of the contracts.
- **How many suites fall away** as facts of Godot: nobody has read all 571 for it.
- **Whether the old save can be read from the browser's store.** The engine's manual says only that it is
  IndexedDB; that the store is named `/userfs` and holds one entry per file is a user's report on Godot's forum, and
  I did not try it.
- **Which font Godot's built-in one is, and what its license asks** of a sheet baked from it. The repository holds
  no font file.
- **Whether a browser for captures is installed on this machine**: none is on the path here; the trial's figures in
  `measured/` were taken in Chrome on a PC.
- **How many builders' reports the orchestrating session can follow at once**, and what the move costs in tokens.
- **Whether Cargo's finer locks for a shared build folder are in 1.101.** The plan does not need them.

## The probes

In `design-probes/`, each script beside its output:

- `count_src.py`, `count_src.out`, `graph.json`: the scripts, the code lines by folder, who names whom, the rings.
- `ring_cut.py`, `ring0_greedy.out`, `ring1_greedy.out`, `rings_small_greedy.out`, `rings_by_folder.out`: which
  scripts hold each ring.
- `count_layers.py`, `count_layers.out`, `layers.json`: lines by layer, and how much of each is engine nodes.
- `count_engine.py`, `count_engine.out`, `count_order_traps.out`: what of the engine the code names.
- `hub_surface.py`, `hub_surface.out`: each hub's public methods and which folders ask them.
- `parts.py`, `parts.out`, `folders.out`: every script laid in a part, and which parts name each other.
- `count_tests.py`, `count_tests.out`: the suites by area and by how they reach the engine.
- `compile_times_trial.out`: the trial's crate built in five ways.
- `builders_at_once.sh`, `builders_at_once.out`: 1, 6, 12, 24 and 36 builders compiling and proving at once.
- `probe-web/`, `probe_web.out`: a few lines against the browser's crates, their size and build time.
