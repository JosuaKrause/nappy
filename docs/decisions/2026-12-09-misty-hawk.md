# misty-hawk — The opening shot drives cars, seats the squirrels and fades into play · 2026-12-10

Built from inbox #2088 in freckled-owl: cars on the pan and none in the home block's picture, squirrels in the park from the shot's first frame, a morning fade into play on the shot's days only.

## What was built

- **Cars: a patch hold, then the whole hold.** `Crowd.hold_new_cars_in(patch)` (the home picture grown by `OpeningShot.CAR_PATCH_MARGIN`, 640 px) parks, every tick, each car that is out of sight and inside the patch; cars elsewhere drive, so the pan has cars. At the hand-over `Crowd.hold_new_cars()` takes the whole city, as the car-free start always did. `CarEntryHold` carries the patch beside the whole-city flag.
- **Squirrels: one pin.** `EventStreaming.keep_live_within(id, area)` streams in and keeps live the first plan of that row inside the area (the tutorial park's calm ground); `let_go_of_within` releases it at the hand-over. Nothing else about the group changes.
- **Fade: `OpeningVeil`.** A warm veil (colour 1.0, 0.9, 0.7) on a layer-0 canvas layer rises to `PEAK` 0.4 over `RISE_SECONDS` 0.8 up to the hand-over, then falls to nothing over the door's closing time. The first play frame is below the peak (about 0.945 of it). A skip frees it on the `finished` signal with no tint.

## Measured

- Cars, 8 seeds (4242, 166299, 1, 2, 3, 7, 11, 1717) at margins 0, 320 and 640: no car-tick in the home picture from when it comes into view to the hand-over, no car appearing or vanishing in view. Cars in view on the pan: mean 0 to 0.3, at most 2, because the title's density is kept. The old whole hold on frame 1 leaves 27 car-frames in the home picture on seed 4242 (cars in view at the park drive home with the camera), so the patch is better than the whole hold. This is measured, not proven: no finite margin bounds a car that enters from far away (about 2180 px would be needed). The fallback is the whole-pan hold.
- The events manager steps while the tree is paused: during the shot the city and manager inherit always-process from Main until `_engage_the_day`, so a squirrel's age ran 0.00 to 6.57 s over the shot's 198 ticks. The group is streamed out one tick after the hand-over.
- Squirrels are present from the first frame on 8 of 13 seeds tried (4242, 166299, 1, 2, 11, 1717, 5, 10) and absent on 5 (3, 7, 6, 8, 9): the tutorial park is 8x8 tiles, the placement inset of 3 leaves a 2x2 interior, and it often holds no open park grass.

## Picks left open to overturn

- A smaller inset for the squirrels in a small park (moves placement probes); asked on the board.
- The squirrels and the park's silent people were not reconciled on the same ground; placement was not changed or checked for overlap.
- The patch margin of 640 px, and the whole-pan hold as the alternative.
- "When the game begins" read as the shot's first frame, not the hand-over.
- The morning veil chosen over a cross-fade; peak 0.4, rise 0.8 s, the warm colour; no sound; the veil's layer-0 stacking under the HUD at layer 1.

## Rejected

A hand-placed car count or route, a hold that starts at the hand-over, and a streaming focus on the park for the squirrels.
