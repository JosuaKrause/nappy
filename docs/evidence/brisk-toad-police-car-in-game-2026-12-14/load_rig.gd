extends RefCounted
static func go(tree: SceneTree) -> void:
	await tree.process_frame
	for group: StringName in [EventPictures.ATLAS_GROUP, GroundShape.SHADOW_GROUP]:
		var times: Array[float] = []
		for i in 25:
			var atlas := AtlasLibrary.new()
			var from := Time.get_ticks_usec()
			atlas.acquire(group)
			RenderingServer.force_sync()
			times.append((Time.get_ticks_usec() - from) / 1000.0)
			atlas.release(group)
			await tree.process_frame
			await tree.process_frame
		times.sort()
		print("LOAD %s median %.2f ms, fastest %.2f" % [group, times[12], times[0]])
	print("VRAM %.2f MiB" % (RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1048576.0))
	tree.quit()
