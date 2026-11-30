# plaid-osprey — The thought bubble holds one offset from her, and the shake no longer shows · 2026-11-30 · not from an entry

Inbox #1861 in woolly-stork: the player first reported the thought bubble not moving fully in sync with her, with fast vibrations, and later said the shake seems fixed. The bubble's placement was measured and left as it is; one guard test is kept.

**What was measured** (main, windowed, day 1, seed 4242, a walk east, a 3 s burst with the bubble up):

- The bubble is a child of her (`HintWatch.use_player()`) with no position, rotation, scale or interpolation mode of its own, so it is drawn with her interpolated transform. Its offset to the pram, a part of her rig that does not change with her pose, stayed within a quarter of a pixel frame to frame once she had accelerated.
- What does move against the bubble is her own gait art: the mother's coat shifts up to 1.7 world px sideways and 1.2 up and down between the three gait frames. That is the baked stride and bob of her sprite, not a placement error.
- The whole rig, bubble included, swung 2 to 4 screen px between consecutive frames in a run at about 24 drawn frames per second under load. With the scene camera's `position_smoothing_enabled` off the swing was about 2.1 px against 3.4 px, and one run of the same config was steady, so it depends on frame pacing. The shake was not reproduced in 17 windowed runs.
- Texture filtering is not it: the bubble is filtered linearly and her sprites nearest, and switching the bubble to nearest left the offset no steadier.

**What was decided:** nothing in the bubble's placement changed. The likely cause is uneven frame pacing and the likely cure the lag fixes that merged after the report (#1858, #1864, #1865, #1866); the player's word that the shake seems fixed now (woolly-stork #1861) settles it, so the bubble is not placed by the drawn gait frame and the camera's smoothing is left as it is.

**Kept:** the case in `tests/test_hint_watch.gd` that moves her tick by tick and checks the bubble's global position minus hers is zero each tick, that it carries no local transform and that its physics interpolation mode inherits hers. It fails the day someone gives the bubble a position or an interpolation of its own, the one placement change that would make the bubble itself vibrate against her.

**Rejected, and worth discussing again only if the shake returns on a run with an even frame rate:** switching the camera's position smoothing off (it changes how the camera trails her at starts and stops, and `focus_camera_on()`, `camera_screen_center()` and the dev follow camera are written around it), and placing the bubble by the drawn gait frame so it bobs with her head (it would make the bubble move against the pram and the ground).
