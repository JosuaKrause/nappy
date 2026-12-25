# curly-walrus — What shuts a sidewalk stands in the game, from the houses to the curb · 2026-12-24

Step 1 of the entry's order. The player: "almost all of the stree blockers (market stall, restaurant, dumpster, etc.) that
come up in the tutorial don't read as blocking the sidewalk. we need to properly model them and size them like we did with
the van and construction" (inbox #2736 in amber-marten). Of all five in the running game: "all good. except the food stand
looks low detail now. [...] for now it can go in as is but let's redo later" (inbox #2763 in spry-hedgehog). The models came from two pull
requests of pictures alone, #2749 and #2753, which this one carries and closes. The pictures are in
[the evidence folder](../evidence/curly-walrus-what-shuts-a-sidewalk-in-the-game-2026-12-24/).

**What is built.**

- **One table of what fills a sidewalk**, `SidewalkFilling`: the restaurant's tables, the dumpster, the scaffolding, the
  dug-up sidewalk and the market stall, each with its length along the street and a picture for each of the four sidewalks it
  may stand on. No code asks for one of them by its row.
- **The body is a rectangle as wide as the sidewalk**, whatever the sidewalk's width, by the same mechanism as the parked
  vans' (`BodySpec.filling_a_sidewalk()`, `EventPlan.shut_ground()`). No strip is left at the wall or at the curb.
- **The lower sidewalk is measured whole**, with the strip the building's roof hides (inbox #2752 in calm-gecko).
- **The stall's seller looks to the nearer junction**, and out of an alley whose mouth the stall shuts.
- **The dug-up sidewalk has its two workers at half of the sites**, by the place the site is at ("randomly with and without
  crew", inbox #2736 in amber-marten), on a clock of the site's own (`SiteCrew`).
- **The scaffolding never stands on the lower sidewalk of a street running across** (inbox #2752 in calm-gecko), and leans
  on a house wherever it stands.
- **The noise reaches no further than it did.** The restaurant's and the stall's fields are priced from the middle of the
  thing, as a parked vehicle's is, with the radii they had. Priced from a line as long as the tables they had reached 110 px
  further along a street running across.
- **Each sidewalk of a mouth of the tutorial's route takes its own place** (`SealPlanner._body_in_a_mouth()`), clear of
  pits, fixtures, the junction and the ground a branch of the day's walk takes, and is met in the mouth's half of its street.
  A thing at its real size is half a block long, and a pair put down on one line across the street stood on a tree's pit at 67
  of 1560 mouths (seeds 1 to 60, days 1 and 2). Now every one of the 1560 is shut on both sidewalks and none stands on a pit
  (`tests/probes/curly_walrus_every_mouth.gd`).
- **The old drawings are out**, in the archive of rejected graphics (`what-shuts-a-sidewalk-2026-12-24`), with their code.

**The streets shut in a day are the same.** Seeds 1 to 4 on days 1, 5 and 9, beside main b432a724737dcede7d70ce30e0f9aea03860fce7:
on each of the 12 days as many streets have a seal and as many are shut whole as before
(`tests/probes/curly_walrus_dawn_and_streets.gd`). Which thing shuts which changes, fewer scaffolds and more dumpsters and
vans, and on 4 of the 12 days up to 3 bodies more or fewer stand in the city.

**Where a tree gives way.** With both places looked for apart and every one of the day's things tried, 8 of the 60 cities
still had a mouth with a sidewalk that nothing fits, since a pit lay further in than the thing's end and nearer than its other
one. So on the streets running across that her first two walks mark, a tree is planted only on the first or the last tile a
pit may take, in the city's plan and for every day (`StreetTrees`). That touches a tree in 35 of the 60 cities, 73 trees in
all, most of which stand at the other end of the same street instead.

**Choices the words left open, each open to the player's overturn.**

- **On every second street running across the pair is a dumpster on both sidewalks**, the upper one with its chute below a
  window, so that the chute is seen at all. The alternative is the scaffolding above and the dumpster below on every one.
- **A chute hangs from a window that is there**, on a house of two floors or more, over no way in and behind no fire
  escape, and the dumpster is moved up to 96 px along its street to stand below one. **Where none is near it has no
  chute**; the alternative is no dumpster there. Which windows a front has is asked of the houses as they stand
  (`UpperWindows`), not worked out again from the map. When a bay's middle alone was asked for, 8 of 40 chutes hung from no
  window and 15 came down over the house's door; now none of 31 does either (5 cities, days 1 and 5).
- **The corner beside a junction stays open**: the restaurant's tables and the dug-up sidewalk are refused the tile from
  which they would shut the crossing street's sidewalk too, by the rule the parked vehicles have (`RowGround`). Without it 47
  of them did, in 4 cities on days 1 to 3.
- **The tree rule is wider than the 8 cities need**, so that it holds for every day's branch and not for the cities counted.
- **No rule keeps a thing off a house's door**, and about one in nine stands before one. The pictures the player approved have the restaurant and the dumpster near
  one, a parked van has no such rule either, and the city's plan does not know where a door is.
- **The yellow on the curb stays** until the player is asked again ("let's not remove the tint just yet", inbox #2736 in
  amber-marten).

**Tried and rejected.**

- Looking for the pair further into the side street, both bodies on one line: the sidewalk was then open past the half that
  the route keeps for itself, and a way led off the tutorial's route in 7 cases.
- Keeping trees off the two middle tiles of those streets alone: one mouth of the 1560 stayed open, where a branch takes the
  other end of the street and no house stands behind the sidewalk.
- The market stall in the mouths, which is short enough for any gap: it is the noise she learns to pass wide on day 1, and in
  a mouth it would be heard on the route.

**A case of the tests rebuilt.** A street with the end of a way to a park at either end was asked to have its seal between
the two. On the street the power station's door faces that is impossible at real sizes, since nothing may stand across the
door in its middle either; the case leaves that street out, and the door has a case of its own.

**Numbers that moved.** `docs/COSTS.md`: walking past the market stall is 0.3 to 0.7 points cheaper, since its noise was
priced from a line 8 px long across the sidewalk and now from a point; no other row moved. The route rig's recorded walk of
day 12 on run seed 17 is recorded again: other things stand on the day's streets, and it parts from the old one by 9 px.

**A stall in an alley's mouth begins where the alley does**, and nothing at a closed street's mouth stands in its barrier: at
its real size the stall lay 37 px out on the sidewalk, and a scaffold and a van over the barrier. Whether something
beside the mouth pushes the stall a tile deeper is asked of its rectangle: asked of a circle, a van 12 px clear of it did, and
an open pocket was left before it. It is as wide as the alley there
(64 px) and not as a sidewalk, whose 72 or 80 px reached into the houses.

**The neighbor of the mornings** goes in at the power station's door on 28 of 30 mornings, as on main at bcdb7b3cf, and the
two on which he does not are the same (`tests/probes/golden_pelican_the_neighbors_door.gd`, cities 2 and 17).

**Not built.** The guests, the waiter and the seller stand still: no picture of their steps is rendered. That is an item of
the entry; the stall with more detail is the entry feathery-owl.
