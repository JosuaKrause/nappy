# misty-hawk — The opening shot drives cars, seats the squirrels and fades into play · 2026-12-10

Built from inbox #2088 in freckled-owl: cars on the pan and none in the home block's picture, squirrels in the park from the shot's first frame, a morning fade into play on the shot's days only.

## What was built

- **Cars: seated, kept coming, and a shrinking patch.** The camera pans at about 450 px/s and cars drive 130 to 185, so a car is in view for under a second and the title's density (a static 640 px patch held from frame 1) left a mean of 0 to 0.3 cars in view. `Crowd.seat_cars_for_the_shot()` seats `OpeningShot.PAN_CARS` (24) on the box's streets before the first frame, each rolled until `OpeningShot.suits_a_car()` takes it (straight-line prediction: in view at its own second across 5 s, never driving at the picture in the time left, not parked by the patch before the view reaches it); each tick `_reseat_the_shot_cars()` lets go of one seated car nobody will see within 2 s and seats a fresh one 80 px outside the view that will be in view within 0.6 to 2 s, rolled round where the view will be (`CameraFocus`'s `camera_point_in()`), refusing a spot within three car gaps of another car in its lane (otherwise the next resolve shoves the neighbour, a visible jump). The patch is `picture.grow(185 * seconds_left + 64)`, emitted each tick as `car_patch_changed`, so it shrinks to the picture as the hand-over nears. `_park()` frees a seated car instead of keeping it parked. `Crowd.park_cars_in()` parks every car standing in her first picture at the hand-over, so a skip leaves none at her door. At the hand-over `Crowd.hold_new_cars()` takes the whole city, as the car-free start always did.
- **Squirrels: one pin.** `EventStreaming.keep_live_within(id, area)` streams in and keeps live the first plan of that row inside the area (the tutorial park's calm ground); `let_go_of_within` releases it at the hand-over. Nothing else about the group changes. The tutorial park always seats its group: `DawnAmbient` falls back from inset 3 to 2 (`SQUIRRELS_LEAST_INSET_TILES`, 80 px from the edge, the least that keeps the group's 64 px disc inside the calm ground, so "refuses nothing" holds), for every small park, not only the tutorial one. The park's people yield to the group: `EventManager.ambient_ground()` (the group's spread 36 px plus 16 px) goes to `City.people_the_parks()` as ground to keep clear, since the animals' place is the day's and theirs the city's.
- **Fade: `OpeningVeil`.** A warm veil (colour 1.0, 0.9, 0.7) on a layer-0 canvas layer rises to `PEAK` 0.4 over `RISE_SECONDS` 0.8 up to the hand-over, then falls to nothing over the door's closing time. The first play frame is below the peak (about 0.945 of it). A skip frees it on the `finished` signal with no tint.

## Measured

- Cars, 52 seeds (4242, 166299, 1717 and 1 to 50 but 4), one headless boot each, every physics tick of the shot read: no car-tick in the home picture from when it comes into view to the hand-over (0 of 52 seeds), no car appearing or vanishing in view (a new car in view, or a jump over 60 px), the share of ticks after the 1 s rest with at least one car in view: median 0.78, 10th percentile 0.69, minimum 0.60, maximum 0.84; mean cars in view 1.2 to 2.8 per seed (about 2.0 on average), at most 7 at once. The ceiling is near 0.8: the last 1.2 s the view is on the picture, where no car may be. The old patch gave a mean of 0 to 0.3. Runs are not deterministic (they depend on frame timing), so the numbers move by a few hundredths between runs; an earlier tuning without the in-lane room check popped cars on 5 of 14 seeds, and one run without the "road leads to the picture" check put two car-ticks in the home picture on 2 of 30 seeds.
- Cost: reseating a car costs up to 30 placements a tick, one car a tick (mean about 1.5 ms, 99th percentile 7 ms in a headless boot); the initial seating before the first frame costs about 0.17 s at the title's pause.
- The events manager steps while the tree is paused: during the shot the city and manager inherit always-process from Main until `_engage_the_day`, so a squirrel's age ran 0.00 to 6.57 s over the shot's 198 ticks. The group is streamed out one tick after the hand-over.
- Squirrels: over seeds 1 to 120 (240 tutorial parks) every tutorial park is 8x8 tiles; the lawn at inset 3 is empty in 104 of the 240, and inset 2 has open grass in every one of them (7 tiles at least). `tests/test_tutorial_park_squirrels.gd` asserts exactly one group, on park grass, inside the least inset, on 60 cities; with the fallback off it fails on 25 of 60.

## Picks left open to overturn

- The inset fallback reaches every small park, not only the tutorial one, because inset 2 is exactly where the "refuses nothing" guarantee ends; the other choice (tutorial park only) was not taken.
- The people yield to the squirrels, not the other way round.
- The seated cars' count (24), seating span (5 s), reseat rate (one a tick) and the straight-line prediction; the share of ticks with a car in view is about 0.78 and not higher by construction.
- "When the game begins" read as the shot's first frame, not the hand-over.
- The morning veil chosen over a cross-fade; peak 0.4, rise 0.8 s, the warm colour; no sound; the veil's layer-0 stacking under the HUD at layer 1.

## Rejected

A hand-placed car count or route, a hold that starts at the hand-over, and a streaming focus on the park for the squirrels.
