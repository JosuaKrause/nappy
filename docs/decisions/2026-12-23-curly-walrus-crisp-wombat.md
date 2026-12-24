# curly-walrus — A closed street has its straight barriers, the sign behind them and the road dug up · 2026-12-24

The first of step 4 of the entry's order, what shuts a whole street. The player chose the row of barriers from three, "A, straight but put the
sign behind the barrier. sign angle is okay", after asking of the first one "why the zig zag?", and said of the closed road "this
can go in but look at the references on how things look like when you dig up the road a little bit" (inbox #2763 in
spry-hedgehog). The models come from the pictures of #2762, whose evidence this pull request carries. What was seen in the running game is in
[the evidence folder](../evidence/curly-walrus-the-closed-road-in-the-game-2026-12-24/).

**What is built.**

- **One table of what fills a whole street**, `StreetFilling`: a picture for a street running across and one for a street
  running up, its long shadow, where the middle of the street lies on it, where its nearest foot stands and the ground it covers.
  `StreetFillingSprite` draws a row of it, one picture from house wall to house wall. The fallen wall, the crane and the water main are rows still to come.
- **Every closed street has the new barriers and the sign**, whatever closed it: the row is the closure's and not the kind's. The body is as before,
  24 px deep across each end.
- **A street closed for roadworks is dug up** from wall to wall, with the road that was taken out beside the trench in a few flat pieces. The black heap of the
  first pictures ("also what is the black pile of rubble?", inbox #2763 in spry-hedgehog) is gone.
- **The thought of turning back shows what she is stopped by**: the new barriers across the road with their sign, or, at the shut park, the park's own fence
  with its own sign. It showed one panel for both.
- **Nothing but its barriers shuts a closed street.** Of a street fully blocked the player had said that "inside fully blocked streets (eg tree) restaurants etc can still spawn
  which is silly" (PLAYTEST-49). The day's events were kept off such a street then (M100), and the seals were not: tables, a van or a dumpster stood behind the barriers, and in the new
  trench. Now no seal stands on a closed street, whatever closed it, nor a garbage sack where the road is dug up. The seal is still drawn and not put down, so that no other street's changes.
- **The old drawings are out**, in the archive of rejected graphics (`what-shuts-a-whole-street-2026-12-24`), with their code. `barrier_across`
  stays as the shut park's fence.

**Choices the words left open, each open to the player's overturn.**

- **Nobody walks over the trench.** An alley or an archway may open on a closed street between its two barriers, and on main whoever comes
  out of one walks through the old trench. The new one is as wide as the street, so its tiles are closed ground to everybody and it has a body.
- **It is dug only where it is in nobody's way** (`RoadDugUp`): clear of every opening of the street and with all of them to one side of it, under no tree,
  lamp or hydrant, and clear of a door above it where the street has the room. A trench that takes ground nobody needs changes no route and
  no closure; the other way round, closures asked for again because a trench does not fit, would have moved which streets are shut.
- **Where there is no such place the street has its barriers and signs and no trench.** A street running across is hardly longer than the
  trench, so with an alley in it it has none.
- **A pedestrian street is never dug up**: what lies there is paving, and the pictures show asphalt with its yellow line.
- **On a street running up, seen from above, the trench is out of view** behind the barrier and the back of its sign. It lies beside the lower
  barrier, where the player saw it, and before neither if it lay half way.

**Not built.** No crew works at the road dug up. "road construction can be randomly with and without crew" (inbox #2736 in amber-marten) holds for it as for the dug-up sidewalk, whose two workers
would stand at some of the closed roads; it is in the entry's item what-shuts-a-whole-street.

