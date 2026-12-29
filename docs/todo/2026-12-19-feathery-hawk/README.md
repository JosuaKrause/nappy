priority: next
after: 2026-12-25-sandy-bunny

# feathery-hawk — Some parks have hedges and only a few ways in · filed 2026-12-19

**The player's words** (the playtest file is `docs/playtests/2026-12-19-jolly-otter.md`). Direct quote: "Regarding the park, two questions, are the hedges blocking? That might give a twist to some parks because you can only enter in a few places." (inbox #2388 in jolly-otter).

**The player's answer**, shown the picture of the hedges (pull request #2438, on the page of pictures #2231) with "A, the middle of two sides", "B, two opposite corners" and "none" as the ways in, direct quote: "we can even do four way entrances for the parks. it depends on each park -- there can be parks without hedge, too. should we increase the size of parks somehow? the parks with an entrance need the side street be part of the route (only parks that can be entered from elsewhere don't need the street)" (inbox #2442 in plush-yak). Told that larger parks of two blocks would also suit a hedge with four ways in, and that this is measured, direct quote: "if we get more larger parks maybe we need to increase the overall size of the city / number of blocks." (inbox #2442 in plush-yak).

**Read as:**
- Some parks, not all, have hedges round them that block, with a way in only in a few places: a hedge is a yes, park by park, some with two ways in, some with four, some with none. (The assistant's reading, not the player's words.)
- A park with a way in through its hedge has the street beside the way in on its route; only a park she can enter from where the route arrives, an open park, leaves that street off it. This is the exception to their rule that no street beside a park is on a route (inbox #1950 in lilac-koala), made by their own words. (The assistant's reading.)
- The player does not name A or B of the pictures. That parks grow is their word since (inbox #2473 in lilac-hedgehog), and how is the entry tiny-finch's.

**Context.** The game has no hedges: they were drawn into the arranged picture of the corner (#2366), and today she walks into a park from any side. One park a run can be shut with a fence (`ParkClosure`). What a hedge touches: a route to a park ends at one of its junctions and steps onto its edge (`CalmEdge`, "A route's cell is one band of the lattice" and the sections before it in `docs/CITY.md`), the count of ways to a calm area, the dangers a used park gets, the men who chase her into or out of a park, and the tutorial's park. A park of the bigger city is a block of 10 tiles with a path in from each side, which is where the ways in would be.

**The plan.** [plan.md](plan.md), written by the Fable planner after the Opus planner had signed the plan it amends, which is the plan of the two planners; the Opus planner has not read it, and the review of the pull request that files it is its second pair of eyes. The earlier plans, critiques, probes and the amended plan's own probes are in `docs/evidence/feathery-hawk-hedged-parks-plans-2026-12-19/`. It settles three kinds of park (open; a hedge with two ways in; a hedge with four), the hedge (one tile thick, stopping her and everybody on foot, not sight or noise), the ways in (the middle of a side, one object, `CalmEdge`, owning them, three tiles on an east or west side), the one sentence of the route's rule, where a route to a hedged park ends and the side street is on it, what stands inside, her thought at a closed side, and the steps, one mechanism a pull request. Nothing is built. **What it says of sizes is replaced** by the entry tiny-finch (no calm zone of one block, a larger city): the one long park of every city (step L) is not built, and which park gets which hedge is planned again there. Its step 1, no route through a park, is in the game (`tools/decisions.sh rosy-swan`).

**Goes with** the entry minty-ibis (a park is laid out, not strewn): its parks are laid with the ways in
handed to them, the pictures of the hedge and the gatepost are made by its first item, and its
`plan-2.md`, section 3, has the order of the steps of both.

**The band `next`** is the filer's proposal.

**Proposed, not asked for:** that the ways in are where the paths meet the sidewalk, in the middle of a side; that the first day's park and the swing park are not hedged; that the hedge stands from day 1; that the hedge's kind goes by the park's size, which the entry tiny-finch plans again (no calm zone of one block); and the plan names every pick of its own, each open to the player's overturn.

**Items.**
1. [hedged-parks-park-by-park.md](hedged-parks-park-by-park.md), built as the steps of [plan.md](plan.md).
