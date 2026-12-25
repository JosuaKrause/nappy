extends RefCounted
## The man who walks his dog, as he is drawn (`DogWalkerLook`): where the dog walks from him, how it goes round a corner
## with him, and when it barks. Asked of a real event, stepped as its manager steps it and drawn over real frames through a
## recording drawer, since where the dog is comes of the ground the two covered.

const STEP := 1.0 / 60.0
const DrawnEvent := preload("res://tests/drawn_event.gd")
const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")
const DOG := "illustrated/walked-dog/"
const MAN := "illustrated/dog-walker/"
## How far a figure is drawn from its own ground at the most, there and back, in px (`ModelledFigure.off_his_ground()`).
const OFF_ITS_GROUND := 1.5

func run(t: TestRunner) -> void:
	await _test_the_dog_goes_round_a_corner_with_him(t)
	await _test_the_dog_barks_when_its_noise_is_loudest(t)
	await _test_the_dog_is_ahead_of_him(t)

## Round a corner the dog comes from its old place ahead of him to its new one over the ground he covers, and never
## jumps: no step of it is longer than its own pace allows.
func _test_the_dog_goes_round_a_corner_with_him(t: TestRunner) -> void:
	var walker := _walking(t, PackedVector2Array([Vector2.ZERO, Vector2(60.0, 0.0), Vector2(60.0, 160.0)]))
	await DrawnEvent.frames(t)
	var was := _place_of(walker, DOG)
	var longest := 0.0
	var ground := walker.path_travelled()
	for i in 200:
		walker.step(STEP * 2.0)
		await DrawnEvent.frames(t)
		var now := _place_of(walker, DOG)
		var walked := walker.path_travelled() - ground
		ground = walker.path_travelled()
		longest = maxf(longest, was.distance_to(now) - walked * (1.0 + DogWalkerLook.COMES_ROUND))
		was = now
	t.check(walker.facing_now().is_equal_approx(Vector2.DOWN), "he has turned the corner")
	t.check(longest <= 2.0 * OFF_ITS_GROUND, "his dog never jumped (%.1f px further than it can go)" % longest)
	var from_him := was - _place_of(walker, MAN)
	t.check(from_him.y > 14.0, "and is ahead of him again (%s)" % from_him)
	walker.free()

func _test_the_dog_barks_when_its_noise_is_loudest(t: TestRunner) -> void:
	var walker := _walking(t, PackedVector2Array([Vector2.ZERO, Vector2(600.0, 0.0)]))
	var quiet := 0
	var loud := 0
	var wrong := 0
	for i in 160:
		walker.step(STEP * 2.0)
		await DrawnEvent.frames(t)
		var share := walker.current_intensity() / walker.peak()
		var barks := _picture_of(walker, DOG).contains("bark")
		loud += 1 if barks else 0
		quiet += 0 if barks else 1
		wrong += 1 if barks and share < 0.8 else 0
	t.check(loud > 0 and quiet > loud, "it barks now and then (%d of %d)" % [loud, loud + quiet])
	t.check(wrong == 0, "and only near the top of its noise (%d not)" % wrong)
	walker.free()

## Whichever way he goes.
func _test_the_dog_is_ahead_of_him(t: TestRunner) -> void:
	for sector in 8:
		var way := EightDirection.way(sector)
		var walker := _walking(t, PackedVector2Array([Vector2.ZERO, way * 200.0]))
		walker.step(STEP)
		await DrawnEvent.frames(t)
		var from_him := _place_of(walker, DOG) - _place_of(walker, MAN)
		t.check(from_him.dot(way) > 14.0 and DogWalkerLook.box().has_point(from_him),
				"going %s his dog is ahead of him, and in the box he is put down by (%s)" % [GroundShadow.WAYS[sector], from_him])
		walker.free()

func _walking(t: TestRunner, route: PackedVector2Array) -> EventInstance:
	var instance := EventInstance.new()
	instance.setup(Shipped.rows().by_id("dog_walker"), route[0], route, Vector2.RIGHT,
			EventSurroundings.new().reading(Shipped.rows()).on(WorldMap.open_ground())
			.drawing_through(DrawnEvent.recording(instance, RecordingEventDrawer.new(null))))
	t.add_child(instance)
	return instance

func _picture_of(instance: EventInstance, folder: String) -> String:
	return String(_drawn(instance, folder).get("picture", ""))

## Where on the map the ground under the figure of `folder` were last drawn.
func _place_of(instance: EventInstance, folder: String) -> Vector2:
	var entry := _drawn(instance, folder)
	var foot: Vector2 = entry["foot"]
	var figure := ModelledFigure.walked_dog() if folder == DOG else ModelledFigure.dog_walker()
	return instance.global_position + foot - figure.foot()

func _drawn(instance: EventInstance, folder: String) -> Dictionary:
	for entry in DrawnEvent.shown(instance):
		if entry.canvas == instance and String(entry.picture).begins_with(folder):
			return entry
	return {}
