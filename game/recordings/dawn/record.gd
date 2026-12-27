extends SceneTree
## Records the old game's dawns as files in the forms of `facts`. `record.sh` beside it says how it is run.
##
## The words after `--`: the set, `large`, `small` or `again`, the folder the files go to, which has to be there, and
## `--no-save`, so that no save of the player's is read or written.
##
## **The large set** is the cities of the 200 seeds `tests/test_generator.gd` checks, and every day of the runs of
## `_large_runs()`: seeds of the game's streets and seeds of other sizes a run may be started on, under each of three
## ways with the resistance. **The small set** is three days of each of two of them, checked in beside the tests of
## `facts`. **`again`** is ten dawns of the large set, which are recorded a second time and held to the first.

## The seeds `tests/test_generator.gd` checks: `_seed(index)` there.
const FIRST_SEED := 1000
const SEED_STEP := 7919
const CITIES := 200
## How many of them are played through, and the policy of each in turn.
const RUNS_ON_THE_GAMES_STREETS := 14
const POLICIES: Array[String] = ["all", "all", "every other day", "none"]
## Sizes other than the game's, each with a seed of its own so that no two files share a name: the player's choice of
## streets set wider, narrower and turned about, and blocks of another size.
const OTHER_SIZES: Array[Dictionary] = [
	{"block": "10x10", "streets-up": "80,128", "streets-across": "72,96"},
	{"streets-up": "64,64", "streets-across": "96,208"},
	{"streets-up": "96,160", "streets-across": "64,64"},
	{"block": "14x14", "tile": "28x28", "archways": "2"},
	{"block": "10x13"},
	{"block": "12x12", "streets-up": "72,96", "streets-across": "80,128"},
]
const OTHER_SEED := 4242
const RUN_LENGTH := 14


func _initialize() -> void:
	var words := OS.get_cmdline_user_args()
	if words.size() != 3 or not (words[0] in ["large", "small", "again"]) or not DirAccess.dir_exists_absolute(words[1]) \
			or words[2] != "--no-save":
		printerr("record.gd: takes a set, large, small or again, a folder that is there and --no-save")
		quit(2)
		return
	_record.call_deferred(words[0], words[1])


## Every run of the large set: `[seed, asked sizes, days written (all where empty), policy]`.
func _large_runs() -> Array[Array]:
	var runs: Array[Array] = []
	for index in OTHER_SIZES.size():
		runs.append([OTHER_SEED + index, OTHER_SIZES[index], [] as Array[int], POLICIES[index % POLICIES.size()]])
	for index in RUNS_ON_THE_GAMES_STREETS:
		runs.append([FIRST_SEED + index * SEED_STEP, {}, [] as Array[int], POLICIES[index % POLICIES.size()]])
	return runs


## The runs of the small set, two of the large one's: each plays up to the last day it writes, as the large set does.
## The days are picked to hold a lesson walk (1 and 2), streets a house may burn on (3), a park's fence with the
## region's walls (11, with a fallen tree and a cordon on the second run), a day after a mast is silenced (13) and fallen
## house fronts (11 and 13).
func _small_runs() -> Array[Array]:
	return [
		[FIRST_SEED, {}, [1, 3, 11] as Array[int], "all"],
		[OTHER_SEED, OTHER_SIZES[0], [2, 11, 13] as Array[int], "all"],
	]


## The runs of `again`: two days of each of five of the large set's runs, on other sizes and on the game's streets and
## under every way with the resistance. Each plays from day 1 as it does there.
func _runs_again() -> Array[Array]:
	var large := _large_runs()
	var picked: Array[Array] = []
	var days_of := {0: [4, 11], 3: [9, 14], 6: [6, 13], 8: [8, 12], 9: [2, 10]}
	for index: int in days_of:
		var days: Array[int] = []
		var named: Array = days_of[index]
		days.assign(named)
		var run := large[index].duplicate()
		run[2] = days
		picked.append(run)
	return picked


func _record(set_name: String, folder: String) -> void:
	# Loaded here and not above: the game's own classes name its autoloads, which are not there before.
	var run_script: GDScript = load("res://game/recordings/dawn/played_run.gd")
	var city_script: GDScript = load("res://game/recordings/dawn/dawn_file.gd")
	if not run_script.can_instantiate() or not city_script.can_instantiate():
		quit(1)
		return
	var sizes: Array[String] = []
	var came := {}
	var faults: Array[String] = []
	var runs := _small_runs()
	if set_name == "large":
		runs = _large_runs()
	elif set_name == "again":
		runs = _runs_again()
	var played := {}
	for spec in runs:
		var seed_value: int = spec[0]
		var asked: Dictionary = spec[1]
		var days: Array[int] = spec[2]
		var policy: String = spec[3]
		played[seed_value] = true
		sizes.append("%d %s" % [seed_value, JSON.stringify(asked)])
		var run: RefCounted = run_script.new()
		run.call("open", self, folder, seed_value, asked, days, policy)
		var run_faults: Array[String] = run.get("faults")
		if run_faults.is_empty():
			var last: int = days.back() if not days.is_empty() else RUN_LENGTH
			for day in range(1, last + 1):
				await run.call("play", day)
				run_faults = run.get("faults")
				var row_faults: Array[String] = run.call("row_faults")
				run_faults.append_array(row_faults)
				if not run_faults.is_empty():
					break
		faults.append_array(run_faults)
		var found: Dictionary = run.get("came")
		for what: String in found:
			var count: int = found[what]
			came[what] = int(came.get(what, 0)) + count
		await run.call("close")
		if not faults.is_empty():
			break
		print("[record] seed %d recorded" % seed_value)
	if set_name == "large" and faults.is_empty():
		var writer: RefCounted = city_script.new()
		for index in CITIES:
			var seed_value := FIRST_SEED + index * SEED_STEP
			if played.has(seed_value):
				continue
			var map: Variant = writer.call("on_the_games_sizes", seed_value)
			var file := FileAccess.open(folder.path_join("city-%d.json" % seed_value), FileAccess.WRITE)
			file.store_string(str(writer.call("written", map, seed_value)))
			file.close()
			sizes.append("%d {}" % seed_value)
		if faults.is_empty():
			print("[record] %d cities recorded" % CITIES)
	_store_lines(folder.path_join("cities.list"), sizes)
	var counted: Array[String] = []
	var names: Array = came.keys()
	names.sort()
	for what: String in names:
		counted.append("%s %d" % [what, int(came[what])])
	_store_lines(folder.path_join("came.list"), counted)
	_store_lines(folder.path_join("files.list"), _files_of(folder))
	for fault in faults:
		printerr("[record] FAULT: %s" % fault)
	if faults.is_empty():
		print("[record] done")
	quit(0 if faults.is_empty() else 1)


## Each file of a result in `folder` with the hash of its text (`String.hash()`, `base`'s `hash_text()`), by name, so
## that the set's reader notices a file that is gone, or that is not the one recorded under its name.
func _files_of(folder: String) -> Array[String]:
	var found: Array[String] = []
	var names := Array(DirAccess.get_files_at(folder))
	names.sort()
	for file_name: String in names:
		if file_name.ends_with(".json"):
			found.append("%s %d" % [file_name, FileAccess.get_file_as_string(folder.path_join(file_name)).hash()])
	return found


func _store_lines(path: String, lines: Array[String]) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string("".join(lines.map(func(line: String) -> String: return line + "\n")))
	file.close()
