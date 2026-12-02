class_name TelemetryPictureWriter
extends RefCounted
## Writes the run log's pictures to disk off the main thread. Encoding a window-sized frame as a
## PNG takes tens of milliseconds, and `Telemetry` writes one the moment a chase starts, a mark is
## touched or a day is lost, which is a moment she is walking: encoded on the main thread it is a
## frame as long as the encode, in the idle time after the draw, where a frame record shows it as
## `wait`. The readback of the viewport stays on the main thread, since only that thread may ask the
## renderer; the encode and the file write run on the engine's worker pool. A day's map (`Telemetry.write_map()`)
## is drawn on the main thread and encoded here the same way. The Web build has no
## threads, so there the pool runs the task on the calling thread and the picture is written before
## `write()` returns.
##
## A picture is **not on disk when `write()` returns**, only once `finish()` has: the writer joins
## every task it started when it is told to (`Telemetry` does as it leaves the tree), so a run that
## ends a moment after a picture was taken still leaves a whole file.

## The worker pool's ids of the writes not yet joined.
var _tasks: Array[int] = []

## Starts writing `image` to `path`. The image is the caller's copy of the frame (a readback is
## one), and the caller keeps no use of it afterwards.
func write(image: Image, path: String) -> void:
	_join_finished()
	_tasks.append(WorkerThreadPool.add_task(_save.bind(image, path), false,
			"telemetry picture"))

## Returns once every picture handed to `write()` is on disk.
func finish() -> void:
	for id in _tasks:
		WorkerThreadPool.wait_for_task_completion(id)
	_tasks.clear()

## Joins the writes already done, so a long run does not hold a task id for every picture it took.
func _join_finished() -> void:
	var running: Array[int] = []
	for id in _tasks:
		if WorkerThreadPool.is_task_completed(id):
			WorkerThreadPool.wait_for_task_completion(id)
		else:
			running.append(id)
	_tasks = running

static func _save(image: Image, path: String) -> void:
	if image.save_png(path) != OK:
		push_warning("telemetry: could not write %s" % path)
