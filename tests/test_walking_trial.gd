extends RefCounted
## What a page with `?debug=1&trial=walking` tells the trial's start page (`src/dev/walking_trial.gd`): the start page is a fake
## that keeps what it is told and hands over what a case wants.
##
## **The slice it times is the real one**, on the trial's own ground, since where the people stand after the timed steps is
## what the start page holds the figure to: a fake slice would only give back what the case put in. It builds no city.

const Trial := preload("res://src/dev/walking_trial.gd")
const Slice := preload("res://src/dev/walking_slice.gd")
const GROUND := "res://trials/rust-and-typescript/data/slice.bin"
const FEW := 6
const MORE := 9
## Frames after which a trial that has not gone on is taken to be waiting.
const A_WHILE := 12

func run(t: TestRunner) -> void:
	await _test_a_page_nobody_hands_anything_keeps_the_game(t)
	await _test_it_tells_each_count_and_where_everybody_stands(t)
	await _test_a_long_run_is_looked_at_after_the_minute(t)

func _test_a_page_nobody_hands_anything_keeps_the_game(t: TestRunner) -> void:
	var page := StartPage.new()
	var game := Game.new()
	var trial := _open(t, page, game)
	for i in A_WHILE:
		await t.get_tree().process_frame
	t.check(page.told.size() == 1 and page.told[0].has("title_seen_ms") and not game.is_off,
			"opened by hand it says when the title was seen and leaves the game there (%s)" % [page.told])
	trial.free()

func _test_it_tells_each_count_and_where_everybody_stands(t: TestRunner) -> void:
	var page := StartPage.new()
	page.bytes = FileAccess.get_file_as_bytes(GROUND)
	page.how = {"counts": [FEW, MORE], "warm_steps": 4, "most_steps": 7, "longest_ms": 60000, "block_ms": 0, "most_in_one": 5}
	var game := Game.new()
	page.game = game
	var trial := _open(t, page, game)
	await page.wait_for_the_end(t)
	t.check(not page.told_with_the_game_on.has("comes_to") and not page.told_with_the_game_on.has("people"),
			"the game is off the tree before the first count")
	var kinds: Array[String] = []
	for told in page.told:
		kinds.append("title" if told.has("title_seen_ms") else "comes to %d" % told["comes_to"] if told.has("comes_to")
				else "measured %d" % told["people"] if told.has("people") else "over")
	var expected: Array[String] = ["title", "comes to %d" % FEW, "measured %d" % FEW, "comes to %d" % MORE, "measured %d" % MORE, "over"]
	t.check(kinds == expected,
			"each count is announced and told in its turn (%s)" % [kinds])
	for told in page.told:
		if not told.has("people"):
			continue
		var steps: Array = told["steps_ms"]
		t.check(int(told["steps_measured"]) == 7 and steps.size() == 7 and int(told["steps_in_one"]) == 1,
				"%d people: the steps told are the steps taken (%d in %d)" % [told["people"], told["steps_measured"], steps.size()])
		t.check(int(told["second"]) == 1 and told["places"] == _places_after(int(told["people"]), Trial.A_SECOND),
				"%d people: they stand where a second of the slice puts them" % told["people"])
	trial.free()

## The proofs end with the minute, so a run timed past it is gone again as far as there.
func _test_a_long_run_is_looked_at_after_the_minute(t: TestRunner) -> void:
	var page := StartPage.new()
	page.bytes = FileAccess.get_file_as_bytes(GROUND)
	page.how = {"counts": [1], "warm_steps": 4, "most_steps": Trial.A_MINUTE, "longest_ms": 60000, "block_ms": 1000000, "most_in_one": 600}
	var game := Game.new()
	var trial := _open(t, page, game)
	await page.wait_for_the_end(t)
	var told: Dictionary = page.told[2]
	t.check(int(told["steps_in_one"]) == 600 and int(told["steps_measured"]) == Trial.A_MINUTE,
			"no measurement has more steps than it may")
	t.check(int(told["second"]) == 60 and told["places"] == _places_after(1, Trial.A_MINUTE), "the places told are the minute's")
	trial.free()

func _open(t: TestRunner, page: StartPage, game: Game) -> Trial:
	var trial: Trial = Trial.new(game.take_off, _streets(), page)
	t.add_child(trial)
	return trial

func _places_after(people: int, ticks: int) -> String:
	var slice: Slice = Slice.new()
	slice.lay(FileAccess.get_file_as_bytes(GROUND), _streets())
	slice.people(people)
	for i in ticks:
		slice.step()
	var places := PackedFloat32Array()
	for walker in slice.walkers():
		places.append_array(PackedFloat32Array([walker.position.x, walker.position.y]))
	slice.free()
	return Marshalls.raw_to_base64(places.to_byte_array())

static func _streets() -> StreetLattice:
	return StreetLattice.new(CitySizes.of_the_game())

class Game extends RefCounted:
	var is_off := false
	func take_off() -> void:
		is_off = true

class StartPage extends Trial.Page:
	## Frames a trial may take to its end before a case gives it up.
	const AT_MOST := 600
	var told: Array[Dictionary] = []
	var told_with_the_game_on := {}
	var bytes := PackedByteArray()
	var how := {}
	var game: Game = null

	func wait_for_the_end(t: TestRunner) -> void:
		for i in AT_MOST:
			if not told.is_empty() and told[-1].has("over"):
				return
			await t.get_tree().process_frame
		t.check(false, "the trial comes to its end")

	## Overrides walking_trial.Page.now.
	func now() -> float:
		return 1.0
	## Overrides walking_trial.Page.tell.
	func tell(what: Dictionary) -> void:
		told.append(what)
		if game and not game.is_off:
			told_with_the_game_on.merge(what)
	## Overrides walking_trial.Page.ground.
	func ground() -> PackedByteArray:
		return bytes
	## Overrides walking_trial.Page.how_to_measure.
	func how_to_measure() -> Dictionary:
		return how
