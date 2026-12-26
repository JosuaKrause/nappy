extends RefCounted
## What a `SceneryGround` has laid in its regions.
##
## The ground keeps one `SceneryRegion` per resident region (`SceneryGround.chunks()`), and what it
## lays there as she walks is the whole of what it shows: a cell no resident region holds has no
## owner and answers nothing. A headless run draws no pixels, so a suite asking which source or atlas
## cell a tile got, or which cells are laid at all, asks the region that owns the tile.

## The resident layer that owns `tile`, or null when its region is not resident.
static func layer_of(ground: SceneryGround, tile: Vector2i) -> SceneryRegion:
	return ground.chunks().get(SceneryGround.key_for(tile))

## The source id laid at `tile`, or -1 where no resident region holds it or it is empty.
static func source_id(ground: SceneryGround, tile: Vector2i) -> int:
	var layer := layer_of(ground, tile)
	return layer.source_at(tile) if layer != null else -1

## The atlas cell laid at `tile`, or (-1, -1) where no resident region holds it or it is empty.
static func atlas_coords(ground: SceneryGround, tile: Vector2i) -> Vector2i:
	var layer := layer_of(ground, tile)
	return layer.atlas_at(tile) if layer != null else Vector2i(-1, -1)

## Every cell laid in a resident region, none of an unfinished one.
static func used_cells(ground: SceneryGround) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for layer: SceneryRegion in ground.chunks().values():
		cells.append_array(layer.laid_tiles())
	return cells
