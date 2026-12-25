extends "res://tests/probes/roof_shadow_cases.gd"
## Evidence rig for tawny-rabbit, a roof that runs up the wall behind it only as far as its own house is
## high (`City.assign_roof_extensions()`): the real game on a city whose first three blocks built over whole
## are laid by hand, each photographed with the streets empty, and one generated block row as it is met in
## play. It reads nothing of how a front is covered, so it takes the same pictures on a checkout from before.
##
##   SHADOWS_OUT=<dir> [SHADOWS_MODE=play|cost] godot --path . res://tests/probes/tawny_rabbit_roof_heights.tscn -- \
##       --no-save --no-title --no-telemetry --invincible --seed 4242 --day 1 --steady-camera
##
## The stills are `shop.png`, a shop of one floor before houses of one, two and three; `two-floors.png`, a
## house of two before the same three; and `mixed.png`, houses of one, two and three floors before one of
## three. `play` takes `play.png`, the whole view with her on the sidewalk beside the generated block whose
## houses stand highest over the ones before them, and `cost` is `roof_shadow_cases.gd`'s, on the city as it was generated.

const PLAY_SETTLE_FRAMES := 150

## What stands on a block of the lattice: the columns' widths, floors and districts of its row of houses
## behind (the first three numbers of each) and of its row in front.
const BEHIND_THREE := [[3, 1, GameEnums.BlockPurpose.RESIDENTIAL, 1], [3, 2, GameEnums.BlockPurpose.RESIDENTIAL, 4],
		[4, 3, GameEnums.BlockPurpose.RESIDENTIAL, 2]]
const LAID := {
	"shop": [BEHIND_THREE, [[10, 1, GameEnums.BlockPurpose.COMMERCIAL, 3]]],
	"two-floors": [BEHIND_THREE, [[10, 2, GameEnums.BlockPurpose.COMMERCIAL, 3]]],
	"mixed": [[[10, 3, GameEnums.BlockPurpose.RESIDENTIAL, 4]], [[3, 1, GameEnums.BlockPurpose.COMMERCIAL, 3],
			[3, 2, GameEnums.BlockPurpose.RESIDENTIAL, 1], [4, 3, GameEnums.BlockPurpose.RESIDENTIAL, 2]]],
}
const FRONT_DEPTH := 4

var _blocks := {}
var _play_at := Vector2.INF

## Overrides roof_shadow_cases._ready.
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_mode = OS.get_environment("SHADOWS_MODE")
	_out = OS.get_environment("SHADOWS_OUT")
	DirAccess.make_dir_recursive_absolute(_out)
	var scene: PackedScene = load("res://scenes/main.tscn")
	_main = scene.instantiate()
	if _mode == "":
		_main.call("use_city_maps", _laid_by_hand)
	add_child(_main)

## The seed's city with the lots of its first blocks built over whole cut anew.
func _laid_by_hand(seed_value: int, lattice: StreetLattice) -> CityMap:
	var map := CityGenerator.generate(seed_value, lattice)
	var names := LAID.keys()
	for y in range(1, Tuning.CITY_BLOCKS.y - 1):
		for x in range(1, Tuning.CITY_BLOCKS.x - 1):
			var block := Vector2i(x, y)
			var rect := lattice.block_rect(block)
			if names.is_empty() or block == map.home_block_coordinate() or not _is_built_over(map, rect):
				continue
			var name: String = names.pop_front()
			_blocks[name] = rect
			_lay(map, rect, LAID[name])
	return map

func _is_built_over(map: CityMap, rect: Rect2i) -> bool:
	var tiles := 0
	for lot in map.building_lots():
		if lot.intersects(rect):
			if not rect.encloses(lot):
				return false
			tiles += lot.get_area()
	return tiles == rect.get_area()

func _lay(map: CityMap, rect: Rect2i, rows: Array) -> void:
	var lots: Array[Rect2i] = []
	for lot in map.building_lots():
		if not rect.encloses(lot):
			lots.append(lot)
	for row in 2:
		var x := rect.position.x
		var y := rect.position.y if row == 0 else rect.end.y - FRONT_DEPTH
		for house: Array in rows[row]:
			var lot := Rect2i(x, y, int(house[0]), rect.size.y - FRONT_DEPTH if row == 0 else FRONT_DEPTH)
			lots.append(lot)
			map.add_stretch_building(lot, {"district": house[2], "variant": house[3], "height": house[1],
					"condition": Building.Condition.LIVED_IN})
			x += int(house[0])
	map.set_building_lots(lots)

## Overrides roof_shadow_cases._plan.
func _plan(city: City) -> void:
	for name: String in _blocks:
		var rect: Rect2i = _blocks[name]
		var world := city.map().tile_rect_to_world(rect)
		_cases.append(Case.new(name, world.get_center() + Vector2(0.0, -2.0), Vector2(world.size.x + 40.0, 352.0),
				"the block of tiles %s, laid by hand" % rect))

## Overrides roof_shadow_cases._take_the_stills.
func _take_the_stills(city: City, player: Stroller) -> void:
	if _mode != "play":
		super(city, player)
		return
	if _frames < BOOT_FRAMES or _busy:
		return
	if _play_at == Vector2.INF:
		_play_at = _before_the_most_wall(city)
		player.reset_at(_play_at, Vector2.RIGHT)
		_frames = BOOT_FRAMES
	if _frames < BOOT_FRAMES + PLAY_SETTLE_FRAMES:
		return
	_busy = true
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_out.path_join("play.png"))
	print("SHADOWS_CASE play at ", _play_at)
	get_tree().quit(0)

## A spot on the sidewalk west of the block whose houses stand highest over the ones before them, beside the
## line the two rows meet at, counted in tiles of wall by the columns of the lots alone.
func _before_the_most_wall(city: City) -> Vector2:
	var best := Vector2.ZERO
	var most := 0
	var over := {}
	for back in city.buildings():
		for front in city.buildings():
			var a := back.lot_rect()
			var b := front.lot_rect()
			var shared := mini(a.end.x, b.end.x) - maxi(a.position.x, b.position.x)
			if a.end.y != b.position.y or shared <= 0 or back.is_on_home_block() or front.is_power_station():
				continue
			var block := Lattices.game().block_of(b.position)
			var rect := Lattices.game().block_rect(block)
			over[block] = int(over.get(block, 0)) + maxi(0, back.wall_tiles() - front.wall_tiles()) * shared
			if int(over[block]) > most and city.map().is_walkable(Vector2i(rect.position.x - 1, b.position.y)):
				most = over[block]
				var corner := city.map().tile_rect_to_world(Rect2i(rect.position.x, b.position.y, 1, 1)).position
				best = corner + Vector2(-20.0, 20.0)
	print("SHADOWS_PLAY %d tiles of wall over the houses before them" % most)
	return best
