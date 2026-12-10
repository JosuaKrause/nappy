priority: now

# cozy-toad — The day's opening: people in the park, the pan ends on her, the door opens and closes · filed 2026-12-09

**The player's words it serves** (inbox #2077, #2078 and #2081 in dappled-otter, three of the five points of one message about the game's start; the playtest file is `docs/playtests/2026-12-09-dappled-otter.md`): the park the day opens on has no people, where everywhere else has them; the camera pan does not end exactly on her, so the view jumps when she spawns; and, since the start is now an animation, the home door opens, then she spawns, then the door closes again.

**What exists today** (searched first; records `grassy-beaver-polite-alpaca` and `jolly-lark`, `docs/MECHANICS.md` "The opening shot"). Day 1's first attempt, and a resumed day 1, opens on `OpeningShot` (`src/day/opening_shot.gd`): a camera of its own cuts to the tutorial park, rests `REST_SECONDS` (1 s), travels `TRAVEL_SECONDS` (5 s) along the tutorial route's junctions to her doorstep and is freed, which hands the view to her camera; `Main._play_the_opening_shot()` and `_on_opening_shot_finished()` wire it, the crowd's box follows the shot's camera (`CameraFocus`), and the day, her clock and her visibility wait for `Main._engage_the_day()` (`Stroller.step_back_in()`). The home door is `City.HomeDoor`, a one-picture `Sprite2D` (`DOOR_TEXTURE`, sealed variant `home_door_sealed`, one canvas and feet anchor). No earlier word of the player or open entry is about the door's motion or the shot's end point.

**The items.**
- `people-in-the-park.md`: every park has people, silent scenery, from the opening shot on and through play.
- `the-pan-ends-on-her.md`: the shot's last frame is the frame her own camera shows when play begins.
- `the-door-opens-she-spawns-the-door-closes.md`: the door sequence at the shot's end.

**Order.** Items two and three are built in one pull request, or the pan after the door: the pan's end point is where she spawns, and the door item decides that. The people item is independent. The entry has no `after:`.

**Band.** `now`: a note from playing is filed `now` unless the player names `bug`, and they did not (docs/TODO.md). The pan item is a defect in what shipped, and is read as one for order inside the entry only.

**Proposed, not asked for** (the filer's, with the plainer alternative): what each item names under that heading.
