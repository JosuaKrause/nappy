priority: next

# feathery-hawk — Some parks have hedges and only a few ways in · filed 2026-12-19

**The player's words** (the playtest file is `docs/playtests/2026-12-19-jolly-otter.md`). Direct quote: "Regarding the park, two questions, are the hedges blocking? That might give a twist to some parks because you can only enter in a few places." (inbox #2388 in jolly-otter).

**The player's answer**, shown the picture of the hedges (pull request #2438, on the page of pictures #2231) with "A, the middle of two sides", "B, two opposite corners" and "none" as the ways in, direct quote: "we can even do four way entrances for the parks. it depends on each park -- there can be parks without hedge, too. should we increase the size of parks somehow? the parks with an entrance need the side street be part of the route (only parks that can be entered from elsewhere don't need the street)" (inbox #2442 in plush-yak). Told that larger parks of two blocks would also suit a hedge with four ways in, and that this is measured, direct quote: "if we get more larger parks maybe we need to increase the overall size of the city / number of blocks." (inbox #2442 in plush-yak).

**Read as:**
- Some parks, not all, have hedges round them that block, with a way in only in a few places: a hedge is a yes, park by park, some with two ways in, some with four, some with none. (The assistant's reading, not the player's words.)
- A park with a way in through its hedge has the street beside the way in on its route; only a park she can enter from where the route arrives, an open park, leaves that street off it. This is the exception to their rule that no street beside a park is on a route (inbox #1950 in lilac-koala), made by their own words. (The assistant's reading.)
- Whether parks grow is a question to the agent, answered by the plan's measurement; the player does not name A or B of the pictures.

**Context.** The game has no hedges: they were drawn into the arranged picture of the corner (#2366), and today she walks into a park from any side. One park a run can be shut with a fence (`ParkClosure`). What a hedge touches: a route to a park ends at one of its junctions and steps onto its edge (`CalmEdge`, "A route's cell is one band of the lattice" and the sections before it in `docs/CITY.md`), the count of ways to a calm area, the dangers a used park gets, the men who chase her into or out of a park, and the tutorial's park. A park of the bigger city is a block of 10 tiles with a path in from each side, which is where the ways in would be.

**The plan.** [plan.md](plan.md), written by the Fable planner after the Opus planner had signed the plan it amends, which is the plan of the two planners; the Opus planner has not read it, and the review of the pull request that files it is its second pair of eyes. The earlier plans, critiques, probes and the amended plan's own probes are in `docs/evidence/feathery-hawk-hedged-parks-plans-2026-12-19/`. It settles three kinds of park (open; a hedge with two ways in on a small park; a hedge with four on a large one), the hedge (one tile thick, stopping her and everybody on foot, not sight or noise), the ways in (the middle of a side, one object, `CalmEdge`, owning them, three tiles on an east or west side), the one sentence of the route's rule, where a route to a hedged park ends and the side street is on it, what stands inside, her thought at a closed side, whether parks grow and how, and the steps, one mechanism a pull request. Nothing is built. **Nothing waits for an answer:** the plan's one pick for the player, the long park of every city (step L), is told to them and built unless they object; the entry rosy-swan's rule is step 1 and goes first, by itself.

**The band `next`** is the filer's proposal.

**Proposed, not asked for:** that the ways in are where the paths meet the sidewalk, in the middle of a side; that two ways in belong to a small park and four to a large one; that the first day's park and the swing park are not hedged; that the hedge stands from day 1; that every city gets one long park of two blocks; and the plan names every pick of its own, each open to the player's overturn.

**Items.**
1. [hedged-parks-park-by-park.md](hedged-parks-park-by-park.md), built as the steps of [plan.md](plan.md).

**The band `next`** is the filer's proposal.

**Proposed, not asked for:** that the ways in are where the paths meet the sidewalk, as two gaps in the middle of two sides that meet; that the first day's park and the swing park are not hedged and that no park has fewer than two ways in; that the hedge stands from day 1; and that the player is asked before it is built, since a hedge makes an exception to their rule that no street beside a park is on a route (inbox #1950 in lilac-koala). The plan names every pick of its own, each open to the player's overturn.
