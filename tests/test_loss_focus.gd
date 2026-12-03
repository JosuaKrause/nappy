extends RefCounted
## `LossFocus`: what a lost day's beat takes down and keeps. The sources are real
## `ExcitementSource`s with real rims and halos on plain bodies, the way the game's bodies hold
## them; what is read is the halo's colour and alpha as the shader gets them.

func run(t: TestRunner) -> void:
	await _test_the_cause_is_shown_in_colour_by_its_own_picture(t)
	await _test_the_cause_keeps_a_full_halo_and_the_rest_come_down(t)
	await _test_no_one_cause_takes_every_halo_down(t)

## A body with a source and a rim that lights a halo on demand.
class Thing extends Node2D:
	var excitement: ExcitementSource
	func lit(strength: float) -> EntityHalo:
		excitement.rim().set_strength(strength, Color.RED)
		return excitement.rim().entity_halo()

func _thing(t: TestRunner) -> Thing:
	var thing := Thing.new()
	thing.name = "Thing"
	t.add_child(thing)
	thing.excitement = ExcitementSource.new(thing)
	thing.excitement.use_rim(SourceRim.new(func() -> EntityHalo:
		var halo := EntityHalo.new(func(_canvas: CanvasItem) -> void: pass, func() -> float: return 0.0)
		thing.add_child(halo)
		return halo))
	return thing

func _alpha_of(halo: EntityHalo) -> float:
	var shown: Color = halo.get_instance_shader_parameter("halo_colour")
	return shown.a

func _test_the_cause_is_shown_in_colour_by_its_own_picture(t: TestRunner) -> void:
	var drawn: Array[int] = [0]
	var cause := Thing.new()
	cause.name = "Thing"
	t.add_child(cause)
	cause.position = Vector2(300.0, 200.0)
	cause.excitement = ExcitementSource.new(cause)
	cause.excitement.use_rim(SourceRim.new(func() -> EntityHalo:
		var halo := EntityHalo.new(func(_canvas: CanvasItem) -> void: drawn[0] += 1,
				func() -> float: return 0.0)
		cause.add_child(halo)
		return halo))
	var sources: Array[ExcitementSource] = [cause.excitement]
	var focus := LossFocus.new(sources, cause.excitement)
	focus.clear_to(1.0)
	var copy := focus.cause_copy()
	t.check(copy != null, "a loss with a cause gets its picture to show in colour")
	var halo := cause.excitement.rim().entity_halo()
	var shown: Color = halo.get_instance_shader_parameter("halo_colour")
	t.check(shown.is_equal_approx(Color(1.0, 1.0, 1.0, EntityHalo.MAX_ALPHA)),
			"its halo is a neutral white rim at full strength (%s)" % shown)
	var before := drawn[0]
	t.add_child(copy)
	await t.get_tree().process_frame
	await t.get_tree().process_frame
	t.check(drawn[0] > before, "the copy draws the cause's own body")
	var picture := copy.get_child(0) as Node2D
	t.check(picture.position.is_equal_approx(cause.position), "at the cause's place")
	copy.free()
	focus.restore()
	cause.free()
	var none := LossFocus.new(sources, null)
	none.clear_to(1.0)
	t.check(none.cause_copy() == null, "a loss with no one cause shows no picture")
	none.restore()

func _test_the_cause_keeps_a_full_halo_and_the_rest_come_down(t: TestRunner) -> void:
	var other := _thing(t)
	var cause := _thing(t)
	var lit := other.lit(0.5)
	for _frame in 20:
		await t.get_tree().physics_frame
	var before := _alpha_of(lit)
	t.check(before > 0.3, "another thing's halo is lit (%s)" % before)
	var sources: Array[ExcitementSource] = [other.excitement, cause.excitement]
	var focus := LossFocus.new(sources, cause.excitement)
	focus.clear_to(0.0)
	t.close_to(_alpha_of(lit), before, "nothing changes before the framing starts")
	focus.clear_to(0.5)
	t.close_to(_alpha_of(lit), before * 0.5, "the other halo is half down at half the ease")
	var cause_halo := cause.excitement.rim().entity_halo()
	t.check(cause_halo != null and absf(_alpha_of(cause_halo) - EntityHalo.MAX_ALPHA) < 0.001,
			"the cause, which had none, is lit in full")
	focus.clear_to(1.0)
	t.close_to(_alpha_of(lit), 0.0, "the other halo is gone at the end of the ease")
	t.close_to(_alpha_of(cause_halo), EntityHalo.MAX_ALPHA, "and the cause's stays at full strength")
	focus.restore()
	t.close_to(_alpha_of(lit), before, "everything but the cause comes back as it was")
	t.check(cause.excitement.rim().entity_halo() == null, "and the halo lit for the cause goes out")
	other.free()
	cause.free()

func _test_no_one_cause_takes_every_halo_down(t: TestRunner) -> void:
	var one := _thing(t)
	var lit := one.lit(0.5)
	for _frame in 20:
		await t.get_tree().physics_frame
	var sources: Array[ExcitementSource] = [one.excitement]
	var focus := LossFocus.new(sources, null)
	focus.clear_to(1.0)
	t.close_to(_alpha_of(lit), 0.0, "with no cause, every halo comes down")
	focus.restore()
	t.check(_alpha_of(lit) > 0.3, "and comes back")
	one.free()
