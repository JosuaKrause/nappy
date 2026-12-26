extends CityMap
## A city map laid on tiles that are not 32 px, as the streets' tiles will be: its columns are 40, 40, 44, 40, 44, 40,
## 40 and 32 px wide and its rows 36, 36, 48, 48, 36, 36 and 32 px high, in repeating periods of eight and seven tiles.
## The tile walks of `WorldMap` that read a tile's px (`wall_between()`, `clear_line()`, `step_is_clear()`) are asked on
## it, where a tile of 32 px in either walk gives a wrong answer that a map of 32 px tiles hides.
##
## It is a real `CityMap` with its ground laid by the game's own writers (`fill_rect()`, `set_tile()`); only the grid it
## hands out differs from the lattice's.

var _laid: TileGrid

func _init(street_lattice: StreetLattice, map_size: Vector2i) -> void:
	super(street_lattice, map_size)
	_laid = TileGrid.new(
			TileAxis.new([40, 40, 44, 40, 44, 40, 40, 32] as Array[int]),
			TileAxis.new([36, 36, 48, 48, 36, 36, 32] as Array[int]))

## Overrides WorldMap.grid.
func grid() -> TileGrid:
	return _laid

## Lays the ground the walks are asked on: sidewalk all over, with a thick block, a wall one tile thick, and a block with
## two tiles open inside it that meet at one corner. The map is 12 by 12 tiles.
func lay_the_city() -> void:
	fill_rect(Rect2i(0, 0, 12, 12), GameEnums.TileType.SIDEWALK)
	fill_rect(Rect2i(2, 2, 4, 3), GameEnums.TileType.BUILDING)
	fill_rect(Rect2i(8, 5, 1, 5), GameEnums.TileType.BUILDING)
	fill_rect(Rect2i(1, 7, 4, 4), GameEnums.TileType.BUILDING)
	set_tile(Vector2i(2, 8), GameEnums.TileType.SIDEWALK)
	set_tile(Vector2i(3, 9), GameEnums.TileType.SIDEWALK)
