# No fire catches on a pedestrian street

**What the player gets:** day 3's fire burns beside a street with a road, and the fire engine comes to it on the road all the way.

**Why it happens:** the rule for a front the fire may catch on (`RowGround._wants_this_side()`, `src/events/model/row_ground.gd`) asks for a sidewalk tile with a building behind it and not for the kind of street. A pedestrian street has the same sidewalk tiles, so `CityMap.kerb_across_from()` answers there too, with paving, and the engine is sent to it (`EventSpawner._summon_the_sighted_row()`).

**What else asks the same ground:** the fire lit at dusk on a day she wins without having met it, and day 8's burnt building where the run recorded none (`ResistanceDirector._fronts_a_fire_catches_on()`).

**To look at with it:** whether the engine's road in, which may come round the corner of the next crossing, can run over a pedestrian street.

**Proposed, not asked for:** that day 8's burnt building keeps off them too, as the building a fire would have left.

**Built when:** over many cities no fire is sited on a pedestrian street and no engine drives over one, a case holds both, and a day on which a way to a fire exists still has its fire.
