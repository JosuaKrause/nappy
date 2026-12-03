extends RefCounted
## `LossFocus`: what a lost day's beat takes down and keeps. The sources, the rims, the halos
## and her are fakes that record what they are told, and the edge badges' layer is a real
## `CanvasLayer` whose visibility is read (the halo's own eased drawing is
## `tests/test_halo.gd`'s, the caret's `tests/test_excitement_source.gd`'s, the exclamation mark's
## `tests/test_danger.gd`'s), so what is read here is what `LossFocus` asked of each and when.

func run(t: TestRunner) -> void:
	await _test_the_cause_is_shown_in_colour_by_its_own_picture(t)
	_test_the_cause_keeps_a_full_white_halo_and_the_rest_come_down(t)
	_test_no_one_cause_takes_every_halo_down(t)
	_test_every_caret_her_mark_and_the_edge_badge_come_down_and_go_back(t)
	await _test_a_cause_whose_rim_a_band_carries_is_still_marked(t)

## A halo that records what it is told.
class RecordingHalo extends EntityHalo:
	var dimmed_to := 1.0
	var pinned_with: Variant = null
	var pins := 0
	var unpins := 0

	func _init(draw_body := func(_canvas: CanvasItem) -> void: pass) -> void:
		super(draw_body, func() -> float: return 0.0)

	## Overrides EntityHalo.dim_to.
	func dim_to(share: float) -> void:
		dimmed_to = share

	## Overrides EntityHalo.pin_full.
	func pin_full(colour: Color) -> void:
		pinned_with = colour
		pins += 1

	## Overrides EntityHalo.unpin.
	func unpin() -> void:
		unpins += 1

## A rim holding a recording halo, lit on demand like the game's.
class FakeRim extends SourceRim:
	var halo: RecordingHalo = null
	var carried_by_a_band := false
	var strengths: Array[float] = []
	var parent: Node2D

	func _init(the_parent: Node2D) -> void:
		super(func() -> EntityHalo: return null)
		parent = the_parent

	## Overrides SourceRim.set_strength.
	func set_strength(strength: float, _colour: Color) -> void:
		strengths.append(strength)
		if strength > 0.0 and halo == null:
			halo = RecordingHalo.new()
			parent.add_child(halo)
		elif strength <= 0.0 and halo != null:
			halo.free()
			halo = null

	## Overrides SourceRim.entity_halo.
	func entity_halo() -> EntityHalo:
		return null if carried_by_a_band else halo

	## Overrides SourceRim.held_halo.
	func held_halo() -> EntityHalo:
		return halo

## A source that records its caret being taken down.
class FakeSource extends ExcitementSource:
	var caret_muted := false

	## Overrides ExcitementSource.mute_caret.
	func mute_caret(muted: bool) -> void:
		caret_muted = muted

## She, who records her exclamation mark being taken down.
class FakeHer extends Stroller:
	var alert_muted := false

	## Overrides Stroller.mute_alert.
	func mute_alert(muted: bool) -> void:
		alert_muted = muted

class Thing extends Node2D:
	var excitement: FakeSource
	var rim: FakeRim

func _thing(t: TestRunner, lit: bool) -> Thing:
	var thing := Thing.new()
	thing.name = "Thing"
	t.add_child(thing)
	thing.excitement = FakeSource.new(thing)
	thing.rim = FakeRim.new(thing)
	thing.excitement.use_rim(thing.rim)
	if lit:
		thing.rim.set_strength(0.5, Color.RED)
	return thing

func _sources(things: Array[Thing]) -> Array[ExcitementSource]:
	var sources: Array[ExcitementSource] = []
	for thing in things:
		sources.append(thing.excitement)
	return sources

func _test_the_cause_keeps_a_full_white_halo_and_the_rest_come_down(t: TestRunner) -> void:
	var other := _thing(t, true)
	var cause := _thing(t, true)
	var focus := LossFocus.new(_sources([other, cause]), cause.excitement)
	focus.clear()
	t.close_to(other.rim.halo.dimmed_to, 0.0, "another thing's halo comes down")
	t.close_to(cause.rim.halo.dimmed_to, 1.0, "the cause's is not dimmed")
	t.check(cause.rim.halo.pinned_with == Color.WHITE, "the cause's halo is pinned full, neutral white")
	t.check(other.rim.halo.pins == 0, "and no other halo is")
	focus.restore()
	t.close_to(other.rim.halo.dimmed_to, 1.0, "everything but the cause comes back as it was")
	t.check(cause.rim.halo.unpins == 1, "and the cause's halo is let go")
	other.free()
	cause.free()
	var unlit := _thing(t, false)
	var focus_two := LossFocus.new(_sources([unlit]), unlit.excitement)
	focus_two.clear()
	t.check(unlit.rim.halo != null and unlit.rim.halo.pinned_with == Color.WHITE,
			"a cause that had no halo is lit for the beat, white")
	focus_two.restore()
	t.check(unlit.rim.halo == null, "and the halo lit for it goes out")
	unlit.free()

func _test_no_one_cause_takes_every_halo_down(t: TestRunner) -> void:
	var one := _thing(t, true)
	var focus := LossFocus.new(_sources([one]), null)
	focus.clear()
	t.close_to(one.rim.halo.dimmed_to, 0.0, "with no cause, every halo comes down")
	t.check(focus.cause_copy() == null, "and no picture is shown in colour")
	focus.restore()
	t.close_to(one.rim.halo.dimmed_to, 1.0, "and comes back")
	one.free()

func _test_every_caret_her_mark_and_the_edge_badge_come_down_and_go_back(t: TestRunner) -> void:
	var other := _thing(t, false)
	var cause := _thing(t, true)
	var her := FakeHer.new()
	var edge := CanvasLayer.new()
	t.add_child(edge)
	var focus := LossFocus.new(_sources([other, cause]), cause.excitement, her, edge)
	t.check(not other.excitement.caret_muted and not her.alert_muted and edge.visible,
			"nothing is down before the beat")
	focus.clear()
	t.check(other.excitement.caret_muted, "another thing's caret comes down")
	t.check(cause.excitement.caret_muted, "and the cause's too")
	t.check(her.alert_muted, "her exclamation mark comes down")
	t.check(not edge.visible, "and the screen-edge badges")
	focus.restore()
	t.check(not other.excitement.caret_muted and not cause.excitement.caret_muted,
			"the carets come back")
	t.check(not her.alert_muted, "her mark comes back")
	t.check(edge.visible, "and the badges")
	edge.visible = false
	var hidden := LossFocus.new(_sources([other]), null, her, edge)
	hidden.clear()
	hidden.restore()
	t.check(not edge.visible, "a badge layer that was hidden before the beat stays hidden after it")
	edge.free()
	her.free()
	other.free()
	cause.free()

func _test_a_cause_whose_rim_a_band_carries_is_still_marked(t: TestRunner) -> void:
	var cause := _thing(t, true)
	# A roadblock whose guard has left: the rim answers no halo of its own, the band's is held.
	cause.rim.carried_by_a_band = true
	var focus := LossFocus.new(_sources([cause]), cause.excitement)
	focus.clear()
	t.check(cause.rim.halo.pinned_with == Color.WHITE, "the band's halo is pinned full, white")
	var copy := focus.cause_copy()
	t.check(copy != null, "and its picture is shown in colour")
	focus.restore()
	t.check(cause.rim.halo.unpins == 1, "and let go after the beat")
	t.check(cause.rim.strengths.size() == 1, "the cause's rim is not lit a second time")
	cause.free()

func _test_the_cause_is_shown_in_colour_by_its_own_picture(t: TestRunner) -> void:
	var cause := _thing(t, false)
	cause.position = Vector2(300.0, 200.0)
	var drawn: Array[int] = [0]
	cause.rim.halo = RecordingHalo.new(func(_canvas: CanvasItem) -> void: drawn[0] += 1)
	cause.add_child(cause.rim.halo)
	var focus := LossFocus.new(_sources([cause]), cause.excitement)
	focus.clear()
	var copy := focus.cause_copy()
	t.check(copy != null, "a loss with a cause gets its picture to show in colour")
	var before := drawn[0]
	t.add_child(copy)
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	t.check(drawn[0] > before, "the copy draws the cause's own body")
	var picture := copy.get_child(0) as Node2D
	t.check(picture.position.is_equal_approx(cause.position), "at the cause's place")
	focus.restore()
	t.check(not is_instance_valid(copy), "and it is gone when the beat ends")
	cause.free()
