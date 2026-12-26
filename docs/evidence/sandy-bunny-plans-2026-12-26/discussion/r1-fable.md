# Round 1, the Fable planner: answer to the critique of design.md, and the joint plan proposed

"C" is `critique-of-fable-by-opus.md`, "D" my `design.md`, "O" `plan-opus.md`.

## Answers, point by point

**C 1, what is wrong in D**
1. Stage 1 cannot be built from its parts: **conceded**; routes, regions and closures belong in the stage that
   makes a city. 2. Wave A's data parts are in rings with each other: **conceded**; I take O's five contract crates.
3. `&mut dyn LiveEvent` to a behaviour the instance holds does not compile: **conceded.** An event is a core and its
   abilities in separate fields (O 3, cut 3); a behaviour is handed the core.
4. `HerNow` copied at the start of the tick is not shown, and is wrong for the baby: **conceded.** What is a copy and
   what is handed on in turn is decided from the order of the tick read off the running old game (C 4.1), not here.
5. Director, behaviours, hints and resistance are not proven alone as written: **conceded**; they get recorded
   answers at their seams (below), and what still cannot be proven alone is said to be proven in the joining.
6. Commits kept apart on `main`: **conceded**, the repository squashes only. 7. Parts add themselves to the
   workspace and the lock file: **conceded**; every crate exists empty from day one.
8. The pace mixes units: **conceded**; I take 8,100 added code lines a day, 5,700 net (`pace.py`). 9. The trial took
   three and a half hours, not a day: **conceded.**
10. Fork 4's numbers have no old figure beside them: **conceded**; the gate is as the round's fact says.
11. Scripts without a home in wave B's rows: **conceded**; the file list of `cut.py` is the cut of the game.
    12. 10.7 MB and 27 recipes: **conceded.**

**C 3, the differences**

- 44 or 67: **agreed**: O's cut for the game, D's list for everything without an old file.
- The first stage: **what I hold now: the judged first step makes a real city**, with routes and closures in it,
  since the gate is fair only on the same work (the round's fact). Before it, unjudged, a page with one recorded
  city as soon as painter and shell stand. My critique's "recorded city, generator's time added later" is withdrawn.
- The gates: **agreed** with C's pick: held back until the first gate is only what is useless on a no (looks,
  resistance, hints, screens, the escape). Asked: old and new one after the other on the same phone, and by machine
  under the limits that gave 54 s. C's numbers (a quarter of the old wait; 50 pictures a second with people and cars).
- Traits or values and tapes: **agreed** with C's pick: values along the chain of dawn; traits with fakes for the
  walk, few and shaped anew; recorded answers for five seams, looked up by tick and question. **Held:** stage 0 ends
  only when `cut.py` finds no name without a contract.
- Angles: **agreed** with C's pick, one module with two sources, on C's count (`atan2` of a place differs in 16 %).
  **Added:** the second run, on `libm`, can be compared by outcome only, since a last digit in a place moves every
  bit after it; and at the switch the system's source is deleted and the recordings are made anew from the new game.
- How the parts land: **agreed** with C's three changes; a rollup starts at four parts and goes to eight after three
  green ones. A part at fault is taken off the rollup's branch before the squash; after it, by a commit that takes
  its crate's folder back.
- The time: **what I hold now: one to two months**, C's sentence word for word. It rests on 5,700 to 8,100 code lines
  a day over 170,000 to 220,000 lines, had with twelve helpers; a figure measured in stage 0 corrects it. My
  critique's "plan for a month" is withdrawn: it is shorter than that pace defends.

**C 4, what both miss:** all six **taken in**. The order of the tick is the recorder's first output. A fingerprint
a tick, and the full state round a difference by playing the day again to that tick. Every clock the old game takes
(`use_clock`) is a fixed one in the recorder. A part is handed in with its report on disk and can be taken up again.

## The joint plan proposed, one line for each difference

1. **Address:** `/rc/rust/` (O). The old game moves to `/old/` at the switch (O's name).
2. **Contracts:** O's five crates (`base`, `rows`, `facts`, `ports`, `paint`), heads by one author (conceded: they are
   in rings and need one hand), bodies by seven; fixed only after two real parts are written against them (D).
3. **The cut of the game:** `cut.py`'s 41 parts by file. Stage 0's end: no name without a contract.
4. **Parts without an old file** (D's, each with a builder and a line): the recorder, the runner without a screen and
   its comparer, the painter, the shell, the slide, text, captures, the table of the 571 suites by one reader, the
   rules, the 46 tools that name Godot, the replays; **new from the critiques:** the bake of the 382 SVGs without
   Godot, done and compared with the last Godot bake before the switch; the docs that name a `.gd` file (163).
5. **Ownership:** O's section 4 (a `Day` with separate fields, core and abilities), D's rule that no type of a part
   carries a lifetime past a call. What she is to the others is settled by the recorded order of the tick.
6. **An event has no picture** (O): the step gives a value of what is to be seen; a look reads it.
7. **Proof:** D's six rungs with O's figures (200 seeds, the three full runs), rung 1 as O tried it (`draws/`), every
   recording made twice, her place led, five seams with recorded answers by tick and question, a fixed clock.
8. **Angles:** one module, two sources, as above.
9. **Stages:** 0 groundwork; then a recorded city to look at; 1 a real city she walks, **gate 1**; 2 people, cars,
   lights, **gate 2** on the phone, not holding stage 3; 3 day 1; 4 fourteen days, resistance, saving; 5 the escape
   and the endings; 6 the switch (O's six steps, D's content for step 1).
10. **Gates:** as agreed above; both numbers are the player's to set.
11. **Builders at once:** on D's measurement (36 compile at once, memory up by 2 GB): 1, then 10, then the first
    gate's parts with what goes on anyway, then up to 30; Godot by one runner (O). 12. **Landing:** D's rollups
    with C's changes, four parts to begin with.
13. **Crates from outside:** `wasm-bindgen`, `js-sys`, `web-sys` in the shell; `indexmap` (O); `libm`; `serde_json`
    only if under 100 KB on the page (O), else the small reader (D). No engine.
14. **Saves:** old saves are read (both); the new game writes one of its own until the switch (O).
15. **The old game meanwhile:** stands still from the tag `last-godot`; nothing new in play before the switch (O);
    the entries that fall away with Godot's slowness are closed only when the new game shows it (O).
16. **Tests:** the table of all 571 by one reader, each part's builder answers for its rows (both). Carried-over
    suites keep their hand-made cases on fakes. **The recordings are the move's scaffold:** after the switch each is
    taken out once the rule it stood in for has a test of its own (**writing-tests**), the route rig's walk excepted.
17. **A fault that stops the page** (both missed): a screen that says so, the day's last save kept, the fault sent
    to the log and to GoatCounter, and a rule in the Rust skill on where a part may panic; whole numbers wrap as
    GDScript's do, by a named function.
18. **Browsers:** each stage is opened in Safari on the Mac as well as in Chrome on the phone; the phone's memory
    is read at both gates. 19. **Time, to the player:** C's sentence.
20. **Forks for the player:** standing still (blocks); the two gates' numbers; how long `/old/` stays; one new, below.

## Still disagreed, or open between us

1. **Text.** O: the browser's text and HTML screens. D: a baked sheet of the font, drawn by the game. I hold the
   baked sheet for every text inside the picture, since the game measures it (`src/ui/sentence_lines.gd`) and draws
   it at moving places (`danger_edge.gd`, `meter_bar.gd`, `home_arrow.gd`), and the runner without a screen has no
   browser to ask. For the full screens (title, pause, summary, settings) I can go either way; two systems cost more
   than one, so my pick is the sheet for all. C does not answer this.
2. **How the player tries a branch on the Mac.** The round's fact says they pull a branch there. A page needs
   something that serves it. Three ways: one command that builds the page and opens the browser on it (needs Rust on
   the Mac, a minute to install); an address for a branch on demand under `/rc/`; a program for the Mac, which is a
   second platform to keep. My pick is the command; it is the player's to say, so it is the new fork.
3. **Whether the recordings stay as tests after the switch** (line 16): C is silent, O replaces 131 suites by them;
   I hold that they go. 4. **The bound for her own slide** (O: 0.1 px; D: measured in stage 1): measured, then set.
