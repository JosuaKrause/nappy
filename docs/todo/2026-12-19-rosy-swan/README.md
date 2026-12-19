priority: next

# rosy-swan — No route goes through a park · filed 2026-12-19

**The player's words** (the playtest file is `docs/playtests/2026-12-19-jolly-otter.md`). Direct quote: "parks are not meant as cut through. A route shouldn’t go through it in the first place" (inbox #2390 in jolly-otter). Earlier, of a used park: "a used park is shut by the events placed in it, as before" (PLAYTEST-140 8).

**Read as:** no route the game plans for her goes through a park, whether she has used it or not. She may still walk through one herself. (The assistant's reading, not the player's words.)

**Context.** Most of this holds today. The ground of every open park she has not used, and its streets, are out of the route search unless the route is going to that park (`docs/CITY.md`, "A route on its way to another park crosses no open park and runs along none"), and a park she has used this act is taken out of it as well (`ClosurePlanner.calm_to_shut()`). Two ways through are left. A used park stays in the search where taking it out would leave fewer than two calm areas on the day's routes or cut something off her doorstep. And a search that finds no way without the open parks' ground runs again with it. How many cities and days have a route through a park that way is not counted yet.

**The question this settles.** A used park small enough to have one place for a danger can lose it, because the rule that keeps a quiet place across the street refuses every tile (1 such park over 24 cities on days 2 to 14). The park then stays without a danger that day. Nothing is forced into it: no route needs it shut.

**Items.**
1. [take-the-last-ways-through-a-park-out-of-the-routes.md](take-the-last-ways-through-a-park-out-of-the-routes.md).

**The band `next`** is the filer's proposal.

**Proposed, not asked for:** that where a city leaves no other way, the generator lays the parks so that one exists, and the route is never let through as a last resort; and that the escape of the last day is held to the same rule.
