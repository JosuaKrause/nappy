# Critique of the Opus plan, by the Fable planner

Places are the sections and line numbers of `plan-opus.md`. Where I say "mine", it is `design.md`.

## 1. What is wrong there, against the code or a count

1. **The bake of the pictures is put off, and then Godot is deleted** (line 103, "later"; line 361). `tools/bake-atlases.sh`
   starts Godot (its line 60, `GODOT="$(platform_godot)"`) to run `tools/bake_atlases.gd` over 382 SVG files. Section 7
   lets models and pictures "go on" and line 361 deletes "the Godot tools" in one pull request after the switch. From
   that day no changed picture can be baked. The bake without Godot is no part of the 44, has no stage, and `resvg`
   draws an SVG with other pixels than Godot's own drawer, so every sheet baked afresh differs from the one approved.
   It has to be a part, done before the switch, with its sheets compared with the last Godot bake.
2. **The text is the browser's, but the game measures and draws text inside the picture** (lines 84, 85). `draw_string`
   and `get_string_size` stand in `src/ui/danger_edge.gd` (3), `home_arrow.gd` (2), `meter_bar.gd` (2),
   `sentence_lines.gd` (1), `frame_graph.gd`, `scratch_canvas.gd` and `src/telemetry/frame_recorder.gd`:
   `sentence_lines.gd` breaks her thought into lines by the font's widths. With the browser's text the widths differ
   by device, the runner without a screen cannot measure at all, so the line breaks have no test, and the player's
   snapshot of the canvas holds no word.
3. **"Tests to the bit run on the same Linux as the recordings, and the phone may differ in a last digit"** (line 72)
   means the tests prove something other than what ships: natively Rust's `sin` is the system's library, on the page
   it is code compiled in. If one use of the 155 feeds a place or a draw, the phone's city or walk is one no test has
   seen. The plan has no count of which uses feed a decision.
4. **Gate 1 leaves out what it is compared with** (lines 343, 350 to 353). Its limit is taken "under the limits that
   gave 53.7 s", of which 11 s are "sheets and city"; stage 1 shows "a recorded city", and city-making is a part of
   stage 3. So the 10 s hold no making of a city, and hold the download of a recorded one the real game never
   fetches. The plan says itself that the trial "promises nothing here", and then measures nothing there.
5. **"Within 0.1 px on recorded walks" has no measurement behind it** (line 308). Godot's slide keeps a margin of its
   own from a wall; whether a slide written anew stays within a tenth of a pixel along a wall and past a corner is
   not known until it is tried, and a bound that cannot be met stops stage 1.
6. **Work that needs builders is in no part, so 44 undercounts**: the recorders and the tape player and comparer
   (`compare` of `tools/game.sh`, line 375), which the whole proof stands on; the 46 tools that name Godot, 17,700
   lines (line 378: "get a new inside"); the captures; the bake; the skills. Nobody is named for them and section 9's
   size leaves them out, the tests too ("plus tests", line 384), which are 137,066 lines today.
7. **The 796 names from part to part are the cut that is still to be made** (lines 135 to 137, `opus-probes/cut.out`:
   "street-things takes from: houses 8, city-dressing 8, atlas-and-ground 6"). The table of 44 parts is said to need
   "no other part" (line 154, "None names another"), which holds only after stage 0 has met 402 held objects with
   interfaces that are not listed anywhere; `ports` is sized at 1,512 lines without them.
8. **One author for the heads of five crates that hold 20,551 old lines** (lines 115 to 126), in one pull request.
   That is a quarter of the game's public surface through one hand and one review before anybody else can start.
9. **A tape "fails when the question differs"** (line 111). Then the order and number of a part's questions to its
   neighbors is frozen: a port that asks once and keeps the answer, or asks two things in the other order, fails
   though it plays the same. That holds the new code to the old one's inner shape, against "a legacy implementation
   never holds back a clean design" (minty-dolphin #852).
10. **Tests are replaced by recordings** (line 328: of 131 suites on a generated city "much of the rest is replaced
    by layers 2 and 3"). **writing-tests** ("Five kinds that look like restatement") says a recording holds only that
    nothing changed and asks for the property it stood in for; the player kept one recording by choice (inbox #2491
    in mossy-lark). After the switch those 131 suites' rules would be held by files recorded anew at every change.
11. **The compile figures were taken while my probe loaded the machine**: `opus-probes/compile.out` is stamped
    00:38:02 at a load of 40.51, the minute my run of 24 and 36 builders was going. Its 72 s and 21 s are upper bounds.
    (Mine were taken the same hour, so the same holds for them.)
12. **Roll-ups are one sentence** (line 264): no size, no rhythm, nothing on a red one. The player's word came after
    the plan; it is owed now.

## 2. What is better there than in mine, to be taken over

1. **The counts I had wrong.** The sheets are 10.7 MB, not 13.1 (I added the import files and the JSON); the scene
   recipes are 27, not 28 (I counted `.gdignore`).
2. **The cut counted name by name** (`cut.py`: 3,023 names across a border, 796 to be met), with **stage 0's end as a
   count: no name without a contract.** Mine has only the hubs' 1,159 methods as an upper bound and no such end.
3. **Finished values as the contract along the chain** seed, city, closures, routes, plans: a builder reads a
   recorded city and must give the recorded routes. It needs no trait of 200 questions for the map. My A8 is the
   same idea for the map alone; theirs carries it through.
4. **An event has no picture** (line 158): the step gives a value of what is to be seen and the looks read it. Better
   than my read-half of a trait handed to each look; a look is then tested with no fake.
5. **The order of the tick written down as a list in stage 0**, the manager's own (`_tick_the_events()`) and the
   tree's (priorities set in 8 files). Mine says "the tick's fixed order" and not where it comes from.
6. **Tried, not asserted:** the random draws, the hash and the sort ported and run against Godot (`draws/`), with
   the figure that Rust's own sort moves 1,492 of 1,500 tied entries.
7. **Stage 1 on a recorded city.** In mine stage 1 holds the generator, and the generator calls the routes, the
   regions and the closure planner (`parts.out`: the city names the routes 18 times), which I left out of stage 1's
   list. Real city making in stage 1 drags the ring of 103 into the first thing the player opens.
8. **Gate 1 measured by a machine under the limits of the 53.7 s**, so it is comparable and waits for nobody, and
   **the big wave stands behind it.** Mine starts everything and throws parts away on a no.
9. **Nothing new in play before the switch.** My "once the part it touches is proven equal" is wrong: the whole-day
   comparisons hold every part, so one changed part ends them.
10. **The new game writes a save of its own until the switch** and never touches the old one; `/rc/rust/` beside
    `/rc/trial/`, where `tools/assemble-site.py` already lays a page of `main`, in place of my `/next/` at the root.
11. **The whole game's build measured** (85,000 lines copied: 6 s to check, 880 MB, a file of 2.5 MB) where I drew a
    straight line; **`clippy` is not installed for the pinned toolchain** (`compile.out`), which my section 8 assumes.
12. **The queue's entries that fall away with Godot's slowness, by name**, closed only when the new game shows it.
13. **`indexmap`** in place of an ordered map of our own in `base`: the same thing, already tested by others.

## 3. Where we differ and it matters

| Difference | What it costs to be wrong | My pick now |
|---|---|---|
| **44 parts or 67** | The game's code is cut alike: their 41 parts and 7 bodies of contracts are 48 pieces, my 36 and 9 are 45. The rest of the difference is what has no old file: recorder, runner and comparer, renderer, page, slide, text, captures, bake, tools, rules, replays. Left uncounted (theirs), they surface at stage 4 with no builder and no size. Counted too finely (mine: four recording parts, a table as a part), they cost reviews | **Their cut of the game, since it is counted to the name, plus every piece of work that needs a builder as a part with a line**: about 60 |
| **Which stage comes first, and real city making in it** | Mine: the first page waits for the model's hardest ring. Theirs: gate 1's seconds hold no city making | **Theirs, a recorded city**, and the generator's own time on the slowed page is added to gate 1 as soon as city-making is proven; until then gate 1 says so |
| **When the gates stand and what they ask** | Mine: 5 s and 50 pictures a second on the phone, nothing held back: on a no, 29 parts are thrown away. Theirs: gate 1 before the wave, gate 2 not | **Theirs**: gate 1 by machine before the wave (seen within 2 s, walking within 10 s, city making counted in), gate 2 on the phone without holding stage 3. Both numbers are the player's to set (their question 2) |
| **Traits for the hubs' questions, or finished values and tapes** | Traits everywhere (mine): a wide surface fixed up front, slow and likely wrong. Tapes everywhere (theirs): a proof that fails on a harmless change of order, a recorder that must wrap every seam of the old game, and no stand-in at all for a case drawn by hand, which the carried-over suites need | **Values along the chain (theirs). A trait with a fake wherever a part holds another while it runs (their 402), since the old suites' cases are hand-made (mine). A tape only as proof at those seams, matched by tick and question, not by position in a line** |
| **How equality is held** | We agree: her place is given, everything else to the bit, her slide by rule. We differ on `sin`: theirs is the same as the recordings and not the same as the phone; mine (`libm` everywhere) is the same on the phone and in tests and may differ from the recordings in a last digit | **Count first which uses feed a decision** (stage 0). Those go through one function that is the same on the page and in tests, and the recorder writes Godot's answer beside it where they differ. The rest draw pictures and may use anything |
| **How the parts land** | Theirs has one sentence | **Mine**: a part's own check here, its pull request against the roll-up's branch, one commit a part, up to eight, every two hours, a red one loses the part at fault and merges the rest |
| **The time** | Theirs, one to two weeks, rests on: the trial, 66 minutes from note to pull request and merged 2 h 20 min after it was opened (PR #2887), and 40 pull requests merged a day, so 49 pieces are two days of merging, times three to five. It counts a part as an average pull request and sizes neither the tests nor the tools. Mine, four to eight weeks, rests on: `main` gaining 158,000 lines under `src/` and `tests/` in a fortnight, and 170,000 to 220,000 lines to write. It takes a fortnight of mixed work, models included, as the pace of a port, which the trial shows is faster | **Neither figure is measured for this work. The honest sentence: "The writing may take one to two weeks; how long until it plays the same I cannot say before stage 1, since that depends on faults that show only with everything together; I would plan for a month, and stage 0 and 1 give the first real figure, the weekly limit not counted."** |

Smaller, and I hold mine: **three builders for the contracts' heads**, one a side, not one author. **Text drawn by the
game from a baked sheet** for everything inside the picture; the browser's text is open for the full screens only.
**The table of all 571 suites made by one reader**, so that a suite naming classes of several parts falls to
somebody; each part's builder then answers for its own, as theirs asks.

## 4. What both miss

1. **How the player tries a branch.** They play on the Mac by pulling a branch and running it, and open no local
   pages. The new game is a page and only `main` has an address. Neither plan says how a build that is not merged
   reaches them: an address for each branch, or a program for the Mac.
2. **A fault that stops the game.** `push_error` stands 117 times in `src/`; in Godot the game goes on after one.
   In Rust an index past the end or a failed borrow ends the page in the middle of a walk. Neither plan says what the
   player sees then, whether the day is saved, how the fault reaches the log, and what a builder may let panic.
3. **The recordings after the switch.** Both keep them as tests. By **writing-tests** a file recorded anew at every
   change holds nothing; they are the move's scaffold and are taken out, part by part, once each rule they stood in
   for has a test of its own. Neither plan sizes that.
4. **The docs.** 163 files under `docs/` (records, playtests and evidence left out) name a `.gd` file, 620 lines of
   `docs/ARCHITECTURE.md` alone. The day Godot leaves, each is false, and "every document states what is true now".
   No part, no size.
5. **The weekly limit.** Both say they cannot tell how fast thirty builders use it. Neither proposes to measure it:
   the tokens of stage 0's parts, counted (`.claude/hooks/agent-stats.py` exists), give the figure before the wave.
6. **Other browsers.** The trial was built for Safari 16 as well (`build.sh`, `--target=es2022,safari16`); the
   player's Mac and any iPhone draw with another engine than the phone's Chrome. No stage opens the page there.
7. **Memory on the phone** as a gate: 26 sheets decoded are far more than 10.7 MB; neither gate asks for it.
8. **A device that falls behind** (`docs/ARCHITECTURE.md`: two ticks a frame at most, the world slows below
   fifteen pictures a second): theirs names it as unseen by the proof, mine names the rule; neither has a test.
