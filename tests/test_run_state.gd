extends RefCounted
## The run's state kept in one registered list (`RunStateRegistry` of `RunSubState` parts) — see
## docs/ARCHITECTURE.md, "The run's state".
##
## **Save compatibility is held against a file main wrote.** `tests/fixtures/
## run_state_saved_by_main.json` is the file `GameSave.write()` leaves of the run `run_state_scenario.gd`
## builds, and of the same run after a lost day, dumped on commit e1cc7c7f — the build that kept
## every field by hand in `GameState`, the `_dawn_*` copies and
## `RunStateRegistry.run_data()` — by a throwaway probe that ran the scenario under `tools/test.sh`. The
## suite replays the scenario on this build and expects the same bytes (everything but the `build`
## string), loads the fixture and expects the same run back, and loses a day from the loaded run
## and expects the same give-back.
##
## **The fixture is the old-save check and stays as it is.** It is a save written before the parts
## existed, and what it proves is that such a save still loads and gives back the same. When the
## save format next changes on purpose, this fixture is not regenerated from the new build (that
## would erase what it proves): the comparisons that no longer hold are narrowed to the keys the
## fixture holds, and a new fixture is added for the new format with its own provenance line.
##
## Every check makes a fresh `RunState` of its own and hands it to the part it tests; nothing global is
## read, so nothing is put back.

const SCENARIO := preload("res://tests/fixtures/run_state_scenario.gd")
const FIXTURE_PATH := "res://tests/fixtures/run_state_saved_by_main.json"
const _SCRATCH_PATH := "user://test_run_state_scratch.json"

## The save under test, at a scratch path.
var _save := GameSave.new(_SCRATCH_PATH)

## A fresh run in `run_seed`, handed to what a check tests.
func _fresh(run_seed: int) -> RunState:
	var run := RunState.new()
	run.start_run(run_seed)
	return run

## An owner holding one part, for the check that a part left off the list is caught.
class FakeOwner:
	extends RefCounted
	var part := RunHeader.new()

func run(t: TestRunner) -> void:
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FIXTURE_PATH))

	_test_the_scenario_writes_what_main_wrote(t, fixture)
	_test_a_loss_gives_back_what_main_gave_back(t, fixture)
	_test_a_save_written_by_main_loads_and_resumes(t, fixture)
	_test_a_lost_day_from_a_loaded_save_gives_back_what_main_gave_back(t, fixture)
	_test_the_registry_lists_every_part_the_state_declares(t)
	_test_a_part_left_off_the_list_is_caught(t)
	_test_every_part_gives_back_what_it_photographed(t)
	_test_every_part_declares_each_field_once_in_its_data(t)
	_test_every_part_round_trips_through_json(t)

	_with_saving(func() -> void: _save.clear())
	_save.free()

## `callable` run as a windowed release run, which saves, against the scratch file `run()` set.
func _with_saving(callable: Callable) -> void:
	_save.configure(RunConfig.parse(PackedStringArray(), "", false, false, {}, false))
	callable.call()
	_save.configure(null)

## What the scratch file resumes into `run`, `{}` when nothing.
func _resumed_from_the_scratch_file(run: RunState) -> Dictionary:
	var resumed := [{}]
	_with_saving(func() -> void: resumed[0] = _save.try_resume(run))
	return resumed[0]

## What the save writes for `run`, as the scratch file holds it: parsed back from the file
## `GameSave.write()` leaves, `day_under_way` as given.
func _written_for(run: RunState, day_under_way: bool) -> Dictionary:
	var written := [{}]
	_with_saving(func() -> void:
		_save.write(run, day_under_way)
		written[0] = JSON.parse_string(FileAccess.get_file_as_string(_SCRATCH_PATH)))
	return written[0]

## Everything the file holds but the build that wrote it, the `format_version` (the fixture holds
## the number its save had then), `last_day_seconds`, `reloaded_mid_day` and `hints`, keys the fixture's
## older format lacks (the header loads a save without
## `last_day_seconds` as none, which `test_save.gd`
## holds, and the hint ledger loads a save without `hints` as none shown, which
## `test_hint_ledger.gd` holds), so the comparison is narrowed to the keys the fixture holds.
func _without_build(file: Dictionary) -> Dictionary:
	var kept := file.duplicate(true)
	kept.erase("build")
	_erase_key(kept, "hints")
	_erase_key(kept, "last_day_seconds")
	_erase_key(kept, "reloaded_mid_day")
	_erase_key(kept, "section_under_way")
	_erase_key(kept, "format_version")
	return kept

## The fixture's save as a build of today reads it: the shape is the one the fixture holds, at the
## format number the build writes, since a save of an older number is dropped by design
## (`tests/test_save.gd`) and what this suite holds is that the fixture's shape still loads.
func _in_the_current_format(written: Dictionary) -> Dictionary:
	var current := written.duplicate(true)
	current["format_version"] = GameSave.FORMAT_VERSION
	return current

## `key` erased from `data` and every dictionary inside it.
func _erase_key(data: Dictionary, key: String) -> void:
	data.erase(key)
	for value: Variant in data.values():
		if value is Dictionary:
			_erase_key(value as Dictionary, key)

func _test_the_scenario_writes_what_main_wrote(t: TestRunner, fixture: Dictionary) -> void:
	var run := _fresh(1)
	SCENARIO.build(run)
	var written: Dictionary = _written_for(run, true)
	t.check(_without_build(written) == _without_build(fixture["written"]),
			"the scenario's save is the file main wrote, key for key (%s)"
			% _first_difference(_without_build(written), _without_build(fixture["written"])))
	t.check(int(written["format_version"]) == GameSave.FORMAT_VERSION,
			"and the format version is the one this build writes")

func _test_a_loss_gives_back_what_main_gave_back(t: TestRunner, fixture: Dictionary) -> void:
	var run := _fresh(1)
	SCENARIO.build(run)
	SCENARIO.lose_a_day(run)
	var after := _written_for(run, false)
	t.check(_without_build(after) == _without_build(fixture["after_a_loss"]),
			"a lost day on the scenario leaves the file main's give-back left (%s)"
			% _first_difference(_without_build(after), _without_build(fixture["after_a_loss"])))

func _test_a_save_written_by_main_loads_and_resumes(t: TestRunner, fixture: Dictionary) -> void:
	var run := _fresh(5)
	var file := FileAccess.open(_SCRATCH_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(_in_the_current_format(fixture["written"])))
	file.close()
	var resume := _resumed_from_the_scratch_file(run)
	t.check(resume.get("day_under_way", false) == true, "main's save resumes, a day under way")
	t.check(_without_build(_written_for(run, true)) == _without_build(fixture["written"]),
			"and the run it gives back writes the same file again (%s)" % _first_difference(
			_without_build(_written_for(run, true)), _without_build(fixture["written"])))

func _test_a_lost_day_from_a_loaded_save_gives_back_what_main_gave_back(t: TestRunner, fixture: Dictionary) -> void:
	var run := _fresh(5)
	var file := FileAccess.open(_SCRATCH_PATH, FileAccess.WRITE)
	file.store_string(JSON.stringify(_in_the_current_format(fixture["written"])))
	file.close()
	_resumed_from_the_scratch_file(run)
	SCENARIO.lose_a_day(run)
	var after := _written_for(run, false)
	t.check(_without_build(after) == _without_build(fixture["after_a_loss"]),
			"a day lost after resuming main's save gives back what main's did (%s)"
			% _first_difference(_without_build(after), _without_build(fixture["after_a_loss"])))

## The name of the first top-level or state key two files differ at, for a failure to say where.
func _first_difference(a: Dictionary, b: Dictionary) -> String:
	for key: String in a:
		if not b.has(key) or a[key] != b[key]:
			if key == "state" and b.has(key):
				return "state." + _first_difference(a[key], b[key])
			return key
	for key: String in b:
		if not a.has(key):
			return "missing " + key
	return "same"

## The run sub-states `owner` declares: its script variables that hold a `RunSubState`.
static func _declared_parts(owner: Object) -> Array[RunSubState]:
	var declared: Array[RunSubState] = []
	for property in owner.get_property_list():
		if not property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			continue
		var value: Variant = owner.get(property["name"])
		if value is RunSubState:
			declared.append(value)
	return declared

## Whether `part`'s data is in what `registry` writes (`run_data()`), where its slot puts it: the
## flat `"state"`, the riders beside it, or under its own key.
static func _is_written_by(part: RunSubState, registry: RunStateRegistry) -> bool:
	var written := registry.run_data()
	var data := part.to_data()
	if part.slot() == RunSubState.Slot.NESTED:
		return written.has(part.save_key())
	var where: Dictionary = written["state"] if part.slot() == RunSubState.Slot.STATE else written
	for key: String in data:
		if not where.has(key):
			return false
	return not data.is_empty()

## The names of `owner`'s script variables that hold a `RunSubState` which `registry` does not
## write, read off what it writes: the check that a part declared and left off the list is caught.
static func _unregistered_in(owner: Object, registry: RunStateRegistry) -> Array[String]:
	var missing: Array[String] = []
	for property in owner.get_property_list():
		if not property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
			continue
		var value: Variant = owner.get(property["name"])
		if value is RunSubState and not _is_written_by(value, registry):
			missing.append(property["name"])
	return missing

## Every part a `RunState` declares is on its registry.
func _test_the_registry_lists_every_part_the_state_declares(t: TestRunner) -> void:
	var run := _fresh(1)
	var missing := _unregistered_in(run, run.run_parts())
	t.check(missing.is_empty(), "every run sub-state a RunState declares is registered (%s)" % [missing])

func _test_a_part_left_off_the_list_is_caught(t: TestRunner) -> void:
	var owner := FakeOwner.new()
	var registry := RunStateRegistry.new()
	t.check(_unregistered_in(owner, registry) == ["part"],
			"a part declared and never registered is named")
	registry.register(owner.part)
	t.check(_unregistered_in(owner, registry).is_empty(),
			"and not named once it is registered")

## Photographs a run, spends more of every kind of thing an attempt can spend, gives back: the run
## is what it was at the photograph, every part of it.
func _test_every_part_gives_back_what_it_photographed(t: TestRunner) -> void:
	var run := _fresh(1)
	SCENARIO.build(run)
	run.run_parts().photograph()
	var photographed := run.run_parts().run_data()
	run.complete_resistance_step(9)
	run.fail_resistance_step(8)
	GivenRun.sabotage(run, not run.resistance().sabotage_went_through())
	GivenRun.carrying_package(run, not run.resistance().is_carrying_package())
	run.attempt_spend().consumed_one_shots().append("spent_after_the_photograph")
	run.add_scar("scarred_after_the_photograph", Vector2(1.0, 2.0))
	run.posters().paste(Vector2i(40, 41), 2, false, 1)
	GivenRun.tears(run, run.posters().tears_made() + 2)
	GivenRun.pelican_draws(run, run.pelican().draws() + 4)
	t.check(run.run_parts().run_data() != photographed, "the attempt spent something of every part")
	run.run_parts().give_back()
	t.check(run.run_parts().run_data() == photographed,
			"and giving back puts every part back (%s)"
			% _first_difference(run.run_parts().run_data(), photographed))

## A part's variables and its data keys correspond one to one: a field added to a part and not to
## its `to_data()` is the mistake the old six places made easy.
func _test_every_part_declares_each_field_once_in_its_data(t: TestRunner) -> void:
	var run := _fresh(1)
	for part: RunSubState in _declared_parts(run):
		var variables := 0
		for property in part.get_property_list():
			if property["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE:
				variables += 1
		var script: Script = part.get_script()
		var name: String = script.get_global_name()
		t.check(variables == part.to_data().size(),
				"%s writes one key per field (%d fields, %d keys)"
				% [name, variables, part.to_data().size()])

## Each part, written through JSON and read back into a reset part, writes the same data.
func _test_every_part_round_trips_through_json(t: TestRunner) -> void:
	var run := _fresh(1)
	SCENARIO.build(run)
	for part: RunSubState in _declared_parts(run):
		var data := part.to_data()
		var through: Dictionary = JSON.parse_string(JSON.stringify(data))
		var script: Script = part.get_script()
		var name: String = script.get_global_name()
		part.reset()
		part.restore(through)
		var again: Variant = JSON.parse_string(JSON.stringify(part.to_data()))
		t.check(again == through, "%s reads back what it wrote" % name)
