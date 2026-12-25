class_name Litter
extends RefCounted
## Loose litter: small ground decals from `Tuning.degradation_for(day)` and a seeded roll, one per
## qualifying tile at most. A pure function of `CityMap` and the day, the same shape `StreetTrees`
## is of the map alone — nothing here reaches into `City` or a scene, and `CityDecals` draws
## exactly what this returns.
##
## **Eligible ground is pavements, alleys and squares, never the road's own lanes and never a calm
## area** — `SIDEWALK`, `ALLEY` and `SQUARE` are also every walkable tile type that is neither of
## those two, so the exclusion the milestone asked for falls out of the eligible set rather than
## needing its own check. `Tile.is_calm()`'s five types (`PARK`, `PLAYGROUND`, `FOREST`,
## `QUIET_SQUARE`, `COURTYARD`) are none of them, and `ROAD`/`CROSSING` are not either.

const _ELIGIBLE: Array[GameEnums.TileType] = [
	GameEnums.TileType.SIDEWALK, GameEnums.TileType.ALLEY, GameEnums.TileType.SQUARE,
]

## Region names in the garbage's page (`TrashKit.ATLAS_GROUP`), in the order `Placed.texture_index`
## indexes into — `CityDecals` is the one place that turns an index back into a picture.
const DRIFT_ACROSS := &"illustrated/garbage/litter_drift_across"
const DRIFT_UP := &"illustrated/garbage/litter_drift_up"
const TEXTURES: Array[StringName] = [
	&"illustrated/garbage/litter_newspaper", &"illustrated/garbage/litter_papers",
	&"illustrated/garbage/litter_cup", &"illustrated/garbage/litter_can", &"illustrated/garbage/litter_bottle",
	&"illustrated/garbage/litter_bag", &"illustrated/garbage/litter_pizza_box", &"illustrated/garbage/litter_apple",
	DRIFT_ACROSS, DRIFT_UP,
]
## How many of `TEXTURES` lie anywhere; the rest is what the wind leaves along a curb or a wall.
const _LOOSE := 8

## Of the litter on a tile beside a curb or a wall, how much of it is a drift, and how far from the edge a drift's
## middle lies, in px.
const _DRIFT_SHARE := 0.25
const _DRIFT_FROM_THE_EDGE := 5.0

## Share of an eligible tile that carries a decal at the curve's maximum (day 14). Kept low: this
## is rubbish scattered across a city, not a tip on every flagstone.
const DENSITY_SHARE := 0.05

## How far a decal may drift off its tile's own centre, in px — enough to read as dropped rather
## than planted on a grid, well inside the tile so it never crosses into a neighbour's.
const JITTER := 8.0

## Half the widest piece that lies loose, in px: how near one comes to a chalk mark, which lies on the ground as it does.
const _WIDEST := 11.0

## One placed decal: where, and which of `TEXTURES`.
class Placed extends RefCounted:
	var position: Vector2
	var texture_index: int

## Every litter decal the city places today.
static func placed(map: CityMap, day: int) -> Array[Placed]:
	var found: Array[Placed] = []
	var density := Tuning.degradation_for(day) * DENSITY_SHARE
	if density <= 0.0:
		return found
	for y in map.size_in_tiles().y:
		for x in map.size_in_tiles().x:
			var tile := Vector2i(x, y)
			if not _ELIGIBLE.has(map.tile_at(tile)):
				continue
			var rng := RandomNumberGenerator.new()
			rng.seed = hash("litter:%d:%d:%d" % [map.city_seed(), x, y])
			if rng.randf() >= density:
				continue
			var entry := Placed.new()
			entry.texture_index = rng.randi_range(0, _LOOSE - 1)
			var jitter := Vector2(rng.randf_range(-JITTER, JITTER), rng.randf_range(-JITTER, JITTER))
			entry.position = map.tile_to_world(tile) + jitter
			var edge := _edge_beside(map, tile)
			if edge != Vector2i.ZERO and rng.randf() < _DRIFT_SHARE:
				entry.texture_index = TEXTURES.find(DRIFT_UP if edge.x != 0 else DRIFT_ACROSS)
				entry.position = map.tile_to_world(tile) + Vector2(edge) \
						* (map.grid().size_of(tile) * 0.5 - Vector2.ONE * _DRIFT_FROM_THE_EDGE)
			if not map.chalk_marks().is_hidden_by(Rect2(entry.position, Vector2.ZERO).grow(_WIDEST)):
				found.append(entry)
	return found

## The way from a sidewalk's `tile` to the curb or the wall beside it, where the wind leaves what it carries; zero in the
## middle of a sidewalk, off one, and at a wall the roof in front of it hides (the one down the screen).
static func _edge_beside(map: CityMap, tile: Vector2i) -> Vector2i:
	var inward := map.pavement_inward(tile)
	if inward == Vector2i.ZERO:
		return inward
	if map.tile_at(tile - inward) == GameEnums.TileType.ROAD:
		return -inward
	return inward if inward != Vector2i.DOWN and map.tile_at(tile + inward) == GameEnums.TileType.BUILDING \
			else Vector2i.ZERO
