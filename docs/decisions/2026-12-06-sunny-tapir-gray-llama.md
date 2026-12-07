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

The classes (all in `src/player/hints/`, the simulation layer): `SeenThings` sorts what the event manager's sight query lists (`EventManager.rows_in_sight()`, `sees_the_whole_of()`), `SeenThing` keeps a thing's id, row and silhouette from the moment it is sorted so a thing that goes away while its thought stands is given back without reading a freed object, `SeenThingWatcher` (one class, three instances by configuration, replacing `WalkWideWatcher`), `HerWay`, `RouteLine`, `FarSidewalk`, `HerPlace` and `SeenCase`. `CrossStreetWatcher` is rewritten to a solid body centred on her sidewalk straight ahead that leaves her no room, with the far side open and a crosswalk near. `HintWatch` counts a thing's thought under its hint and row once a run (*fine, quiet* three a run), rests a harmless thought two seconds after another comes down, and reports the case and the thing on `EventBus.thought_put_up`; the HUD says the case's line (`HintWords.line_for()`). The coat of a walker is no longer a thought's picture (a thing seen is an event), so `silhouette()` on the excitement sources and the crowd agents is gone.

Reviewed and fixed on the pull request: the freed event in `SeenThings.give_back()`; the dog walker's *cross* refused only by a body that leaves no room on the far sidewalk abreast of him, not by any solid body along the ten tiles; her first step the player's own, not a displacement; *fine, far* only for a thing across the street; "behind her" read from her way, not her heading, so a turn does not make a thought obsolete; the run log's `hint shows left` line says what is spent; the third review's any-carriageway reading (now `HerPlace`) and the fourth review's keyboard diagonal, which was never headed across.

**A pick open to the player's overturn** (the orchestrator's, on the fourth review): the cross-the-street thought for a body that leaves her no room (`CrossStreetWatcher`) reads `HerPlace` against her own street and nothing else. Her own street's carriageway and stripes count as crossing whatever her heading; the junction's corner square and a side street's stripes laid across her sidewalk band count only headed across. Striped-llama's pick had every non-sidewalk tile count, so the thought went obsolete as she walked straight on through a junction; now it stands the whole way until she heads across. The alternative is the corner square and the stripes always counting. Also open: `FarSidewalk.ACROSS_SLACK` (0.01, about 0.4 degrees short of the diagonal), which lets a keyboard diagonal count as headed across (the builder's).

## One thought is never put up only to be replaced

On seeds 5152, 71717 and 5165 she turns onto the stretch with a skip (a quiet solid body that leaves her no room) at 6.1 s, where the cross-the-street thought is true, and the dog walker's thought, asking the same move, once followed 0.1 s later: a flash of the wrong thought is the flood the player warned of (inbox #2040 in dappled-hawk). The cause was not a thing still coming into view: it was `SeenThingWatcher._holds()`, which held a thought back while she was "already across" and read that as a sideways offset of 96 px from the thing's line, which is as large on the street *before* the turn into the thing's street. It held the dog walker's thought about 1.4 s, so the skip's cross-the-street thought went up first and was taken over. **The first fix**, any carriageway of the thing's own street, was wrong too: it made a cross thought fade on a side street's junction stripes while she walked along her own street. **The fix built** is `HerPlace`, derived once a frame and held by each `SeenThing` (`SeenThing.place()`): *on her side* (everything else, her own street's junction stripes included), *crossing it* (on the thing's street's carriageway or stripes, headed across toward its far sidewalk; a heading counts as across when its across part is at least its along part less `FarSidewalk.ACROSS_SLACK`, so a keyboard diagonal does) and *across it* (on its far sidewalk). The hold, the obsolescence and `SeenThings._crossing_answers()`, which reads the far sidewalk of that street and not of the street she is on, all take it from there; `SeenThingWatcher` is no longer handed the map. The dog walker's thought then goes up at his first sight, 4.4 to 5.0 s, before the skip's stretch at 6.1 s, and no cross-the-street thought is put up or swapped within a second on any of the six seeds. `CrossStreetWatcher` keeps no wait of its own.

## A thought stands a second before another replaces it

On seed 5152 in the game's own run (its events are not the probe's) a not-that-way thought for a market stall went up at 1.1 s and the cross-the-street thought replaced it at 1.3 s: a thought replaced within a fraction of a second is the flood the player warned of whichever watcher ranks higher (inbox #2040 in dappled-hawk). **The rule** (`HintWatch.STAND_SECONDS`): a thought, once up, stands 1 s before another replaces it; the waiting one is asked every tick and goes up when the second is over if it still holds. **The exceptions** are the hints that correct what she does this moment (`HintWatcher.pre_empts()`): turn back, back to route and the crosswalk, the three highest in the watchers' order, which replace at once; the exclamation mark over her already wins the column over every bubble. On seed 5152 the cross-the-street thought now waits to 2.1 s, no longer holds and is never put up. The six probe seeds, 24 walks, are unchanged by it. **A pick open to the player's overturn**: the second, and which hints pre-empt (the orchestrator's).

## Measured: sections 6.1 and 6.2 on the six seeds

`tests/probes/sunny_tapir_sight_two.gd` walks days 1 and 2 on seeds 4400, 5152, 71717, 4431, 5165 and 71808, bare and with the crowd and its cars, through the real watchers and the real `HintWatch`, with the view's focus told where the camera looks each tick (the earlier probes did not, and were wrong about the dog walker). The whole output and a README are in `docs/evidence/sunny-tapir-sight-two-2026-12-07/`. Day 1:

| Seed | Market stall | Dog walker | Leaf blower | Man shouting |
|---|---|---|---|---|
| 4400 | fine, far 1.5 s | cross 4.4 s | none | between 16.1 s |
| 5152 | fine, far 1.6 s | cross 5.0 s | not that way 10.9 s | between 16.8 s |
| 71717 | fine, far 2.1 s | cross 5.0 s | not that way 10.9 s | between 16.5 s |
| 4431 | fine, far 1.5 s | cross 4.4 s | not that way 12.6 s | keep away 17.4 s (she overtakes him) |
| 5165 | fine, far 2.1 s | cross 5.0 s | none | between 16.5 s |
| 71808 | fine, far 1.2 s | cross 4.4 s | none | between 16.6 s |

Each time is the moment the thing is first sighted and its thought goes up (the evidence README has both side by side, and they are the same on every cell). The market stall's thought ends when the dog walker's goes up, so the two never stand together.

Day 2: the food cart is *fine, with room* on all six seeds, the crash is *not that way* on all six, the leaf blower (4431) and the ice cream van (5165) add a *not that way* each. No cross-the-street thought stands on any seed.

**Plan corrections**, now in the plan's section 6: the leaf blower is *not that way*, not *keep away*, because at first sight its noise does not reach her route's line (0.0 to 5.6 a second, under the walking decay of 6) and it stands on the street straight ahead where her route turns off; the delivery and repair vans ask nothing on any seed, because where one stands on her stretch she is on the junction's corner square, whose `pavement_inward` is zero, which cross-the-street counts as already crossing (striped-llama's pick), and on the other seeds the van is first seen from that square.

## Picks open to the player's overturn

Every case, line and number of the plan's section 3 is the planners' pick and the player judges them by playing (the plan's section 12; inbox #1831 in dotted-raven): first sight by the whole box with a half-second fallback (1); to avoid as above the walking decay at the far lane (2); sound lines beside a thing to avoid only (3); the seven cases and their words, every line a draft (4); once a run for a hint and row, *fine, quiet* three a run (5); the two-second rest (6); cross the street only for a body that leaves no room (7); a thought that asks no move stands its four seconds (10); a tutorial day uses the route's line as her way (15); no thought before her first step of the walk (16); a thought stands a second before another replaces it, and turn back, back to route and the crosswalk pre-empt (18). The orchestrator's pick (17): the man shouting is *between* when she meets him and *keep away* when she would overtake him; whether she can time a meeting is not measured. The builder's picks where the plan left a number: `SeenThings.AHEAD_COSINE` 0.3, `ROOM` (her own width), `FarSidewalk.FAR_ROOM` (her radius), `ON_HER_SIDEWALK_PX` 48, `HerWay.LOOK_TILES` 10, `RouteLine.OFF_THE_LINE_PX` 192, the **stretch abreast of the dog walker** the far sidewalk must be open along (from where he is first heard to where he is left behind). The dog walker's overlap with the market stall is the record `2026-12-06-sunny-tapir`'s.

## Rejected

- **The amber-caret trigger** (the old walk-wide thought waited for the caret over a source): the player's words overturn it, so the thought goes up on sight and the caret has no say.
- **A walker's coat as a thought's picture**: a thing seen is an event; the coat was drawn from the crowd and nothing else read it.
- **For the flicker, a half-second wait before the cross-the-street thought** (so that a thing coming into view in that time speaks first): it hid the cause and was a wrong reading of it. The dog walker's thought was held 1.4 s by `_holds()`, not still coming into view, so the wait covered it up on some seeds, and the plan's own words (cross the street from first sight, plan 3.5) were not kept. **Holding the cross-the-street thought while a thing is coming into view** is rejected on the same ground (it fixed two of three seeds). **Letting the later thought take over the standing one's place** (the waiting one's picture and words in the standing one's bubble) is not what the rule does: the waiting thought waits and is put up on its own, or not at all.
- **Naming the thought of each row** (a table of lessons): the cases are decided in `SeenThings` for every row, and nothing is keyed on a row's id or picture.
