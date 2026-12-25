# The crowd's places are worked out once and drawn from a table

**What the player gets:** less stutter from the crowd being put into the street: where a walker or a car may stand is looked up, and not guessed until a place passes.

**The player's words:** "would caching placement results help? why do we need to guess for placement anyway? can't we precompute this?" · "at least partially?" · "well I was hoping for a more general solution but if it improves the intro that's at least something" (inbox #2819 in spotted-otter).

**What guesses today** (the assistant's finding): four places roll a place and check it, and roll again when it fails: the morning's seating (`LaneMover._roll_a_place()`), whoever leaves the box around her coming in anew (`_recycle()`), an entry at a stretch's end (`_enter_at_a_stretch_end()`) and a seating on a given place (`seat_on()`). Each asks the same standing questions of the map: is it on a street, does its picture fit in the map, is it in a pocket, can it go on from there.

**What was measured** (the orchestrating session's figures of 2026-12-25 on its own machine, day 1, the player's way): placing in play costs 0.35 ms a tick at the median, about 2 in 100 of a 17 ms tick, 0.7 ms in the mean, 2.6 to 2.9 ms at the 95th percentile and 17 to 19 ms at worst. Walkers come in anew 30 a second at 0.4 ms and 2.5 rolls each, cars 3.6 a second at 1.3 ms and 4.6 rolls; the morning's 234 places take 46 to 61 ms of 125 to 152. So what this takes out is the spikes, not the steady load.

**What holds:** the crowd's picture stays the same (how many on which street, and no wave coming in from the edge), and nobody is put where they are refused today.

**The table stands, and the title's shot is its one user** (`LanePlaces`, the record olive-wombat): for a lane (`LaneRun`) and a kind it answers the stretches between two bounds where one may be put down, and a place on them for one roll, by the mover's own rules, each tile asked once until the day's record or a body moves. This item gives it to the other four. It is told of no door, so a walker who turns back at doors needs a table of his own beside the others', and a car's entry past the map's edge, by the tunnel or the bridge, is not in it.

**Proposed, not asked for** (open to the player's overturn):

- The table forgets everything when anything of the day moves, which is cheap for a shot; for the day's whole crowd it forgets only the streets that a closure, a seal or a body changes.
- Whoever needs a place draws from those stretches cut to the bounds asked for (the box, the band at its edge, the view), weighted by their length, so a standing question is never retried. Only what moves is asked at that moment (room behind the next car, a crossing's box), and a refusal there takes the next stretch.
- What it is worth is measured before it is built, and a day's randomness changes with it, so the observers' log is recorded anew.
- It comes after the cheap savings the measurement of the crowd's step finds. The plainer alternative is the table for the title's shot alone, which they would count as less than they hoped for.
