extends SceneTree
func _initialize() -> void:
	(load(OS.get_cmdline_user_args()[0]) as GDScript).call("go", self)
