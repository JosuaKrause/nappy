extends RefCounted
## A suite whose one check fails on purpose, held outside suite discovery, that proves a `FAIL` line
## names the suite whose check failed. `run_tests.gd`'s `_discover` only walks the top of `tests/`,
## so this fixture runs only when named explicitly, and CI's step "A failed check must name its
## suite" does that and expects the run to fail:
##
##     tools/test.sh runner_fixtures/failing_check.gd
##
## It is not a probe and not a suite: it holds the one failure the step looks for.

const MESSAGE := "intentional failing_check.gd failure, not a real defect"

func run(t: TestRunner) -> void:
	t.check(false, MESSAGE)
