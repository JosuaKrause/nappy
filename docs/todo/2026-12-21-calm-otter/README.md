priority: next
after: 2026-12-25-sandy-bunny

# calm-otter — The neighbor finds the way to the station when it is long · filed 2026-12-21

**Nobody asked for this:** it was found while a test of pull request #2543 was looked into. It is older than that change, which leaves it about as frequent. The band is the filer's proposal, open to the player's overturn.

**What happens:** on the mornings before day 10 the neighbor down the hall walks from her building to the power station and goes in at its door (`docs/NARRATIVE.md`). When something shuts their way, they look for another. That search stops after 600 tiles (`REPLAN_EXPANSIONS` in `src/resistance/station_way.gd`), and where the way round takes more, they give up and leave, though sidewalks still lead to the door.

**How often**, measured on 120 cities of the player's new streets with blocks ten tiles deep, while the search stopped after 500 tiles (day 5): with one tile of the way shut, tried at every eighth tile, they give up with a way open in 42 of 1598 tries without that change and in 45 of 1584 with it, in 20 of the cities either way; the most tiles any of these searches needs is 929. On an ordinary morning, with nothing shut, none gives up: 118 go in at the door, and in 2 cities no way is left. She stood still in the measurement, so whatever is drawn along her walk is not in it.

**What it touches:** whoever follows the neighbor to learn where they work sees them turn away. Blocks 12 deep (the entry downy-bunny) make a way round longer still.

**Items.**
1. [the-search-goes-on-until-a-way-is-found.md](the-search-goes-on-until-a-way-is-found.md)
