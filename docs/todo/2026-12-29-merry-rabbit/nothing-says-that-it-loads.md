# Nothing says that it loads

**What the player gets:** a start in which the street comes in by itself and the title's words and buttons appear once all is ready, with no loading line; and a day 1 whose view stays on the park until the rest is there.

**The words it rests on** (inbox #3107 in breezy-llama):

- "we don't need to show the loading progress unless for debug"
- "do we need to show loading? just don't show any UI before the title screen is fully loaded and when the game starts just keep the camera on the park extending the post-fade timeout until everything needed is loaded"
- "no, only the UI doesn't show up until everything is ready. the rest can pop in as it loads"

**What there is:** the line and its count are `loading()` in `game/crates/rows/src/texts.rs`, said by `game/crates/the-game/src/page.rs` as the page starts and before a day. The first sheets are asked for before the city is made (`FIRST_SHEETS` there).

**Read as** (the assistant's, not the player's words):

- What stands behind the title is drawn as its pictures come in. That narrows "load everything that can show up at that day" (inbox #3062 in amber-hedgehog) for the title alone: a day she walks still has all of it before she walks.
- With `?debug=1` the count stays.
- The sentence that a picture did not load, after 20 s in which nothing arrives, stays, since it is no progress.

**Our pick, open to the player's overturn:** a later day has no view of the park, so the dark between the screen before it and the day lasts until all is there.

**Done when** no word of loading is seen without `?debug=1`, on the title or before a day; no part of the title's UI is there before all the title needs is; and on day 1 the view leaves the park only when all is there. A test holds each. On a slow line the start is looked at by eye.
