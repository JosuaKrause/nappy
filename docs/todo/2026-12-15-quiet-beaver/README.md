priority: next
after: 2026-12-14-bouncy-penguin
after: 2026-12-25-sandy-bunny

# quiet-beaver — Her sidewalk never lies under the thumbs · filed 2026-12-15

**The player's words** (the playtest file is `docs/playtests/2026-12-15-spotted-lark.md`). Direct quote: "my question is still what happens if the player is on the lower sidewalk. their thumbs are surely gonna block most of the important screen" (inbox #2367 in spotted-lark). Before it: "the controls of the game with the camera change now are on top of the other sidewalk which is probably fine but how would it work when the player walks on the lower sidewalk?" (inbox #2349 in woolly-elk).

**Read as:** on the lower sidewalk of a street running across the screen, her own sidewalk, ahead of her and behind her, the road and the far sidewalk are not covered by the two rings of the touch controls or the thumbs on them. (The assistant's reading, not the player's words.)

**Context.** All sizes here are world px, of which the screen shows 640 by 360; the design box of the controls is 1280 by 720, so two of its px are one world px. The joystick's two rings (`FOCUS_LEFT` (240, 480) and `FOCUS_RIGHT` (1040, 480) in `src/ui/touch_controls.gd`, in design px) stand 60 below the screen's middle and 200 to each side, 24 in radius, so they begin 36 below the middle. The entry bouncy-penguin moves them down, to 100 below the middle by its pick, and these numbers then change with them. With sidewalks of two tiles and the camera on her, as it is today, the street's lower edge is 14 to 50 px under the screen's middle, by where across her sidewalk she walks. On the middle line (32) the whole sidewalk is above the rings and a thumb's tip, about 12 px over its ring, covers about 8 of its 64 px. By the curb about 14 px lie beside the rings and 26 under the thumbs; by the houses none. So today's camera keeps the rule only in part. The lower rings of bouncy-penguin (tops 76 px under the middle, thumbs about 64) keep it everywhere on the sidewalk with the camera on her. A camera that moves to the street's middle breaks this: her sidewalk then lies 32 to 96 px below the middle, under the rings. The entry leafy-moose, the camera that keeps in view what matters, has the player's words "like moving it towards the middle etc" (inbox #2336 in amber-lemur), and its reading says that she and what she must see never stand under the rings: that camera is what keeps this rule, with the rings where bouncy-penguin puts them, and both entries point here. The rule with its bounds is section 3.9 of `docs/todo/2026-12-14-sandy-penguin/plan.md`. This entry is the check that it holds once both are in the game.

**Items.**
1. [the-streets-lower-edge-stays-above-the-controls.md](the-streets-lower-edge-stays-above-the-controls.md).

**The band `next`, after bouncy-penguin,** is the filer's proposal, and it starts only once leafy-moose is in the game too (an `after:` line names one entry): today's camera keeps the rule in part, the controls' new place mends it, and the camera's new design must not undo it.

**Proposed, not asked for:** that the rule is the camera's to keep and the rings do not move with her; and that on the upper sidewalk the rings may lie over the far sidewalk, which the player called "probably fine" (inbox #2349 in woolly-elk).
