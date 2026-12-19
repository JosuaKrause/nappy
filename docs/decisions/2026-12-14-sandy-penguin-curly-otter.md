# sandy-penguin — One object owns a front's grid of bays and floors · 2026-12-19

Pull request L of the signed plan for the city at people's scale (`docs/todo/2026-12-14-sandy-penguin/plan.md`). Nothing she sees changes. A house front is cut into bays, side by side, and floors, one over the other; a bay and a floor are one tile each, and at people's scale they become two. Every reader counted tiles where it meant a bay or a floor, so that step could not be taken in one place.

**Built** (#2405). `FrontGrid` holds the size of a bay and of a floor and answers which bay a place is in and where a bay or a floor lies. The city holds one and hands it to each building; the facade, the places of posters, the burning building, the neighbor's boarded window and the crane over a street ask it. Roofs, roof shadows and what burns along a street count tiles of the ground and stay as they were.

**Nothing changed, and how that was seen.** Stills of 13 scenes with fronts in them are the same file before and after: the burning building, the posters, the burnt shell, the neighbor's window and the three streets of the trailers among them. `takes_a_crane()` gives the same answer for every street of the generated cities asked. The suites of the grid, its readers and the crane run on a grid of one tile and one of two.

**Choices of the builder, open to overturn.** A count of bays or floors that does not come out even is rounded up. A building nobody hands a grid uses one of its own with the game's sizes. How wide a shop is, two bays, is the grid's.

**What the step that changes the sizes meets** is the last section of the plan.
