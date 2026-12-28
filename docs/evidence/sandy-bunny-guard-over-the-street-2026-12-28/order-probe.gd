extends SceneTree
# Which of two items on the warning layer (z 9) under a y-sorted parent is drawn over the other.

class Square extends Node2D:
	var color := Color.RED
	func _draw() -> void:
		draw_rect(Rect2(-20, -60, 40, 60), color)

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	for south_first: bool in [true, false]:
		var view := SubViewport.new()
		view.size = Vector2i(200, 200)
		view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		root.add_child(view)
		var street := Node2D.new()
		street.y_sort_enabled = true
		street.z_as_relative = false
		street.z_index = 7
		view.add_child(street)
		var man := Square.new()
		man.position = Vector2(100, 100)
		# As the stroller: a y-sorted node whose marks are a child on the warning layer.
		var her := Node2D.new()
		her.y_sort_enabled = true
		her.position = Vector2(100, 130)
		var mark := Square.new()
		mark.color = Color.BLUE
		mark.z_as_relative = false
		mark.z_index = 9
		her.add_child(mark)
		man.z_as_relative = false
		man.z_index = 9
		if south_first:
			street.add_child(her)
			street.add_child(man)
		else:
			street.add_child(man)
			street.add_child(her)
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var seen := view.get_texture().get_image().get_pixel(100, 80)
		print("south item added ", "first" if south_first else "second", ": the overlap is ",
				"the south one's" if seen.b > seen.r else "the north one's")
		view.queue_free()
	quit()
