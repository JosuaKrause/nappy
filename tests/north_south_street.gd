extends WorldMap
## Open ground that answers, for every tile, that it lies on a north-south street and on no
## east-west one: the sibling of `tests/east_west_street.gd` for what an event set up on it reads off
## the street it stands on (`BodyStance.lies_vertically_at()`, `BodyStance._stands_side_on()`), so a
## boom door's arm lies across a street running down the screen. Everything else is open ground's.

## Overrides WorldMap.corridor_offsets.
func corridor_offsets(_tile: Vector2i) -> Vector2i:
	return Vector2i(0, -1)
