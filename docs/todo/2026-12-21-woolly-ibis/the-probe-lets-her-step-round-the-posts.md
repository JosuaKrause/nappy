# The probe lets her step round the posts

**Seen:** the probe prints 23 of 315 routes shut on the new streets and 1 of 309 on main's (the record curly-marmot-grassy-penguin, `tools/decisions.sh grassy-penguin`).

**The cause:** the shut place is each time the row of bollards across the road where a precinct begins, a paved street with no cars. A route is planned over the posts on purpose and meant as a step round them by the sidewalk in the same junction box (`docs/CITY.md`, "The street hierarchy"). The probe's `_tile_path()` and `_her_path()` let her stand only on the route's own cells, so they forbid that step. With the cells of the junction box let in, none of the 23 is shut, nor any on main's streets, and each was then walked there and back.

**What it takes:** both functions let in the cells of the junction box wherever the route crosses a row of posts, so that a route counted as shut is one.

**What is judged:** the same cities counted again, none shut by posts alone, and a route cut on purpose still counted.
