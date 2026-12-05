# spotted-ibis — The day hands the map the run's remembered fence and its act, and a test holds it · 2026-11-23

The entry (filed from pull request 1688's review, not from the player's words) said that
`DayDirector` hands the map the run's remembered fenced park and the act it was chosen in with
`CityMap.set_fenced_park_state(block, act, today_act)` before the repaint, and remembers the first
choice with `RunFacts.remember_fenced_park()` after it, while `tests/test_day_director.gd`'s fake map
ignored all three arguments, so a director that handed the wrong block, the wrong act or today's
act in place of the remembered one passed.

## What was built

A test, and no source change. The suite's fake map (`_FakeMap`) now records the three arguments
`set_fenced_park_state()` is handed and answers `fenced_park_block()` and `fenced_park_act()` with a
choice the case tells it to make once dressed (as the repaint would have made it). Its old
override of `set_fenced_park_state()` set `handed_spent`, which is the spent calm's flag and was
being set by the wrong call; `set_spent_calm()` alone sets it now.
`_test_the_day_hands_the_map_the_runs_fence_and_remembers_the_first_choice` starts day 1 twice:
a run that remembers a fence (block (3, 4), chosen in act 2, today in act 1) sees exactly
`[(3, 4), 2, 1]` arrive, the act that chose it kept apart from today's; a run that remembers none
sees `[(-1, -1), 0, 1]` arrive, and the block and act the map then chose (act 2, not today's act) are
what the run remembers afterwards.

## Shown failing

In `day_director.gd`, handing today's act and the remembered act in the other order, handing
`calendar.current_act()` in place of `_facts.fenced_park_act()`, deleting the
`remember_fenced_park()` call, and remembering `calendar.current_act()` in place of the map's act each fail the new checks (the first two both handed-values checks,
the third the remembered-afterwards check); the file was restored after each.

## Open to the player's overturn

The entry left the cases' shape to the builder and holds no player quote. The picks: a recording
fake over a real `CityMap` (the writing-tests rule to mock every other real object); the block
and acts chosen so the remembered act differs from today's, which is what makes the swap and the
current-act breaks visible; the remembered-afterwards case checks the first choice only, since
"the first choice is kept" is `RunFacts`'s own suite's. The band `later` was the filer's.
