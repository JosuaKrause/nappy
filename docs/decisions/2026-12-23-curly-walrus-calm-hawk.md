# curly-walrus — A truck crane lifts a water tank in the closed street, and the tank swings · 2026-12-25

Of step 4 of the entry's order, what shuts a whole street. The crane that shuts a street is rendered from a model: a red truck
crane on its four feet lifts a new water tank up the front of the house above, and the tank swings on its hook. The pictures, the
models and what each part is for are in
[the evidence folder](../evidence/curly-walrus-the-crash-the-fence-and-the-crane-2026-12-24/). The works fence modelled beside it
is not in the game; its item holds the design for it.

## What is built

- **A row of the table of what fills a whole street** (`StreetFilling.crane()`, the page `crane`), stood by
  `City._stand_the_crane()` between the barriers of its street. It has no body: the barriers shut the street, and no way opens
  on it between them.
- **What hangs from the hook is a loop of its own** (`CraneLoad`, 84 pictures of the tank and 84 of its shadow, by number, the
  pages `crane_load` and `crane_load_shadow`), drawn by `CraneLoadSprite`, which turns its pictures only while the scenery holds
  it and it is in view. One round is one swing of a pendulum on a rope that long, 4.2 seconds, 2 degrees to either side. The
  crane is one still picture.
- **It takes only a street with room for all of it** (`RoadClosure.takes_a_crane()`): it runs across, it is no pedestrian
  street, no alley, archway or open ground opens on it between its barriers, no tree and no fixture's foot is in its ground, and
  the arm has houses under it. Asked before the crane is offered the street; nothing gives way afterwards.
- **Its family is `crane` of `tools/render-models.sh`**: the scripts make what is installed.
- **The tower crane's two drawings and its piece of `ClosureMarker` are out**, the drawings in the archive of rejected graphics
  (`the-tower-crane-2026-12-25`).

## The pick it replaces

The record `2026-10-03-cozy-raven-tawny-chipmunk` built the crane tall enough to show from the next street north, a pick the
player did not ask for ("It is seen from the next street up"), with the tower sorted over the roofs. **The truck crane is lower
and is not seen from there**: its head is 253 pixels above the middle of the street where the tower's top was 328, so that the
whole arm is in view from the barrier on the upper sidewalk. **From the lower sidewalk the tank and the upper arm are out of the
picture**, so the swing the player asked for is seen from the upper sidewalk alone; from the lower one the truck and the foot of
the arm are seen. That is the builder's pick, open to the player's overturn. The review item `2026-10-03-cozy-raven-curly-osprey`
asks what a run can answer of it.

## Open to the player's overturn

- **No crane on a pedestrian street**, where the planner could give one before: a truck crane does not drive onto a precinct's
  paving (the orchestrating session's pick).
- **A truck crane takes fewer streets**, so it is offered more often: `CRANE_OFFER` is 0.8 where it was 0.6. In the 30 cities of
  `tests/probes/curly_walrus_streets_for_the_crane.gd`, over days 1 to 4, 1,515 streets can take one and 19 cranes stand, where
  the tower crane made 20; 12 of the 30 cities have one on a day of act I.
- **No crew, no man who signals and no turning beacon**: not asked for.

## What it costs in memory

The crane's three pages are 2.1 MB on the graphics card: 0.8 for the crane and its shadow, 0.7 for the tank's loop and 0.7 for
its shadow's, one byte a pixel in the loops. The tower crane's two drawings were 0.3 MB of the street's page, held on every
day. **A day without a crane pays none of the three**: they are not in `main.RESIDENT_GROUPS`. Which day has a crane is known
only once its streets are shut, so `main._start()` builds a day with a loading window open, and the crane's sprites read their
pages there and give them back when the last crane goes. A crane on two days running keeps its pages: the new day's sprites
take them before the old day's let go. `test_atlas_boot.gd` holds that a day is built in a loading window, at the boot and at a
day's continue.

## Tried and set aside

- **The three pages held for the whole run**: the plain way, and 2.1 MB on every day of every run for a thing most days do not
  draw.
- **A first loop with 4 degrees to either side and a slack line to the sidewalk**: the player found the movement like a strong
  wind and the line a distraction.

## What the player said of it

- "red construction crane blocking the whole street" (inbox #450 in minty-hedgehog): met. The truck crane is red, and it and what
  lies ready fill the street from wall to wall between the barriers (`truck-crane-in-the-running-game-right-upper.webp`).
- "the top construction pole is drawn above the barried when it should be behind" (PLAYTEST-124 21): met. The barriers are sorted
  piece by piece before her and the crane stands behind them; no part of them lies over her where she is stopped
  (`truck-crane-in-the-running-game-left-lower.webp`).
- "also static things like trees and main water breaks will count as seen but never influenced?" (inbox #577 in feathery-lynx):
  met. The crane makes no noise.
- "looks good" (inbox #2800 in brisk-alpaca), of the model: the model is in the game as it was shown.
- "Have the water tower swing a bit or something like that" (inbox #2800 in brisk-alpaca): met. The water tank on the hook swings
  (`truck-crane-in-the-running-game-its-tank-swings.webp`). It is seen from the upper sidewalk; from the lower one the tank and
  the upper arm are out of the picture.
- "this can go in." (inbox #2824 in bouncy-bunny), of the first clip of the swinging tank: it is in.
- "but we could also make the movement even more subtle and remove the rope to the ground." · "rope actually makes logical sense
  but here it is a bit of a distraction and has a bend in the middle." · "the movement feels like strong wind right now." · "but
  both points are not a high priority" · "only do them if it's quick to do" (inbox #2824 in bouncy-bunny): both done. The tank
  swings half as far and half as fast, and no line hangs to the sidewalk.
- "New: the crane swings its water tank -- looks good" (inbox #2824 in bouncy-bunny): the swing in the game is the one approved.
