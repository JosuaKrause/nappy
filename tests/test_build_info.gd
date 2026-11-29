extends RefCounted
## `BuildInfo`: which channel names the release candidate. The reading is the one the page
## counter's gate (`GoatCounterOutbox.may_ever_send()`, `tests/test_visit_counter.gd`) and the
## save's file name (`GameSave.player_path()`, `tests/test_save.gd`) both rest on, so it is held
## here once, on the channels a build can actually carry: the one `tools/export-web.sh` bakes for
## the build of `main` at `/rc/`, the release's, and what a placeholder or a missing setting reads.


func run(t: TestRunner) -> void:
	_test_the_channel_the_export_bakes_for_rc_names_the_candidate(t)
	_test_nothing_else_a_build_can_carry_names_it(t)
	_test_a_working_tree_is_no_candidate_whatever_git_describes(t)

## `rc`, the channel the deploy's export of `main` bakes, is the release candidate. That
## `tools/export-web.sh` accepts and bakes exactly `BuildInfo`'s two channel names is held by
## `tools/test_cli_help.sh`, which reads both files.
func _test_the_channel_the_export_bakes_for_rc_names_the_candidate(t: TestRunner) -> void:
	t.check(BuildInfo.is_the_release_candidate("rc"),
		"rc, the channel the export bakes for the build of main at /rc/, is the release candidate")

func _test_nothing_else_a_build_can_carry_names_it(t: TestRunner) -> void:
	for channel: String in ["release", "", "unknown", "RC", "main", "v0.31.0-rc.1"]:
		t.check(not BuildInfo.is_the_release_candidate(channel),
			"%s is not the release candidate: a release, a placeholder or a version" % channel)

## **A developer's checkout is never the candidate**, whatever `git` describes: the save and the
## counter ask `exported_channel()`, which is the channel an export baked and, on a working tree
## like this run's, the placeholder `project.godot` carries, so the player's own save stays the
## release's.
func _test_a_working_tree_is_no_candidate_whatever_git_describes(t: TestRunner) -> void:
	t.check(not BuildInfo.is_the_release_candidate(BuildInfo.exported_channel()),
		"a working tree's exported channel (%s) is not the candidate, whatever git describes (%s)"
		% [BuildInfo.exported_channel(), BuildInfo.version_text()])
