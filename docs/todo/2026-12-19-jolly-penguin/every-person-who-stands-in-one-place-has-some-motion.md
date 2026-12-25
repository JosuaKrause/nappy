# Every person and animal who stands in one place has some motion

The ask is in the entry's `README.md`. Everything here is read from the code and the art of 2026-12-19, and is the filer's design, open to the player's overturn; **the player judges each kind as a clip**, as the order says.

## Who stands still today

"Stands" means stands, sits, plays, waits or works in one place. Where a kind moves only while it walks (the gait, driven by the ground it covers), it is in the table by what it does when it stops. The table has 21 kinds: **3 move while they stand, 18 do not.** The numbers are the ones the steps below use. 1 to 3, the people of the parks, and 26, whoever of the crowd stands, move (`tools/decisions.sh jolly-penguin`) and are not in it, and neither is 25, the worker at the repair van of each of its three crews (the records silver-alpaca and quiet-bunny-quiet-penguin).

| # | Who | Drawn by, from what | What moves today | |
|---|---|---|---|---|
| 4 | The two onlookers of the car accident (`car_accident`, one on each sidewalk) | `EventDef.Look.CAR_ACCIDENT`, `car_accident.svg` and `car_accident_vertical.svg`, the onlookers inside the picture, their contact shadows in `car_accident_shadow.svg` | nothing: the only second picture is the smoke's; `docs/GRAPHICS.md` says the seal's "glass, bumper, coolant and onlookers remain still" | none |
| 5 | Café sitters (`cafe_tables`) | `RankLook`, `cafe_sitter_*` with a static layer and a moving layer, a second picture `_motion_1_b` | a lean, two pictures, period 3.4 s (`SITTER_IDLE_PERIOD`); one clock and one offset per café, so the sitters of one café lean in step | **moves** |
| 6 | The street musician (`busker`) | `FigureLook`, `busker_*` split into static and moving layers | the strumming arm, two pictures, period 0.5 s (`BUSKER_STRUM_PERIOD`) | **moves** |
| 7 | Poster crew pasting, seen from behind | `FigureLook`, `poster_crew_back_*` split layers | the brush arm, period 0.8 s (`POSTER_CREW_PASTE_PERIOD`) | **moves** |
| 8 | Poster crew, the other four views | `poster_crew_*`, the second picture names the first | nothing | none |
| 9 | Poster crew at the advertising column (`poster_crew_square`) | `poster_crew_square_*`, no second picture | nothing | none |
| 10 | The man who shouts (`homeless_yeller`) | `yeller_*` with a second picture each | he paces at 30 px/s and the pictures swap with the ground he covers; no arm or mouth moves | none at rest |
| 11 | The neighbor parked at his door (`neighbor_heading_home`) | `neighbor_*`; the row is parked | only the first picture | none |
| 12 | The man walking his dog, and the dog, when stopped | `DogWalkerLook`, `dog-walker/walk_*` and `walked-dog/walk_*` | the pair walks in 32 pictures and never stops: over whole days walked he stood in no tick. Him standing and holding against the pull, the dog standing, looking round, sniffing and barking, and its turn on the spot are rendered (the record of the dogs' models, `docs/evidence/curly-walrus-the-dogs-and-the-dog-walker-2026-12-24/`) and not in the game: they go in when he is given stops | none, he never rests |
| 13 | The chatting mother talking (`chatting_mother`) | `chatting_mother_talking_*`, one picture a view | nothing (her walk has two pictures) | none |
| 14 | The leaf blower | `leaf_blower_*`; the `_b` pictures exist but the code never reaches them | nothing | none |
| 15 | Protesters | `RankLook`, `protester_*`, `protester_point_*` | nothing; parked, so the first picture, or a pointing pose when a task's objective exists | none |
| 16 | The two gunmen of the firefight | `RankLook`, `gunman_*`, one picture | the bodies nothing; the muzzle flash is two circles sized in code, redrawn every frame | none for the bodies |
| 17 | The guard of the checkpoint hut | `CheckpointLook`, `art/illustrated/guard/stand_*.png` and `alert_*.png` | nothing; `alert` (his raised hand) replaces `stand` while he warns | none |
| 19 | The guards posted at a roadblock | `RoadblockLook`, `guard/stand_*.png` | nothing while posted | none |
| 20 | The robber waiting in his alley (`alley_robbery`, and the task's and the mark's guards) | `PursuerPose`, `robber/stand_*.png`, `alert_*.png` | nothing | none |
| 21 | The charging dog while it waits | `ChargingDogLook`, `charging-dog/sit_*`, then `rise_*` and `alert_*` | it breathes, in 8 pictures | **moves** |
| 22 | Squirrels sitting up | `FlockLook`, `squirrel_sitting_*`, one picture a view | nothing until they bound off | none |
| 23 | The cat crouched before it dashes | `cat_crouched_*` | nothing | none |
| 24 | The food cart's vendor | baked into `food_cart.svg` and `food_cart_end.svg` | nothing | none |
| 27 | A cordon officer standing (day 12) | `CordonOfficer`, `policeman/stand_*.png` | the standing picture; how long one stands in play was not traced | none |

**Not a person or an animal, so not in the count:** a playground's swings (`Playground`: nobody sits on them and they do not swing); a rider would be a figure to add and the player's words are about the ones that exist.

**Not drawn at all today, so nothing to move:** people in windows (no front draws a figure), the market stall's vendor, the ice cream truck's seller, a crane's or a road crew's workers, the soldiers of the military convoy and the night raid (their trucks are drawn, the men appear only as the pursuers they let out), the father at the home door (the door scene draws the door and not a person), and the people at the resistance's contact points (a chalk mark is drawn, no person). Each is a figure someone could add; the player's words are about the ones that exist, so none is proposed here.

**Not tabulated, so to be checked when a step reaches them:** the pigeons (standing birds are one picture and flap only when lifted).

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

The crowd's standing walker has the breath, the head turn and the weight shift of this set; it has no blink, since the modelled pedestrian wears dark glasses, and no weight shift from the side, where none shows.

## What it must not do

- **Figures of a kind do not move in step.** Each figure takes a phase of its own, as an event's `idle_offset()` does (a hash of its place), and a period drawn around the kind's mean; a café's sitters must not share one clock as they do now (the entry's own reading of "all of them"). A suite holds that two figures of a kind drawn at one place are not in the same picture for a whole period.
- **A small motion is never taken for a danger mark or for someone about to act.** The vocabulary says what a motion means today (**cues**, `docs/EVENTS.md`, "The visual vocabulary"): a raised hand is the guard's or the man's warning, a turn toward her is the pursuer noticing her, the crouch is the cat, the rest and the alert pose are the charging dog's waiting and warning, a flash and a hollow mark are the telegraph, and a gait that is a sprint is *he is after her*. So no idle motion lifts an arm or a hand, no head turn follows her or changes when she comes near, no guard, robber, charging dog or cat gets any motion that is not their breath (a flank, a chest), and none flashes. A motion that is slow, below about a pixel and the same whether she is near or far says nothing. The two-channel rule is not touched, since an idle motion carries no meaning and is never the one channel of a cue.
- **It does not reach the noise or the crowd's sums**: the figures stay scenery, and a motion changes no body, field or tile.

## The cost on a phone

The game is laggy on a phone (the player's own words in `docs/TELEMETRY.md`, 2026-09-13). The records say:
- A swap of a moving layer is one redraw of that layer only (brisk-koala: the busker's moving layer redraws 40 times in 10 s, the café's 12), and the redraw gate skips everything off the drawn view (`DrawnView`, **cues**, `drawing-and-redraw-gates.md`).
- On a desktop the 8-frame walks doubled the crowd's redraws (225 to 434 a second) for 0.06 ms a frame (teal-osprey), inside the spread of the runs.
- **No budget of redraws a second for scenery is stated anywhere, and no measurement from a phone exists.** The numbers above are a desktop's.

So the design counts redraws. Measured on a desktop computer, a view with 18 of the parks' people costs 35 more redraws a second than one where they stand still, about two a figure, and no time that can be told from a run without them. **A phone is still to be measured**, by the review item jolly-penguin; the steps below do not wait for it (the orchestrating session's decision: the desktop's figure shows no cost), and each measures itself the same way. A figure whose blink is a swap of one part, as the parks' people's head is, needs no second picture of every pose.

**What pictures cost:** every sheet but the escape's building and the parent not played is read at startup and held (`assets/atlases/membership.json`, `lifetime`), so that no picture is read in the frame that needs it. A sheet of their own, read at the day brief, is there if a phone's memory asks for it.

## The order of the steps

First the kinds with no motion at all that she sees most. A kind does not wait for the player's yes to its clip before the next is built, since the player wants to see everything planned in the game (inbox #2451 in bouncy-finch; the filer's reading of it for this item); they judge each kind in the game.

1. **The accident's onlookers** (4), who stand on the seal the player meets from day 6. They are what is left of this step: whoever of the crowd stands moves already, those who wait at a red light included. The onlookers are inside the accident's picture, so they need to be drawn apart from it first.
2. **The guards** (17, 19, 20): at huts and roadblocks, and the robber in his alley, with the rule above: a breath only, and nothing that reads as the raised hand.
3. **The animals** (22, 23): sitting squirrels and the crouched cat, a breath only. The waiting dog breathes already (21).
4. **The one that stands baked into a picture** (24): the food cart's vendor, which needs the picture split and so a new render.
5. **The rest of the people** (8, 9, 10, 11, 12, 13, 14, 15, 16): the poster crew from the other views, the man who shouts, the neighbor, the dog walker stopped, the chatting mother, the leaf blower, the protesters and the gunmen's bodies.
6. **The three that move already** (5, 6, 7) are made not to move in step (the café's sitters one by one) and take the blink and breath where the picture has room.
7. **The four people of the parks walk out as themselves: walks rendered from their models.** On day 12 a grown-up who gets up leaves as the crowd's walker, in their own coat but with the walker's dark hair, so a gray-haired person turns dark-haired in her view; the children leave as themselves. It needs a walk of each of the four, eight frames and a stand from the five views the crowd's walker is drawn in (or the eight, unmirrored), rendered from the modelled pedestrian as their poses at rest are: the coat can be one for all four, tinted by the game, and the hands, legs and head are each person's own. `ParkLeaver` (`src/resistance/park_leaver.gd`) then draws them as it draws a child on foot. The walker's long shadows can serve if the bodies stay the walker's. What the pictures add to the crowd's page is measured first, since it is held for the whole run.

## What the filer was unsure of

The count rests on the reading of the code of this day by three helper readings; the open points are the ones listed under "Not tabulated", whether a walking dog's owner ever stands still, whether a cordon officer ever stands in play, and whether the busker's and the crew's fallback canvas (used where the layers are not built) freezes its swap between key changes.
