# The free line is measured in the game in Rust

A measurement over planned days of several cities that says, for every route of a day, whether the sidewalks she walks
keep a line that costs her nothing, crossing a street only at a junction. It prints how many routes keep one, as the old
probe `tests/probes/m129_zero_cost_line.gd` does, and says where a route does not.

Where a line is lost to two rows in units at the two ends of one walked sidewalk, whose draws do not see each other,
the player's condition is met and the case is to be closed. A line lost to anything else is reported to the player
as it is found.

**Proposed, not asked for:** that the measurement is run by a command of its own, beside `tools/game.sh placements`, and
not as a test that fails, is the filer's proposal; the plainer alternative is a test that fails as soon as one route has
no free line.

How it is closed is open. Judging the two ends together was put to the player once (inbox #1461 in silky-lemur), and
they chose that a street drawing after its neighbours keeps one sidewalk open, which is built (the record
polite-tapir-golden-egret).
