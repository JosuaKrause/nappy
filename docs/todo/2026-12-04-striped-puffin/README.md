priority: next

# striped-puffin — The escape is fuller and less spaced out · filed 2026-12-04

**Where it comes from.** The player's note, in the playtest [downy-owl](../../playtests/2026-12-04-downy-owl.md), said right after the notes on the abduction vans:

> "also escape feels really empty right now -- we need more things and less spaced out"

**Read as:** the escape (the walk after a won day 14, out of her building and then out of the city, in the dark) has too few things in it and they stand too far apart: more events, placed closer together. The band `next` is the filer's proposal: the player named none. **What the things are and how much closer is open**, for whoever picks it up.

**A re-report, in part.** The record `tools/decisions.sh lilac-marten-striped-stork` holds an earlier request of the same kind, curly-moose #803 ("the escape is basically empty now"), with its measurement and the options it rejected: the escape's bag has one empty marble, and four measured bags can be played. This entry does not redo that measurement; it asks again and starts from what the escape places now.

**What the escape places today.** The city section's walk is drawn from one marble bag (`DaySpec.ESCAPE_BAGS`, the default `DEFAULT_ESCAPE_BAG` is "D"): 14 army trucks, 12 explosions, 3 abduction vans, 2 roadblocks and 1 empty marble. Every open street of the walk (about 31 in a plan) draws `ESCAPE_MARBLES_A_STREET` marbles, one a street in bag D (bag C draws two and is not the default), so a street stands at most one event, and an empty marble or a marble the street's rules refuse leaves a street with nothing. The army trucks' marbles are not placed: they are owed to the event director, which sends them ahead of her as she walks at the escape's own pace, a handout wait of `DaySpec.ESCAPE_HANDOUT_WAIT_SHARE` (0.25) of the director's usual interval. The streets are all drawn before she sets off, and the placement rules a day's rows keep (spacing, `StreetInvalidation`) apply to every candidate. The inbox note #2016 observes that the escape has no crowd; the crowd's density is the **crowd-traffic** skill's and is a separate question from the events here.

**Balance governs.** A change to a bag's counts, the marbles a street draws or the handout wait is a balance number a player can feel, so the **balance** skill is read before it is touched, and the measured facts (`tests/probes/escape_winnable.gd`, twelve seeds and both exits) are re-run: more things closer together must keep the escape winnable. The inbox note #2016's abduction entry (brisk-marmot, the abduction van) changes what the abduction row is, and a fuller escape is placed with that row as it then stands.

**Proposed, not asked for:** every mechanism (a larger bag, two marbles a street, a shorter handout wait, new rows) is the designer's pick, open to the player's overturn; the player asked for more things and less spacing and named none.
