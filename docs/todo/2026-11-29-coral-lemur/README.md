priority: next

# coral-lemur — Day 8's burnt-shell arrow ends off the door the building draws · filed 2026-11-29

**The defect.** The red arrow of day 8's burnt-shell task ends where `Building.way_in_local_x()` puts the building's way in, and the building draws its entrance door in another column on some lots: the arrow ends 32 to 96 px (one to three 32 px tiles) off the drawn door, on 8 by 8 and 4 by 8 lots, at door column 4 and at door column 1. Over the 32 cities from seed 4250 to 4281, with every city taken from one seed, the two burnt-shell cases of `tests/test_resistance_placement_kinds.gd` fail on 6 (4251, 4263, 4266, 4269, 4273, 4277) and pass on 4242 to 4249; the review of pull request 1853 (golden-sparrow, one street then four) confirmed it on main.

**Read as:** the arrow's tip and the door the building draws are one place, on every lot a fire can catch on, so the task the arrow points at is the door she sees. The fix is the arrow's or the drawing's, whichever the generator's front rules say is the truth.

**Proposed, not asked for:** the band `next`, the filer's reading of a task whose arrow points off its door; the tests' seed (`BURNT_DOOR_CITY_SEED`) steps round it until this is fixed.
