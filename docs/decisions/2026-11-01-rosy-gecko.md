# rosy-gecko — The fence carried into the next days is known before the calm areas are judged · 2026-12-04

*([2026-09-26-brisk-heron](../playtests/2026-09-26-brisk-heron.md), statements 2–5: "plan the fix but we need to focus on other tasks right now"; [2026-11-01-tiny-lark](../playtests/2026-11-01-tiny-lark.md), #931: "yes", to filing the fence follow-up fresh.)*

**What is built.** On the days after the one that chose the run's fence, `CityMap._shut_the_spent_calm()`
handed `ClosurePlanner.calm_to_shut()` the used areas before the repaint had closed the fenced
ground, so the fenced area counted as an open calm area and its ground as walkable; with every area
used, the day shut every other one and left the tree one calm area against `MIN_CALM_AREAS_REACHABLE`
(2). Seed 14965, day 10, is one. `calm_to_shut()` now takes the carried fence (`fenced`): its area is
already off the count of open areas, its ground is already blocked in the field every candidate is
compared with and in the reach test of the calm count, and it is neither a candidate nor in what
the function returns. The check stays before the acceptance, never a repair after it. The doc
restorations the review asked for are done: M24's sentence in `EVENTS.md` ("Nothing lethal or
mobile is ever chosen for this, and nothing whose body would close the lot", with the sentence it
ends, "and the next day plans something loud into it"), `CITY.md`'s spoiler bullet and the word
"spoiling" in the decision about single-block calm; the rejected broad post
(`art/closures/barrier_post.svg`) is in `docs/evidence/archive/rejected-graphics/barrier-post-2026-12-04/`
and out of the atlas, of `ClosureMarker`'s own `POST` constant and drawing branch, of `GRAPHICS.md`
and of the atlas test; the fence's sign is described as the `park_sign.svg` mounted on each run's
midpoint in `CITY.md` and `ParkClosure`'s class doc; the zero-cost probe's used-park paragraph says
`shut` never fences and every used park that is not the fenced one is spoiled; the evidence README
calls the `poles-*` set the accepted fence. `CITY.md` states the two things the player's words
settle: a day's path ends in an available calm area (which is why the tree refuses a branch ending
at a used area), and the night escape needs no fence in a park (its repaint drops a fence chosen on
day 13 or 14). The two "Amber otter" records are named after M129, and the record "A spent park is
closed" is headed as the first, superseded reading.

**Measured.** `tests/test_spent_park.gd`'s `_test_a_carried_fence_keeps_two_calm_areas_on_the_tree`
carries a fence across act III the way `DayDirector.start()` carries it, on 40 seeds 14040+37·i
(seed 14965 is i = 25), twice per seed: one used area a day, and every calm area used. Each carried
day must keep two calm areas that are not off the tree and are reachable from the doorstep with the
fenced ground closed, and a tree of two branches. Before the fix: 200 carried days, 109 with fewer
than two calm areas on the tree, all of them the every-area-used walk, 218 failing checks and none
elsewhere. After: 0 of 200 days, 0 failures.

**Choices open to the player's overturn** (the orchestrator's picks, the plainest that keeps every
recorded word): the fence is handed to `calm_to_shut()` as a parameter rather than the repaint
recomputing the calm set first, since the second would run the repaint's calm recomputation twice; the regression
sits in the existing spent-park suite, on 40 seeds in act III only (a fence cannot carry out of its
act); the rejected post's archive folder is named for the day it left `art/`; `ClosureMarker.Piece.POST`
stays as an enum value because `ParkFenceMarker` draws the park's own joint for it; the "Shutting a
spent park" heading in `CITY.md` stays, since code comments point at it; the review's follow-ups on
`PLAYTEST-140` (a dated appendix, since playtest files are never rewritten) and on `HANDOFF.md` are not
made, the first being a primary source and the second no longer a document.
