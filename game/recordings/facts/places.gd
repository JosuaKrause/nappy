extends RefCounted
## What the old game answers of ground a body shuts (`ShutGround`) and of a picture's box beside a vehicle's
## (`DrawnBoxes.Drawn`), for `game/crates/facts/tests/old_game`. 

const Asking := preload("../base/asking.gd")
const Inputs := Asking.Inputs
const Answers := Asking.Answers


func record(folder: String, is_large: bool) -> void:
	var asking := Asking.new(folder.path_join("places.answers"), 20000 if is_large else 40)
	asking.ask("shut ground", _shut_ground)
	asking.ask("tiles of shut ground", _tiles, 10)
	asking.ask("pictures' boxes", _boxes)
	asking.close()


## Up to three discs and two rectangles, near enough to meet and with parts of a pixel.
func _ground(i: Inputs) -> ShutGround:
	var discs: Array[Vector3] = []
	var rects: Array[Rect2] = []
	for _one in i.whole(0, 3):
		var x := i.between(4000.0, 4300.0)
		var y := i.between(3000.0, 3300.0)
		var radius := i.between(0.0, 90.0)
		discs.append(Vector3(x, y, radius))
	for _one in i.whole(0, 2):
		rects.append(_rect(i))
	return ShutGround.new(discs, rects)


func _rect(i: Inputs) -> Rect2:
	var x := i.between(4000.0, 4300.0)
	var y := i.between(3000.0, 3300.0)
	var wide := i.between(0.0, 160.0)
	var deep := i.between(0.0, 90.0)
	return Rect2(x, y, wide, deep)


func _point(i: Inputs) -> Vector2:
	var x := i.between(3950.0, 4400.0)
	var y := i.between(2950.0, 3400.0)
	return Vector2(x, y)


func _shut_ground(i: Inputs, o: Answers) -> void:
	var ground := _ground(i)
	var other := _ground(i)
	var strip := _rect(i)
	var reach := i.between(0.0, 60.0)
	o.yes(ground.is_empty())
	o.yes(ground.overlaps(other))
	o.number(ground.widest_way_through(strip, Vector2.RIGHT))
	o.number(ground.widest_way_through(strip, Vector2.DOWN))
	o.rect(ground.box())
	o.rect(ground.box(reach))
	for _one in 4:
		var point := _point(i)
		o.yes(ground.is_within(point, reach))
		o.yes(ground.is_within(point, 0.0))
	var by := _point(i) - Vector2(4000.0, 3000.0)
	var moved := ground.moved(by)
	o.rect(moved.box())
	for disc in moved.as_discs():
		o.number(disc.x)
		o.number(disc.y)
		o.number(disc.z)


func _tiles(i: Inputs, o: Answers) -> void:
	var ground := _ground(i)
	var tiles := ground.tiles_within(TileGrid.even(), i.between(0.0, 40.0))
	o.whole(tiles.size())
	for tile in tiles:
		o.cell(tile)


func _boxes(i: Inputs, o: Answers) -> void:
	var person := _rect(i)
	var at := i.between(3000.0, 3300.0)
	var share := i.share()
	var vehicle := _rect(i)
	var low := i.between(3000.0, 3400.0)
	o.yes(DrawnBoxes.Drawn.new(person, at, share).is_hidden_by(DrawnBoxes.Drawn.new(vehicle, low)))
