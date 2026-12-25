extends RefCounted
## `CraneLoadSprite`: what hangs from the crane shows the pictures of its loop one after the other, a new one only when its clock has
## come to it, comes round to the first, keeps its place, and stands still while the scenery does not hold it or it is off the
## screen.

const RecordingSceneryDrawer := preload("res://tests/recording_scenery_drawer.gd")

## A screen that shows what it is told to.
class _Screen extends DrawnView:
	var shows_it := true

	## Overrides DrawnView.shows.
	func shows(_item: Node2D, _reach: Rect2) -> bool:
		return shows_it

func run(t: TestRunner) -> void:
	for loop: CraneLoad.Loop in [CraneLoad.tank(), CraneLoad.shadow()]:
		await _test_it_goes_round(t, loop)

## Begun shortly before the end of its loop, so that it comes round while it is watched.
func _test_it_goes_round(t: TestRunner, loop: CraneLoad.Loop) -> void:
	const FOOT := 118.0
	const PLACE := Vector2(300.0, 200.0)
	var library := AtlasLibrary.new()
	var recorder := RecordingSceneryDrawer.new()
	var screen := _Screen.new()
	var tint := Color(0.0, 0.0, 0.0, 0.5)
	var sprite := CraneLoadSprite.new(loop, FOOT, tint, CraneLoad.lasts() - 0.3, library, recorder, screen)
	sprite.position = PLACE + Vector2(0.0, FOOT)
	t.add_child(sprite)
	await _play(t, 0.6)
	var pictures: Array[Texture2D] = []
	for n in roundi(CraneLoad.lasts() / StreetLoop.SECONDS_A_PICTURE):
		pictures.append(library.region_by_number(loop.picture(n), sprite))
	var shown: Array[int] = []
	var in_place := true
	for laid in recorder.draws:
		var rect: Rect2 = laid.rect
		var texture: Texture2D = (laid.texture as WeakRef).get_ref()
		shown.append(pictures.find(texture))
		in_place = in_place and (sprite.position + rect.position).is_equal_approx(PLACE - loop.middle()) and laid.tint == tint
	t.check(in_place, "%s: the middle of the street lies where the table says, dyed as it is told" % loop.page())
	var forward := true
	for n in range(1, shown.size()):
		var step := posmod(shown[n] - shown[n - 1], pictures.size())
		forward = forward and step > 0 and step < 20
	t.check(forward and shown.size() > 1 and shown[0] >= pictures.size() - 7 and shown[-1] < 20,
			"%s: a drawing is always a later picture, and after the last comes the first (%s)" % [loop.page(), shown])
	screen.shows_it = false
	await _play(t, 0.1)
	t.check(await _drawings(t, recorder) == 0, "%s: off the screen it is not drawn again" % loop.page())
	screen.shows_it = true
	t.check(await _drawings(t, recorder) > 0, "%s: and back on it, it is" % loop.page())
	sprite.residence().set_resident(false)
	await _play(t, 0.1)
	t.check(await _drawings(t, recorder) == 0, "%s: nor while the scenery does not hold it" % loop.page())
	sprite.free()

## How many times it is drawn in a fifth of a second.
func _drawings(t: TestRunner, recorder: RecordingSceneryDrawer) -> int:
	var before := recorder.draws.size()
	await _play(t, 0.2)
	return recorder.draws.size() - before

func _play(t: TestRunner, seconds: float) -> void:
	var played := 0.0
	while played < seconds:
		await t.get_tree().process_frame
		played += t.get_process_delta_time()
