# Cars come in from the second crossing on, the delivery van's

**What the player gets:** on day 1 the first crossing, at the moving van, has no cars, and the second, at the delivery van, has them.

**The player's words:** "crossing the road should first be when the cars are still not there. then one crossing the road with cars." · "cars only spawn on the second crossing tutorial or if she leaves the tutorial route" (inbox #1253 in gentle-owl).

**And of the dog walker**, who comes on the street before the delivery van's: "I think this is fine since there are no cars at that point and the crosswalk is then just a later lesson. so how it is now is great" (inbox #2743 in amber-marten). Cars let in early enough to be at the delivery van's crossing may be about on his street, so these words are read with the change.

**Read as** (the orchestrating session's reading, open to the player's overturn): day 1's two shut sidewalks are its first and second crossing lessons, the moving van's and the delivery van's, so their words are followed and the cars come in from the delivery van's crossing on.

**Not built.** The cars are held until she stands on the far sidewalk past the crosswalk before the delivery van (`CarFreeStart`, `TutorialRoute.ground_past_the_crossing_with_no_cars()`), so neither van's crossing has a car, and the first crossing with cars is the one at the far end of the delivery van's street. Held cars come back one after another over `Crowd.LET_IN_OVER` (6 s), and one that is let in takes seconds to reach a crosswalk, which is what their release after that crossing is for (the record grassy-beaver-woolly-goose).

**What holds** (the orchestrating session's conditions):

- No car is about at the first crossing.
- Whoever has never met a car sees one come before she has to cross.
- No car pops up in view.
- Days and routes are as winnable as without the change.
- The delivery van's thought and the crossing after it still each teach something of their own, or it is said which does not.

**It changes** what `docs/EVENTS.md`, "The lessons on the tutorial route", and `docs/MECHANICS.md`, "The car-free start", say of when the cars come in.
