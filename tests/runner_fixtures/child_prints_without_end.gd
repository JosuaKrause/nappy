extends RefCounted
## A suite whose child process prints without end, held outside suite discovery like
## `engine_error.gd` and run only by name, with the log limit set low:
##
##     TEST_LOG_LIMIT_MB=1 tools/test.sh runner_fixtures/child_prints_without_end.gd
##
## The child is started as a suite that launches the game starts it (`OS.create_process`, which
## gives it a session of its own) and writes to the runner's own output, while the suite waits and
## prints nothing. `tools/test.sh` must stop the run at the limit, end the child with it and fail,
## and CI requires that. **What the child writes is bounded** (`ROUNDS`, after which it only waits),
## so a runner that does not end it fills no disk. POSIX only, as `tools/test.sh` is.

## A shell loop of one error line, about 100 KB a round: bounded at some 30 MB over half a minute.
## Its command line holds the sentinel's words, which is how CI looks for a child left behind.
const ROUNDS := 300
const SCRIPT := """i=0
while [ $i -lt %d ]; do
	yes 'ERROR: child_prints_without_end sentinel, not a real defect' | head -n 1600
	sleep 0.1
	i=$((i+1))
done
sleep 600"""

func run(t: TestRunner) -> void:
	var pid := OS.create_process("/bin/sh", PackedStringArray(["-c", SCRIPT % ROUNDS]))
	t.check(pid > 0, "the child is started")
	while true:
		OS.delay_msec(1000)
