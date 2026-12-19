# The same routes, faster

Every route, closure and seal of the city as it is stays exactly the same. `tests/probes/route_fingerprint.gd` shows it: it prints one line of hashes for each of 48 cities on each day (the grid, the floods, the tree, the closures, the seals), run before the change and after it, and the two prints are equal.

The work starts with a profile of where the 300 ms go, which the measurement did not take apart: the flood for each park under its bars, the check of every step against the bars, the bars of every other open park (#1968), or the chains checked when two routes merge. A flood that stops once it has what the growth asks, or one that holds for several parks, are places to look and not findings.

**Timing**, before and after, in turns: `data/probes/dawn_time_new.gd` in `docs/evidence/tawny-heron-suite-time-2026-12-15/`, ten cities on the days 1, 2, 5, 9 and 14; the README there says how a probe is run. 155 ms is what it took before parks had bars; the bars are work that has to be done, so that is no target.

Done when the profile and the timing before and after are in the record, and every part of the profile that is worked out twice is worked out once.
