# Round 1, the Opus planner
"D" is design.md, "O" is plan-opus.md. Where this differs from O or from my critique, this holds.

## Settled by trying: the order of a step

I put a print into the steps of a scratch copy of main (d408e086c) and let the robot walk day 3, seed 4243, without a screen
(`order.out`). The same order on every step printed:

**resistance and day (`main.gd`) → she slides → the baby → the camera's place → posters → events → crowd → blackout → hints**

- On step 241 she begins at x 3707.717 and ends at 3711.856. `main` read 3707.717. **The baby, the events and the crowd
  read 3711.856, her new place.**
- So `docs/ARCHITECTURE.md` ("The events run before her in the tick", line 1856) is wrong, and `HerNow` is made **after her
  step**, not at the start. Resistance and day are handed her place of the step before. What the crowd does to her (a
  shove, a warning) comes to bear in her next step.
- The camera's place is noted after her slide and before the events read it. Whether the camera has followed her by then I
  did not look at.
- Not seen: the escape's building, a paused step, the run log's place (it was off).

## The critique of O, point by point

1. **Bake: conceded.** A part of its own, done before the switch, its sheets laid beside Godot's last bake.
2. **Text: conceded.** One kind of text everywhere, drawn from a baked sheet of letters, menus included. No browser text.
3. **Sines: a third way.** `libm` everywhere, as in D. For the proof runs only, one module is switched to this Linux's
   functions, which Godot used. Without the switch 16 % of `atan2` answers differ (32 bits), and `ground_shape.gd` turns
   by an angle to say how far a body is.
4. **Gate 1 without city making: conceded.** See the joint plan.
5. **0.1 px: conceded.** The bound is measured in step 1 and then written down. Never inside a body and never stuck stay.
6. **Work in no part: conceded**, listed below.
7. **796 names: half held.** O ends stage 0 at zero. Conceded: `ports` grows far beyond 1,512 lines.
8. **One author: conceded.** Three write the heads; one of them stays as the keeper.
9. **Tapes that fail on order: conceded.** Looked up by step and question, and only at a few seams.
10. **Recordings in place of tests: conceded.** They are scaffold. A rule of the 131 suites gets a test of its own.
11. **Compile figures under load: accepted** as upper bounds. My limit of 30 by memory falls; D's run of 36 stands.
12. **Rollups: conceded**, D's, with squash.

**What both miss (its section 4):**
- *Trying a branch:* before the switch nothing needs one. What the player shall try goes to `main`, which players do
  not get, and is opened at `/rc/rust/`, a variant by a word in the address. After the switch it is an open question
  for the player.
- *A fault that stops the game:* a part of the shell. The page says so in one sentence, sends the fault through
  GoatCounter and goes on from the last save. A part may panic only on what cannot be; the 117 places of `push_error`
  become a line in the log and go on.
- *Recordings after the switch, docs, the weekly limit, other browsers, memory, a slow phone:* all taken up below.

## The joint plan, one line for each difference

1. **Way:** beside the old game at `/rc/rust/`, published from `main`; no address at the root before the switch.
2. **Parts:** O's cut of the game, counted to the name (5 contracts, 41 parts), and 15 more with a builder each:
   workspace, recorder, runner and comparer, shell with the fault page, painter, slide, text and menus, captures, bake,
   tools that start Godot, rules and skills, table of the 571 suites, whole-day replays, docs, scaffold taken out. About 61.
3. **Contracts:** heads by three authors (base and rows; model; walk), then one keeper. Rows, settings and shapes are
   contracts, not parts of a first wave, since they name each other in rings.
4. **Stage 0 ends** when `cut.py` finds no name without a contract, the recordings came out the same twice, the order of the
   step is written down as above, and two real parts are written against the contracts.
5. **Values or traits:** finished values along the chain of dawn. A trait with a fake wherever a part holds another
   while it runs. Recorded answers, by step and question, only at five seams: live events, way-finder, the crowd's
   seams, what is in view, the generator's checks.
6. **Events:** a core and its abilities as separate fields; an event has no picture, the looks read a value.
7. **Her:** `HerNow` is made after her step. Resistance and day get the one before.
8. **Step 1 opens twice.** First the recorded city, to look at and to feel her walk, with nothing decided on it. Then the
   same page makes its city itself, and that is what gate 1 measures. This takes four parts of the dawn into step 1:
   city-making, city-dressing, routes, closures-and-regions (5,381 old lines), built beside the others.
9. **Gate 1, by machine:** under the limits that gave 54 s, seen within 2 s and walking within 10 s. The old game's time is
   split at its own log lines ("city generated in", "day started in"), so both are compared over the same work.
10. **Gate 1, on the phone:** old and new one after the other, nothing cached: at most a quarter of the old wait. The
    memory in use is written down.
11. **The wave stands behind gate 1.** Before it only stage 0, step 1 and the three crowd parts.
12. **Gate 2, on the phone:** people and cars, 50 pictures a second beside the old game on the same street. It holds nothing
    back.
13. **Equality:** tables and dawn to the bit; the walk to the bit with her place given; her slide by rule with a measured
    bound; the escape by rules only; pictures from the 27 recipes and from every row put on a street.
14. **Sines:** as in point 3 above, with a second run on `libm` that lists what changed.
15. **Fingerprints each step**, the full state on demand round the first difference: a run's full state would be about 400 MB.
16. **The old suites:** one reader makes the table, each builder answers for their own lines, and nothing goes without a
    line. After the switch the recordings go, part by part, once each rule has a test.
17. **Crates:** `wasm-bindgen` and its two, `libm`, `indexmap`; no JSON crate, a small reader in `base`; no engine.
18. **Landing:** the part's check here, its pull request against the rollup's branch, a review there, one commit a part; up
    to eight parts, at least every two hours, the first ones with four; then one squashed commit on `main` that names them.
    On red the part at fault is taken out and the rest goes on. All crates exist from the first day.
19. **Checks that read a description** (architecture answers, record, queue item) run on the part's own pull request.
20. **Builders:** 3, then 10 in stage 0; 16 and the crowd's 3 in step 1; 25 to 30 in the wave. More only when reports are
    not left lying.
21. **The weekly limit:** tokens of the stage 0 parts are counted with `.claude/hooks/agent-stats.py`, before the wave starts.
22. **The old game:** the open pull requests, then the tag, then still. Nothing new in play before the switch.
23. **Saves:** the new game keeps its own until the switch, then reads the old one once. 24. **Safari:** step 1 is opened on the Mac.
25. **A phone that falls behind:** two steps a picture at most, and below that the world slows; a test on a fake clock.
26. **Switch:** the whole game, when the player says so. The old one stays reachable until the player lets it go. Godot leaves the
    repository only after bake, tools and docs are done.
27. **Time, to the player:** "Count on one to two months in which nothing new comes into how the game plays. After the first
    step I can tell you better." It rests on 170,000 to 220,000 lines of code and tests to write, against 8,100 added a
    day in the last two weeks: three to four weeks for the writing, and the joining after it. The lines and tokens of
    stage 0's parts correct it.

## Still disagreed, as far as I can see

1. **Real city making before gate 1** (8, 9). I hold it. With a recorded city the two games do not do the same work.
2. **The switch for the sines** (14). I hold it against writing Godot's answers beside each use: many of them come out of
   engine calls such as `Vector2.angle()`, and one switch covers all.
3. **The time** (27). I hold one to two months. "One to two weeks for the writing" is my old figure, and I no longer defend it.
