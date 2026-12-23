priority: now

# lilac-raven — No route goes through an alley · filed 2026-12-22

**The player's words** (inbox #2668 in fluffy-panda), direct quotes: "so going from yellow markings I just had a route that led my into a dead end which later I found out was trying to send me through an alley -- not sure if we should include alleys in regular routes though. I'm a bit undecided on that mostly if you exit an alley there is no obvious next direction to go"; and, told two ways (no alleys on regular routes, or alleys kept and marked), "yeah, let's take the alleys out of the route planning".

**Read as:** no route the game plans for her goes through an alley. Alleys stay in the city, to be walked by choice and for the chalk marks. The yellow on the curbstones then runs along streets alone, and goes on at every corner.

**What it replaces.** The day's routes were laid on the finer grid so that a branch may take an alley where the ground allows it (the header of `src/routes/route_tree.gd`, M69), and a street the route leaves halfway through an alley is marked to its end (M170; the player's own ask, "also the full street segment from intersection to intersection -- no signle street tiles", PLAYTEST-97). That is the dead end the player walked into: the marks run on past the alley's mouth, and the alley has none. The same was decided for parks (the record rosy-swan, no route goes through a park).

**What stays**, read as (the assistant's reading): the player's earlier word that "the reachability checks need to take alleys and parks properly into account" and that "alleys should become edges" (PLAYTEST-20, the record of M69) is about what is reachable: whether a barrier shuts anything, whether a place can be reached. An alley stays such a way there; it is only never planned for her.

**Items.**
1. [the-routes-keep-to-the-streets.md](the-routes-keep-to-the-streets.md)

**Proposed, not asked for:** that the escape's walk and the way to the last night's door keep to the rule too, since the player's word on parks held for them.
