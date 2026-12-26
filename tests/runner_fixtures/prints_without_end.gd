extends RefCounted
## A suite that prints without end, held outside suite discovery like `engine_error.gd` and run
## only by name, with the log limit set low:
##
##     TEST_LOG_LIMIT_MB=1 tools/test.sh runner_fixtures/prints_without_end.gd
##
## It stands for a run that repeats one error every frame: it never returns. `tools/test.sh` must
## stop it at the limit, name it and fail, and CI requires that. **What it writes is bounded**
## (`LINES`, after which it only waits), so a runner that lets it run hangs, to be killed by the
## caller's own `timeout`, without filling a disk.

## About 6 MB of lines, several times the limit it is run under.
const LINES := 50000
const LINE := "ERROR: prints_without_end.gd sentinel, not a real defect: the same line again and again"

func run(t: TestRunner) -> void:
	for i in LINES:
		print(LINE)
	while true:
		OS.delay_msec(1000)
	t.check(false, "never reached")
