priority: now
after: 2026-12-09-cozy-toad

# misty-hawk — The opening shot: cars on the pan, squirrels in the park, a morning fade into play · filed 2026-12-09

**The player's words it serves** (inbox #2088 in freckled-owl, one note of three points about day 1's opening shot, said while cozy-toad was being built; the playtest file is `docs/playtests/2026-12-09-freckled-owl.md`): "for the initial camera pan you can place some cars to be driving. the main thing is that there are no cars when the camera comes to the home block. also put some squirrels in the park when the game begins. also can we have a cross-fade or morning fade to the game start camera. right now it's abrupt. this is only needed for the first day because of the camera pan".

**What exists today** (searched first; `docs/MECHANICS.md` "The car-free start" and "The opening shot"; records `grassy-beaver-polite-alpaca`, `grassy-beaver-woolly-goose`, `jolly-lark`, `cozy-raven`). The shot (`OpeningShot`, `src/day/opening_shot.gd`) cuts to the tutorial park, rests 1 s, travels 5 s along the route to her door and is freed. `Main._play_the_opening_shot()` moves the crowd's box onto the shot's camera (`CameraFocus`) and then calls `Crowd.hold_new_cars()`, which parks every car nobody can see and every car that would re-enter at the box's edge, so the whole pan shows **no cars at all**, by the player's earlier words (inbox #867 in minty-dolphin: turn off car spawning while the park shows so that no cars are around when the camera comes back home). The squirrels are a built ambient row (`squirrels`, `src/events/data/event_catalogue.gd`, days 1 to 11, one group of three on the lawn of each park she has not used, placed by `DawnAmbient`), but a planned event is live only when she is within `Tuning.EVENT_STREAM_RADIUS` (900 px) of it (`EventStreaming`), and during the shot she stands at her door while the camera is on the park, so none is live. The hand-over is a hard cut: the shot's camera is freed, her camera takes the view, and the day engages.

**The items.**
- `cars-drive-the-pan-and-none-meet-the-home-block.md`: cars drive along the pan, and none is in the home block's picture from the moment it comes into view to the hand-over.
- `squirrels-sit-in-the-park-when-the-shot-begins.md`: the park's squirrels are live from the shot's first frame.
- `a-morning-fade-into-play.md`: the pan's end fades into play instead of cutting, on the shot's days only.

**How it sits beside cozy-toad (`after:` it).** cozy-toad's items change the same shot's end and the same park, so none of these is built before it merges. Its pan item (`the-pan-ends-on-her.md`) makes the last shot frame her camera's first frame, and its door item (`the-door-opens-she-spawns-the-door-closes.md`) decides where the sequence ends and she spawns; the fade item here sits on that end (see its file) and is built against the finished sequence. Its people item (`people-in-the-park.md`) lays silent figures in the park's scenery; the squirrel item here puts live animals on the park's lawn, and its pick keeps the two off the same ground. The car item changes `Main`'s hold and the car-free start's wiring, which cozy-toad does not touch; it waits only because both change the shot's last seconds.

**Readings of the player's words** (the filer's, none put to the player, each open to their overturn):
- **"Place some cars to be driving"** is cars driving in the pan, not a fixed number placed by hand: the crowd's own cars, as on the title, in the box that follows the camera. They must **not pop in or out in view**: a car appears at the box's edge, out of the picture, and leaves it the same way, as the car-free start's own rule says ("nothing vanishes in view", `docs/MECHANICS.md`).
- **"No cars when the camera comes to the home block"** holds **from the moment the home block comes into the picture to the hand-over**, not only at the last frame, and the hand-over then continues into the car-free start as today (no new car until the crossing with cars). This refines and does not overturn the earlier words (inbox #867 in minty-dolphin): the constraint they set, no cars around when the camera comes home, is kept; what is lifted is the cars' absence on the way there.
- **"The squirrels when the game begins"** is present from the shot's first frame; whether they run is the squirrels' own behaviour, kept (they notice her at 120 px and bolt, minty-hedgehog 13), so they sit through the shot and through play until she comes near. They are not scenery in the sense of the park's people (cozy-toad): they are the existing flock.
- **"A cross-fade or morning fade to the game start camera"** is a fade at the end of the pan into play, in the player's two named forms. **"Only the first day"** means the fade belongs to the shot, so it plays wherever the shot plays (day 1's first attempt and a resumed day 1, `DaySpec.opens_on_a_shot()`), and a retry, a checkpoint and every later day, which open on no shot, have none.

**Order.** The three items are independent of each other. The fade item is built last where one pull request carries more than one, since it reads the finished end of the shot.

**Band.** `now`: the player named none, and a note from playing is filed `now` (docs/TODO.md).

**Proposed, not asked for:** what each item names under that heading.
