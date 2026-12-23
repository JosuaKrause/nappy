extends RefCounted
## `FireLook`, the look of a burning building: which node the fire on a front is drawn on. What burns where is
## `BuildingFire`'s own suite, and how often it is drawn again `tests/test_event_redraw.gd`'s.
##
## The event is a real one before a front handed to it (`FakeCityFronts`), drawn over real frames through a
## recording drawer, since what is asked is where the node stands that the game's frames draw it on.

const DrawnEvent := preload("res://tests/drawn_event.gd")

## The foot of the wall, and the row's own feet on the sidewalk before it, half a tile out.
const FOOT := Vector2(284.0, 300.0)
const FEET := Vector2(300.0, 316.0)

func run(t: TestRunner) -> void:
	await _test_whoever_walks_along_the_wall_passes_before_the_fire(t)

## **The fire sorts at the wall it burns in, and not at the row's feet out on the sidewalk**: over the building,
## whose feet are the wall's foot, and under a walker with any room between the wall and the row, whom a burning
## shop drawn from the row's feet would cut in half. And what it draws lies on the wall all the same.
func _test_whoever_walks_along_the_wall_passes_before_the_fire(t: TestRunner) -> void:
	var fronts := FakeCityFronts.new()
	var open: Array[Vector2i] = [Vector2i(0, 4)]
	var shops: Array[Vector2] = [Vector2(64.0, 0.0)]
	fronts.behind = BuildingFacade.new(FOOT, 4, 4, open).with_shops(shops)
	var fire := await DrawnEvent.stand(t, Shipped.rows().by_id("burning_building"), false, null, null, FEET,
			Vector2.RIGHT, null, fronts)
	var shown := DrawnEvent.shown(fire).filter(func(entry: Dictionary) -> bool: return entry.kind != &"caret")
	var on_the_event := shown.filter(func(entry: Dictionary) -> bool: return entry.canvas == fire)
	t.check(shown.size() > 0 and on_the_event.is_empty(),
			"a fire on a front draws nothing at the row's own feet (%d of %d)" % [on_the_event.size(), shown.size()])
	for entry: Dictionary in shown:
		var at := (entry.canvas as Node2D).global_position
		if at.y <= FOOT.y or at.y >= FOOT.y + Tuning.PLAYER_BODY_RADIUS:
			t.check(false, "%s sorts just before the wall's foot (%s)" % [entry.picture, at])
	var shop := KitFire.shop()
	var laid := shown.filter(func(entry: Dictionary) -> bool:
		return range(KitFire.FRAMES).any(func(frame: int) -> bool:
			return entry.picture == String(shop.picture(frame))))
	t.check(laid.size() == 1 and (laid[0].rect as Rect2).position + (laid[0].canvas as Node2D).global_position
			== FOOT + shops[0] - shop.ground_point(), "and the burning shop lies on the shop in the wall")
	fire.free()
