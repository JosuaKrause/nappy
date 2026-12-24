# The two crashed cars behind the barriers of a closed street

**Part of step 4 of the order, what shuts a whole street.**

**What the player gets:** on a street closed by an accident (the closure `CRASH`, from day 1), the two crashed cars behind the barriers are the modelled cars of the crash that shuts a street from day 2 on, at their real size, in place of the drawings at half that size (`art/closures/crashed_car.svg` and `crashed_car_vertical.svg`). The models and the scripts that render them are in `docs/evidence/sunny-trout-the-crash-in-the-game-2026-12-24/`.

**It is built right after pull request #2797, which puts that crash into the game, and #2793, which puts the closed road's barriers and trench into it, are both in `main`.**

**What is measured:**
- **The page.** The drawings are on the closures' page (`street_kit`). The crash's models are on a page of their own (`car_crash`, 517 by 584 px, 1.2 MB in memory). Which page holds the cars behind the barriers, and what it then takes in memory, is measured and said in the pull request.
- **The closure's body, unchanged.** The barriers at the street's mouths are what stops her; the cars behind them have no body and make no noise.

**Proposed, not asked for:** that the cars lie along the street, that what the drawings show round them (the steam, the glass, the bumper and the hubcap) comes with them from the crash's models, and that nobody stands beside them, as now.

**The groups of the entry's `README.md` that hold:** every model, every vehicle and what shuts a whole street.

## What the player said of it

What stands behind each sentence is the filer's reading. Those of September and of 14 December were said of the crash that shuts a street from day 2 on, and are read as holding for these two cars.

- 2026-09-09: "a vertical car crash is incorrect" (PLAYTEST-50 5). Open: both drawings point across their street; the modelled cars lie along it.
- 2026-09-09: "The shadow of the car accident shouldn't be across everything" (the record `docs/decisions/2026-09-09-svg-artwork-and-upcoming-milestone-assets.md`). Each car casts its own shadow.
- 2026-09-24: "splashing water (from the main break) or puffs of smoke (from the car crash) or steam (from the escape) should have (at least) a two frame animation to convey what they are better" (PLAYTEST-128 12). Open: the steam of these drawings stands still.
- 2026-09-26: "the same for things like the water fountain in the broken pipe texture or the smoke cloud from the car accident. separate the animated parts out and only animate the small bits not the entire texture" (sunny-lynx). Open: here too the steam is to move, drawn alone.
- 2026-12-14: "broken cars look good" (inbox #2333 in pebbly-otter). Said of the models: approved, not asked again.
- 2026-12-23: "move what we have already in the game so we don't constantly get old versions of things in mockups" (inbox #2706 in spry-marten). Open: the models are there and these two are still drawings.
- 2026-12-23: "in the end nothing in the game should be flat -- everything should have a blender model for it" (inbox #2736 in amber-marten). Open: these two are flat.
- 2026-12-23, of the pictures shown to them: "why is it the small cars?" · "why do you keep adding small things?" (inbox #2752 in calm-gecko). Open: these two are at half size.
