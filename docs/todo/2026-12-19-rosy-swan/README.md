priority: next

# rosy-swan — No route goes through a park · filed 2026-12-19

**The player's words** (the playtest file is `docs/playtests/2026-12-19-jolly-otter.md`). Direct quote: "parks are not meant as cut through. A route shouldn’t go through it in the first place" (inbox #2390 in jolly-otter). Earlier, direct quote: "a park that was used should be shut down, yes, but by placing events in it how it was before." (PLAYTEST-140), which its statement 8 reads as taking in that no route of the day goes through a used park.

**Read as:** no route the game plans for her goes through a park, whether she has used it or not. She may still walk through one herself. (The assistant's reading, not the player's words.)

**Context.** Most of this holds today. A park she has used this act is taken off the day's routes (`ClosurePlanner.calm_to_shut()`), unless that would leave fewer than two calm areas or cut something off from her doorstep; one that cannot be taken off counts as an open park for the day. The ground and the streets of every open park are out of the route search unless the route is going to that park (`docs/CITY.md`, "A route on its way to another park crosses no open park and runs along none"). So one way through is left in the day's tree: a search that finds no way under that rule runs again without it (`RouteTree._path_by_the_rules()`), and may then cross any open park, a used one that could not be taken off among them. The tree counts these runs (`_r2_fallbacks`); how many of them really cross a park's ground is not counted. Two searches stand outside the rule: the tutorial route's, whose ground is laid, and the escape's two chains, which are to be read for it.

**What it changes.** The comment on `calm_to_shut()` says "a park that is the only way between two parts of the city is a park a route still has to be allowed through". **Read as:** the player's words overturn that, and the city owes another way instead. (The assistant's reading, not the player's words.)

**The question this settles.** A used park small enough to have one place for a danger can lose it, because the rule that keeps a quiet place across the street refuses every tile (1 such park over 24 cities on days 2 to 14). The park then stays without a danger that day. Nothing is forced into it: no route needs it shut.

**What the plan of feathery-hawk settles for it** (step 1 of its `plan.md`, section 6; the plan's "Why rosy-swan is first"). This entry goes first and by itself, and waits for nothing but the pull request #2406, which changes the same file, `src/routes/route_tree.gd`; the player's answer on the hedges does not block it. The search the rule removes, the one run again without the rule (`_r2_fallbacks`), ran 0 times in 24 cities at blocks of 8 and in 16 at blocks of 10 (the plan's probes h1 and h2, in `docs/evidence/feathery-hawk-hedged-parks-plans-2026-12-19/`), so no city needs the generator changed to leave another way, and the last resort is not used anywhere measured. The route tree plans on ground with the posts left open, so it sees no hedge and must never plan across a lawn, which is why it comes before the hedges.

**Items.**
1. [take-the-last-ways-through-a-park-out-of-the-routes.md](take-the-last-ways-through-a-park-out-of-the-routes.md).

**The band `next`** is the filer's proposal.

**Proposed, not asked for:** that the route is never let through a park as a last resort, since the measurement above shows no city needs it; that where a city did leave no other way, the generator would lay the parks so that one exists; and that the escape of the last day is held to the same rule.
