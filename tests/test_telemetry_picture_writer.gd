extends RefCounted
## `TelemetryPictureWriter` alone: a picture handed to it is a whole PNG on disk once `finish()`
## has returned.

func run(t: TestRunner) -> void:
	_test_a_picture_is_on_disk_once_the_writer_is_finished(t)
	_test_many_pictures_are_all_whole_after_finish(t)
	_test_a_writer_that_has_finished_takes_more_pictures(t)

func _scratch(name: String) -> String:
	var dir := "user://picture-writer-test-%s-%d" % [name, Time.get_ticks_usec()]
	DirAccess.make_dir_recursive_absolute(dir)
	return dir

func _remove(dir: String) -> void:
	for file in DirAccess.get_files_at(dir):
		DirAccess.remove_absolute("%s/%s" % [dir, file])
	DirAccess.remove_absolute(dir)

func _picture(width: int, height: int) -> Image:
	var image := Image.create(width, height, false, Image.FORMAT_RGBA8)
	image.fill(Color(0.2, 0.4, 0.6))
	return image

func _test_a_picture_is_on_disk_once_the_writer_is_finished(t: TestRunner) -> void:
	var dir := _scratch("one")
	var writer := TelemetryPictureWriter.new()
	writer.write(_picture(64, 48), dir + "/shot.png")
	writer.finish()
	var back := Image.load_from_file(dir + "/shot.png")
	t.check(back != null and back.get_size() == Vector2i(64, 48),
			"a finished writer has left the whole picture it was given")
	_remove(dir)

## A finished writer holds no task of the first round: later pictures are written and a second finish
## returns, as the run log's writer does across the pictures of a sitting.
func _test_a_writer_that_has_finished_takes_more_pictures(t: TestRunner) -> void:
	var dir := _scratch("again")
	var writer := TelemetryPictureWriter.new()
	writer.write(_picture(40, 30), dir + "/first.png")
	writer.finish()
	var errors := EngineErrors.new()
	OS.add_logger(errors)
	writer.finish()
	OS.remove_logger(errors)
	t.check(errors.messages.is_empty(),
			"a second finish waits on no task of the first round: %s" % [errors.messages])
	writer.write(_picture(50, 30), dir + "/second.png")
	writer.finish()
	var first := Image.load_from_file(dir + "/first.png")
	var second := Image.load_from_file(dir + "/second.png")
	t.check(first != null and first.get_size() == Vector2i(40, 30)
			and second != null and second.get_size() == Vector2i(50, 30),
			"both rounds of pictures are whole after finishing twice")
	_remove(dir)

## What the engine reports while it is attached (`OS.add_logger()`): a wait on a task id it has already
## joined is an engine error, which a check reads rather than leaving it to fail the run.
class EngineErrors extends Logger:
	var messages := PackedStringArray()

	func _log_error(function: String, _file: String, _line: int, code: String,
			rationale: String, _editor_notify: bool, _error_type: int,
			_script_backtraces: Array[ScriptBacktrace]) -> void:
		messages.append("%s: %s %s" % [function, code, rationale])

func _test_many_pictures_are_all_whole_after_finish(t: TestRunner) -> void:
	var dir := _scratch("many")
	var writer := TelemetryPictureWriter.new()
	for i in 12:
		writer.write(_picture(32 + i, 32), "%s/shot-%d.png" % [dir, i])
	writer.finish()
	var whole := 0
	for i in 12:
		var back := Image.load_from_file("%s/shot-%d.png" % [dir, i])
		if back != null and back.get_size() == Vector2i(32 + i, 32):
			whole += 1
	t.check(whole == 12, "every picture handed over is whole once finished (%d of 12)" % whole)
	_remove(dir)
