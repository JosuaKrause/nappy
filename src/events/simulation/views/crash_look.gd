class_name CrashLook
extends SpreadLook
## The car crash (`CarCrash`): the two cars and everybody round them, each a slice at his own feet, so she passes before
## or behind each of them by where she walks. The steam rises on the front of the cars' slice, and what lies on the road
## is under everybody.
##
## **It goes by a clock of its own that knows nothing of her**, and no two crashes begin their round together. Somebody is
## drawn again when his own picture changes, and so is the steam, ten times a second; the cars are drawn once.
##
## The caret stands over the cars and not on the event's own canvas, which they would cover (`CarCrash.Scene.mark_foot()`),
## and the rim traces the cars, the one thing of the scene that is loud, from behind them.

## Who is drawn by each slice, whoever stands further up the screen first: the place in `CarCrash.Scene.people()`, or
## `_CARS`.
var _drawn_by: Array[int] = []
const _CARS := -1
## Which picture each of them shows.
var _shown: Array[String] = []
## The step of the scene's clock that was looked at last, and the picture of the steam that is drawn.
var _looked_at := -1
var _puff := ""

func _scene() -> CarCrash.Scene:
	return CarCrash.on(not event.runs_vertically())

## The scene's own time.
func _now() -> float:
	return event.clock() + event.idle_offset() * _scene().people()[0].round_seconds()

## The shadows on the event's own canvas, whose slices draw the rest; the cars alone on any other, which is a rim's.
##
## Overrides SpreadLook._draw_figure.
func _draw_figure(canvas: CanvasItem) -> void:
	if _stands_on(canvas):
		_cast()
	else:
		_draw_the_cars(canvas, Vector2.ZERO)

func _cast() -> void:
	if _shadow == null:
		_draw_body_shadow(event)
		return
	var scene := _scene()
	_shadow.cast_picture_more(scene.shadow(), -scene.middle_of_the_shadow())
	for one in scene.people():
		if one.has_shadows():
			_shadow.cast_picture_more(one.shadow(_now()), -one.middle_of_the_shadow())

func _draw_the_cars(canvas: CanvasItem, origin: Vector2) -> void:
	_lay(canvas, _scene().picture(), origin - _scene().middle())

func _lay(canvas: CanvasItem, picture: String, at: Vector2) -> void:
	_drawer.paint(canvas, picture, Rect2(at, EventPictures.native_size(picture)))

## Overrides SpreadLook._slice_plan.
func _slice_plan() -> PackedVector2Array:
	var scene := _scene()
	var feet := scene.feet()
	_drawn_by = [_CARS]
	_drawn_by.append_array(range(feet.size()))
	var line := func(who: int) -> float: return scene.front() if who == _CARS else feet[who].y
	_drawn_by.sort_custom(func(one: int, other: int) -> bool: return line.call(one) < line.call(other))
	var plan := PackedVector2Array()
	for who in _drawn_by:
		plan.append(Vector2(0.0, scene.front()) if who == _CARS else feet[who])
	return plan

## The cars' slice has a front, for the steam and the caret.
##
## Overrides SpreadLook._fill_the_slice.
func _fill_the_slice(slice: Slice, index: int) -> void:
	if _drawn_by[index] == _CARS:
		slice.add_front()

## Overrides SpreadLook.draw_the_slice.
func draw_the_slice(canvas: CanvasItem, index: int) -> void:
	var who := _drawn_by[index]
	if who == _CARS:
		_draw_the_cars(canvas, -_slice_feet[index])
		return
	var one := _scene().people()[who]
	_lay(canvas, one.picture(_now()), -_slice_feet[index] - one.middle())

## Overrides SpreadLook.draw_the_slice_front.
func draw_the_slice_front(canvas: CanvasItem, index: int) -> void:
	var steam := _scene().steam()
	_lay(canvas, steam.picture(_now()), -_slice_feet[index] - steam.middle())
	canvas.draw_set_transform(-_slice_feet[index])
	_draw_mark(canvas)
	canvas.draw_set_transform(Vector2.ZERO)

## Draws again who has turned to another picture, with the shadows, and the steam when it has: each on its own node, the
## others left as they are.
##
## Overrides EventLook._update_scenery.
func _update_scenery() -> void:
	var scene := _scene()
	var now := _now()
	if _slices.is_empty() or scene.steam().step_at(now) == _looked_at:
		return
	_looked_at = scene.steam().step_at(now)
	var people := scene.people()
	_shown.resize(people.size())
	var somebody_turned := false
	for who in people.size():
		var picture := people[who].picture(now)
		if picture == _shown[who]:
			continue
		_shown[who] = picture
		_slices[_drawn_by.find(who)].queue_redraw()
		somebody_turned = true
	if somebody_turned:
		event.queue_redraw()
	if scene.steam().picture(now) != _puff:
		_puff = scene.steam().picture(now)
		_slices[_drawn_by.find(_CARS)].redraw_front()

## Overrides EventLook._mark_has_its_own_node.
func _mark_has_its_own_node() -> bool:
	return not _slices.is_empty()

## Overrides EventLook._mark_foot.
func _mark_foot() -> Vector2:
	return _scene().mark_foot()

## The cars' slice: the rim is behind the cars it traces.
##
## Overrides SpreadLook.rim_holder.
func rim_holder() -> Node2D:
	var cars := _drawn_by.find(_CARS)
	if cars >= 0 and cars < _slices.size() and _slices[cars].is_inside_tree():
		return _slices[cars]
	return null

## Everything the scene draws, its people and the marks on the road.
##
## Overrides EventLook._front_box.
func _front_box() -> Rect2:
	var scene := _scene()
	var box := Rect2(-scene.middle_of_the_road(), EventPictures.native_size(scene.on_the_road()))
	box = box.merge(Rect2(-scene.steam().middle(), EventPictures.native_size(scene.steam().pictures()[0])))
	for one in scene.people():
		box = box.merge(Rect2(-one.middle(), EventPictures.native_size(one.pictures()[0])))
		box = box.merge(Rect2(-one.middle_of_the_shadow(), EventPictures.native_size(one.pictures()[0] + "_shadow")))
	return box

## The long shadows its node casts, and with none drawn (`--polygon-shadows`) the outlines of the bodies.
##
## Overrides EventLook.shadow_outlines.
func shadow_outlines(origin := Vector2.ZERO) -> Array[PackedVector2Array]:
	return _shadow.outlines(origin) if _shadow != null else super(origin)

## Overrides SpreadLook.build_nodes.
func build_nodes() -> void:
	super()
	if not _skip_draw:
		event.add_child(OnTheRoad.new(_drawer, _scene()))


## **What lies flat on the road**: a child of the event on the ground's own layer (`DrawLayer.Layer.GROUND`), under every
## shadow and everybody's feet, drawn once.
class OnTheRoad extends Node2D:
	var _drawer: EventDrawer
	var _scene: CarCrash.Scene

	func _init(drawer: EventDrawer, scene: CarCrash.Scene) -> void:
		_drawer = drawer
		_scene = scene
		name = "OnTheRoad"
		DrawLayer.draw_on(self, DrawLayer.Layer.GROUND)

	func _draw() -> void:
		var picture := _scene.on_the_road()
		_drawer.paint(self, picture, Rect2(-_scene.middle_of_the_road(), EventPictures.native_size(picture)))
