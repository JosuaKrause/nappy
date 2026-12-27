extends SceneTree
## Asks the old game what the street's judge answers in whole dawns. `ask.sh` beside it runs this and says how. The words
## after `--`: the folder the files go to, `small` or `large`, `--no-save`, so that no save of the player's is touched, and
## the seed of the one run to ask, where not all are wanted.

## The seeds with their sizes and the days written; each run is played from day 1, as the dawn recorder plays it.
const LARGE := [
	[4242, {}, [1, 5, 9, 14]],
	[4245, {}, [3, 7, 13]],
	[4247, {"block": "10x10", "streets-up": "80,128", "streets-across": "72,96"}, [2, 8, 12]],
]
const SMALL := [
	[4242, {}, [1, 9]],
]
## The seed whose escape city is asked too, in the small set alone, on a run of its own that plays no day.
const ESCAPE_SEED := 4242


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
	var script := load("res://game/recordings/street-judge/dawns.gd") as GDScript
	if script == null or not script.can_instantiate():
		quit(1)
		return
	for of: Array in (LARGE if words[1] == "large" else SMALL):
		if words.size() > 3 and words[3] != str(of[0]):
			continue
		var days: Array[int] = []
		var named: Array = of[2]
		days.assign(named)
		var run: RefCounted = script.new()
		run.call("open_judged", self, words[0], of[0], of[1], days, words[1] == "small")
		for day in range(1, days.max() + 1):
			var early: Array[String] = run.get("faults")
			if early.is_empty():
				await run.call("play", day)
		var faults: Array[String] = run.get("faults")
		var of_rows: Array[String] = run.call("row_faults")
		faults.append_array(of_rows)
		await run.call("close")
		if _stops_on(faults):
			return
	if words[1] == "small" and (words.size() <= 3 or words[3] == str(ESCAPE_SEED)):
		var run: RefCounted = script.new()
		run.call("open_judged", self, words[0], ESCAPE_SEED, {}, [] as Array[int], false)
		var faults: Array[String] = run.get("faults")
		if faults.is_empty():
			await run.call("play_the_escape")
		var of_rows: Array[String] = run.call("row_faults")
		faults.append_array(of_rows)
		await run.call("close")
		if _stops_on(faults):
			return
	FileAccess.open(words[0].path_join("done"), FileAccess.WRITE).store_string("done")
	quit()


## Says what went wrong and ends the asking, where anything did.
func _stops_on(faults: Array[String]) -> bool:
	for fault in faults:
		printerr("ask.gd: %s" % fault)
	if not faults.is_empty():
		quit(1)
	return not faults.is_empty()
