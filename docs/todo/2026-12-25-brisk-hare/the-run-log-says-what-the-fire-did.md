# The run log says what the fire did

`WalkSiting.lay_ahead()` (`src/events/simulation/walk_siting.gd`), which lays the burning house on
her way, looks twice: at every front, and at the fronts on the streets kept open for the engine. The
second look counts "no free ground of its own on the branch ahead of her" when it finds none, so
the run log can say that although the fire was laid in that very look on another front. Count the
reason only for an ask that laid nothing. It is the run log alone; nothing in play changes.
