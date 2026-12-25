class_name SteamLook
extends EventLook
## A blow of steam out of a grate in the floor of the escape's basement, from its model: wisps that come up while it
## warns, the cloud that shuts the passage while it blows, and its last puffs, which thin out once it is over
## (`LastPuffs`). **So one sees at any moment whether the way is shut**: rising, full from wall to wall, or thinning over an open
## passage.
##
## The pictures follow the blow's own clock (`EventInstance.age()`), so a paused game holds them. They are half the size they are drawn at, since steam is soft, and
## are filtered smooth for it. They stand on the grate, whose own picture is the room's (`BuildingRooms`), and sort by its middle: over her where she stands
## behind the grate, behind her where she waits before it.

## The box one picture fills about the grate's middle, in px.
const BOX := Rect2(-24.0, -74.0, 48.0, 84.0)

const _RISING := "illustrated/escape-basement/steam_rise_%d"
const _BLOWING := "illustrated/escape-basement/steam_%d"
const _THINNING := "illustrated/escape-basement/steam_end_%d"
## How many pictures there are of each, and how long one of them stands, in seconds: what comes up and what thins out
## goes half as fast as the blow. The first tenth of a second shows nothing yet.
const _RISING_PICTURES := 15
const _BLOWING_PICTURES := 16
const _THINNING_PICTURES := 15
const _BLOWING_FOR := 0.05
const _SLOWER_FOR := 0.1

## What is left in the air once the blow is over: a node of its own where the blow stands, hidden until `begin()`, which then
## plays the last pictures and frees itself, since the event is gone by then.
class LastPuffs extends Node2D:
	var _drawer: EventDrawer
	var _seconds := 0.0
	var _shown := 0

	func _init(drawer: EventDrawer) -> void:
		_drawer = drawer
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		visible = false
		set_physics_process(false)

	func begin() -> void:
		visible = true
		set_physics_process(true)

	func _enter_tree() -> void:
		_drawer.hold(BuildingRooms.GROUP)

	func _exit_tree() -> void:
		_drawer.let_go(BuildingRooms.GROUP)

	func _physics_process(delta: float) -> void:
		_seconds += delta
		var picture := int(_seconds / _SLOWER_FOR)
		if picture >= _THINNING_PICTURES:
			queue_free()
		elif picture != _shown:
			_shown = picture
			queue_redraw()

	func _draw() -> void:
		_drawer.paint(self, _THINNING % _shown, BOX)

## The picture a blow shows `age` seconds after its first wisp, none before there is one to see.
static func picture_at(age: float) -> String:
	var step := _step_at(age)
	if step == 0:
		return ""
	if step <= _RISING_PICTURES:
		return _RISING % (step - 1)
	return _BLOWING % (step - _RISING_PICTURES - 1)

## Which of its pictures a blow is at: 0 before the first, then those that come up, then the loop's.
static func _step_at(age: float) -> int:
	var rising := int(age / _SLOWER_FOR)
	if rising <= _RISING_PICTURES:
		return rising
	return _RISING_PICTURES + 1 + int(age / _BLOWING_FOR) % _BLOWING_PICTURES

## Overrides EventLook.build_nodes.
func build_nodes() -> void:
	event.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR

## Overrides EventLook._draw_figure.
func _draw_figure(canvas: CanvasItem) -> void:
	var picture := picture_at(event.age())
	if picture.is_empty():
		return
	_hold_the_page(BuildingRooms.GROUP)
	_drawer.paint(canvas, picture, BOX)

## The last puffs of this blow, from the first drawn frame it is in the tree, or null.
var _puffs: LastPuffs = null

## Puts the last puffs where it blows, to be there when it is over.
##
## Overrides EventLook.move_nodes.
func move_nodes(_redraw := false) -> void:
	if _puffs != null or _skip_draw or not event.is_inside_tree() or event.get_parent() == null:
		return
	_puffs = LastPuffs.new(_drawer)
	_puffs.name = "LastPuffs"
	event.add_beside_it(_puffs)
	_puffs.global_position = event.global_position
	_puffs.reset_physics_interpolation()

## Leaves the last puffs where it blew, once it has blown its time; a blow taken away before that leaves nothing.
##
## Overrides EventLook.release_nodes.
func release_nodes() -> void:
	super()
	if _puffs != null and is_instance_valid(_puffs):
		if event.is_gone():
			_puffs.begin()
		else:
			_puffs.queue_free()
	_puffs = null

## Which of its pictures it shows, for the key, in the place of a walking figure's step.
##
## Overrides EventLook._step_in_key.
func _step_in_key() -> int:
	return _step_at(event.age())

## Overrides EventLook._front_box.
func _front_box() -> Rect2:
	return BOX
