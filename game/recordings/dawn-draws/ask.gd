extends SceneTree
## Asks the old game what the draws of a day's units ask and are answered. `ask.sh` beside it runs this and says how. The
## words after `--`: the folder the files go to, `small` or `large`, `--no-save`, so that no save of the player's is touched,
## and the seed of the one run to ask, where not all are wanted.

## The seeds with their sizes, the days whose units are drawn at the start, and one drawn on a walk; each run is one of the
## dawn recorder's sets (`game/recordings/dawn/record.gd`) in which she touches every step of the resistance. A walk of our
## own changes what the day leaves behind, so it is the last day of its run.
const TURNED := {"streets-up": "64,64", "streets-across": "96,208"}
const LARGER := {"block": "10x10", "streets-up": "80,128", "streets-across": "72,96"}
const LARGE := [
	[1000, {}, [1, 3, 5, 9, 11, 14], []],
	[4242, LARGER, [2, 8, 11, 13], []],
	[4243, TURNED, [4, 7], [12]],
	[1000, {}, [], [7]],
	[4242, LARGER, [], [10]],
]
const SMALL := [
	[1000, {}, [3], [11]],
	[4242, LARGER, [11], []],
]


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
	var script := load("res://game/recordings/dawn-draws/drawn.gd") as GDScript
	if script == null or not script.can_instantiate():
		quit(1)
		return
	for of: Array in (LARGE if words[1] == "large" else SMALL):
		if words.size() > 3 and words[3] != str(of[0]):
			continue
		var drawn: Array[int] = []
		drawn.assign(of[2] as Array)
		var walked: Array[int] = []
		walked.assign(of[3] as Array)
		var run: RefCounted = script.new()
		run.call("open_drawn", self, words[0], of[0], of[1], drawn, walked, words[1] == "small")
		var last := 0
		for day: int in drawn + walked:
			last = maxi(last, day)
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
		print("[draws] seed %d asked" % of[0])
	FileAccess.open(words[0].path_join("done"), FileAccess.WRITE).store_string("done")
	quit()
