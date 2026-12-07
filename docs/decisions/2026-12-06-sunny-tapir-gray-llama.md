# sunny-tapir — The things in sight: a thought at first sight, to avoid or harmless · 2026-12-07

The entry's things-in-sight item, which is also quiet-bison's thought-goes-up-on-sight item (the record quiet-bison points here), is built and its item file is gone. It is build 2 of the joint plan for the tutorial's thoughts (`plan.md` in the entry's folder, whose making the record `2026-12-06-curly-puffin` tells), on top of striped-llama's obsolete second and fade. The dog walker's earlier send is the record `2026-12-06-sunny-tapir`.

## The player's words

- The tutorial must teach that a halo marks a source of noise and that noise is the reason to cross the street (inbox #2041 in dappled-hawk).
- The thought and the routing decision come when an obstacle is seen, never at the amber caret; the tutorial teaches which obstacles to avoid and which are harmless, and a lesson that needs the failure first is no lesson (inbox #2045 in teal-gecko).
- Keep the words beside the thought bubbles and do not shower her with information, so that no alert is fatigued (inbox #2040 in dappled-hawk).

## What was built

A thought goes up the first time a thing is in view ahead of her, one of seven cases (the plan's section 3):

- **Cross**: loud, reaches her way, its field stops short of the far sidewalk, the far sidewalk is open abreast of it and a crosswalk is near. The cloud holds the thing with three sound lines.
- **Between**: loud, reaches her way, its beat reaches the far sidewalk too and she meets it.
- **Keep away**: loud, reaches her way, otherwise (a beat she would overtake included).
- **Not that way**: loud, on the street straight ahead where her route turns off, too weak to reach the route's line.
- **Fine, far**, **fine, with room** and **fine, quiet**: a harmless thing, the picture alone; far is loud across the street, the other two are on her own sidewalk.

A thing that ends the day, one that chases her, a driving car and a checkpoint's hut, post or boom are named by no case. "Reaches her way" is the rate of the thing's field at the top of its beat, read at the lane of her sidewalk furthest from it, above `Tuning.EXCITEMENT_DECAY_WALKING`. First sight is the whole of the thing's drawn box in view ahead (a half second of any of it for a row never wholly in view), and nothing is offered before her own first step of the walk (she steers herself; a shove is no step).

The classes (all in `src/player/hints/`, the simulation layer): `SeenThings` sorts what the event manager's sight query lists (`EventManager.rows_in_sight()`, `sees_the_whole_of()`), `SeenThing` keeps a thing's id, row and silhouette from the moment it is sorted so a thing that goes away while its thought stands is given back without reading a freed object, `SeenThingWatcher` (one class, three instances by configuration, replacing `WalkWideWatcher`), `HerWay`, `RouteLine`, `FarSidewalk` and `SeenCase`. `CrossStreetWatcher` is rewritten to a solid body centred on her sidewalk straight ahead that leaves her no room, with the far side open and a crosswalk near. `HintWatch` counts a thing's thought under its hint and row once a run (*fine, quiet* three a run), rests a harmless thought two seconds after another comes down, and reports the case and the thing on `EventBus.thought_put_up`; the HUD says the case's line (`HintWords.line_for()`). The coat of a walker is no longer a thought's picture (a thing seen is an event), so `silhouette()` on the excitement sources and the crowd agents is gone.

Reviewed and fixed on the pull request: the freed event in `SeenThings.give_back()`; the dog walker's *cross* refused only by a body that leaves no room on the far sidewalk abreast of him, not by any solid body along the ten tiles; her first step the player's own, not a displacement; *fine, far* only for a thing across the street; "behind her" read from her way, not her heading, so a turn does not make a thought obsolete; the run log's `hint shows left` line says what is spent.

## One thought is never put up only to be replaced

On seeds 5152, 71717 and 5165 she turns onto the stretch with a skip (a quiet solid body that leaves her no room) at 6.1 s, where the cross-the-street thought is true, and the dog walker's thought, asking the same move, followed 0.1 s later: a flash of the wrong thought is the flood the player warned of (inbox #2040 in dappled-hawk). **The flicker rule**: `CrossStreetWatcher` asks only once its moment has held half a second (`SeenThings.FALLBACK_SECONDS`, the longest a thing takes to be sighted), so a thing that comes into view in that time speaks first with its own thought, which ranks above it; a moment that ends before it has settled starts again.

## Measured: sections 6.1 and 6.2 on the six seeds

`tests/probes/sunny_tapir_sight_two.gd` walks days 1 and 2 on seeds 4400, 5152, 71717, 4431, 5165 and 71808, bare and with the crowd and its cars, through the real watchers and the real `HintWatch`, with the view's focus told where the camera looks each tick (the earlier probes did not, and were wrong about the dog walker). The whole output and a README are in `docs/evidence/sunny-tapir-sight-two-2026-12-07/`. Day 1:

| Seed | Market stall | Dog walker | Leaf blower | Man shouting |
|---|---|---|---|---|
| 4400 | fine, far 1.5 s | cross 5.8 s | none | between 16.1 s |
| 5152 | fine, far 1.6 s | cross 6.4 s | not that way 10.9 s | between 16.8 s |
| 71717 | fine, far 2.1 s | cross 6.4 s | not that way 10.9 s | between 16.5 s |
| 4431 | fine, far 1.5 s | cross 5.8 s | not that way 12.6 s | keep away 17.4 s (she overtakes him) |
| 5165 | fine, far 2.1 s | cross 6.4 s | none | between 16.5 s |
| 71808 | fine, far 1.2 s | cross 5.8 s | none | between 16.6 s |

Day 2: the food cart is *fine, with room* on all six seeds, the crash is *not that way* on all six, the leaf blower (4431) and the ice cream van (5165) add a *not that way* each. No cross-the-street thought stands on any seed.

**Plan corrections**, now in the plan's section 6: the leaf blower is *not that way*, not *keep away*, because at first sight its noise does not reach her route's line (0.0 to 5.6 a second, under the walking decay of 6) and it stands on the street straight ahead where her route turns off; the delivery and repair vans ask nothing on any seed, because where one stands on her stretch she is on the junction's corner square, whose `pavement_inward` is zero, which cross-the-street counts as already crossing (striped-llama's pick), and on the other seeds the van is first seen from that square.

## Picks open to the player's overturn

Every case, line and number of the plan's section 3 is the planners' pick and the player judges them by playing (the plan's section 12; inbox #1831 in dotted-raven): first sight by the whole box with a half-second fallback (1); to avoid as above the walking decay at the far lane (2); sound lines beside a thing to avoid only (3); the seven cases and their words, every line a draft (4); once a run for a hint and row, *fine, quiet* three a run (5); the two-second rest (6); cross the street only for a body that leaves no room (7); a thought that asks no move stands its four seconds (10); a tutorial day uses the route's line as her way (15); no thought before her first step of the walk (16). The orchestrator's pick (17): the man shouting is *between* when she meets him and *keep away* when she would overtake him; whether she can time a meeting is not measured. The builder's picks where the plan left a number: `SeenThings.AHEAD_COSINE` 0.3, `ROOM` (her own width), `FarSidewalk.FAR_ROOM` (her radius), `ON_HER_SIDEWALK_PX` 48, `HerWay.LOOK_TILES` 10, `RouteLine.OFF_THE_LINE_PX` 192, the **stretch abreast of the dog walker** the far sidewalk must be open along (from where he is first heard to where he is left behind) and the **half-second settle** of the flicker rule. The dog walker's overlap with the market stall is the record `2026-12-06-sunny-tapir`'s.

## Rejected

- **The amber-caret trigger** (the old walk-wide thought waited for the caret over a source): the player's words overturn it, so the thought goes up on sight and the caret has no say.
- **A walker's coat as a thought's picture**: a thing seen is an event; the coat was drawn from the crowd and nothing else read it.
- **For the flicker, holding the cross-the-street thought while a thing is coming into view**, which fixed two of the three seeds: on 71717 the dog walker is not in view at all when the cross-the-street thought is due, so no sight test can know he is coming; and **letting the later thought take over the standing one's words**, which removes the second pop but not the flash of the wrong picture and words.
- **Naming the thought of each row** (a table of lessons): the cases are decided in `SeenThings` for every row, and nothing is keyed on a row's id or picture.
