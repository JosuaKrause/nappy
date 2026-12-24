# The old swing frame leaves the texts, and a playground is laid out once

**What is left behind by the playground** (pull request #2755), true once it is in the game: texts that still speak of a "swing frame" in `src/city/city_decals.gd`, in `_playground()` of `src/events/data/event_catalogue.gd`, in the `squirrels` row of `docs/EVENTS.md`, and a comment in `tests/test_atlas_decoration.gd` that promises a check which is gone.

**And** `CityMap.swing_position()` lays out a second `Playground` from the tiles, where the park's layout holds one already; both give the same place.
