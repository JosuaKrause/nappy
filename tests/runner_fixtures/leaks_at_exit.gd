extends RefCounted
## A suite that leaks a rendering-server item, held outside suite discovery like `engine_error.gd`
## and run only when named:
##
##     tools/test.sh runner_fixtures/leaks_at_exit.gd
##
## Its own check passes and the runner's count is clean, and the engine prints
## `WARNING: 1 RID of type "CanvasItem" was leaked.` as the process ends, after the runner's
## closing line, exiting 0. `tools/test.sh` must fail the run on that line and name it, and CI
## requires it to.

func run(t: TestRunner) -> void:
	var item := RenderingServer.canvas_item_create()
	t.check(item.is_valid(), "the fixture's own assertion passes with the item it never frees open")
