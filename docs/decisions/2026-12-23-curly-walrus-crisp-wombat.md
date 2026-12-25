# curly-walrus — A closed street has its straight barriers, the sign behind them and the road dug up · 2026-12-24

The first of step 4 of the entry's order, what shuts a whole street. The player chose the row of barriers from three, "A, straight but put the
sign behind the barrier. sign angle is okay", after asking of the first one "why the zig zag?", and said of the closed road "this
can go in but look at the references on how things look like when you dig up the road a little bit" (inbox #2763 in
spry-hedgehog). The models come from the pictures of #2762, whose evidence this pull request carries. What was seen in the running game is in
[the evidence folder](../evidence/curly-walrus-the-closed-road-in-the-game-2026-12-24/).

**What is built.**

- **One table of what fills a whole street**, `StreetFilling`: a picture for a street running across and one for a street
  running up, its long shadow, where the middle of the street lies on it, the pieces it stands in, each with its foot, and the ground it covers.
  `StreetFillingSprite` draws one piece; the pieces are one picture from house wall to house wall. The fallen wall and the crane are rows
  still to come. The burst water main is none: it moves, stands on open streets and is an event with a body, so it has a table of its own, `StreetLoop` (the record fluffy-rabbit).
- **On a street running across, a picture stands in pieces, each at its own feet**, since there it goes away from the camera (`DrawLayer`): each trestle of the barriers, the sign,
  and of the road dug up each cone, the ladder, the bag, the heap, the pieces of the road and the pipes. Whoever walks up to it is over what stands further away and under what stands nearer.
  First the whole row sorted at one point, the wall of the lower house, and its lamps and legs lay on the hood of her stroller where she was stopped by it; the review found it. The pieces are parts of the
  one picture. A trestle's piece reaches from the feet of the one behind it to its own, as the slices of every other long picture do, so where her stroller reaches into
  the row the lamp of the next barrier nearer than she is lies behind it. Cut at the lamps, that lamp would lie on the hood again. The trench itself lies under everybody.
  The sign is one piece whole, with the edge of its plate and the tip of its foot that reach in among the trestles: cut at the trestles' columns, 4 px of it lay under the hood and the rest over it.
- **Every closed street has the new barriers and the sign**, whatever closed it: the row is the closure's and not the kind's. The body is as before,
  24 px deep across each end.
- **A street closed for roadworks is dug up** from wall to wall, with the road that was taken out beside the trench in a few flat pieces. The black heap of the
  first pictures ("also what is the black pile of rubble?", inbox #2763 in spry-hedgehog) is gone.
- **The thought of turning back shows what she is stopped by**: the new barriers across the road with their sign, or, at the shut park, the park's own fence
  with its own sign. It showed one panel for both. At the barriers she thinks "The way is blocked. I'd better turn back.", with an arrow the way she came, on both kinds of street and from both ends;
  between them, where an alley opens, that it does not look right: a closed street is shut for every thought of hers (`ShutStreets`, the record leafy-rabbit).
- **Nothing but its barriers shuts a closed street.** Of a street fully blocked the player had said that "inside fully blocked streets (eg tree) restaurants etc can still spawn
  which is silly" (PLAYTEST-49). The day's events were kept off such a street then (M100), and the seals were not: tables, a van or a dumpster stood behind the barriers, and in the new
  trench. Now no seal stands on a closed street, whatever closed it, and no garbage lies under the barriers or where the road is dug up (`TakenGround`). The seal is still drawn and not put down, so that no other street's changes.
- **The old drawings are out**, in the archive of rejected graphics (`what-shuts-a-whole-street-2026-12-24`), with their code. `barrier_across`
  stays as the shut park's fence.

**The city's days are the same.** 30 cities on all 14 days beside main 5adba71637ac78fd5af885550c14fff47ad2493e (`tests/probes/curly_walrus_whole_streets.gd`): on each of the 420 days the
same streets are closed for the same reasons (780 in all), the same streets are shut (53,518) and as many events placed (61,907). No trench takes ground outside its closed street. 154 of the 185
streets closed for roadworks are dug up; 31 are not, 26 of them running across, for an opening, a tree or a fixture in the way or because the street is a pedestrian one. 1,148 of the seals' 102,494 bodies are gone, all from streets that were closed anyway.

Beside the burst water main as #2792 has it, ten cities on all 14 days: again the same streets closed and shut on each of the 140 days (17,841 shut) and as many events placed (20,576). All 260 closed streets are shut
to her, and no seal, water main or crash stands on one; 23 mains and 22 crashes that stood on closed streets are gone. A flock of pigeons or a protest beside one may reach over its edge, as before.

**The pictures lie on the street's kit** (`street_kit`), which holds the crane and the shut park's fence and is in memory for the whole run. The page grows from 394 by 682 to 896 by 801 pixels, 1.8 MB more in memory. A page of their own was tried: twelve large pictures leave
45 % of it empty, under the least a page has to be filled.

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
- **No crew works at the road dug up.** "road construction can be randomly with and without crew" (inbox #2736 in amber-marten) answered a question about the dug-up sidewalk, half of whose sites have
  two workers. That it holds for the road dug up from wall to wall too is the orchestrating session's wider reading and not the player's word; the entry's item what-shuts-a-whole-street keeps it for a
  later pull request.

## What the player asked of it

- Of a barrier across a street: "the barrier itself also doesn't read as a continuous element. is it using the texture of the other orientation and concatenating that one?" (PLAYTEST-55), "vertical
  barriers look wrong (just sideways textures stacked on top of each other)" (PLAYTEST-64), and "only the barrier doesn't actually reach the full width/height is that intentional?" (PLAYTEST-135).
  **Met:** the row is one picture from wall to wall, and on a street running across it is the model seen from its end.
- "barriers are still placed in odd ways that leave gaps and overlap with other things." (PLAYTEST-22), and "here is an example but it applies to every barrier they're always horizontal even when they should
  be vertical. and they're all placed with an offset that makes them clip into other things -- the only barrier that is consistently correct is the full street closure" (PLAYTEST-19 1). **Met:** no gap at a wall,
  nothing else behind or in the barriers, and a picture of its own for each kind of street. The full street closure stays correct: stopped by it from either side, on both sidewalks and on the road, she
  and her stroller are in front of what stands further away and behind what stands nearer, and nothing of it lies on her that is behind her (`pressed-against-the-barriers.webp` in the evidence folder,
  held by `tests/test_street_filling.gd`).
- "roofs also should be drawn over objects. the barrier looks on top of the roof in those pictures." (PLAYTEST-57). **Met:** the row and the trench go on to the wall of the lower house, and its roof
  covers their last 16 px.
- "the top construction pole is drawn above the barried when it should be behind" (PLAYTEST-124). **Met:** the row is rendered as a whole, so what is further away lies behind, and it stands in pieces, so that it lies behind her too.
- "a definite bug is that inside fully blocked streets (eg tree) restaurants etc can still spawn which is silly" (PLAYTEST-49). **Met for closed streets** here, as said above; the day's events were kept off before.
- "barriers don't take into a account that parks can be entered where normally buildings would be making them ineffective. [...] the same applies to alleys." (PLAYTEST-20). **Met:** the trench asks for every
  opening of the street, and no ground off the closed street is lost by one.
- "a blocked off alley must not have a chalk mark." (PLAYTEST-57). **Kept:** the trench shuts no alley.
- "also cars go through the barriers and checkpoints" (PLAYTEST-55). **Kept:** a closed street is closed to cars as before.
- "it should be clear that that road cannot be taken" (PLAYTEST-01). **Met:** the row, its sign and the road dug up stand across the whole street, and are seen from the junction.
- Of whoever walks into a closed-off section: "instead walk until they are forced to turn around (by the environment)" (PLAYTEST-78). **Met:** a street that an alley opens on is walked as before, up to the trench's edge.
- "road construction can be randomly with and without crew" (inbox #2736 in amber-marten). **Met for the dug-up sidewalk**, which it answered; the wider reading is open, as said above.
- "why the zig zag?" and "Three rows of barricades -- A, straight but put the sign behind the barrier. sign angle is okay" (inbox #2763 in spry-hedgehog). **Met:** one straight row, the sign behind it at the
  angle shown.
- "also what is the black pile of rubble?" (inbox #2763 in spry-hedgehog). **Met:** it is gone.
- "New: the closed road, with your changes -- this can go in but look at the references on how things look like when you dig up the road a little bit" (inbox #2763 in spry-hedgehog). **Done after the photos** in
  `docs/reference/` (`street-dig-pipes-and-cables-01.jpg`, `street-dig-fenced-01.jpg`): the cut edge of the road, pipes, ducts, cables, timber, sand and gravel. The player has seen the closed road in the game since, see the next line.
- 2026-12-25, of "the closed road in the running game", three pictures that asked whether it is plain that nobody gets through, whether it is shut on both sidewalks and whether the stroller stands
  before the barrier and not in it: "lgtm" (inbox #2800 in brisk-alpaca). **Approved.**
- "this is a general rule. use the full sidewalk and include the part under the roof in the measurement" (inbox #2752 in calm-gecko). **Met:** both reach from house wall to house wall.
- "why is it the small cars?" and "why do you keep adding small things?" (inbox #2752 in calm-gecko), "move what we have already in the game so we don't constantly get old versions of things in mockups" (inbox #2706 in
  spry-marten). **Met:** the pictures are the running game's.
- "in the end nothing in the game should be flat -- everything should have a blender model for it" (inbox #2736 in amber-marten), "but yeah don't skimp on models we don't need to worry about complexity of the
  model since it's rendered anyway" (inbox #2277 in sandy-heron). **Met** for the barriers, the sign and the trench.
- Of shadows: "We will want better shadows anyway soon. The ellipse ones don't work well." (inbox #700 in velvet-marten). **Met:** each has the long shadow of its own shape.
