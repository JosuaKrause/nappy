extends RefCounted
## `SoftArrival`: what comes in softly as a day begins. Watched through real process frames on two bare
## canvas items: held back they are drawn and not seen, they do not come on the frame they are told to but a
## moment after, together and never by a leap, and one that was never held back is left as it stands.

func run(t: TestRunner) -> void:
	await _test_they_wait_unseen_and_come_in_together_after_a_moment(t)
	await _test_what_was_not_held_back_is_there_at_once(t)

func _items(t: TestRunner, arrival: SoftArrival) -> Array[Node2D]:
	var items: Array[Node2D] = [Node2D.new(), Node2D.new()]
	for item in items:
		t.add_child(item)
		arrival.use(item)
	t.add_child(arrival)
	return items

func _test_they_wait_unseen_and_come_in_together_after_a_moment(t: TestRunner) -> void:
	var arrival := SoftArrival.new()
	var items := _items(t, arrival)
	arrival.hold_back()
	for _frame in 5:
		await t.get_tree().process_frame
	var held := items[0].modulate.a
	t.check(held > 0.007 and held < 0.02 and items[0].is_visible_in_tree(),
			"held back, they are drawn, over the share the renderer leaves out, and no eye sees them (%.3f)" % held)
	arrival.come_in()
	t.check(items[0].modulate.a == held, "told to come in, they do not on that call")
	var fps := Engine.max_fps
	Engine.max_fps = 60
	var began := Time.get_ticks_msec()
	var first_seen := -1
	var leap := 0.0
	var together := true
	var before := held
	while items[0].modulate.a < 1.0 and Time.get_ticks_msec() - began < 5000:
		await t.get_tree().process_frame
		var now := items[0].modulate.a
		together = together and items[1].modulate.a == now
		if now > held and first_seen < 0:
			first_seen = Time.get_ticks_msec() - began
		leap = maxf(leap, now - before)
		before = now
	Engine.max_fps = fps
	t.check(items[0].modulate.a == 1.0 and together, "they come in whole, all as one")
	t.check(first_seen > 100, "a moment after the day began (%d ms)" % first_seen)
	t.check(leap < 0.5, "and by no leap (the largest step %.2f)" % leap)
	for item in items:
		item.free()
	arrival.free()

func _test_what_was_not_held_back_is_there_at_once(t: TestRunner) -> void:
	var arrival := SoftArrival.new()
	var items := _items(t, arrival)
	arrival.come_in()
	for _frame in 3:
		await t.get_tree().process_frame
		t.check(items[0].modulate.a == 1.0, "a start that held nothing back has them there, on every frame")
	for item in items:
		item.free()
	arrival.free()
