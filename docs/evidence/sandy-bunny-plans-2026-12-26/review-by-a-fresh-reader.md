# The fresh reader's review of plan.md (draft of 2026-12-26 06:16 UTC, code at d408e086c)

**Verdict: the direction holds, but the player should not read it as it is.** [MUST] = mended before the player reads
it. [BUILD] = mended before stage 0 is briefed. "Mine" = my own count (scripts beside this file).

## 1. Would it hold? Three parts, opened: none can be written from the plan as it stands

Section 3 gives a count (796 names need a contract), not a list. All three lack contracts.
1. **events-sent-to-her** (`event_director.gd`, `events_ahead.gd`, `walk_siting.gd`): no. It is more than "what is sent, where".
   Missing, and not among the "five seams" of section 3:
   - *The verdict on a place while she walks.* `WalkSiting._lay_on_the_first()` asks `LocationGround.offer_on()` until one fits.
   - *The ledger of taken places.* `take_for_her_walk()` / `give_back()` of `DayLocations` change what the next ask answers, so
     a finished value is not enough.
   - *Dawn's draw goes on during the walk.* `EventsAhead` works `UnitDraw` step by step as she comes near (`draw_what_comes_near()`).
     The plan has dawn-draws as a part that ends at dawn.
   - *The day's routes as questions* (`cells_ahead`, `is_ahead`): `RouteTree` is in the part `routes`, not in `facts`.
   - *A loop:* the director gives `WayOn` its rule (`use_the_days_rule(clear_to_go_on)`), events keep that `WayOn`
     (`go_on_by()`) and ask it later. Section 7 forbids a reference kept between steps and does not say what replaces it.
   Put: a sixth and a seventh seam, "a place judged and taken" and "may it go on this way", and `UnitDraw` as a walk-time trait.
2. **her** (`stroller.gd`, `baby.gd`): nearly. The baby is fine. Missing:
   - *What is solid near her:* who fills the list (houses, props, park things, event bodies, the cordon's tape), and of which step.
   - *Orders to her:* `shove`, `detain`, `lead`, `teleport_to`, `hide_for_inspection`, `focus_camera_on`. `ports` has only "her as
     others see her", which is reading.
   - *The camera* leans on Godot's own smoothing and drawing between steps; the row's proof is "places and meters", no camera.
3. **closures-and-regions** (`region_planner.gd`): no. `RegionPlanner.plan_day()` builds its walls with `SealPlanner.place_hard_on()`,
   `lights_in_a_wall()`, `alley_mouth_wall()`, `sealed_draft()`, `sealed_variant()`. `seals` is a part of step 3.
   Put: cut the file in two. `assign()` and the region questions (the generator needs them) stay in step 1; `plan_day()` and the
   doors go to `seals`.

[BUILD] Print, for each of the 41 parts, the contracts it is handed by name, from `cut.py -v`. Try `events-sent-to-her` as the
second real part of stage 0 instead of "one dawn phase": it is the hardest, the dawn phase the easiest.

[BUILD] **Section 7, `HerNow` "made after her step" is wrong on one kind of step.** When a door lets her out, `EventManager._let_her_out()`
teleports her at the end of the events' own step, before the crowd reads her. With one copy the crowd would see her on the wrong side.
Put: orders to her are carried out right after the events' step, and `HerNow` is made again.

## 2. The order: step 1 and 2 need things of later steps
Followed from the calls (`steps.py`; the root, which grows, left out):
- [BUILD] `City` stands the parks' trees, benches, lamps and sandboxes with `ParkTrees` and `ParkThing`: both in **park-people, step 2**.
  The first look would have empty parks. Put: trees and things into step 1, only the people stay in step 2.
- [BUILD] `RegionPlanner` and `TutorialRoute` -> `SealPlanner` (step 3), as above.
- `StandingMotion` -> `ParkPersonClock` (11 times), `PanTimetable` -> `LaneRun`, `CarStrategy`, `GiveWay` (step 2), `ThoughtBubble` ->
  the hints' pictures (step 3): the part "figures" of step 1 is only half a step-1 part. Put: her figure in step 1, the rest in step 2.
- `City` -> `Navigator` (step 2) and `StreetLamps` (step 3); `TouchControls` -> `HelpText` (step 3); `SpawnSiting` (step 2) ->
  `EventScheduler.ground_of()` (step 3); `DayPlanner` (step 3) -> `ResistanceDirector.target_ground()` (step 4). Small: move each down.
- "A part waits for the contracts and for nothing else" (section 5) is so far a wish. Put "after stage 0 has moved these down".
## 3. The proof
- [BUILD] **Rung 6 holds much less than it says.** In the "three full runs" nobody walks: `tests/full_run_rig.gd` says "No player walks this
  run", each day runs 25 seconds, in steps of a tenth of a second. In the "scripted run" "no physics tick of the day runs"
  (`tests/test_observers.gd`). Step 4 is "passed" by the full runs, so fourteen days would pass without one step of hers. Put: walks
  recorded for this, all 14 days, from door to park to home, at 30 steps a second, and step 4 is passed by them.
- [BUILD] **Which walks are recorded is not said**, nor how many. The route rig keeps clear of bodies and doors on purpose, so it seldom meets a near miss.
  Put a list that must be met: each way to lose, each row once near her, a car braking and one not braking for her, each door, running.
- **Her slide:** held by a bound and by feel in step 1. Fine. But **the camera is in no rung**: rung 4 gives its place, rung 5 names only her
  walk. Put: the camera's place beside hers in rung 5.
- **A car too close:** held in rung 4 where a walk has the moment, and by the old suites. But since her place is given, a wrong shove, hold or
  teleport is written over at the next step. Put: every order to her is an output and is compared.
- **A warning a moment late:** when it starts is held by the step. When it is *seen* is not: pictures are compared as single moments. Put: the list
  of what is drawn (names and places) in every step's fingerprint, HUD and badges too.
- [MUST] **A phone that falls behind: nothing after step 2 looks at the phone's speed.** Gate 2 has no events, shadows of events, hints or late days,
  which are the heaviest. Put: "smooth on your phone" is asked again at step 3 and on a late day at step 4, before the switch.
- [BUILD] **Gate 2's comparison is not fair.** `--skip events` stops only the *drawing* of events (`dev_flags.gd`); the old game still computes them. Put:
  take the old game's events' computing time off by its own frame record, or judge at step 3.
- [MUST] **Gate 1 is not "the same work".** The old start also makes the day's events and the crowd and loads their pictures; the new one at step 1 has
  neither. The machine test splits this at the log lines, the phone test and the player's text do not. Put: "The new game still lacks the people and
  events here, which will add some seconds; we measure the start again at steps 3 and 4."
## 4. The player's words
- [MUST] **"rust has a better ceiling if we decide to add more features later" is nowhere in the plan.** It even says the start and the smoothness
  are "the reasons for moving". Put a third: "room for more in the game later", with a figure at step 4 (how much of each step's time is still free).
- [MUST] **Who stops.** The front says "where *you* can stop", section 9 "missed twice, the work stops". The player ordered the move. Put:
  "missed twice, we stop building and ask you".
- "also use roll ups in general": only a line for a skill later. Put: it starts now, with the 18 open pull requests.
- "mostly in parallel and with isolated unit tests": true only after points 1 and 2. "beyond the 12 subagent cap": kept, but see 5.
- Kept: pull requests first, pictures on demand, escape numbers free, boxes. Added: nothing new in play; rightly asked as question 1.
## 5. The numbers
Right by my own count: 85,549 lines in 648 scripts; 571 suites with 137,066 lines; 382 drawn files, 26 sheets, 10.7 MB; 796 names; rings of 103, 79, 20, 12, 11
(then 6, 5 and 3, not only 5).

**The time** [MUST]. The orchestrator's count of hours holds. From 12-14 to 12-26:
- *Counted:* 539 runs that wrote and tested game code, 858 h (the orchestrator: 859), median 1.3 h; 631 reviews, 387 h. Added code lines in the same days
  106,840, so **about 125 a builder hour** (110 comes from setting a pace since 12-12 against hours since 12-14; no matter). No work landed 12-16 to 12-18.
- *Counted:* the weekly limit stopped helpers twice. In the last week it came on 12-22, after **about 470 helper hours of every kind** (from 12-19). Work went on
  that evening, to 1,275 h in the week; by what means I do not know, the player does.
- *Worked out:* 170,000 to 220,000 lines are 1,400 to 1,800 builder hours, with reviews 2,000 to 2,600, with joining at half as much again 3,000 to 3,900.
  That is 2 to 3 weeks at 1,275 h a week, 6 to 8 at 470.
- *So "25 to 30 at once" is not limited by reports:* 25 builders and their reviewers use up 470 h in about 13 hours.
- *Guessed:* the lines to be written; the joining; stage 0 and step 1 (one to two weeks); the player's days of looking; that a port goes at the queue's pace.
  It may go much faster: the trial's 3,600 lines took one builder 2.3 h, but that was one part with nothing to join.
- **Fair range: three weeks to two months.** "One to two months" is not too short; its top is right, its bottom a little long, and its reason
  (section 13: 8,100 lines a day "with twelve helpers") is wrong: that was the queue's pace, about three code builders at work on average. Nearer three weeks if
  the port is quick or the allowance is as in the last week; nearer two months if work stops where it did on 12-22.
## 6. The two sections for the player
Sentences to change (all [MUST] but the last three):
- "How long ... The figure rests on ... 170,000 to 220,000 lines ... how much the helpers wrote a day": wrong basis, and lines say nothing to them. Put:
  "**Count on three weeks to two months.** How much there is to write we have counted roughly. How long putting it together takes is a guess. What slows
  us most is the weekly allowance for helpers: a full crew can use a week's worth in a day or two. At step 1 we tell you a better figure."
- "The long wait at the start comes from Godot": half true; over half of the 54 s is download, and most of that is the game's own file, mainly
  pictures. Put: "Today Godot and nearly all pictures must be there before you see anything. Without Godot the page can show something early and fetch pictures when needed."
- "We expect under 10": Put: "We hope for about 10, at first without people and events."
- "Your run in progress goes on" (three times): reading the old save has not been tried in a browser (section 14). Put: "We mean to carry your run over. We try it
  at step 1 and tell you if it does not work."
- "it ... goes on from your last save": today, coming back in the middle of a day costs a nerve (`game_save.gd`, `day_under_way`). Put: "you start that day
  again, and it costs you no nerve", and build it so.
- "Where you can stop. After step 1 and after step 2": hides the price. Put: "After step 1 little is lost. After step 2 much of step 3 is already written and would
  be thrown away."
- "What it costs you" leaves out the allowance. Add: "The rewrite uses the same weekly allowance as models, pictures and everything else. Those go slower."
- "it is caught and reported": Put "we get a short report of what broke".
- "until it plays the same": Put "as nearly the same as we can check; the escape may play a little differently, as you allowed".
- "turned into sheets by Godot ..." and "the ruler": Put "A new tool prepares the drawn pictures; we compare them with today's" and "We check the new game against the old one."

The questions:
- **1, standing still:** theirs, and clear. Change the length to the new range.
- **2, what the steps must show:** theirs is *whether it is worth going on*, not the numbers. "50 pictures a second" cannot be seen by eye. Put: "The page shows
  both numbers. Would a quarter of the wait, and clearly smoother walking, be enough for you to go on?" Say how to test: "open both in a private tab".
- **3, the Mac:** not needed now; the plan says itself that before step 6 it is rare. "Serves it" is not plain, and that Rust gets installed on their Mac is hidden in
  "the tools it needs". Put it under "built on our pick": "One command on your Mac; it installs what it needs (Rust) the first time."
- **Missing, and only theirs** [MUST]: "**May the rewrite use the whole weekly allowance?** *All of it:* nearer three weeks, but models and pictures nearly stop. *Half* (or
  another share): they go on, and the rewrite takes about twice as long. Our pick: all of it from step 1's yes until the game is joined." Ask too whether
  what let the work go on after 12-22 may be counted on.
