priority: now

# cozy-toad — The day's opening: people in the park, the pan ends on her, the door opens and closes · filed 2026-12-09

**The player's words it serves** (inbox #2077, #2078 and #2081 in dappled-otter, three of the five points of one message about the game's start; the playtest file is `docs/playtests/2026-12-09-dappled-otter.md`): the park the day opens on has no people, where everywhere else has them; the camera pan does not end exactly on her, so the view jumps when she spawns; and, since the start is now an animation, the home door opens, then she spawns, then the door closes again.

**What exists today** (searched first; records `grassy-beaver-polite-alpaca` and `jolly-lark`, `docs/MECHANICS.md` "The opening shot"). Day 1's first attempt, and a resumed day 1, opens on `OpeningShot` (`src/day/opening_shot.gd`): a camera of its own cuts to the tutorial park, rests `REST_SECONDS` (1 s), travels `TRAVEL_SECONDS` (5 s) along the tutorial route's junctions to her own view at her door, where her door opens, hands the view to her camera as she steps out, and shuts the door behind her (record cozy-toad); `Main._play_the_opening_shot()` and `_on_opening_shot_finished()` wire it, the crowd's box follows the shot's camera (`CameraFocus`), and the day, her clock and her visibility wait for `Main._engage_the_day()` (`Stroller.step_back_in()`). The home door is `City.HomeDoor`, one `Sprite2D` showing the ordinary door (`DOOR_TEXTURE`), the open door (`OPEN_DOOR_TEXTURE`) or the sealed one (`SEALED_DOOR_TEXTURE`), all on one canvas and feet anchor.

**The item.**
- `people-in-the-park.md`: every park has people, silent scenery, from the opening shot on and through play.

The pan ending on her and the door opening, she stepping out and the door shutting are built: the record cozy-toad says what was built, with its measurements and the picks open to the player's overturn. The entry has no `after:`.

**Band.** `now`: a note from playing is filed `now` unless the player names `bug`, and they did not (docs/TODO.md). 
**Proposed, not asked for** (the filer's, with the plainer alternative): what each item names under that heading.
