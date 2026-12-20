# Every person and animal who stands in one place has some motion

The ask is in the entry's `README.md`. Everything here is read from the code and the art of 2026-12-19, and is the filer's design, open to the player's overturn; **the player judges each kind as a clip**, as the order says.

## Who stands still today

"Stands" means stands, sits, plays, waits or works in one place. Where a kind moves only while it walks (the gait, driven by the ground it covers), it is in the table by what it does when it stops. The count is 27 kinds: **3 move while they stand, 24 do not.**

| # | Who | Drawn by, from what | What moves today | |
|---|---|---|---|---|
| 1 | Park sitter on a bench | `ParkFigure`, `art/crowd/park_sitter_{body,trim}.svg` and `park_bench.svg`; one picture, front view | nothing | none |
| 2 | Park stander on the grass | `ParkFigure`, `park_stander_{body,trim}.svg` | nothing | none |
| 3 | Child on the playground sand | `ParkFigure`, `park_child_{body,trim}.svg` | nothing | none |
| 4 | The two onlookers of the car accident (`car_accident`, one on each sidewalk) | `EventDef.Look.CAR_ACCIDENT`, `car_accident.svg` and `car_accident_vertical.svg`, the onlookers inside the picture, their contact shadows in `car_accident_shadow.svg` | nothing: the only second picture is the smoke's; `docs/GRAPHICS.md` says the seal's "glass, bumper, coolant and onlookers remain still" | none |
| 5 | Café sitters (`cafe_tables`) | `RankLook`, `cafe_sitter_*` with a static layer and a moving layer, a second picture `_motion_1_b` | a lean, two pictures, period 3.4 s (`SITTER_IDLE_PERIOD`); one clock and one offset per café, so the sitters of one café lean in step | **moves** |
| 6 | The street musician (`busker`) | `FigureLook`, `busker_*` split into static and moving layers | the strumming arm, two pictures, period 0.5 s (`BUSKER_STRUM_PERIOD`) | **moves** |
| 7 | Poster crew pasting, seen from behind | `FigureLook`, `poster_crew_back_*` split layers | the brush arm, period 0.8 s (`POSTER_CREW_PASTE_PERIOD`) | **moves** |
| 8 | Poster crew, the other four views | `poster_crew_*`, the second picture names the first | nothing | none |
| 9 | Poster crew at the advertising column (`poster_crew_square`) | `poster_crew_square_*`, no second picture | nothing | none |
| 10 | The man who shouts (`homeless_yeller`) | `yeller_*` with a second picture each | he paces at 30 px/s and the pictures swap with the ground he covers; no arm or mouth moves | none at rest |
| 11 | The neighbor parked at his door (`neighbor_heading_home`) | `neighbor_*`; the row is parked | only the first picture | none |
| 12 | The man walking his dog, and the dog, when stopped | `person_*` and `dog_*` with `_b`, `_c` | the pair's gait while walking; stopped, a fixed picture each. Whether he ever stops is not known (the row has no parking) | none at rest |
| 13 | The chatting mother talking (`chatting_mother`) | `chatting_mother_talking_*`, one picture a view | nothing (her walk has two pictures) | none |
| 14 | The leaf blower | `leaf_blower_*`; the `_b` pictures exist but the code never reaches them | nothing | none |
| 15 | Protesters | `RankLook`, `protester_*`, `protester_point_*` | nothing; parked, so the first picture, or a pointing pose when a task's objective exists | none |
| 16 | The two gunmen of the firefight | `RankLook`, `gunman_*`, one picture | the bodies nothing; the muzzle flash is two circles sized in code, redrawn every frame | none for the bodies |
| 17 | The guard of the checkpoint hut | `CheckpointLook`, `art/illustrated/guard/stand_*.png` and `alert_*.png` | nothing; `alert` (his raised hand) replaces `stand` while he warns | none |
| 18 | The guard at the checkpoint post | the same | nothing | none |
| 19 | The guards posted at a roadblock | `RoadblockLook`, `guard/stand_*.png` | nothing while posted | none |
| 20 | The robber waiting in his alley (`alley_robbery`, and the task's and the mark's guards) | `PursuerPose`, `robber/stand_*.png`, `alert_*.png` | nothing | none |
| 21 | The charging dog while it waits | `charging_dog_resting_*`, then `charging_dog_alert_*` | nothing | none |
| 22 | Squirrels sitting up | `FlockLook`, `squirrel_sitting_*`, one picture a view | nothing until they bound off | none |
| 23 | The cat crouched before it dashes | `cat_crouched_*` | nothing | none |
| 24 | The food cart's vendor | baked into `food_cart.svg` and `food_cart_end.svg` | nothing | none |
| 25 | The sewer, cable and power crew in the manhole | baked into `repair_van_*.svg` | nothing | none |
| 26 | A crowd walker standing still (waiting at a light, held at a hut or a door) | `WalkerLook`, `crowd-walkers/walker_*_stand.png`, one picture a view, shared by both walks | nothing: below `IDLE_SPEED` the standing picture | none |
| 27 | A cordon officer standing (day 12) | `CordonOfficer`, `policeman/stand_*.png` | the standing picture; how long one stands in play was not traced | none |

**Not a person or an animal, so not in the count:** the swing (`Prop`, `art/props/swing_frame.svg`: the frame only, nobody sits on it and it does not swing); a rider would be a figure to add and the player's words are about the ones that exist.

**Not drawn at all today, so nothing to move:** people in windows (no front draws a figure), the market stall's vendor, the ice cream truck's seller, a crane's or a road crew's workers, the soldiers of the military convoy and the night raid (their trucks are drawn, the men appear only as the pursuers they let out), the father at the home door (the door scene draws the door and not a person), and the people at the resistance's contact points (a chalk mark is drawn, no person). Each is a figure someone could add; the player's words are about the ones that exist, so none is proposed here.

**Not tabulated, so to be checked when a step reaches them:** the pigeons (standing birds are one picture and flap only when lifted), the park leavers of day 12 (they walk, the child bobs 1.5 px with the ground covered), and what a standing figure of `ParkFigure` does when the day-12 cordon walks it out.

## What gives each a motion, cheaply

Three tools exist, each with a precedent in the game:

1. **A second picture, swapped on a timer**, as the café sitter's lean is (`EventScenery` layers, `SceneryLayer.show_frame_b()`). It redraws only the layer whose picture changed, and not the event's canvas. Every figure of the list that has a second picture already (5 to 7, and 10, 14, 15 if their `_b` is used) takes it at no new art for 14 and 15.
2. **A part moved by the code**, as the busker's arm is, which needs the picture split into a static layer and a moving one. The cost is canvas items: the record brisk-koala measured the busker at five more items and a crew from behind at seven, "a little renderer cost per item".
3. **A render of the model at another pose**, for the figures that are rendered from a model (`art/illustrated/` and the sitters of #2407): a few more pictures from the same scripts, nothing drawn by hand.

**The small pose set the modelled figures need, so that the modellers of the next ones make it from the start**, one set per figure and per view, in the body layer and the trim layer as today's pictures are:
- **blink**: the eyes shut, a picture of its own (the face is in the trim layer, so only that layer need change);
- **breath**: the chest and shoulders a pixel up and back, so one picture besides the standing one; for a figure of 26 by 42 px it is the whole of what a breath can show;
- **head turn**: the head turned a little to each side, two pictures, never toward her (see the rules);
- **weight shift**: the other foot forward, or the other hip, one picture, for a figure that stands on its feet;
- **for a seated figure**: the three poses of the sitter of #2407 (back on the rest, leaning forward with forearms on thighs, legs crossed) already exist for four sides, so a slow change between them is a motion at no new art; a blink and a head turn are added to them (`docs/evidence/dappled-gecko-bench-from-the-side-2026-12-19/`; its limits: stills, one face and hair for everybody, nobody beside anybody);
- **for an animal**: the breath (a flank), the head turn and, for a dog, an ear or the tail; the cat's crouch and the dog's rest and alert pictures are meanings (below) and keep theirs.

The standing walker of the crowd has no such pictures today: the modelled pedestrian has two walks and one standing picture a view. The pose set above is what the next modelled pedestrian is rendered with.

## What it must not do

- **Figures of a kind do not move in step.** Each figure takes a phase of its own, as an event's `idle_offset()` does (a hash of its place), and a period drawn around the kind's mean; a café's sitters must not share one clock as they do now (the entry's own reading of "all of them"). A suite holds that two figures of a kind drawn at one place are not in the same picture for a whole period.
- **A small motion is never taken for a danger mark or for someone about to act.** The vocabulary says what a motion means today (**cues**, `docs/EVENTS.md`, "The visual vocabulary"): a raised hand is the guard's or the man's warning, a turn toward her is the pursuer noticing her, the crouch is the cat, the rest and the alert pose are the charging dog's waiting and warning, a flash and a hollow mark are the telegraph, and a gait that is a sprint is *he is after her*. So no idle motion lifts an arm or a hand, no head turn follows her or changes when she comes near, no guard, robber, charging dog or cat gets any motion that is not their breath (a flank, a chest), and none flashes. A motion that is slow, below about a pixel and the same whether she is near or far says nothing. The two-channel rule is not touched, since an idle motion carries no meaning and is never the one channel of a cue.
- **It does not reach the noise or the crowd's sums**: the figures stay scenery, and a motion changes no body, field or tile.

## The cost on a phone

The game is laggy on a phone (the player's own words in `docs/TELEMETRY.md`, 2026-09-13). The records say:
- A swap of a moving layer is one redraw of that layer only (brisk-koala: the busker's moving layer redraws 40 times in 10 s, the café's 12), and the redraw gate skips everything off the drawn view (`DrawnView`, **cues**, `drawing-and-redraw-gates.md`).
- On a desktop the 8-frame walks doubled the crowd's redraws (225 to 434 a second) for 0.06 ms a frame (teal-osprey), inside the spread of the runs.
- **No budget of redraws a second for scenery is stated anywhere, and no measurement from a phone exists.** The numbers above are a desktop's.

So the design counts redraws, a figure's idle costing: a blink two redraws every 3 to 6 s, a breath or a lean one redraw every 1.5 to 3.4 s, so under one redraw a second a figure; and **what has to be measured** before the second step is shipped: on a phone, with `?debug=1&framerecord=1` (`docs/TELEMETRY.md`, "Per-system frame records"), the `draw` and `render` buckets and the canvas-item and draw counts with a park of the most people the game places on screen, standing, once with and once without the idle motions. A park figure is one canvas with a body and a trim layer today and is not split into a static and a moving span as the busker is, so the first step's measurement decides whether a blink is a swap of the trim layer alone or a split.

**Measured, for the pictures of the parks' people** (pull request #2432): the six figures' pictures come to about 0.6 MB of memory, beside about 14 MB for every sheet of pictures the game has, so their memory is no worry. When they are loaded (the player's two questions, inbox #2435 in bouncy-llama): nothing waits until it is needed. Every sheet but the escape's building and the parent not played is read at startup and held (`assets/atlases/membership.json`, `lifetime`), so that no picture is read in the frame that needs it, and these go the same way. A sheet of their own, read at the day brief, is there if a phone's memory asks for it.

## The order of the steps

First the kinds with no motion at all that she sees most. A kind does not wait for the player's yes to its clip before the next is built, since the player wants to see everything planned in the game (inbox #2451 in bouncy-finch; the filer's reading of it for this item); they judge each kind in the game.

1. **The park's people** (1, 2, 3): every park has them and the park before the home is the first one she walks past. Sitters from the three poses of #2407 and a blink, standers and children from the pose set above. The figures and their motions are modelled and liked (inbox #2435 in bouncy-llama; pull request #2432, `docs/evidence/jolly-penguin-the-parks-people-move-2026-12-19/`: four grown-ups and two children, each breathing, blinking and looking around, no two in step), so what is left of this step is the code that puts them in the game. This step also does the measurement on a phone.
2. **Crowd walkers standing** (26) and **the accident's onlookers** (4), who stand on the seal the player meets from day 6: the most numerous standing figures, at every light and queue. A standing picture with a weight shift and a blink; the most expensive in redraws, so after the measurement.
3. **The guards** (17, 18, 19, 20): at huts, posts and roadblocks, with the rule above: a breath only, and nothing that reads as the raised hand.
4. **The animals** (21, 22, 23): sitting squirrels, the crouched cat and the waiting dog, a breath only.
5. **Those that stand baked into a picture** (24, 25): the food cart's vendor and the crew in the manhole, which need the picture split and so a new render.
6. **The rest of the people** (8, 9, 10, 11, 12, 13, 14, 15, 16): the poster crew from the other views, the man who shouts, the neighbor, the dog walker stopped, the chatting mother, the leaf blower, the protesters and the gunmen's bodies.
7. **The three that move already** (5, 6, 7) are made not to move in step (the café's sitters one by one) and take the blink and breath where the picture has room.

## What the filer was unsure of

The count rests on the reading of the code of this day by three helper readings; the open points are the ones listed under "Not tabulated", whether a walking dog's owner ever stands still, whether a cordon officer ever stands in play, and whether the busker's and the crew's fallback canvas (used where the layers are not built) freezes its swap between key changes.
