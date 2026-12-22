# polite-moose — Windows on the ground floor, and posters between them · 2026-12-22

The entry's one item, built with the modelled fronts (the record sandy-penguin-jolly-magpie).

**The player's words**, direct quotes: "I think we can just place posters between windows now or maybe on windows? ... I don't think we need to keep the ground floor empty anymore. The example looked good." (inbox #2388 in jolly-otter); the wall between windows, shut and boarded shops and open shops' windows, never a house window, and bars before every house window of a ground floor (inbox #2412 in woolly-hedgehog); "the poster density should be higher -- on the first day with posters it's very hard to find one -- increase the probability throughout -- even the end doesn't have many posters" (busy-quail).

**Built.** A ground floor has windows behind bars. Every other of its free bays is bare brick, where sheets hang side by side, 24 px from middle to middle; none is bare on her block, and a house whose one free bay is its only opening keeps its window. A shut or boarded shop takes four sheets, an open one two on its glass. From day 10 on the fronts are pasted two sheets high, front by front, all by day 12; she tears the lower one. A dawn works more walls than before (`PosterWalls.DAWN_SHARE_ON_ROUTES` 0.65, 0.90, 0.95 for 0.55, 0.65, 0.80; `DAWN_SHARE_OFF_ROUTES` 0.40, 0.65, 0.70 for 0.30, 0.35, 0.40). The resistance's signs stand on the same walls and on a shop at one place that is the same tile open or shut, 32 of them as before.

**Measured** (`docs/evidence/polite-moose-poster-density-2026-12-22/`, ten cities): sheets she passes in a minute of walking, 13.6 for 10.7 on day 4, 36.4 for 33.1 on day 8 and 80.4 for 42.5 on day 14, and more than before on every day between. Fronts that offer a place are 111 and 113 on two cities, for 102 and 100; those with none are one bay wide and taken by their door.

**The pick, open to the player's overturn: half of the ground floor's windows make way for sheets.** Their words ask for both, windows down there and more posters, and never a sheet on a window. With every window kept and one sheet in each gap she passes 10.1 sheets a minute on day 4 and 17.9 on day 14; with two rows on the late days 9.2 and 33.0 on three cities, both under what she passed before. That way is `Building._is_bare_brick()` answering false.

**Tried and rejected.** A single sheet at each place on every day: days 10 to 14 stay 3 to 10% under what was, since nearly every place is taken by then. A third sheet on an open shop, and sheets 22 px apart: worth about nothing. A sign in a blank column between two blank ones, as the old fronts had it: no front has one.

**Weak points.** An older sheet under a newer one reaches up to 3 px onto the stone of the window or door beside it. A wall's sheets hang 13 px lower from the morning its second row begins.
