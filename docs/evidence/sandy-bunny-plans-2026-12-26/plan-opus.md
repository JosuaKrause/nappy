# The whole game moves to Rust: the Opus plan

## For the player: one page

**What happens.** A new game is written in Rust beside the old one, at an address of its own, and grows there until it plays the same. Then it takes the old one's place. The game you have stays online and playable the whole time.

**What moves over untouched:** every picture, model, text, number and event of the game, and all your decisions about them. What is written anew is the code, and the small part of Godot the game really uses. The game has no sound in it today, so there is none to move.

**Why beside, and not piece by piece inside Godot:** the wait at the start comes from Godot, the code that runs inside it, and a download that has to be complete before anything shows. As long as Godot is on the page, that wait stays. Rust inside Godot on a web page is also still called experimental by the people who make it.

**Why not all in one go:** the code is written mostly in parallel either way. Growing beside the old game costs little extra, and you see on your phone after each step whether it was worth it.

| Step | What you can open on your phone | What it tells you |
|---|---|---|
| 1 | Your street, the real houses, and you walk with the stroller. Nobody else is there. | How soon the game starts |
| 2 | The same with all people, cars and traffic lights | Whether it runs smoothly |
| 3 | All of day 1: events, the baby, the way home, winning and losing, the menus | Whether it feels like the game |
| 4 | All fourteen days, the resistance, saving | The game, but for its ending |
| 5 | The escape and every ending | The whole game |
| 6 | The normal address shows the new game | Your old save still works |

**You can stop after step 1 and after step 2.** That is on purpose: these two answer the reasons for moving. Step 1 is cheap. By step 2 much of day 1 is already being written.

**What to expect.** Today the start takes 54 seconds in our slow-phone test. I expect 5 to 10 in Rust. That is an estimate; step 1 measures it.

**What it costs you.**
- Nothing new in how the game plays until step 6. New models and pictures can go on, since they move over.
- Some evenings of playing and comparing.
- Some small differences will slip through and show only when you play. The old game stays reachable so that you can compare.

**How long.** Roughly one to two weeks of helpers working, not counting the times they stand still for the weekly limit or wait for you to play. Section 9 says what this rests on; it is a rough figure.

**What only you can decide** is in section 10: three questions, each with my pick.

---

## 1. Progressively or at once

**Pick: a Rust game that grows beside the old one at `/rc/rust/`, built in parallel, shown in stages.**

| | Rust inside Godot, part by part | **Beside, in stages** | One cut |
|---|---|---|---|
| Playable on the way | always the whole game | the old game whole, the new one growing | the old game, then the new one |
| Measurable on the way | what a step costs, part by part | start time at stage 1, pictures a second at stage 2 | nothing until the end |
| Start time | no better: Godot stays, in a build that can also load extensions | the gain is seen first | the gain is seen last |
| Thrown away | every bridge between GDScript and Rust, and all drawing on Godot's side | the recorders (section 5) | the recorders |
| Main danger | an experimental base: the godot-rust book says so, needs nightly Rust, and "cannot catch panics in Wasm yet" | two games for a while; the old one must stand still | all faults arrive together |

The trial at `/rc/trial/` already shows the pattern: a page of its own, no engine, first thing seen after 0.3 to 0.6 s on the player's phone.

## 2. What is carried over, written anew, dropped

**Carried over as it is:** `art/`, the packed sheets and `regions.json` (26 sheets, 10.7 MB, none larger than 1,838 px on a side, so WebGL 2 on any phone takes them), the Blender and picture tools, `docs/`, the queue, the inbox, the records, the reviews of looks. The rows and tables (`src/events/data`, `src/ui/texts.gd`, `src/autoload/tuning.gd`, the kits in `src/city`) keep their numbers: **a script reads them out of the running old game and compares them field by field with the Rust tables**.

**Written anew:** the 85,549 lines of code under `src/` (`opus-probes/graph.out`) and the engine services below.

**Dropped with Godot:** the 8 scene files of the game (`scenes/`), the import step, the custom web template, the interpolation switches, the workarounds in the **godot** skill, and the checks the compiler takes over (section 8).

### Every engine service the game uses

Counted in `src/` with comments and texts left out (`opus-probes/engine.py`, `engine.out`). "220 / 66" is 220 uses in 66 files.

| Service | Counted | In its place |
|---|---|---|
| Moving and sliding a body | `move_and_slide` 1, `move_and_collide` 1, both in `src/player/stroller.gd` | One slide of our own, for one body (she and the pram), against circles, rectangles, capsules and convex outlines. Everybody else already moves on the game's own code |
| Bodies that stand | `StaticBody2D` in 9 files; no `Area2D`, no ray, no question to the physics world | Shapes in one table, found by grid cell |
| Random numbers | `RandomNumberGenerator` 220 / 66 | Port of our own. **Tried:** `opus-probes/draws/port.rs` gives the same as Godot in every printed line |
| Hashes | `hash()` 84 / 49, of texts, numbers, places and short lists | Same port, same proof |
| Sorting | `sort_custom` 62 / 40 | **A port of Godot's own sort**, since Godot leaves equal entries in an order of its own. With Rust's sort, 1,492 of 1,500 entries of a list with many ties landed elsewhere; the port matches (`draws/sort_port.rs`; its rare heap-sort branch is not tried) |
| Dictionaries, which keep their order | 1,132 / 202 | An ordered map (`indexmap`), removing in order. Rust's own map has no fixed order and is banned in the simulation |
| Number widths | `Vector2` 5,598 / 390 | A place is 32 bits, every other number 64, as in the trial. One vector type of our own |
| Sine, cosine, angles, powers | 155 / 54 | Rust's own. Its documentation leaves the last digit open by platform, so tests to the bit run on the same Linux as the recordings, and the phone may differ in a last digit |
| Shape arithmetic (`Geometry2D`) | 26 / 15 | A handful of small functions |
| Steps and frames | `_physics_process` 26 / 25, `_process` 41 / 40, priorities set in 8 files | **One written list of what steps when**: 30 steps a second, two at most in a frame, pictures drawn between the last two steps |
| Pausing | `paused` 28 / 10, `process_mode` 74 / 14 | Pausing is not calling the step. Screens have a clock of their own |
| Timers, tweens, waiting | 1, 3, `await` 22 / 13 | Counters on the step's clock |
| Signals | declared 94, sent 114, joined 107 | A list of what happened, returned by each step and handed upward |
| Drawing | `_draw` 54 / 50, `queue_redraw` 113 / 48 | A painter: a list of picture pieces a frame, sorted by layer and then by feet (`src/world/draw_layer.gd`), sent in few calls |
| Tile ground | `TileSet`, `TileMapLayer` in 6 files | Ground regions drawn once into a texture and kept near her, as `SceneryGround` does by region today |
| Shaders | 10 files and 3 shared pieces (water, doorway, halo, colors by number, the drain at a loss) | The same formulas in WebGL 2's language |
| Shadows | from the shadow sheet and by code; no engine light anywhere | Drawn the same way by the painter |
| Dusk | `CanvasModulate`, 1 file sets it | One color multiplied in the shader |
| Camera | `Camera2D` 44 / 13, with its smoothing | Our own; the way the view follows her is recorded and compared |
| Text and fonts | `Label` 35 / 11, `RichTextLabel` 2, drawn text 8 / 5, Godot's built-in font in 5 files | The browser's own text over the picture, with that font as a small file. Its license is checked before it ships |
| Menus and settings | the title, the pause, the day's summary, the HUD, the touch controls | HTML, turned with the picture on a phone held upright |
| Touch and keys | 8 input handlers, `Input` 51 / 8 | Pointer and key events of the page, gathered into one value a step |
| Sound | **none**: no `AudioStream`, no `AudioServer` | Nothing now. The browser's own sound when the game gets some |
| Saves | one JSON file, which Godot's web build keeps in the browser's database | See below |
| Web access | `JavaScriptBridge` 22 / 7 | Direct |
| Stills and clips | `AutoScreenshot`, the burst, `--write-movie` | The page in headless Chrome, stepped by hand so that a clip has exact frames |
| Counts and logs | GoatCounter through the page; the run log as a file | The same events and the same log lines, so `docs/TELEMETRY.md` stays true |

**Old saves are read.** They are one JSON text (`src/autoload/game_save.gd`, `FORMAT_VERSION` 7). Emscripten keeps files in a browser database named after the folder, in a store `FILE_DATA`, under the file's path, in a field `contents`; a page at the same address can read it. A save names tiles of its seed's city, so this works only because the city comes out the same. **Until the switch the new game writes a save of its own** and never touches the old one. I have not tried the read in a browser: stage 1 does.

### Crates from outside

| Crate | Pick | Why |
|---|---|---|
| `wasm-bindgen`, `js-sys`, `web-sys` | yes | The way Rust calls the browser. `wasm-bindgen` moved to an organization of its own in 2025 with new maintainers and still releases. The trial did without; a whole game needs keys, pointers, text, storage and WebGL |
| `indexmap` | yes | The ordered map |
| `serde`, `serde_json` | yes, for saves and logs only | Their size on the page is measured at stage 1; over 100 KB, a small reader of our own takes their place |
| An engine (Bevy, macroquad) or `wgpu` | **no** | The game uses few engine services, all listed above, and the start time is a reason for moving. `wgpu`'s documentation calls its WebGL 2 path a fallback that lacks features. I found no trustworthy size comparison |
| `resvg`, on our machines only | later | 382 SVG drawings are baked by Godot today (`tools/bake_atlases.gd`). The last Godot bake is kept as PNG; `resvg` bakes only what is changed after |

## 3. The cut into parts

### The idea that makes parts independent

Most of the old code is a chain in which each piece makes a finished result the next one reads: seed, city, closures, routes, walls, the day's events. **The contracts are those results, and the old game can write every one of them to a file.** So a builder of the routes needs no builder of the city: they read a recorded city and must produce the recorded routes. The recording is both the stand-in for the neighbors and the proof.

Where a part asks others while it runs, the contract is an interface, and its stand-in is a **tape**: it holds the questions and answers of the old game in order, gives the recorded answer, and fails when the question differs.

### The contracts

Five crates in `game/crates/`, written first. **Types and function heads are fixed first, in one pull request that compiles with empty bodies**; the bodies follow while others already build against the heads.

| Contract | Holds | Old lines |
|---|---|---|
| `base` | vectors, shapes, the street lattice, draws, hashes, the sort, `Tuning` | 2,492 |
| `rows` | the event rows, the tables of parts, the day's spec, the texts, the run's settings | 7,868 |
| `facts` | finished results: the map, the street network, closures, routes of the day, event plans, where a body stands, the run's state | 7,297 |
| `ports` | interfaces and what is told: her place, what is in view, the live events, the way-finder, what happened | 1,512 |
| `paint` | the picture list, layers, sheets, shadows, the halo | 1,382 |

- **By whom:** one author writes the heads of all five, reviewed by a model of the other kind. Then seven builders fill the bodies, one each for `base`, `rows`, `ports` and `paint` and three for `facts` (the map; closures and reachability; plans and run).
- **After that** only a keeper of the contracts changes them. A change is a pull request of its own and must compile the whole workspace, which took 6 s for 85,000 lines here.

### How big the knot really is

I put all 648 scripts into the five contracts and 41 parts and counted every name taken across a border (`opus-probes/cut.py`, `cut.out`, all names in `cut-v.out`):

- 3,023 names cross a border.
- 1,977 of them are met by a contract as it stands.
- 48 go from a contract up into a part and have to be turned round.
- 998 go from part to part. 202 of those come from the root and the developer's rigs, which may know everybody. **796 need a contract:** 207 only want a function or a number of a class, and that moves down; 187 make the other object, and the making moves to the root or its result becomes a value; 402 hold the other object and get an interface.

They aim at few classes: 33 take half of them, led by `EventInstance` (48), `Stroller` (30), `TutorialRoute` (27), `EventPictures` (26), `Navigator` (22) and `EventManager` (19). **So fixing the contracts is real work, not a formality, and it is where the plan is won or lost.** The script stays in use: each contract that is written must bring the 796 down, and stage 0 ends at zero.

My rings are 103, 79, 20 and 12 scripts; the task says 116 for the first. I count a script by its class name with comments and texts stripped, and did not find what makes the difference.

### Cutting the ring of 103 (events' plans, routes, city)

It exists because results and their makers share a class. Each cut below stands in `cut-v.out`:

1. **Questions about the map move to the map.** `CityMap` calls `ClosurePlanner` for a calm area's rectangle; `RoadClosure` calls `TutorialRoute.is_a_precinct()`; two scripts call `CityGenerator.swing_park()`. All read only the map.
2. **A result does not make itself.** `CityFixtures` calls the planners of lamps and trees; `Corridor` and `DayStreets` build themselves from `RouteTree`. The results stay in `facts`; the making moves to its part.
3. **The map is handed the answer** about which calm areas are shut (`calm_to_shut`), where today it asks the planner back.
4. **`EventScheduler`'s fixed questions** (`role_for`, `ground_of`, `clearance_around_her`, the spacing) move to `facts`. Most of the 19 scripts that name it want only those.
5. **`EventPlan` is a finished value** in `facts`. 88 scripts read it.
6. **`BodyStance` takes one small shape** out of `WalkGround`; the shape moves down.
7. **The street rules judge through one interface**, the `StreetRule` that exists today, over the question they are already handed.
8. **The generator checks its city through an interface** ("which routes, which regions?"), since it calls the routes and regions on half-made cities. Its stand-in is a tape. This is the one place in this ring where recorded results are not enough.

After that eight parts stand side by side: city-making, city-dressing, routes, closures-and-regions, seals, street-judge, dawn-draws, dawn-phases. None names another.

### Cutting the ring of 79 (live events, resistance)

1. **An event has no picture.** `EventInstance` is a drawn node today and holds its look. In Rust an event is state; each step gives a value of what is to be seen (place, facing, phase, stride), and the looks read that. This takes the 25 looks out of the ring.
2. **Sizes taken from pictures** (`EventFootprints` names `EventPictures` 25 times) become a table worked out when the sheets are baked.
3. **An event is a core and its abilities.** The core (place, phase, clock) and the list of abilities are separate fields, so an ability can change the core while it runs. Chasing, driving and leaving are parts of their own behind one interface.
4. **Others hold a number, never an event.** `ResistanceDirector` names `EventInstance` 30 times. It gets an interface to the live events: find, send, silence, ask where.
5. **The day's planner is handed the resistance's wishes**, in place of the director.
6. **The poster walls ask through the same interface** as the resistance.

**What stays tied together:** the order in which the manager calls its parts (`_tick_the_events()`: broadcast, repeats, what lies ahead, sighted, encounters, warnings, doors, catches) is itself behavior. It is written down from the old code as a list and tested in the-event-manager with tapes of all its parts.

**The ring of 20 (crowd)** is cut into walkers, cars and the keeper. They meet in the list of who stands where, updated as each one moves, as the trial does. **The ring of 12** is drawing only and goes into `paint`. The smaller rings lie inside one part each, where Rust does not mind them.

### The parts

44 parts: the 41 counted and three without an old file. "Old" is lines of GDScript.

| Part | Old | Proven by |
|---|---|---|
| **Stage 1** | | |
| shell: loading, input, storage, page | new | tests in headless Chrome |
| painter: WebGL 2, sheets on demand | new | pictures of fixed lists |
| bodies: the slide | new | rules, and recorded walks along walls |
| her | 1,029 | tape of keys, places and the baby's meters |
| atlas-and-ground | 1,264 | ground lists to the bit; pictures |
| houses | 2,415 | which piece stands where, to the bit; pictures |
| shadows | 524 | outlines; pictures |
| street-things | 1,988 | places to the bit; pictures |
| water-and-edge, with the shaders | 507 | pictures |
| figures | 737 | which picture at which stride |
| controls | 611 | recorded touches to directions |
| the-game (root) | 1,723 | grows with every stage; the whole-day runs |
| **Stage 2** | | |
| walkers | 2,670 | tape, to the bit, as the trial did for 132,000 places |
| cars | 1,498 | the same |
| crowd-keeper | 1,627 | the same |
| finding-the-way | 1,154 | recorded questions and answers |
| park-people | 896 | tape |
| city-dressing | 1,566 | recorded results |
| frame-figures | 2,025 | rules; much falls away |
| **Stage 3** | | |
| city-making | 1,249 | recorded cities |
| routes | 1,706 | recorded results |
| closures-and-regions | 860 | the same |
| seals | 1,049 | the same |
| street-judge | 2,255 | recorded questions and verdicts |
| dawn-draws | 1,650 | recorded results |
| dawn-phases | 1,847 | the same |
| an-event | 2,144 | tape |
| events-that-chase | 974 | tape |
| events-that-drive-or-leave | 1,162 | tape |
| events-sent-to-her | 2,658 | tape |
| the-event-manager | 2,290 | tape, and its order list |
| picture-tables | 1,136 | tables compared |
| looks-of-people-and-animals | 1,609 | picture lists, pictures |
| looks-of-vehicles-and-barriers | 1,345 | the same |
| hints | 2,118 | tape |
| screens | 2,041 | pictures; recorded presses |
| day-flow | 1,522 | recorded days |
| **Stage 4** | | |
| resistance | 2,981 | tape |
| the-cordon | 1,750 | tape |
| saves-and-counts | 584 | old saves in, the same run out |
| the-run-log | 1,132 | the same lines as the old log |
| scene-recipes | 2,790 | plays the 27 recipes that exist |
| rigs: the robot walk, stills | 2,384 | whole-day runs |
| **Stage 5** | | |
| escape-building | 1,528 | rules only, no recorded numbers (inbox #2890) |

Which file goes where is a list in `cut.py`, so the cut can be argued with and counted again.

### The order

```
 heads of the contracts (1 author)
   |
   +-- bodies: base, rows, facts x3, ports, paint --+
   +-- recorders in the old game --> recordings ----+
                                                    v
 STAGE 1: 12 parts at once --> your street --> GATE 1: start time
                                                    |
                                                    v
 STAGE 2:  7 parts --+
 STAGE 3: 18 parts --+ 25 at once --> people, cars --> GATE 2 --> day 1
                                                    |
 STAGES 4 and 5: 7 parts as builders come free --> 14 days --> the escape
                                                    |
                          whole-day runs, your play --> the switch
```

Only the root waits for others. The recipes and the rigs can be written early but proven only on a game that runs.

### How many builders at once

Measured here with the trial's Rust copied to three sizes, while the machine was busy with other work (`opus-probes/compile.out`):

| | 3,400 lines | 10,200 | 85,000 |
|---|---|---|---|
| check, from nothing | 0.1 s | 0.8 s, 180 MB | 6 s, 590 MB |
| build and run tests, from nothing | 0.7 s, 200 MB | 1.4 s, 250 MB | 21 s, 850 MB |
| the same after one change | 0.2 s | 0.4 s | 12 s |
| the page's file | 1.8 s, 220 MB | 4.4 s, 290 MB | 72 s, 880 MB |

The copies have hardly any tests and use no crate, so real parts will take more.

- **Memory:** of 16 GB about 3 go to the system and Claude. Thirty helpers compiling at the same instant take about 8 GB, and one whole build at a time adds 1. That leaves little spare, so 30 is the limit.
- **Processor:** 24 threads carry 30 such loops, since each lasts a second or two.
- **Godot is the heavy one:** one process took 0.6 to 2.2 GB while I measured. So recordings are made once, by one runner, and builders never start Godot.
- **Reviews:** the project merged 21 to 56 pull requests on most recent days, and 82 once. Parts live in separate crates and rarely conflict, so several can go in as one roll-up.

| Stage | Builders | Reviewers | What limits it |
|---|---|---|---|
| Heads of the contracts | 1 | 1 | one hand must hold it |
| Bodies and recorders | 7 + 3 | 2 | independent work; Godot's memory |
| Stage 1 | 12 | 3 | the number of parts, and gate 1 on purpose |
| Stages 2 and 3 | **25** | 5 | memory: 30 helpers |
| Stages 4 and 5 | 7, plus fixes | 3 | the number of parts |
| Whole-game faults | 6 to 8 | 3 | finding a fault needs the whole game |

What I cannot say is how fast 30 helpers use up the weekly limit.

## 4. Who owns what

- **`Game`** owns the unchanging rows (one shared, read-only box), the `Run`, and at most one `Day`.
- **`Day`** owns, as separate fields: the `City`, `Her`, the `Baby`, the `Events`, the `Crowd`, the `Resistance`, the `Hints`. Separate fields are what lets one be changed while others are read.
- **The map** is one shared, read-only box after the city is made. What changes by day (closures, held streets, who stands where) is a separate `Today` that the `Day` owns. The 79 places that hold the map today become a borrowed argument.
- **The step** is one function in the root. It runs the parts in the old order, which is read off the old game and written down in stage 0. Each part is handed `&mut` its own state, `&` what it reads, and a list for what it wants to tell. Nobody keeps a reference between steps.
- **Numbers in place of references:** `EventId`, `PlanId`, `CarId`, `WalkerId`, `StreetId`, `GateId`. An `EventId` carries a counter, so the number of an event that is gone finds nothing. This replaces `is_instance_valid` (114 uses in 43 files), `get_instance_id` (55) and weak references.
- **Shared boxes that can be changed** (`Rc<RefCell>`) are used in one place, the shell, where the browser calls back. The player allows them; in the simulation they would hide who changes what, so a builder who needs one there asks the keeper of the contracts.
- **Abilities** of an event are boxed interfaces, as `EventBehaviour` is a class of its own today.

**What changes in designing-classes:**

| Rule | In Rust |
|---|---|
| Layers | stay; each part is a crate, and Cargo refuses a name it does not depend on |
| Told upward by an event or a callback | the list a step returns; callbacks nearly vanish |
| Handed, never fetched | stays; no global that can change |
| Fields are not API | fields are private unless marked, so the compiler holds it. Plain values such as a place have open fields |
| A mode is configuration; a fact is derived once; code nobody reaches goes | stay word for word |
| Composition, never subclasses | Rust has no subclasses |
| The new name for a former yes-or-no field | falls away: a forgotten `()` does not compile |

## 5. Proof that it plays the same

**The yardstick is one frozen commit of the old game**, tagged `last-godot`. Recorders are added on it, following `trials/rust-and-typescript/godot/make_slice.gd`. The recordings are made by a script from that tag, so they can always be made again. A small set is checked in with the tests; the large set stays on this machine, with its checksums checked in.

| Layer | What | How exact |
|---|---|---|
| 1. Tables | every row, text and number | equal |
| 2. Dawn | the cities of 200 seeds (the number `test_generator.gd` checks); all results of dawn for 14 days of a smaller set | **to the bit** |
| 3. Tapes | crowd, events, resistance, baby, hints on recorded walks, **with her place given from the recording** | **to the bit** |
| 4. Her walk | speed, turning, sliding along walls, squeezing past | **same rule**: within 0.1 px on recorded walks; never inside a body, never stuck |
| 5. Whole days | the three full runs (`tests/full_run_rig.gd`) and the robot's walks, first with her place given, then with her own slide | with her place given, the same log lines, as `test_observers.gd` compares; with her own slide, the same rules, outcomes explained where they differ |
| 6. Pictures | the same moment in both games from the 27 scene recipes, side by side | by eye, helped by a difference picture |
| 7. The player | each stage on the phone | how it feels |

**Why her place is given:** Godot's slide is a general solver. Matching its last digit is not worth it, and one differing digit in her place would make every later comparison fail for no reason. Giving her place tests everything else to the bit, and her alone by rule.

**The escape** is held to its rules only: the player said its numbers "are certainly not gospel" (inbox #2890).

**A fault of the old game found on the way** is carried over as it is, written down, and fixed after the switch. Fixing it on the way would break the comparison.

**What this proof does not see:** how the game behaves on a phone that falls behind, moments no recording has, and how it feels. The trial's README names a change its own proof does not catch (a gap of 14 px taken as 15).

### The old tests

There are 571 suites (`opus-probes/tests.out`), 137,000 lines, with 16,023 checks. The task's 713 does not match my count of `test_*.gd`.

| Kind | Suites | What becomes of them |
|---|---|---|
| Values only | 264 | mostly carried over as the part's own tests; those on packing sheets and engine types fall away |
| On a generated city | 131 | the generator's guarantees are carried over; much of the rest is replaced by layers 2 and 3 |
| Nodes, with or without frames | 136 | rules carried over; loading, leaks and interpolation fall away |
| Boot the whole game | 21 | replaced by layer 5 and a few browser tests |
| Play a scene recipe | 14 | the recipes themselves are carried over |
| Read the source text | 5 | fall away, or become a check of the Rust |

The kinds are sorted by a script that looks for words in the suites, so single ones may stand in the wrong row. **Each builder gets the list of old suites that name their classes and answers for each: carried, held by recording X, or gone because Y.** The reviewer checks that list. No suite disappears in silence, since many hold something the player once asked for.

**One rule for all parts:** a test of a part uses contracts, recordings and tapes, never another part. A crate that names another part, in its code or its tests, fails the check.

## 6. The stages

| Stage | On the phone | Passed when |
|---|---|---|
| 0 | nothing new | the heads are signed by two models; `cut.py` finds no name without a contract; recordings exist; tables compare equal |
| 1 | `/rc/rust/`: a recorded city, she walks | **Gate 1:** something seen within 2 s and walking within 10 s, under the limits that gave 53.7 s |
| 2 | people, cars, lights | **Gate 2, on the player's phone:** 50 pictures a second where today there are 22 to 33 |
| 3 | day 1, any seed | layers 2 and 3 for these parts; the player has played it |
| 4 | days 1 to 14, saving | layer 5 for all three full runs |
| 5 | the escape, all endings | the player has played one run to its end |
| 6 | `/rc/` becomes the new game, then `/` with a release | the player says so |

**Why I expect 5 to 10 s.** Of the 53.7 s:
- **28.5 are the download.** That shrinks to the game's code and the sheets the first day draws. For the code, 85,000 lines gave a file of 2.5 MB; the trial's file shrinks to 39 % when compressed, so 1 to 2 MB is likely, against 7.2 MB for the engine. The sheets are the larger rest, about 0.8 s for each MB; which ones day 1 needs is not yet counted.
- **14.5 pass before the game's first own line.** Those go.
- **11 are sheets and city.** Rust should do that several times faster. The trial's 0.3 to 0.6 s covers far fewer pictures and no city making, so it promises nothing here.

**Releases meanwhile:** the old game stays the release. No release of the new one before stage 6.

**A fault found late:** the old build stays at `/old/`, and the root can go back to it with one deploy. The new game never writes the old save, so nothing is lost by going back but what was played since.

**When to stop:** if gate 1 or 2 is missed and a second try does not reach it. Before gate 1, 17 of the 49 pieces (5 contracts, 12 parts) are built; before gate 2, up to 25 more are under way. A more careful order would hold stage 3 back until gate 2; I would not, since the trial already showed a step of 0.13 ms for 800 people on the phone where the old game's crowd step, cars included, takes 11 to 14.

**After the switch** one pull request deletes `src/`, `tests/`, `scenes/` and the Godot tools. History keeps them.

## 7. The old game meanwhile

- **Finished first:** the open pull requests, each merged or closed by name; 11 of the 18 open ones are not drafts. Then the tag `last-godot`.
- **Stops at the tag:** every change to `src/`. The one exception is a fault that keeps people from playing; it goes into both games.
- **Goes on:** models, renders, pictures, sounds, texts under discussion. They wait and reach players with the new game.
- **Falls away:** entries that work around Godot's slowness, such as merry-walrus (the game is laggy again), brisk-egret (the sheets' upload to the graphics card) and downy-hare (the web build's frame). They are closed only once the new game shows the fault is gone.
- **Built straight in Rust after the switch:** everything else in the queue that changes how the game plays. Not before, or there is nothing left to compare with.

## 8. Tooling and rules

- **Each builder has a build folder of its own.** Cargo locks a whole build folder while it works, so a shared one would make 30 builders wait in line. The folder of my three trial sizes together was 350 MB; 30 of them fit easily on the Linux disk.
- **Work trees leave out `docs/evidence`** (2.1 GB).
- **One command, `tools/game.sh`**, with `check`, `test <part>`, `page`, `shot`, `compare`. `check` runs the format, `clippy` with warnings as errors, and the part's tests. The trial's toolchain has no `clippy` for the pinned version yet; it is added.
- **At GitHub** one job takes the place of the twelve test shards: format, `clippy`, all tests, the page, one start in headless Chrome. Main always runs it; branches on demand, as the player asked (inbox #2893).
- **The compiler takes over** `check_layers.py`, `check_field_reads.py`, `check_overrides.py` and the `field_to_method` tools. The queue, inbox, identity, board and docs tools do not change.
- **The tools that start Godot** (run, test, shot, record, trailer, export, bake, recipes, preview, cost table and a few more) get a new inside behind the same command.
- **Skills:** a new **rust** skill takes the place of **godot**. **writing-tests**, **verify**, **designing-classes** and **telemetry** get their Rust sections before the first builder starts. **events**, **city**, **crowd-traffic**, **cues** and **balance** keep their rules and change file names at the switch. The hook's table gets rows for `game/crates/**` that name the same skills as the old paths.
- **Captures:** Chrome stepped by hand, one still or an exact clip, in place of Godot's `--write-movie`. How fast that is, I have not measured.

## 9. Size and risk

**Size.** 85,549 old lines. I expect 55,000 to 85,000 in Rust, plus tests. The trial needed about 1,600 lines for the walking half of about 2,500 old ones, but it left rare rules out, so it is only a hint.

**Time.** One to two weeks of helpers' work. The basis is thin. The trial went from the player's note to an open pull request in 66 minutes and was merged after three and a half hours, both languages included. The project merges about 40 pull requests a day. The 49 pieces are then about two days of merging, and I allow three to five times as much for faults that show only in the whole game. Not included: standstills at the weekly limit, and the player's time.

| Risk | How likely, how bad | Against it |
|---|---|---|
| **The contracts are cut wrong**, and 25 builders wait for a repair | small repairs certain, a large one costly | heads reviewed by a second model; stage 1 builds on them before the big wave starts; one keeper |
| **It is equal in every test and still feels different** (her slide, the camera, touch) | likely | these come first, at stage 1, on the phone |
| **"To the bit" fails late on something small** (order in a dictionary, ties in a sort, a number's width, the order of steps) | certain in places | draws, hashes and the sort are tried already; ordered maps only; a tape names the first step that differs |
| Something nobody recorded is lost | likely | the list of old suites, answered one by one; the old game at `/old/` |
| The queue stands still longer than thought | possible | gates; models and pictures go on |
| A phone's browser drops the graphics while the page is in the background | possible | the painter can load everything again; tested by forcing it |

**What I could not find out:**
- how the phone behaves with a full page of this kind, before stage 1;
- which sheets day 1 needs;
- how long recording 200 cities and the days takes in Godot;
- how fast 30 helpers use the weekly limit;
- the crates' share of the page;
- Godot's own figure for the trial's slice, which is still being measured.

## 10. For the player: three questions

**1. May the game stand still while it moves?** From the start until the switch, nothing new would come into how the game plays. Models and pictures go on. The old game is the ruler the new one is measured with; if it changes, the measuring starts again.
- *Stand still:* roughly one to two weeks without anything new in play, and the shortest way.
- *Small changes go on:* each one is built twice and measured again.
- **My pick: stand still**, except for a fault that keeps people from playing.

**2. What must the first two steps show, or else we stop?** I propose: after step 1 you can walk within 10 seconds in the slow-phone test that takes 54 today; after step 2 your phone draws at least 50 pictures a second where it draws 22 to 33 now.
- *Stricter:* we may stop over something that could still be improved.
- *Looser, or no limit:* we may spend the whole work on a small gain.
- **My pick: these two numbers**, with a second try for each.

**3. How long does the old game stay reachable after the switch?** It would be at an address of its own, `/old/`, so that you can compare when something feels off.
- *Longer:* costs nothing but room, though somebody may end up in the old game by a saved link.
- *Not at all:* a fault found late is harder to judge.
- **My pick: until you have played the new one to an ending twice**, then it goes.

**Built on my pick, say so if you want it otherwise:** old saves go on in the new game. Faults of the old game are carried over first and fixed after. The switch happens only when you say so.

## Sources

- [godot-rust, Export to Web](https://godot-rust.github.io/book/toolchain/export-web.html): experimental, nightly, no catching of panics
- [Rust, `f64`](https://doc.rust-lang.org/std/primitive.f64.html): square roots exact, sine and the like open in the last digit
- [Godot, `random_pcg.h`](https://raw.githubusercontent.com/godotengine/godot/master/core/math/random_pcg.h): checked by running both
- [Emscripten, `libidbfs.js`](https://raw.githubusercontent.com/emscripten-core/emscripten/main/src/lib/libidbfs.js): where a Godot web save lies
- [Cargo's build folder rework](https://goals.rust-lang.org/2025h2/cargo-build-dir-layout.html): one lock for the whole folder; a finer one was still behind a switch in the source I found
- [Rust's note on the rustwasm organization](https://blog.rust-lang.org/inside-rust/2025/07/21/sunsetting-the-rustwasm-github-org): where `wasm-bindgen` went
- [wgpu on the web](https://wgpu.rs/doc/wgpu/documentation/platforms/web/index.html): WebGL 2 as a fallback (read from a search result, not the page itself)
- `opus-probes/`: `graph.py` (sizes, rings), `cross.py` (the rings' edges), `engine.py` (engine services), `cut.py` (the cut), `tests.py` (the suites), `draws/` (random draws, hashes and the sort against Godot), `peak.py` and `compile.out` (compiling)
