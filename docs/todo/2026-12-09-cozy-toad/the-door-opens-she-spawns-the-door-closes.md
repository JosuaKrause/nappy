# The door opens, she spawns, the door closes

**What the player gets.** At the opening's end the home door opens, she spawns, and the door closes again (inbox #2081 in dappled-otter: "since we do have an animation in the beginning now the door should open, then the player should spawn, and the door should close again").

**What exists.** `City.HomeDoor` is a one-picture `Sprite2D` on the y-sorted layer (`src/city/city.gd`: `DOOR_TEXTURE`, `SEALED_DOOR_TEXTURE`, `_spawn_home()`; both pictures share one 26×34 canvas and a feet anchor, so a swap needs no new offset); `CityFronts` swaps it live for the sealed picture on day 10. She is hidden until `Main._engage_the_day()` calls `Stroller.step_back_in()` and stands at the doorstep.

**What to build.**
1. An open-door picture, `buildings/home_door_open`, on the same canvas and feet anchor, an SVG drawn under the svg-art skill and installed in the atlas as the other home door pictures are; the builder brings a first preview early (the player judges a picture by eye) and files the review item's text for the orchestrator.
2. The sequence, played where the shot plays (day 1's first attempt and a resumed day 1): when the shot's camera arrives at the door the door's picture changes to the open one, she becomes visible at the doorstep (`step_back_in()`, the day engages) and the door's picture goes back to the closed one a moment later. The lengths are constants on one class.
3. Pick, open to the player's overturn: control and the day's clock begin at her spawn, and the door closes behind her in the first moments of her walk, so the sequence delays no play; the alternative, control after the door has closed, waits a beat. A skipped shot (a tap) still plays the sequence at the hand-back, short, since she has to appear from somewhere; a retry, a checkpoint and a resumed later day, which open on no shot, leave the door as it is and she starts as today. No sound is built: the player named none.

**Test.** The door's picture is the open one while she is hidden and the shot's last frame holds, she is visible with the door open at the moment the day engages, and the door's picture is the closed one after the sequence's length; a skip, and a day that opens on no shot, never leave the door open. A day-10 sealed door is not touched (the sequence runs on day 1 only).
