extends SceneTree
## Writes the live water's pictures at moments 50 ms apart, on no street, for a look beside `harbor.py`'s.
##
##     OUT=<folder> FROM=<first picture> COUNT=<pictures> godot --path . --script res://<this folder>/render.gd

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	var here: String = (get_script() as Script).resource_path.get_base_dir()
	var live_script: GDScript = load(here + "/live_water.gd")
	var live: Node = live_script.new(here)
	root.add_child(live)
	var first := int(OS.get_environment("FROM"))
	for n in range(first, first + int(OS.get_environment("COUNT"))):
		live.call("draw_at", n * 0.05)
		await process_frame
		await RenderingServer.frame_post_draw
		for title: String in ["picture", "stone"]:
			var view: SubViewport = live.call("view", title)
			view.get_texture().get_image().save_png("%s/%s_%04d.png" % [OS.get_environment("OUT"), title, n])
	quit()
