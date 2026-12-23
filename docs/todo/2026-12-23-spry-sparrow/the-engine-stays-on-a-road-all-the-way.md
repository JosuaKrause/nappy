# The engine stays on a road all the way

**What the player gets:** the fire engine never drives over a pedestrian street's paving.

**Why it happens:** the rule for a front the fire may catch on (`RowGround._wants_this_side()`, `src/events/model/row_ground.gd`) asks for a sidewalk tile with a building behind it and not for the kind of street. A pedestrian street has the same sidewalk tiles, so `CityMap.kerb_across_from()` answers there too, with paving, and the engine is sent to it (`EventSpawner._summon_the_sighted_row()`).

**To look at with it:** whether the engine's road in, which may come round the corner of the next crossing, can run over a pedestrian street.

**Proposed, not asked for:** day 3's fire catches on no pedestrian street. What else asks the same ground then follows it: the fire lit at dusk on a day she wins without having met it, and day 8's burnt building where the run recorded none (`ResistanceDirector._fronts_a_fire_catches_on()`), as the building a fire would have left. The plainer alternative leaves every fire where it is and ends the engine's drive on the road, at the pedestrian street's end.

**Built when:** over many cities no engine drives over a pedestrian street and a case holds it, and a day on which a way to a fire exists still has its fire and its engine.
