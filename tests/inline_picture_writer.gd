class_name InlinePictureWriter
extends TelemetryPictureWriter
## A picture writer that has the file on disk when `write()` returns, for a suite that reads the
## pictures a run log took back at once (the real writer's thread is
## `tests/test_telemetry_picture_writer.gd`'s).

## Overrides TelemetryPictureWriter.write.
func write(image: Image, path: String) -> void:
	if image.save_png(path) != OK:
		push_warning("could not write %s" % path)
