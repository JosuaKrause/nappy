# feathery-egret — She walks out of her door into a still picture, and the HUD comes after · 2026-12-23

The player, of day 1: "there is a freeze / jump after the camera stops in the beginning and the player starts. it's really jarring and it's worse because it also coincides with the player showing up and the UI showing up", "and the camera moving a lot from it" (inbox #2742 in amber-marten). Offered her standing there before play begins: "no getting out of the home is the point. what are you trying to solve with having the player there already?"

**What the freeze was.** One frame of 154 to 176 ms on the machine it was measured on, in every start. The hand-over's own work (cars let go, scenery, save) was 8 ms of it. About 100 ms were the first draws of the HUD's and the developer readout's text, whose glyphs no draw had asked for before, and 37 ms the renderer taking them up. The frames after it caught up several ticks each, so the picture leapt by up to 24 px. A second long frame (60 to 100 ms, waiting in the renderer) came 1.1 to 1.9 s after the text was first rendered; it has not come in play on day 1 since the text is rendered behind the title. That it follows the text is read from its timing, not proven.

**What the camera's running was.** The view was centred below her door, followed her 66 px down with a look-ahead down on top, came back up as she turned, and went on with the look-ahead sideways: 113 px of way before she took a step of her own. The further reach up the screen (pull request #2727) has no part in it: before it, the way and the frames were the same.

| five starts each, seed 2, rest of the shot to her first own step | before | now |
|---|---|---|
| longest frame, ms | 154, 166, 174, 176, 158 | 45, 37, 50, 39, 43 |
| the camera's way, px | 113 | 0 |
| its largest leap between two frames, px | 19 to 24 | 0 |

**Built.**
- `DoorStepOut` brings her out of the house: she waits behind the wall, walks through the open doorway, which alone shows her (`assets/shaders/doorway.gdshader`), down to where play begins, and is given back there. `DoorOpening` runs it on every day.
- Her view rests on the spot play begins on, from before the door opens until her own first step. Day 1's shot therefore ends 66 px further down, her door in the upper half of the picture.
- A step the game leads her brings no look-ahead.
- `SoftArrival` holds the HUD, the pause button and the readout at a hundredth of their strength from the title on, drawn and rendered, and brings them in after play has begun.
- The way back to the route is swept while she waits inside (13 ms of play's first tick before).

**The door shuts when nothing of her is drawn over it** (inbox #2752, of the clip: "in the clip where she walks out the door the door closes too early"). Shut in the picture after her feet passed the wall's foot, it appeared behind her upright body as if she had come through it. It now waits for the first picture in which neither her picture nor the pram's covers any of the doorway, asked of her pictures' own extents in the atlas and of the door, and shuts 0.1 s after that, so that the open doorway is seen empty behind her for a moment and the shutting reads as behind her (the player, of the same clip looked at again: "door still closes too early"). Shutting on the first clear picture itself shows no picture of the empty open doorway. Where play begins on the sidewalk that is during the walk; from day 3 on she comes to rest 16 px below the sill, still drawn over the doorway, so the door stands open into play and shuts as she steps off it (the orchestrator's pick). Rejected for those days: moving the spot play begins on 28 px further down (control a third of a second later, and the spot the day is planned from moves), and shutting it as she comes to rest (the same fault, on most days of a run). Nothing reads the door's state, and every dawn puts it shut.

**A finger held from the door walks her as control begins** (a finding of the review: the controls refuse a press on a paused tree, which the door's time is, about two and a half seconds on day 2). Only presses that began during that time and are still down are taken, and not the one that cut the shot short into play.

**One tap is one press.** A phone sends an emulated mouse click beside every touch, so a tap on the way back cut to her door and started play at once, skipping her walk out. The shot takes no click of the emulated device, and of a mouse's buttons the left one alone.

**Picks open to the player's overturn.**
- The shot rests on the sidewalk below her door and not on the door's foot. The alternative keeps the old rest and has the camera travel those 66 px once she is out.
- The day's clock begins when control is hers; it used to run during the walk.
- Every day has her walk out, not day 1 alone. From day 3 on that is a second more before play begins.
- A press during the shot cuts to her door, and she still comes out; a second press starts play. It used to start play at once.
- The HUD begins 0.35 s after play and takes 0.6 s.

**Rejected.** She standing in the still picture for half a second before play: the player's answer above. Fading the HUD in without rendering it before: the renderer's 37 ms then fall on the fade's first frame.
