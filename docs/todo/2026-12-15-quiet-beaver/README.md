priority: next
after: 2026-12-14-sandy-penguin

# quiet-beaver — Her sidewalk never lies under the thumbs · filed 2026-12-15

**The player's words** (the playtest file is `docs/playtests/2026-12-15-spotted-lark.md`). Direct quote: "my question is still what happens if the player is on the lower sidewalk. their thumbs are surely gonna block most of the important screen" (inbox #2367 in spotted-lark). Before it: "the controls of the game with the camera change now are on top of the other sidewalk which is probably fine but how would it work when the player walks on the lower sidewalk?" (inbox #2349 in woolly-elk).

**Read as:** on the lower sidewalk of a street running across the screen, her own sidewalk, ahead of her and behind her, the road and the far sidewalk are not covered by the two rings of the touch controls or the thumbs on them. (The assistant's reading, not the player's words.)

**Context.** The joystick's two rings stand 60 world px below the screen's middle and 200 to each side, 24 in radius (`FOCUS_LEFT` and `FOCUS_RIGHT` in `src/ui/touch_controls.gd`), so they begin 36 px below the middle. With sidewalks of two tiles and the camera on her, as it is today, the street she walks along on its lower sidewalk reaches from 160 px above the middle to 32 below: all of it is in view and above the rings, and the thumbs lie on the roofs of the block below. A camera that moves to the street's middle breaks this: her sidewalk then lies 32 to 96 px below the middle, under the rings. The entry leafy-moose, the camera that keeps in view what matters, has the player's words "like moving it towards the middle etc" (inbox #2336 in amber-lemur), so its design has to leave the street's lower edge above the rings when she walks along a street running across. The entry bouncy-penguin moves the rings lower, which gives that camera more room.

**Items.**
1. [the-streets-lower-edge-stays-above-the-controls.md](the-streets-lower-edge-stays-above-the-controls.md).

**The band `next`, after sandy-penguin,** is the filer's proposal: the rule is kept by today's camera, and it is the camera's new design and the controls' new place, both after the city's scale, that can break it.

**Proposed, not asked for:** that the rule is the camera's to keep and the rings do not move with her; and that on the upper sidewalk the rings may lie over the far sidewalk, which the player called "probably fine" (inbox #2349 in woolly-elk).
