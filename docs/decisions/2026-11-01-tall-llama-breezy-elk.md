# tall-llama — The chalk mark's records, test and pictures say what was built · 2026-12-04

Built for the entry tall-llama's last item, chalk-mark-records (the review of the PRs merged without an
orchestrator, [busy-ibis](../playtests/2026-10-03-busy-ibis.md) statement 1; split from tawny-quail,
[tiny-lark](../playtests/2026-11-01-tiny-lark.md) #931), on the orchestrator's picks where a choice is
open. No gameplay defect was found by the review and none is changed.

## What was built

- **The M221 record's cause** now says what the base did: every mark she read leaked, on days 6 and 7
  as well as the guarded days, because `_begin_step()` replaced the director's `_contact` without
  freeing the touched one. The sentence about a guarded next step and `_begin_step()` running twice in
  one completion is gone.
- **A district door counts as a path** is the player's own answer (busy-ibis, statement 10), so the
  alley-path test's comment (`tests/test_resistance_reach_relocated.gd`) and the downy-otter record
  cite it. The review item for M213 that the downy-otter record said asks the player to watch for a
  mark with no path does not exist, so that sentence is gone, and no review item is filed.
- **The courtyard robber** needs no still: the player has seen him in his new spot and likes it
  (busy-ibis, statement 11). The M213 record, which describes the courtyard spot, cites it.
- **The retry test** (`_test_a_completed_marks_own_contact_and_guard_survive_to_the_day_end`) loops
  three failed attempts at day 9, each with the old robbers retired as the game's clear does, the day
  given back and started again and the mark read, and counts the live chalk marks (one before the
  read, one after) and the live `alley_robbery` robbers (one) after every attempt. Checked: with the
  director's free of the read mark taken out of `start_day()`, the test fails on all three attempts
  (marks 2, 3, 4) and on the checks it shares a suite with.
- **`Hud._on_resistance_step_completed()`'s comment** no longer says the next task's line arrives "a
  frame later" after a "momentary blank": the mark's completion activates the follow-up task in the
  same call, so no blank is drawn.
- **The M222 evidence README** says what the still shows: the walk reads the mark and stops 115px short
  of the van without handing anything over, and the arrow's tip rests at the van's lower edge beside
  its rear wheel, not at a driver's door.
- **Two stills**, `docs/evidence/tall-llama-task-line-and-day-8-line-2026-12-04/`: day 7's task line
  standing and then gone once the van is reached, and day 8's line on one line in the 720x1280
  portrait touch window.

## Picks, open to overturn

- **"The narrowest window the game supports" is the 720x1280 portrait touch window.** The game
  declares no minimum window size: every window shows the 1280x720 design box scaled with its aspect
  kept, and the teaching line's box is 1040px wide inside it, so a smaller desktop window shows the
  same line smaller. The portrait touch window is the one presentation with a layout of its own.
- **The task-line still is taken in a scene recipe**, `task-07-package.json` with its playback walk
  lengthened to reach the van (the recipe's own walk ends 95px short), because a free `--walk` cannot
  find day 7's van and `--route` refuses `--screenshot`. The lengthened copy is not committed.
- **The retry test lives in the existing M221 test**, replacing its single retry, rather than as a
  second test with the same setup.
- **The downy-otter record's dangling review-item sentence is removed**, not replaced by a new review
  item: the player's answer settles the question that item would have asked.
