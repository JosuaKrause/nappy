extends SceneTree
## Asks the old game what each phase of a dawn asks and leaves behind. `ask.sh` beside it runs this and says how. The words
## after `--`: the folder the files go to, the one its own scripts go to, `small` or `large`, `--no-save`, so that no save
## of the player's is touched, and the seed of the one run to ask, where not all are wanted.

## The runs are the dawn recorder's.
const Recorder := preload("res://game/recordings/dawn/record.gd")


func _initialize() -> void:
	_ask.call_deferred()


func _ask() -> void:
	# In a checkout whose sheets are not baked trees have no body, silently, and the city made here is another one.
	if OS.execute(ProjectSettings.globalize_path("res://tools/bake-atlases.sh"), ["--check"]) != 0:
		printerr("ask.gd: the sheets are not baked here, or not all of them: run tools/check.sh. Nothing was asked.")
		quit(1)
		return
	var words := OS.get_cmdline_user_args()
	# Loaded here and not above: the game's own classes name its autoloads, which are not there before.
	var script: GDScript = load("res://game/recordings/dawn-phases/phases.gd")
	if script == null or not script.can_instantiate():
		quit(1)
		return
	var runs: Array[Array] = _runs(words[2] == "large")
	for of: Array in runs:
		if words.size() > 4 and words[4] != str(of[0]):
			continue
		var days: Array[int] = []
		days.assign(of[2] as Array)
		var run: RefCounted = script.new()
		run.call("open_phases", self, words[0], words[1], of[0], of[1], days, of[3])
		var last: int = days.max()
		for day in range(1, last + 1):
			var early: Array[String] = run.get("faults")
			if early.is_empty():
				await run.call("play", day)
		var faults: Array[String] = run.get("faults")
		var of_rows: Array[String] = run.call("row_faults")
		faults.append_array(of_rows)
		await run.call("close")
		if not faults.is_empty():
			for fault in faults:
				printerr("ask.gd: %s" % fault)
			quit(1)
			return
	FileAccess.open(words[0].path_join("done"), FileAccess.WRITE).store_string("done")
	quit()


## The seeds, each with its place in the recorder's list and the days asked about, so that its sizes and what she does in the
## parks are the recorder's. The large set has the three day 13s in which the pictures' boxes, which no recorded dawn has,
## decide where a roadblock stands.
func _runs(is_large: bool) -> Array[Array]:
	var runs: Array[Array] = [
		[Recorder.FIRST_SEED, {}, [1, 3, 11], _policy(0)],
		[Recorder.OTHER_SEED, Recorder.OTHER_SIZES[0], [2, 11, 13], _policy(0)],
	]
	if is_large:
		runs.append([Recorder.OTHER_SEED + 1, Recorder.OTHER_SIZES[1], [5, 13], _policy(1)])
		runs.append([Recorder.OTHER_SEED + 3, Recorder.OTHER_SIZES[3], [9, 13], _policy(3)])
		runs.append([Recorder.FIRST_SEED + 13 * Recorder.SEED_STEP, {}, [6, 13, 14], _policy(13)])
	return runs


func _policy(index: int) -> String:
	return Recorder.POLICIES[index % Recorder.POLICIES.size()]
