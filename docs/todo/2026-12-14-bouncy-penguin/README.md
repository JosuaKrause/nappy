priority: next
after: 2026-12-14-sandy-penguin
after: 2026-12-25-sandy-bunny

# bouncy-penguin — The controls lower on the screen · filed 2026-12-14

**The player's words** (the playtest file is `docs/playtests/2026-12-14-woolly-elk.md`). Direct quote: "is it possible to move the controls down a bit?" · "the controls of the game with the camera change now are on top of the other sidewalk which is probably fine but how would it work when the player walks on the lower sidewalk?" (inbox #2349 in woolly-elk).

**Read as:**
- "The controls" are the touch joystick's two rings (**cues**), which stand on the screen at two fixed points. The player asks whether they can stand lower.
- The second question is a requirement and a worry: with the camera as it now is, the rings stand over the sidewalk on the other side of the street from her, "which is probably fine", and the player wants to know how it works when she walks on the lower sidewalk of a street running across the screen, where the rings could stand over her and what she must see.
(The assistant's reading, not the player's words.)

**Context.** Today the two rings stand at `FOCUS_LEFT` (240, 480) and `FOCUS_RIGHT` (1040, 480) in `src/ui/touch_controls.gd`, in the 1280 by 720 design box: 120 px below the screen's middle, set by the player's words of 2026-09-07 about moving the focal points a third of the way toward the sides and toward the bottom, cited in that file's comment. The orchestrator offered 200 px below the middle; the player has not answered, and it is an open point. The entry waits on sandy-penguin because the city's scale changes what is under the rings. The entry leafy-moose, the camera, builds the requirement that she and what she must see never stand under the rings, and the entry quiet-beaver checks it on the lower sidewalk once both are in the game. **The lower rings are what makes that possible**: with the rings where they are no camera keeps her lower sidewalk above the thumbs and the far sidewalk clear of the meter bars, and with the rings 200 px below the middle the camera as it is does (section 3.9 of `docs/todo/2026-12-14-sandy-penguin/plan.md`). So this entry goes before that camera is judged.

**Items.**
1. [move-the-rings-down.md](move-the-rings-down.md).

**The band `next`** is the filer's proposal (none was named), after the city's scale.

**Proposed, not asked for:** the 200 px below the middle, open to the player's overturn; and that the rule for the lower sidewalk is the camera's (leafy-moose), not the rings': the rings do not move with her. The plainer alternative is to move the rings by the 80 px and leave the camera as it is.
