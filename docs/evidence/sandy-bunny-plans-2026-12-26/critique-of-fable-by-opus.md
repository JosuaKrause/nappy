# Critique of design.md (Fable) by the Opus planner

"D" is design.md, "O" is plan-opus.md. New probes for this file: `pace.py`, `sines/`, `self/a.rs`, in
`opus-probes/second/`.

## 1. What is wrong in D

1. **Stage 1 cannot be built from the parts it lists.** D 6 gives it "the generator, parks and fixtures (B1, B2)" and
   puts routes and closures (B4, B5) into stage 3. The generator runs on both: `city_generator.gd:285`
   `RegionPlanner.assign(map, rng)`, `:1443-1449` `ClosurePlanner.home_street`, `calm_areas`, `RouteTree.for_the_run`,
   `:2205` `TutorialRoute.on`. D's own table says B1 is handed `Routes` and `ClosurePlans`. With fakes there is no
   city of a seed to walk in. B4 and B5 belong in stage 1.
2. **"Wave A: none waits for another" is false.** The settings, the event rows and the shapes are in rings with each
   other: `Tuning` (A1) names `PursuitSpec` (A3) and `VehicleFootprint` (A9); `DaySpec` (A2) names `EventDef` (A3) and
   `EventCatalogue` (A4), and `EventDef` names the catalogue; `GroundShape` (A9) names `TileGrid` (A7), which names
   `Tuning`. The map's record (A8) stands on A5, A7 and A9. D's `parts.out` shows it: D1 names D2 6 times, D2 names D1
   20 times. As crates these refuse to compile. They are contracts and need the same first hand as `contracts`.
3. **A behaviour "is handed its instance as `&mut dyn LiveEvent`" while that instance holds it as a box** (D 4) does
   not compile: rustc 1.101, error E0499, `self/a.rs`. The box has to be taken out for the call, and then the event has
   no behaviours while one runs, or the event is split into a core and its abilities (O 3, cut 3 of the ring of 79).
   58 methods of `EventInstance` go through its behaviours, so this is decided in the contract, not by a builder.
4. **`HerNow`, copied at the start of the tick, "changes nothing"** is not shown, and for the baby it is wrong. `Baby`
   is her child node (`scenes/player/stroller.tscn`), steps after her slide and reads her place there
   (`baby.gd`, `_feel_the_frame`: `_stroller.global_position`). With the copy the meter is a tick late. The crowd also
   writes to her in the tick (`crowd.gd`, `_player.shove()`, `_player.warn()`). See also 4.1 below.
5. **"The crowd, the events and the plans are proven standing on [a recorded city], each alone"** (D 5) holds for the
   plans and mostly for the crowd. The director, the behaviours, the hints and the resistance are handed `LiveEvent`,
   the crowd's seams and the live events, and the recording holds a fingerprint a tick and the full state once a
   second. That feeds nobody's neighbor. As written, B22 to B25 and B29 to B31 are first proven equal in wave C.
6. **"Merged so that the parts' commits stay apart (not squashed)"** is not possible: the repository allows squash
   merges only (`gh api repos/...`: merge commit false, rebase false), and **committing** rests on that.
7. **"Parts are crates and cannot conflict in a file"**: each adds itself to the workspace and to `Cargo.lock`. K3 has
   to create every crate empty at the start, with one lock file that parts do not touch.
8. **The pace in D 9 mixes units.** 57,077 and 101,129 added lines contain 43,967 comments and blanks. Added code
   lines are 33,605 and 79,693 in 14 days, 8,100 a day; less what was removed, 5,700 (`pace.py`). Against 170,000 to
   220,000 code lines that is 21 to 27 days, or 30 to 39, not 15 to 20.
9. **The trial did not take "a builder about a day".** The first note is of 00:37 UTC, the first commit of 01:08, the pull
   request of 01:47, the merge of 04:07 (GitHub's times, #2865 and #2887).
10. **Fork 4 asks for 5 s "on a good connection".** The old game's page is there after 7.8 s without limits
    (sandy-bunny's README, on a PC). 5 s could be passed with nearly nothing gained, and no figure of the old game on
    the phone stands beside it. "50 pictures with nothing but the city" has no old figure either.
11. **Scripts without a home.** The 36 rows of wave B were never counted against the files, only the 24 coarse groups of
    `parts.py`. Not named anywhere: `city.gd` (1,294 lines), `checkpoint_controller.gd` (322), `way_on.gd` (373),
    `walk_siting.gd` (303), `pending_warning.gd` (266), `encounter_watch.gd` (151). A builder of B22 and one of B23 will
    each think the other has them.
12. Small: the sheets are 10.7 MB, 13.1 only with their JSON files. There are 27 scene recipes, not 28.

## 2. What is better in D and should be taken over

1. **Real city making before the first gate.** O shows a recorded city at stage 1, so its gate leaves out part of the
   11 s that sheets and city take today. That gate would have passed without testing it.
2. **Compiling measured with up to 36 builders at once**: memory rose by about 2 GB. O multiplied one build by 30, got
   8 GB and named memory as the limit. That is wrong; D's measurement stands.
3. **`libm` for the sines.** O takes Rust's own functions, whose answers differ between PC and phone. Section 3 below
   has the count and what has to be added.
4. **Function-level recordings (rung 1)** as a layer of their own, and every recording made twice.
5. **The runner without a screen as a part** (A15): O has only a command for it.
6. **Rows of the catalogue forced onto a street one by one** for the pictures. O compares only the scene recipes.
7. **The table of all 571 suites as one part** (A21), read by one hand. O leaves it to each builder, and a suite that
   touches three parts is then answered three times or never.
8. **Rollups worked out**, and the lints by name (`HashMap`, the clock, the float functions, no unsafe code).
9. **The headers fact** about Godot extensions on GitHub Pages: a stronger reason against Rust inside Godot than O has.

## 3. Where we differ and it matters

**44 parts or 67.** The number says little: D counts recordings, rules, tools and checks, O does not. For the game's
code D has 45 (A1 to A9, B1 to B36) and O has 46 (5 contracts, 41 parts).
- *If wrong:* two builders write the same thing, or nobody does.
- *Pick:* O's cut for the game, because a script puts each of the 648 files into exactly one part and lists the 796
  names still to be met. D's list for everything else (recorder, runner, captures, suites' table, rules, tools).

**Which stage first, and city making.** The same first stage, a city she walks in.
- *If wrong:* the start is judged on a page that leaves out part of the work, or the first look comes a week later.
- *Pick:* D's content with routes and closures added. Before it, as soon as painter and shell stand, a page with one
  recorded city, to look at and not to judge.

**When the gates stand and what they ask.** D goes on with all 36 parts while the player looks; O holds the big wave.
- *If D is wrong:* up to 30 builders' work is thrown away. *If O is wrong:* some days are lost.
- *Pick:* hold back only what is of no use if the player says no: looks, resistance, hints, screens, the escape.
  Contracts, recordings, city, routes, crowd go on.
- *What they ask:* old and new on the same phone, one after the other, same evening, nothing cached: seconds until she
  can walk, and pictures a second on the same street, the old game with `--skip` for what the new one does not have
  yet. My numbers: a quarter of the old wait, and 50 pictures a second with people and cars. O's 10 s in the slowed
  Chrome stays as a check for ourselves.

**Traits for the hubs' questions, or finished values and tapes.** Both plans have both; the weight differs.
- *D's danger:* 1,159 public methods stand behind its hubs. A trait made from "who asks what" carries GDScript's shape
  into Rust, and hand-made fakes prove a part right only as far as its author understood the old one.
- *O's danger, which O does not say:* a tape is bound to the order of questions, and a port that asks once where the
  old one asks twice fails without a fault. Making tapes means catching calls between typed GDScript classes. Up to 961
  methods of 150 classes are asked that way across parts; nobody can record them all.
- *Pick:* the chain of dawn passes finished values and has no traits but the generator's two. For the walk, traits
  with fakes, few and shaped anew. Recorded answers only for five of them (live events, way-finder, crowd's seams, what
  is in view, the generator's checks), looked up by tick and question, never by order.

**How equality is held.** Agreed: her place led for the bits, her own slide by rule. Open is what "to the bit" means
where an angle is asked. I counted one million inputs each, this Linux against a page's own functions (`sines/`):

| | differ |
|---|---|
| `atan2` of a place (32 bits: `Vector2.angle()`) | 16 % |
| `sin`, `cos` (64 bits) | 3 % |
| the same, kept in a place of 32 bits | none |
| `exp`, `pow` | 11 %, 10 % |

- `GroundShape` turns points by `-axis.angle()` to say how far somebody is from a body (`ground_shape.gd:155`, `:234`),
  so this reaches decisions. With `libm` everywhere, as D has it, recordings from Linux fail there for no fault. With
  O's choice the tests pass and the phone does something else than was tested.
- *Pick:* one module with two sources. Proof runs use this Linux's functions, as the old game did; the page and a
  second run use `libm`; the second run lists what changed. My page figures come from Rust's own functions for wasm,
  not from the `libm` crate itself.

**How the parts land.** D's rollup, with three changes:
- the parts' commits stay on the rollup's branch and `main` gets one squashed commit whose message lists them;
- all crates exist from the first day;
- the checks that read a pull request's description (architecture answers, record, queue item) run on the part's own
  pull request, or every rollup is red over text.
- *If wrong:* a red rollup holds eight parts. Eight every two hours is a guess in D; begin with four.

**The time.** O's one to two weeks does not stand. It divides 49 pull requests by 40 merged a day, but a game pull
request of the last days adds 1,405 lines at the median, comments included, and a part with its tests several times
that. D's four to eight weeks rests on the corrected pace of 1.8 above: three to four weeks for the writing alone.
That pace was had with at most twelve helpers, which speaks for less; the joining speaks for more.
- *If wrong:* the player agrees to a standstill of two weeks and gets two months. That is the costliest wrong sentence
  in either plan.
- *Pick:* D's range. One honest sentence: **"Count on one to two months in which nothing new comes into how the game
  plays; after the first step I can tell you better, because then we know how fast this goes."**

## 4. What both miss

1. **Does she step before or after the events and the crowd?** Both plans repeat `docs/ARCHITECTURE.md` ("The events run
   before her in the tick"). By the tree it looks the other way round: `main.gd:537` puts her into the city's
   `Entities`, a node of `city.tscn`, and `SimulationBuilder._stand_under()` adds the simulation to the city after its
   scene's nodes; neither sets a priority. I did not run it. It decides what `HerNow` holds and every tick's
   comparison, so it is the recorder's first line.
2. **A mistake in Rust ends the page.** GDScript in a release prints an error, leaves the function and the game limps
   on. In Rust an index out of range or a broken `unwrap` stops everything, on a phone, in the middle of a day. Needed:
   what the player then sees, a report through GoatCounter, going on from the last save, and a rule on where a part may
   panic. Numbers too: GDScript's whole numbers wrap round, Rust's stop a test build.
3. **The size of the recordings.** A day has 210 s of 30 steps. Fourteen days are 88,000 steps; with 400 people and cars
   at 12 bytes that is about 400 MB for one run. D's fingerprints a tick are the answer, but then the full state is
   needed on demand round the first difference, so the recorder must be able to start at any tick again.
4. **Work the old game does by the wall clock.** `events_ahead.gd` stops its work ahead after a time budget (`:506` to
   `:593`), so how far it is depends on the machine. It takes a clock (`use_clock`); the recorder must hand it a fixed
   one, or two recordings can differ.
5. **Which browsers.** Only Chrome on one Android phone is measured. The player also plays on a Mac, and visitors come
   with iPhones. Neither plan has a stage that opens the page in Safari.
6. **Who writes when the weekly limit is reached.** Thirty builders stopped in the middle leave thirty half parts. Parts
   have to be handed in with their report and restartable from disk, and waves should start after the reset.
