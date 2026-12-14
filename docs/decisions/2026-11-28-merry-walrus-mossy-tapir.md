# merry-walrus — A list kept across the offers of one poster-crew ask gains nothing, and the plan scans under it give no fifth · 2026-12-13

*(the item `name-the-events-spikes.md` of the entry, its bullet on the poster crew's first siting.)* Nothing of what was tried is in the tree.

**What was asked.** An exact cut of `WalkSiting.lay_ahead()`, the search that places a poster crew ahead of her on her way, with every crew and every moved plan where it was, landed only at a fifth less on every walk measured.

**The lap** (headless `--route` walks, a throwaway timing, main and the change interleaved on one machine with two or three other engines running; the milliseconds are comparable only with each other, not with the entry's earlier laps on a laptop). Over the sixteen asks lapped on main that lay a crew, an ask costs 5.4 to 8.7 ms: the branch search 0.5 to 2.2, the judge 4.9 to 7.0, of which `RouteLineRule` 2.0 to 2.7, `OneSidewalkOpenRule` 0.9 to 2.3 and `RouteSidewalkRule` 0.7 to 1.7. Four scans over every plan of the list the judge is announced are in those: two standing reads of `RouteLineRule` and one of `RouteSidewalkRule`, timed together at 1.6 to 2.6 ms, and the body scan of `OneSidewalkOpenRule`, which has no timing of its own.

**Tried: a list kept across the offers of one ask.** On day 8 (seeds 4242 and 1234) and day 10 (seed 4242) every ask that laid a crew made one offer, on the first location, so the rules' list is announced once with the keeping or without it. It gains nothing. The keeping that was tried asked again for any plan whose reading had moved (`EventPlan.line_version()`), so it met the reason the record merry-walrus-tall-bison rejects a kept list for, a plan that moves between two offers; what is missing is a second offer.

**Tried: the kept readings' lookup written into those four scans**, which tests the same plans. Total ms of each ask:

| Walk | Main | Change |
|---|---|---|
| day 8, seed 4242 | 8.1, 8.7, 8.2, 8.4 | 7.2, 8.5, 7.4, 8.7 |
| day 8, seed 1234 | 7.0, 6.0, 7.5, 6.0 | 6.2, 6.2, 6.7, 5.8 |
| day 10, seed 4242 | 5.8, 5.8 | 10.9 (the machine's load), 5.8 |

Between nothing and an eighth, and nothing on the second ask of a walk: short of the fifth.

**Rejected, not built:** an index of the plans by place made at each announcement, since making it reads every plan once, about one of the four scans it would replace (an estimate, nothing was built); and the same index kept across asks and cleared as a plan moves (`EventPlan.line_version()`), which could cut the scans but is state to keep right for one ask a crew.

**Not measured.** Day 12 (seed 4242): no ask in the minute walked was offered a location, so none laid a crew and there was nothing to time. The entry's older laps have that walk's crew at tick 1169, within the first minute; why it is not laid there now was not looked into. No windowed walk: the machine draws to a virtual screen, whose frame pacing is not a player's.
