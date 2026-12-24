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
- `DoorStepOut` brings her out of the house: she waits behind the wall, walks through the open doorway, which alone shows her (`assets/shaders/doorway.gdshader`), down to where play begins, and is given back there. `DoorOpening` runs it on every day; the door shuts in the picture after she is through.
- Her view rests on the spot play begins on, from before the door opens until her own first step. Day 1's shot therefore ends 66 px further down, her door in the upper half of the picture.
- A step the game leads her brings no look-ahead.
- `SoftArrival` holds the HUD, the pause button and the readout at a hundredth of their strength from the title on, drawn and rendered, and brings them in after play has begun.
- The way back to the route is swept while she waits inside (13 ms of play's first tick before).

**Picks open to the player's overturn.**
- The shot rests on the sidewalk below her door and not on the door's foot. The alternative keeps the old rest and has the camera travel those 66 px once she is out.
- The day's clock begins when control is hers; it used to run during the walk.
- Every day has her walk out, not day 1 alone. From day 3 on that is a second more before play begins.
- A press during the shot cuts to her door, and she still comes out; a second press starts play. It used to start play at once.
- The HUD begins 0.35 s after play and takes 0.6 s.

**Rejected.** She standing in the still picture for half a second before play: the player's answer above. Fading the HUD in without rendering it before: the renderer's 37 ms then fall on the fade's first frame.
