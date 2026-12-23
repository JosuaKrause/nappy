class_name WalkThoughtsBySeed
extends RefCounted
## What a walk's thought bubbles say, by game seed, day 1 or day 2 (`WALK_DAY`): the per-seed thought walk, the instrument every
## change to how things are sorted into thought cases is measured by (the gates of the entries olive-yak and feathery-sparrow).
## What it prints is the thoughts' lines (`SHOWS`, `PICTURES`, `TEXT`, `SAID`, `BLOCKED`, `FIRSTASK`, `DOGSENT`, `REACH`) and each thing's
## rim as the halo's own selection draws it (`RIM`).
##
## It is built on the game's own seeding: the city of the run seed
## (`RunCity.started_run()`), the day's closures and events on `hash("<seed>:1:<stream>")` as
## `RunCalendar.day_rng()` draws them, and her doorstep handed to `EventManager.start_day()` as its focus, as
## `DayDirector._plan_the_walk()` does. A day is walked two ways a seed by default, `LINE` and `CROSSING`, and `HIS` only when `WALK_MODES` names it (a comma list, such as `LINE,HIS`), with the real thought-bubble watchers
## driven by the real `HintWatch`, the real `HudLines` over the run's own `HintLedger`, and the halo's own rim
## selection (`ExcitementHalo._select_sources()`, each source handed what lands on her as the baby hands it):
##
## - `LINE`: the route's line all the way, which walks at the dog walker (the man whose thought says to cross).
## - `CROSSING`: she crosses at the crosswalk when the dog walker's thought goes up, walks the far sidewalk of his
##   street and rejoins the line.
## - `HOLD`, `FAR` and `OBEY` (only when named): she keeps her door's side and at each turn the sidewalk that asks the fewest
##   carriageways (`HOLD`), the sidewalk across from the line's (`FAR`), or starts as `HOLD` and crosses the street she is on
##   or turning onto at each thought that tells her to, `WALK_REACT` seconds after it (standing until then with `WALK_STAND=1`),
##   and stays there until told again (`OBEY`). `ACT` prints, per thought about a thing, how far it is, the seconds until its
##   noise on her passes the walking decay, its loudest on her from the thought on, and the points its field nets her from then on. `WALK_PACE=<x>` walks x times as fast.
##   `WALK_BEND` says what a `HOLD` or `OBEY` walk does where day 1's route turns: `over` walks straight on over the crossing
##   street and turns on its far corner, `straight` walks on from there toward the barrier and `wrong` turns the other way.
## - `HIS` (only when named): she crosses likewise and walks the far side of the street he is on, not hers (the `HISCROSS` lines say where).
##
## Not a suite: it prints rather than asserts, so it lives under `tests/probes/`, where the runner never discovers
## it, and runs only by name, one Godot at a time:
##
##     tools/test.sh probes/walk_thoughts_by_seed.gd
##
## The seeds are a named list (run seeds 1 to 150, 4400, and ten seeds the earlier samples found lost or near lost,
## 161 in all, about a quarter of an hour bare). `WALK_SEEDS` gives another list ("a,b,c") or a range ("a:b", both
## ends in), `WALK_CROWD=1` steps the crowd and its cars beside the events, and `WALK_VERBOSE=1` prints each walk's
## per-tick lines (what goes up and comes down, the sights, the vans and what the watchers asked).
##
## Per walk it prints:
##
## - `SAID`: every line the real `HudLines` put up, in order: its second, the thing's case and row, which text
##   (`CROSS` or `PLAIN`), how long it stood, and `refunded` when the ledger has that text's show again as it ends.
## - `SHOWS`: the walk's bubbles in turn, `hint/case/row` each with its up second and its stand.
## - `PICTURES`: the same bubbles in turn, `hint/case/row [atlas names]` each, the names the cloud draws (what
##   `HintWatcher.subject()` gave `HintPictures.of()` when it went up).
## - `RIM`: each thing's rim, the first and last second it is drawn and its seconds in all.
## - `TEXT`: the longest unbroken stretch of text and the frames that held two texts.
##
## `WALK_ASIDE=<px>` puts her place across her sidewalk on lesson (2)'s street that many px from its middle toward lesson (3)'s
## street (never a screen direction; negative is away from it; 18 either way is the room she has), as
## `tests/tutorial_walk_rig.gd`'s `placed_aside()` moves it. `DOGSENT` ends with how many px past the
## far end of his street he was created and her place aside; `DOGSENTSUMMARY` names every walk he was never sent on.
##
## `WALK_TOUCH=1` hands the events the joystick scheme's covered corners as the game does (`EventManager.use_controls()`), so
## what a thing's share in view and its thought are judged on leaves the corners the controls cover out.
##
## `WALK_ROWTRACK=<row>` prints a `ROWTRACK` line every tick a thing of that row is within 420 px of her: her stretch, tile
## and heading, the thing's stretch, how far it is, how much of it is in view, and its noise on her at the top of its beat.
##
## `WALK_CAMTRACK=1` prints a `CAMTRACK` line every tick: where she stands, where the camera's view is centred and where the
## dog walker stands, which is what `tests/dog_walker_tracks.gd` was read off (seeds 1 and 2).
##
## `PARKUP`, `PARKOFF`, `PARKWRONG`, `PARKWALK`, `PARKWAY`, `PARKFOLLOW` (feathery-sparrow, step A2): the way to the park's thought and its
## arrow (when it goes up and with which direction, when it comes off and what her next step is then, whether she then walked it
## backwards), the steps toward the park held against the map from every tile of the route's last box and end cell, and a walker who
## follows `TutorialRoute.way_to_park()` straight from each tile the line enters the last box on. `WALK_TAIL=<seconds>` walks her on
## past the path's end that long, so a cloud standing past her reaching the park's edge is read to its end. `WALK_DOORWAIT=<seconds>`
## has her stand at her door that long before she walks, as a player does who waits for the thought (`PARKSHOWS` says how many of the
## way to the park's shows the walk counted, which is what is left for day 2).
##
## `WALK_DAY=2` walks day 2's route in place of day 1's, as `sunny_tapir_sight_two.gd` walks it: a fresh city state and
## a fresh ledger, day 1's park settled. A played day 2 has day 1's thoughts spent, and this walk has not.
##
## `BLOCKED` (striped-newt): each time the "The sidewalk is blocked. I should cross the street." thought (`cross_street`)
## goes up, its second, the way across it points, whether that way is back over the street she crossed at the dog walker
## (`BACK`) or on (`ONWARD`; `NOCROSS` on a walk that did not cross), and the bodies that ask for it: the row, tile and
## distance of each solid body in view that stands on her sidewalk's stretch straight ahead and leaves her no room, found
## by the watcher's own test (`CrossStreetWatcher._is_shut_by_a_body()`, redone here since the thought carries no thing).
## `BLOCKEDSUMMARY` counts the walks by the row asking for the first such thought of each.
##
## `WHOLEPEAK` (feathery-sparrow): on any walk, his loudest noise on her at any tick from the second his *cross* thought goes up to the end of the walk, whether or not she
## crosses, so the walker who keeps to the line is read at his pass.
##
## `REACH` (feathery-sparrow): on a `CROSSING` walk, from the second the dog walker's *cross* goes up, how far off the crosswalk's stripes
## are, whether his noise (`EventInstance.loudest_at()`, over zero) is on her then, the seconds she takes to reach the stripes and
## whether his noise is on her there, and the seconds to land on the far sidewalk: the plan's test of whether she can reach the
## crosswalk before his field reaches her. Printed once the landing is reached, so a walk that never lands prints none.
##
## Per kind of walk it prints `HELD`, counted from the lines said and not refunded, never from the ledger as the walk
## ends (a walk that said the cross text alone and one that said both texts end with the same ledger): the walks that
## said the cross text, the plain text, both, nothing counted (with those that had no moment and those whose only line
## was refunded), the walks with a refunded line, and the frames that held two texts.

const CITY_SCENE := preload("res://scenes/world/city.tscn")
const Rig := preload("res://tests/tutorial_walk_rig.gd")
const STEP := 0.1
## The seeds by default: run seeds 1 to 150, then 4400, then the ten of the earlier samples that lost the cross half or
## came near to it.
const MORE_SEEDS: Array[int] = [4400, 1023, 1120, 1173, 1176, 1242, 1264, 1266, 1273, 1279, 1280]
## How the walk of day 1 goes: the route's line all the way; crossing at the dog walker's crosswalk and rejoining the
## line.
enum Mode { LINE, CROSSING, HIS, HOLD, FAR, OBEY }

## Her as the game's bubble watch asks her: where she is, the way she walks, and nothing alerting her.
class _Walker extends Stroller:
	## Overrides Stroller.facing_direction.
	func facing_direction() -> Vector2:
		return velocity.normalized() if velocity != Vector2.ZERO else Vector2.DOWN

	## She steers where she walks.
	##
	## Overrides Stroller.steering_direction.
	func steering_direction() -> Vector2:
		return velocity.normalized()

	## Overrides Stroller.alert_level.
	func alert_level() -> Stroller.Alert:
		return Stroller.Alert.NONE

## A bubble that draws nothing.
class _Bubble extends ThoughtBubble:
	## Overrides ThoughtBubble._enter_tree.
	func _enter_tree() -> void:
		pass

	## Overrides ThoughtBubble._exit_tree.
	func _exit_tree() -> void:
		pass

	## Overrides ThoughtBubble.fade_to.
	func fade_to(_share: float) -> void:
		pass

	## Overrides ThoughtBubble.put_up.
	func put_up(_picture: HintPicture, _beside: HintSign) -> void:
		pass

	## Overrides ThoughtBubble.take_down.
	func take_down() -> void:
		pass

## Pictures that are one dummy for every hint.
class _Pictures extends HintPictures:
	## The atlas names last asked for, by hint id, as one string (the `PICTURES` line reads it).
	static var last_subject: Dictionary = {}

	func _init() -> void:
		super(null)

	## Overrides HintPictures.of.
	func of(kind: HintKind.Kind, subject: ThoughtPicture, _across := Vector2i.ZERO) -> HintPicture:
		last_subject[HintKind.id_of(kind)] = "+".join(subject.names())
		return HintPicture.new(Vector2.ONE)

## Signs that are one dummy for every hint.
class _Signs extends HintSigns:
	## The manner of the way last asked for (`ARROW` lines read it as a thought goes up).
	static var last_manner := ThoughtWay.Manner.NONE

	## Overrides HintSigns.of.
	func of(_kind: HintKind.Kind, way: ThoughtWay) -> HintSign:
		last_manner = way.manner()
		return HintSign.new(&"ui/hint_sign_noise", way.direction())

func run(t: TestRunner) -> void:
	var seeds: Array[int] = []
	var spec := OS.get_environment("WALK_SEEDS")
	if spec.contains(":"):
		var ends := spec.split(":")
		for value in range(int(ends[0]), int(ends[1]) + 1):
			seeds.append(value)
	elif spec != "":
		for part in spec.split(","):
			seeds.append(int(part))
	else:
		for value in range(1, 151):
			seeds.append(value)
		seeds.append_array(MORE_SEEDS)
	var crowd := OS.get_environment("WALK_CROWD") != ""
	var day := 2 if OS.get_environment("WALK_DAY") == "2" else 1
	var modes: Array[Mode] = [Mode.LINE, Mode.CROSSING]
	var wanted := OS.get_environment("WALK_MODES")
	if wanted != "":
		modes = []
		for part in wanted.split(","):
			var named: Mode = Mode[part]
			modes.append(named)
	var results: Dictionary = {}
	for mode in modes:
		results[mode] = []
	for seed_value in seeds:
		for mode in modes:
			var walk := Walk.new(t, seed_value, day, crowd, mode)
			var kept: Array = results[mode]
			kept.append(walk.walk())
	for mode in modes:
		var kept: Array = results[mode]
		_say_what_held(day, crowd, mode, kept)
		_say_the_blocked(day, crowd, mode, kept)
		_say_the_first_ask(day, crowd, mode, kept)
		_say_the_dog_sent(day, crowd, mode, kept)
	t.check(true, "a probe asserts nothing")

## `DOGSENTSUMMARY`: how many walks lesson (3)'s dog walker was sent on, and the seeds of those he never was.
static func _say_the_dog_sent(day: int, crowd: bool, mode: Mode, results: Array) -> void:
	var never: Array[String] = []
	for entry: Dictionary in results:
		if not entry.is_empty() and (entry.get("dog_sent", {}) as Dictionary).is_empty():
			never.append(str(int(entry["seed"])))
	print("DOGSENTSUMMARY day %d [%s] %s, %d walks; never sent: %s" % [day, "crowd" if crowd else "bare",
			Mode.keys()[mode], results.size(), " ".join(never) if not never.is_empty() else "none"])

## What the walks of one kind held, tallied from the lines each said and did not have refunded.
static func _say_what_held(day: int, crowd: bool, mode: Mode, results: Array) -> void:
	var cross := 0
	var plain := 0
	var both := 0
	var nothing := 0
	var no_moment := 0
	var refunded_only := 0
	var refunded_walks := 0
	var refunded_plain_then_cross := 0
	var two := 0
	var tally: Array[String] = []
	var lost_walks: Array[String] = []
	var ntw_walks := 0
	for entry: Dictionary in results:
		if entry.is_empty():
			continue
		if bool(entry.get("ntw_said", false)):
			ntw_walks += 1
		if bool(entry.get("ntw_lost", false)):
			lost_walks.append(str(int(entry["seed"])))
		var counted_cross := false
		var counted_plain := false
		var any_refunded := false
		var plain_refunded := false
		var after_refund := false
		var said: Array = entry.get("said", [])
		for line: Dictionary in said:
			var is_cross := String(line["text"]) == "CROSS"
			if bool(line["refunded"]):
				any_refunded = true
				plain_refunded = plain_refunded or not is_cross
				continue
			if is_cross:
				counted_cross = true
				after_refund = after_refund or plain_refunded
			else:
				counted_plain = true
		cross += 1 if counted_cross else 0
		plain += 1 if counted_plain else 0
		both += 1 if counted_cross and counted_plain else 0
		if not counted_cross and not counted_plain:
			nothing += 1
			if said.is_empty():
				no_moment += 1
				tally.append("%d none" % int(entry["seed"]))
			else:
				refunded_only += 1
		refunded_walks += 1 if any_refunded else 0
		refunded_plain_then_cross += 1 if after_refund else 0
		two += int(entry.get("two_texts", 0))
	print(("HELD day %d [%s] %s, %d walks: said the cross text %d; said the plain text %d; said both %d; nothing counted %d "
			+ "(no moment %d, a refunded line only %d); walks with a refunded line %d; a refunded plain line then the "
			+ "cross text %d; frames holding two texts %d") % [day, "crowd" if crowd else "bare", Mode.keys()[mode],
			results.size(), cross, plain, both, nothing, no_moment, refunded_only, refunded_walks,
			refunded_plain_then_cross, two])
	print("HELDNONE day %d %s: seeds with no moment: %s" % [day, Mode.keys()[mode], " ".join(tally)])
	print("NTWSUMMARY day %d [%s] %s, %d walks: a not-that-way thought said on %d; lost (another thing of its row passed with no thought) on %d: %s" % [
			day, "crowd" if crowd else "bare", Mode.keys()[mode], results.size(), ntw_walks, lost_walks.size(),
			" ".join(lost_walks)])

## What asked for the first `cross_street` thought of each walk of one kind, counted by row (a walk with two rows counts
## under each, and once under the pair), with the way its way across goes.
static func _say_the_blocked(day: int, crowd: bool, mode: Mode, results: Array) -> void:
	var with_thought := 0
	var by_row := {}
	var by_set := {}
	var by_way := {}
	var by_row_way := {}
	var no_body: Array[String] = []
	var more_than_one := 0
	for entry: Dictionary in results:
		if entry.is_empty():
			continue
		var blocked: Array = entry.get("blocked", [])
		if blocked.is_empty():
			continue
		with_thought += 1
		more_than_one += 1 if blocked.size() > 1 else 0
		var first: Dictionary = blocked[0]
		var rows: Array = first["rows"]
		var way := String(first["way"])
		by_way[way] = int(by_way.get(way, 0)) + 1
		if rows.is_empty():
			no_body.append(str(int(entry["seed"])))
			continue
		var set_key := ", ".join(rows)
		by_set[set_key] = int(by_set.get(set_key, 0)) + 1
		for row: String in rows:
			by_row[row] = int(by_row.get(row, 0)) + 1
			var key := "%s %s" % [row, way]
			by_row_way[key] = int(by_row_way.get(key, 0)) + 1
	print("BLOCKEDSUMMARY day %d [%s] %s, %d walks: the cross_street thought on %d (a second one on %d); first one's way: %s" % [
			day, "crowd" if crowd else "bare", Mode.keys()[mode], results.size(), with_thought, more_than_one,
			_counts(by_way)])
	print("BLOCKEDROWS day %d %s: by row %s" % [day, Mode.keys()[mode], _counts(by_row)])
	print("BLOCKEDSETS day %d %s: by the rows asking together %s" % [day, Mode.keys()[mode], _counts(by_set)])
	print("BLOCKEDROWWAY day %d %s: by row and way %s" % [day, Mode.keys()[mode], _counts(by_row_way)])
	print("BLOCKEDNONE day %d %s: no body found for seeds %s" % [day, Mode.keys()[mode], " ".join(no_body)])

## What asked first, counted by row, against what the thought was up for.
static func _say_the_first_ask(day: int, crowd: bool, mode: Mode, results: Array) -> void:
	var asked := 0
	var same := 0
	var by_row := {}
	var by_set := {}
	var by_holder := {}
	var thought_none := 0
	var waits: Array[float] = []
	for entry: Dictionary in results:
		if entry.is_empty():
			continue
		var first: Dictionary = entry.get("first_ask", {})
		if first.is_empty():
			continue
		asked += 1
		var rows: Array = first["rows"]
		var set_key := ", ".join(rows)
		by_set[set_key] = int(by_set.get(set_key, 0)) + 1
		for row: String in rows:
			by_row[row] = int(by_row.get(row, 0)) + 1
		var holder := String(first["holder"])
		by_holder[holder] = int(by_holder.get(holder, 0)) + 1
		var blocked: Array = entry.get("blocked", [])
		if blocked.is_empty():
			thought_none += 1
			continue
		var up: Dictionary = blocked[0]
		waits.append(float(up["at"]) - float(first["at"]))
		if ", ".join(up["rows"]) == set_key:
			same += 1
	waits.sort()
	print("FIRSTASKSUMMARY day %d [%s] %s, %d walks: the watcher asked after the crossing on %d; its first asker is the one the thought is up for on %d; no thought followed on %d; seconds from the first ask to the thought: %s" % [
			day, "crowd" if crowd else "bare", Mode.keys()[mode], results.size(), asked, same, thought_none,
			"none" if waits.is_empty() else "min %.1f median %.1f max %.1f" % [waits[0], waits[waits.size() / 2], waits[-1]]])
	print("FIRSTASKROWS day %d %s: by row %s" % [day, Mode.keys()[mode], _counts(by_row)])
	print("FIRSTASKSETS day %d %s: by the rows asking together %s" % [day, Mode.keys()[mode], _counts(by_set)])
	print("FIRSTASKHOLDERS day %d %s: the line held by %s" % [day, Mode.keys()[mode], _counts(by_holder)])

static func _counts(counts: Dictionary) -> String:
	var keys: Array = counts.keys()
	keys.sort_custom(func(a: String, b: String) -> bool:
			return int(counts[a]) > int(counts[b]) or (int(counts[a]) == int(counts[b]) and a < b))
	var parts: Array[String] = []
	for key: String in keys:
		parts.append("%s %d" % [key, int(counts[key])])
	return "; ".join(parts) if not parts.is_empty() else "none"

static func _rng(seed_value: int, day: int, stream: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("%d:%d:%s" % [seed_value, day, stream])
	return rng

class Walk:
	extends RefCounted
	var _t: TestRunner
	var _seed: int
	var _day: int
	var _crowd_on: bool
	var _mode: WalkThoughtsBySeed.Mode
	var _clock := 0.0
	var _lines: Array[String] = []
	var _shows: Array[String] = []
	var _pictures: Array[String] = []
	var _standing := ""
	var _standing_from := 0.0
	var _player: _Walker
	var _events: EventManager
	var _crowd: Crowd
	var _map: CityMap
	var _cross: CrossStreetWatcher
	var _sights: SeenThings
	var _sighted := {}
	## Each thing sorted *cross* by the probe's own look, by id, and the direction its thought's arrow went up with.
	var _crossed_for := {}
	var _arrow_up := {}
	var _van_state := ""
	## Her way: the waypoints left to walk and the one she walks to.
	var _path: Array[Vector2] = []
	## The route's own line, before her place across the sidewalk (`WALK_ASIDE`) moves it: the game hands a `FarSidewalk`
	## a point on that line (`HerWay.start()`, `nearest_to()`), never her body's, so the probe does as well.
	var _line: Array[Vector2] = []
	var _index := 0
	var _crossed_at_the_dog_walker := false
	## The way the crossing at the dog walker went (a unit step, zero before it), and each `cross_street` thought's
	## report.
	var _crossed_by := Vector2i.ZERO
	var _blocked: Array[Dictionary] = []
	## The dog walker the crossing is made for (instance id), where the crossing's stripes and landing are, and what the
	## walk read there (`_step_the_reach()`): the plan's test of whether she can still reach the crosswalk before his noise
	## reaches her.
	var _dog_id := 0
	var _dog_thought_told := false
	## The second his thought went up, the second she begins the crossing (`WALK_REACT` seconds later; -1 for none
	## pending), and his loudest on her from the thought to the landing.
	var _thought_at := 0.0
	var _react_at := -1.0
	var _react := float(OS.get_environment("WALK_REACT")) if OS.get_environment("WALK_REACT") != "" else 0.0
	## How many times her walking speed she walks (`WALK_PACE`).
	var _pace := float(OS.get_environment("WALK_PACE")) if OS.get_environment("WALK_PACE") != "" else 1.0
	## EXPERIMENT: the reading walker stands where his thought found her (`WALK_STAND=1`) rather than walking on.
	var _stands_to_read := OS.get_environment("WALK_STAND") != ""
	## Her place across her sidewalk on lesson (2)'s street, in px from its middle toward lesson (3)'s street (`WALK_ASIDE`;
	## negative is away from it).
	var _aside := float(OS.get_environment("WALK_ASIDE")) if OS.get_environment("WALK_ASIDE") != "" else 0.0
	var _dog_sent := {}
	var _peak := 0.0
	## His loudest noise on her at any tick from the second his *cross* thought goes up to the end of the walk, for `WHOLEPEAK`.
	var _whole_peak := 0.0
	var _stripes_at := Vector2.INF
	var _landing_at := Vector2.INF
	var _reach := {}
	## The first tick the watcher asked after that crossing: its second, the rows asking and what held the line.
	var _first_ask := {}
	## What the HUD holds, fed as it is: the real lines over the run's ledger.
	var _hud: HudLines
	## Every line the real `HudLines` put up, in order, each as its second, case, row, text, how long it stood and
	## whether its text's show is back in the ledger as it ends.
	var _said: Array[Dictionary] = []
	var _route: TutorialRoute
	var _verbose := OS.get_environment("WALK_VERBOSE") != ""
	var _ledger: HintLedger
	## The rims: which bodies' rims are drawn (instance id), each one's share of full strength, and the ticks it has
	## been drawn, the first and last second it was drawn.
	var _drawn := {}
	var _strength := {}
	var _rim_ticks := {}
	var _rim_first := {}
	var _rim_last := {}
	var _rim_on_a_crosswalk := {}
	var _decay_history: Array = []
	var _rows := {}
	## The standing thought, as the last report said: its hint, case, thing and the second it went up, and the second
	## it was obsolete, when it was.
	var _thought_hint := &""
	var _thought_case := &""
	var _thought_thing := 0
	var _thought_from := 0.0
	var _obsolete_at := -1.0
	var _words_on_the_line_for := 0.0
	var _park_up := -1.0
	## The way to the park's thought (feathery-sparrow, step A2): how many times it went up, how many with an arrow, how
	## many arrows came off the standing cloud, and how many pointed away from what she then did; the arrow standing now,
	## the second it went up and where she was then.
	var _park_ups := 0
	var _park_arrows := 0
	var _park_offs := 0
	var _park_wrongs := 0
	var _park_arrow := Vector2i.ZERO
	var _park_on := false
	var _park_standing := false
	var _park_shown := Vector2i.ZERO
	var _park_mismatches := 0
	var _park_arrow_from := 0.0
	var _park_arrow_at := Vector2.ZERO
	var _park_arrow_judged := true
	## Each sighting of a thing, in order, as the probe's own look sorts it: the thing's id, its row, its case and the
	## second; and the thoughts said about a thing: its id and the case the thought named.
	var _sorts: Array[Dictionary] = []
	var _thoughts_said: Array[Dictionary] = []
	var _two_texts := 0
	var _stretch_from := -1.0
	var _longest := 0.0
	var _longest_from := 0.0
	var _stretches: Array[String] = []
	## Where she stood every half second, for `WALKTRAIL`.
	var _trail: Array[Vector2] = []
	var _trail_every := 0.0

	func _init(t: TestRunner, seed_value: int, day: int, crowd: bool, mode: WalkThoughtsBySeed.Mode) -> void:
		_t = t
		_seed = seed_value
		_day = day
		_crowd_on = crowd
		_mode = mode

	func _tag() -> String:
		return "day %d seed %d [%s%s] %s" % [_day, _seed, "crowd" if _crowd_on else "bare", "",
				WalkThoughtsBySeed.Mode.keys()[_mode]]

	## Walks, and answers what the gates read: the seed, `two_texts`, what was said, the sidewalk-is-blocked and first-ask
	## records, and the sent dog walker's timing.
	func walk() -> Dictionary:
		var run := RunCity.started_run(_seed)
		var city: City = RunCity.new_city(WalkThoughtsBySeed.CITY_SCENE)
		_t.add_child(city)
		var map := CityGenerator.generate(_seed, Lattices.game())
		RunCity.build(city, run, map)
		_map = city.map()
		var walks := TutorialWalks.on(city.map())
		var first := walks.route_for(DaySpec.TutorialWalk.FIRST)
		var route := walks.route_for(DaySpec.TutorialWalk.FIRST if _day == 1 else DaySpec.TutorialWalk.SECOND)
		if route != null:
			_note_the_park_way(route)
		if first == null or route == null:
			print("BUBBLES %s: no route" % _tag())
			city.free()
			return {}
		if _day == 2:
			GivenRun.settled(run, 1, first.park_block())
		city.use_tutorial_walks(walks)
		var state := CityState.new()
		state.begin_day(city.map().plans_by_block(), _day)
		city.start_day(state, _day, WalkThoughtsBySeed._rng(_seed, _day, "closures"))
		var consumed: Array[String] = []
		_events = RunCity.events(city)
		if OS.get_environment("WALK_TOUCH") != "":
			# The joystick scheme's two covered corners in force on the day's view, as the game hands them to the events.
			_events.use_controls(TouchControls._covered_screen(true))
		_events.start_day(DaySpec.for_day(_day), WalkThoughtsBySeed._rng(_seed, _day, "events"), consumed,
				city.map().doorstep_world_position())
		var at_dawn := _events.plans().size()
		_crowd = RunCity.crowd(city)
		_path = WalkThoughtsBySeed.Rig._to_the_park(city, route)
		_line = _path.duplicate()
		if _day == 1:
			_path = WalkThoughtsBySeed.Rig.placed_aside(_path, route, city.map(), _aside)
		if _mode in [WalkThoughtsBySeed.Mode.HOLD, WalkThoughtsBySeed.Mode.FAR, WalkThoughtsBySeed.Mode.OBEY]:
			_path = _along_the_sides(route, _path)
		if _path.size() < 2:
			print("BUBBLES %s: no path" % _tag())
			city.free()
			return {}
		if _verbose:
			print("WALKSCRIPT %s: %s" % [_tag(), _script_along(city.map().doorstep_world_position(), _path)])
		_player = _Walker.new()
		var camera := Camera2D.new()
		camera.name = "Camera2D"
		camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
		camera.enabled = false
		_player.add_child(camera)
		_t.add_child(_player)
		_player.set_physics_process(false)
		_events.use_player(_player)
		var focus := FakeViewFocus.new()
		_events.use_view_focus(focus)
		_player.global_position = city.map().doorstep_world_position()
		var builder := SimulationBuilder.new(Shipped.rows())
		_ledger = HintLedger.new()
		_hud = HudLines.new()
		_hud.begin_day()
		_route = route
		if _day == 1:
			_hud.say(Texts.WALKING_LESSON % Texts.RUN_TAP, 7.0)
		var watch := HintWatch.new()
		watch.name = "HintWatch"
		watch.use_bus(EventBus)
		watch.equip(RunTrace.new(_on_trace))
		watch.setup(_ledger, builder._hint_watchers(city.map(), _events), WalkThoughtsBySeed._Pictures.new(),
				WalkThoughtsBySeed._Signs.new(), WalkThoughtsBySeed._Bubble.new())
		_t.add_child(watch)
		watch.set_physics_process(false)
		watch.use_player(_player)
		var asked_route: TutorialRoute = null if OS.get_environment("WALK_NOROUTE") != "" else route
		watch.begin_walk(asked_route)
		_cross = CrossStreetWatcher.new(city.map(), _events, NearestCrossing.new(city.map()))
		_cross.begin_walk(asked_route)
		_sights = SeenThings.new(_events, city.map(), NearestCrossing.new(city.map()))
		_sights.begin_walk(asked_route)
		var up := _on_up
		var down := _on_down
		var leaving := _on_leaving
		EventBus.thought_put_up.connect(up)
		EventBus.thought_taken_down.connect(down)
		EventBus.thought_leaving.connect(leaving)
		var follow := WalkThoughtsBySeed.Rig.FollowCamera.new(camera, WalkThoughtsBySeed.Rig.AS_IN_PLAY,
				WalkThoughtsBySeed.Rig._smoothing_speed())
		var last_centre := [Vector2.INF]
		var last_travel := [0.0]
		var tick := func() -> void:
			var looked_from := Stroller.view_centre_of(_player)
			var travel: float = 0.0 if last_centre[0] == Vector2.INF else looked_from.distance_to(last_centre[0])
			last_centre[0] = looked_from
			var per_tick: float = travel / (WalkThoughtsBySeed.STEP * float(Engine.physics_ticks_per_second))
			focus.move_to(looked_from, VisibleView.margin_after(per_tick, per_tick - float(last_travel[0])))
			last_travel[0] = per_tick
			if OS.get_environment("WALK_CAMTRACK") != "":
				var dogat := Vector2.INF
				for other in _events.instances():
					if other.row_id() == "dog_walker":
						dogat = other.global_position
				print("CAMTRACK seed %d %.1f her %.1f %.1f cam %.1f %.1f dog %.1f %.1f" % [_seed, _clock,
						_player.global_position.x, _player.global_position.y, looked_from.x, looked_from.y,
						dogat.x, dogat.y])
			var tracked := OS.get_environment("WALK_ROWTRACK")
			if tracked != "":
				for other in _events.instances():
					var away := other.body_position() - _player.global_position
					if other.row_id() == tracked and away.length() < 420.0:
						print("ROWTRACK %s %.1f she %s %s head %s it %s %.0f px (%.0f %.0f) %s top %.1f" % [_tag(), _clock,
								_stretch_of(city.map().world_to_tile(_player.global_position)),
								city.map().world_to_tile(_player.global_position), _player.facing_direction().snapped(Vector2(0.1, 0.1)),
								_stretch_of(city.map().world_to_tile(other.body_position())), away.length(), away.x, away.y,
								"whole" if _events.sees_plainly(other) else ("part" if _events.rows_in_sight().has(other) else "out"),
								other.loudest_at(_player.global_position)])
			# As the game's tick does first (`EventManager._tick_the_events()`): the finished are retired and
			# what repeats comes back, so no finished thing's ledger stays in the total a rim's net is shared over.
			_events.step_the_repeats(WalkThoughtsBySeed.STEP)
			_events.step_what_is_ahead(WalkThoughtsBySeed.STEP)
			_events.step_the_encounters(WalkThoughtsBySeed.STEP)
			if _crowd_on:
				_crowd.step(WalkThoughtsBySeed.STEP)
			_clock += WalkThoughtsBySeed.STEP
			watch._physics_process(WalkThoughtsBySeed.STEP)
			_trail_every += WalkThoughtsBySeed.STEP
			if _trail_every >= 0.5:
				_trail_every = 0.0
				_trail.append(_player.global_position)
			_note_the_vans(city.map())
			_note_the_sights()
			_note_the_first_ask()
			_step_the_reach()
			_step_the_acts()
			_note_the_dog_walker_sent()
			_judge_the_park_arrow()
			_check_the_park_arrow()
			_step_the_rims()
			_step_the_hud()
		_march(tick, follow.carry)
		EventBus.thought_put_up.disconnect(up)
		EventBus.thought_taken_down.disconnect(down)
		EventBus.thought_leaving.disconnect(leaving)
		_close_standing()
		_close_the_stretch()
		if _verbose:
			print("WALKTRAIL %s: %s" % [_tag(), _script_along(city.map().doorstep_world_position(), _trail)])
			print("BUBBLES %s: %d lines, walked %.1f s" % [_tag(), _lines.size(), _clock])
			for line in _lines:
				print("  %s" % line)
		print("WHOLEPEAK %s: his loudest on her at any tick from his thought to the end of the walk %.1f a second (the walking decay is %.1f)" % [_tag(), _whole_peak, Tuning.EXCITEMENT_DECAY_WALKING])
		for act in _acts:
			print("ACT %s: %s at %.1f gap %.0f noise after %.2f loudest %.1f net %.1f" % [_tag(), act[1], act[2], act[3], act[4], act[5], act[6]])
		print("SHOWS %s: %s" % [_tag(), " | ".join(_shows)])
		print("PICTURES %s: %s" % [_tag(), " | ".join(_pictures)])
		var result := _report()
		watch.free()
		_player.free()
		city.free()
		return result

	## The way of a walker who keeps to the sidewalks a player does (`HOLD`: her door's side, and at each junction the sidewalk
	## that asks the fewest carriageways, so she never changes sides unless the turn makes her; `FAR`: the sidewalk across from
	## the route's line on every lesson street), corner to corner through each junction box, ending as `line` does.
	func _along_the_sides(route: TutorialRoute, line: Array[Vector2]) -> Array[Vector2]:
		var home := route.doorstep_street()
		var points: Array[Vector2] = []
		var side := route._side_of_the_door()
		var door := _map.doorstep_world_position()
		var corner := TutorialRoute._corner(home, side, route.junctions()[0])
		var at := _corner_middle(route.junctions()[0], corner)
		points.append(Vector2(door.x, at.y) if home.horizontal else Vector2(at.x, door.y))
		points.append(at)
		var said: Array[String] = ["door %d" % side]
		said.append_array(_on_from(route, points, 0, corner, line[-1]))
		print("SIDES %s: %s" % [_tag(), " ".join(said)])
		return points

	## Adds the way from `corner` of junction `from`'s box to `end` to `points`, by the rule of the mode, and says the sides.
	func _on_from(route: TutorialRoute, points: Array[Vector2], from: int, corner: Vector2i, end: Vector2) -> Array[String]:
		var junctions := route.junctions()
		var streets := route.lesson_streets()
		var said: Array[String] = []
		for i in range(from, streets.size()):
			var line_side := route._line()[i]
			var best := line_side
			if _mode == WalkThoughtsBySeed.Mode.FAR:
				best = 1 - line_side
			else:
				var least := 99
				for one: int in [0, 1]:
					var n := route._crossings(junctions[i], corner, TutorialRoute._corner(streets[i], one, junctions[i]))
					if n < least:
						least = n
						best = one
			var at_the_bend := OS.get_environment("WALK_BEND") if i == 1 else ""
			if at_the_bend != "":
				# Her own sidewalk's corner past the crossing street, where the turn-here thought belongs.
				var came := junctions[1] - junctions[0]
				best = 1 if came.x + came.y > 0 else 0
				corner = Vector2i(best, corner.y) if came.x != 0 else Vector2i(corner.x, best)
				points.append(_corner_middle(junctions[1], corner))
				if at_the_bend != "over":
					var off := came if at_the_bend == "straight" else junctions[1] - junctions[2]
					points.append(points[-1] + Vector2(off) * 130.0)
					said.append("then off the route")
					return said
			said.append("%d:%s" % [i, "line" if best == line_side else "far"])
			var leaving := TutorialRoute._corner(streets[i], best, junctions[i])
			_round_the_box(route, points, junctions[i], corner, leaving)
			corner = TutorialRoute._corner(streets[i], best, junctions[i + 1])
			points.append(_corner_middle(junctions[i + 1], corner))
		var last := route._end_corner()
		if last.x >= 0:
			_round_the_box(route, points, junctions[-1], corner, last)
		points.append(end)
		return said

	## `OBEY`: from here straight across the lesson street she is on, or in its near junction box turning onto, and on along
	## that sidewalk.
	func _obey() -> void:
		var tile := _map.world_to_tile(_player.global_position)
		var streets := _route.lesson_streets()
		var junctions := _route.junctions()
		var here := -1
		for i in streets.size():
			if streets[i].tile_rect().has_point(tile) or _map.lattice().box_rect(junctions[i]).has_point(tile):
				here = i
		if here < 0:
			return
		var street := streets[here]
		var bands := _map.lattice().sidewalk_bands(street.tile_rect(), street.horizontal)
		var at := _player.global_position
		var middles: Array[Vector2] = []
		for band in bands:
			var centre := _map.tile_rect_to_world(band).get_center()
			middles.append(Vector2(at.x, centre.y) if street.horizontal else Vector2(centre.x, at.y))
		var side := 1 if at.distance_to(middles[0]) < at.distance_to(middles[1]) else 0
		var points: Array[Vector2] = [middles[side]]
		var corner := TutorialRoute._corner(street, side, junctions[here + 1])
		points.append(_corner_middle(junctions[here + 1], corner))
		_on_from(_route, points, here + 1, corner, _path[-1])
		_path = points
		_index = 0

	## What each thought about a thing left her: `[thing's id, what, second, gap, seconds to its noise or -1, loudest on her]`.
	var _acts: Array[Array] = []
	var _obey_at := -1.0
	func _step_the_acts() -> void:
		if _obey_at >= 0.0 and _clock >= _obey_at:
			_obey_at = -1.0
			_obey()
		for act in _acts:
			var thing := instance_from_id(int(act[0])) as EventInstance
			if thing == null:
				continue
			var loud := thing.loudest_at(_player.global_position)
			act[5] = maxf(float(act[5]), loud)
			if loud > 0.0:
				act[6] = float(act[6]) + (loud * thing.mean_over_its_beat() - Tuning.EXCITEMENT_DECAY_WALKING) * WalkThoughtsBySeed.STEP
			if loud > Tuning.EXCITEMENT_DECAY_WALKING and float(act[4]) < 0.0:
				act[4] = _clock - float(act[2])

	func _corner_middle(junction: Vector2i, corner: Vector2i) -> Vector2:
		return _map.tile_rect_to_world(_map.lattice().corner_rect(junction, corner)).get_center()

	## Adds the corners from `from` to `to` of `junction`'s box, the way round with the fewer carriageways.
	func _round_the_box(route: TutorialRoute, points: Array[Vector2], junction: Vector2i, from: Vector2i, to: Vector2i) -> void:
		if from == to:
			return
		if from.x != to.x and from.y != to.y:
			var by_row := Vector2i(to.x, from.y)
			var by_column := Vector2i(from.x, to.y)
			var through := by_row if route._crossings(junction, from, by_row) + route._crossings(junction, by_row, to) \
					<= route._crossings(junction, from, by_column) + route._crossings(junction, by_column, to) else by_column
			points.append(_corner_middle(junction, through))
		points.append(_corner_middle(junction, to))

	## `WHERE`: where the thing of a thought that has just gone up stands against her (its stretch of the route and the
	## sidewalk, hers), whether it is in the picture (`WHOLE`, `PART`, `OUT`) and how near her way from here passes it.
	func _note_where(hint: StringName, about: StringName, instance: EventInstance) -> void:
		var things: Array[EventInstance] = []
		if instance != null:
			things.append(instance)
		elif hint == &"cross_street":
			for body in _events.instances():
				if body.is_solid() and _events.sees(body.global_position) and gap_to(body.body_position()) < 400.0 \
						and body.row_id() in ["market_stall", "delivery_van", "scaffolding", "skip", "repair_van", "cafe_tables"]:
					things.append(body)
		var hers := _stretch_of(_map.world_to_tile(_player.global_position))
		if things.is_empty():
			print("WHERE %s: %.1f %s/%s/- she %s" % [_tag(), _clock, hint, about, hers])
		for thing in things:
			var at := thing.body_position()
			var theirs := _stretch_of(_map.world_to_tile(at))
			var nearest := INF
			var before := _player.global_position
			for j in range(_index, _path.size()):
				nearest = minf(nearest, at.distance_to(Geometry2D.get_closest_point_to_segment(at, before, _path[j])))
				before = _path[j]
			var how := "OUT"
			if _events.sees_plainly(thing):
				how = "WHOLE"
			elif _events.rows_in_sight().has(thing):
				how = "PART"
			var to_it := (at - _player.global_position).normalized()
			print("WHERE %s: %.1f %s/%s/%s she %s it %s %s gap %.0f facing %.2f way passes at %.0f" % [_tag(), _clock, hint, about,
					thing.row_id(), hers, theirs, how, gap_to(at), to_it.dot(_player.velocity.normalized()), nearest])

	## The stretch of the route a tile is on: `D` the doorstep's street, `S0`.. a lesson street with `L` the line's sidewalk, `F`
	## the far one or `R` the road, `J0`.. a junction box, `-` off the route.
	func _stretch_of(tile: Vector2i) -> String:
		var streets := _route.lesson_streets()
		for i in streets.size():
			if streets[i].tile_rect().has_point(tile):
				return "S%d%s" % [i, "L" if _route.line_sidewalk(streets[i]).has_point(tile)
						else ("F" if _route.far_sidewalk(streets[i]).has_point(tile) else "R")]
		var junctions := _route.junctions()
		for i in junctions.size():
			if _map.lattice().box_rect(junctions[i]).has_point(tile):
				return "J%d" % i
		return "D" if _route.doorstep_street().tile_rect().has_point(tile) else "-"

	## Walks the waypoints of `_path`, which a rerouting (`_cross_the_street()`) replaces in the middle of a step.
	func _march(tick: Callable, carry: Callable) -> void:
		_index = 0
		for _n in int(float(OS.get_environment("WALK_DOORWAIT") if OS.get_environment("WALK_DOORWAIT") != "" else "0") / WalkThoughtsBySeed.STEP):
			_player.velocity = Vector2.ZERO
			tick.call()
		while _index < _path.size():
			var point := _path[_index]
			if _player.global_position.distance_to(point) <= 1.0:
				_index += 1
				continue
			var toward := point - _player.global_position
			var stride := minf(toward.length(), Tuning.WALK_SPEED * _pace * WalkThoughtsBySeed.STEP)
			_player.velocity = toward.normalized() * Tuning.WALK_SPEED * _pace
			tick.call()
			if _stands_to_read and (_react_at >= 0.0 or _obey_at >= 0.0):
				continue
			carry.call(_player, toward.normalized(), stride, WalkThoughtsBySeed.STEP)
		_walk_on_past_the_end(tick, carry)

	## `WALK_TAIL=<seconds>`: after the path's end, her walk goes on the way it ended for that many seconds, so a thought that stands
	## past her reaching the park's edge is read to its end (the path's end cuts every cloud alike).
	func _walk_on_past_the_end(tick: Callable, carry: Callable) -> void:
		var tail := float(OS.get_environment("WALK_TAIL")) if OS.get_environment("WALK_TAIL") != "" else 0.0
		if tail <= 0.0 or _path.size() < 2:
			return
		var way := (_path[_path.size() - 1] - _path[_path.size() - 2]).normalized()
		for _n in int(tail / WalkThoughtsBySeed.STEP):
			_player.velocity = way * Tuning.WALK_SPEED
			tick.call()
			carry.call(_player, way, Tuning.WALK_SPEED * WalkThoughtsBySeed.STEP, WalkThoughtsBySeed.STEP)

	## The walk of `path` from `from` as a `--walk` script (`README.md`'s dev flags): a leg is its seconds at
	## the bearing it runs, degrees clockwise from north, so a still of a first sight can be taken in the game
	## with `tools/shot.sh`, the walk's own seconds the wait.
	func _script_along(from: Vector2, path: Array[Vector2]) -> String:
		var steps: Array[String] = []
		var at := from
		for point in path:
			var leg := point - at
			if leg.length() > 1.0:
				var bearing := fposmod(rad_to_deg(atan2(leg.x, -leg.y)), 360.0)
				steps.append("%.2f@%.1f@" % [leg.length() / Tuning.WALK_SPEED, bearing])
			at = point
		return "".join(steps)

	# ---------------------------------------------------------------- crossing ---

	## The point of the route's line nearest `here`: where the game's `FarSidewalk` is told she is.
	func _on_the_line(here: Vector2) -> Vector2:
		var best := here
		var best_distance := INF
		for i in range(_line.size() - 1):
			var point := Geometry2D.get_closest_point_to_segment(here, _line[i], _line[i + 1])
			if point.distance_to(here) < best_distance:
				best_distance = point.distance_to(here)
				best = point
		return best

	## Half the tile of a sidewalk against the buildings, in px, on a street of `map` running along `axis`: how far its
	## outer lane's line lies past the middle of the sidewalk.
	static func _half_a_far_lane(map: CityMap, axis: Vector2) -> float:
		return map.lattice().streets(axis.y != 0.0).frontage_tile_px() * 0.5

	## Puts her on the far sidewalk of the street she walks along, from here to the corner it ends at, and back on
	## the line there: through the street's crosswalk first when `by_a_crosswalk` (the nearest stripes laid across
	## it, within ten tiles, walked to along her own sidewalk), straight across otherwise.
	func _cross_the_street(by_a_crosswalk: bool) -> void:
		var here := _player.global_position
		var toward := _path[_index] - here
		if toward.length() < 2.0 and _index + 1 < _path.size():
			toward = _path[_index + 1] - here
		var street := FarSidewalk.new(_map, _on_the_line(here), toward)
		if not street.has_a_far_side():
			_lines.append("%5.1f CROSS no far side here" % _clock)
			return
		var axis := Vector2(signf(toward.x), 0.0) if absf(toward.x) > absf(toward.y) \
				else Vector2(0.0, signf(toward.y))
		var far := street.farthest_far_lane_from(here) - here
		var across := far - axis * far.dot(axis)
		var to_the_far_middle := across.normalized() * (across.length() - _half_a_far_lane(_map, axis))
		_crossed_by = Vector2i(to_the_far_middle.normalized().round())
		var corner_at := _path.size() - 1
		for j in range(_index, _path.size() - 1):
			var leg := _path[j + 1] - _path[j]
			if absf(leg.dot(axis)) < 0.5 * leg.length():
				corner_at = j
				break
		var corner := _path[corner_at]
		var waypoints: Array[Vector2] = []
		var where := 0.0
		if by_a_crosswalk:
			var best := INF
			var here_tile := _map.world_to_tile(here)
			for dy in range(-NearestCrossing.SEARCH_TILES, NearestCrossing.SEARCH_TILES + 1):
				for dx in range(-NearestCrossing.SEARCH_TILES, NearestCrossing.SEARCH_TILES + 1):
					var tile := here_tile + Vector2i(dx, dy)
					if not _map.is_crossing(tile):
						continue
					var offset := _map.tile_to_world(tile) - here
					var along := offset.dot(axis)
					var out := absf(offset.dot(to_the_far_middle.normalized()))
					# Stripes laid across her street run from her sidewalk to the far one.
					if out >= Tuning.TILE_SIZE and out <= to_the_far_middle.length() and absf(along) < best:
						best = absf(along)
						where = along
			if best == INF:
				_lines.append("%5.1f CROSS no crosswalk within ten tiles" % _clock)
				return
		_stripes_at = here + axis * where
		_landing_at = here + axis * where + to_the_far_middle
		waypoints.append(here + axis * where)
		waypoints.append(here + axis * where + to_the_far_middle)
		waypoints.append(corner + to_the_far_middle)
		waypoints.append(corner)
		for j in range(corner_at + 1, _path.size()):
			waypoints.append(_path[j])
		_path = waypoints
		_index = 0
		_lines.append("%5.1f CROSS %s" % [_clock, "by the crosswalk" if by_a_crosswalk else "straight across"])

	static func _runs_along(from: Vector2, to: Vector2, axis: Vector2) -> bool:
		var leg := to - from
		return leg.length() > 1.0 and leg.normalized().dot(axis) > 0.9

	## Puts her on the far sidewalk of the street the dog walker walks (the street his *cross* is sorted against), not of
	## the street she walks along: on along her way to the corner his street begins at, across his street from there, down
	## its far sidewalk and back on the line where his street ends. Where he walks the street she is on, its crossing is
	## hers (`_cross_the_street()`).
	func _cross_his_street(dog: EventInstance) -> void:
		var here := _player.global_position
		var at := dog.body_position()
		var points: Array[Vector2] = [here]
		for j in range(_index, _path.size()):
			points.append(_path[j])
		var best := INF
		var leg := -1
		for j in range(0, points.size() - 1):
			if points[j].distance_to(points[j + 1]) <= 1.0:
				continue
			var closest := Geometry2D.get_closest_point_to_segment(at, points[j], points[j + 1])
			if at.distance_to(closest) < best:
				best = at.distance_to(closest)
				leg = j
		if leg < 0:
			print("HISCROSS %s: no leg" % _tag())
			return
		var along := (points[leg + 1] - points[leg]).normalized()
		var axis := Vector2(signf(along.x), 0.0) if absf(along.x) > absf(along.y) else Vector2(0.0, signf(along.y))
		var first := leg
		while first > 0 and WalkThoughtsBySeed.Walk._runs_along(points[first - 1], points[first], axis):
			first -= 1
		var last := leg + 1
		while last < points.size() - 1 and WalkThoughtsBySeed.Walk._runs_along(points[last], points[last + 1], axis):
			last += 1
		if first == 0:
			print("HISCROSS %s: at %.1f he walks the street she is on (%.0f px off her line): her own street's crossing" % [
					_tag(), _clock, best])
			_cross_the_street(true)
			return
		var into := (points[first] - points[first - 1]).normalized()
		var on_his := Geometry2D.get_closest_point_to_segment(at, points[leg], points[leg + 1])
		var street := FarSidewalk.new(_map, on_his, axis)
		if not street.has_a_far_side():
			print("HISCROSS %s: at %.1f his street has no far side" % [_tag(), _clock])
			return
		var far := street.farthest_far_lane_from(on_his) - on_his
		var across := far - axis * far.dot(axis)
		var to_far := across.normalized() * (across.length() - Walk._half_a_far_lane(_map, axis))
		_crossed_by = Vector2i(to_far.normalized().round())
		var stripes := 0
		var road := 0
		var walked := 16.0
		while walked < to_far.length():
			var tile := _map.world_to_tile(points[first] + to_far.normalized() * walked)
			if _map.is_crossing(tile):
				stripes += 1
			elif _map.tile_at(tile) == GameEnums.TileType.ROAD:
				road += 1
			walked += 16.0
		var turn := into.dot(to_far.normalized())
		var how := "straight on" if turn > 0.9 else ("back" if turn < -0.9 else "a turn")
		var to_corner := 0.0
		for j in range(0, first):
			to_corner += points[j].distance_to(points[j + 1])
		var waypoints: Array[Vector2] = []
		for j in range(1, first + 1):
			waypoints.append(points[j])
		_stripes_at = points[first]
		_landing_at = points[first] + to_far
		waypoints.append(points[first] + to_far)
		waypoints.append(points[last] + to_far)
		var rejoin := -1
		for j in range(last + 1, points.size()):
			if points[j].distance_to(points[last] + to_far) < 2.0:
				rejoin = j
				break
		if rejoin < 0:
			waypoints.append(points[last])
			rejoin = last
		for j in range(rejoin + 1, points.size()):
			waypoints.append(points[j])
		var lands := "on the line" if rejoin > last else "across from the line and crosses back"
		_path = waypoints
		_index = 0
		_lines.append("%5.1f CROSS his street" % _clock)
		print("HISCROSS %s: at %.1f the corner his street begins at is %.0f px on along her way; the way across is %s of her way into the corner (%s); the step across is over %d samples of stripes and %d of bare road; where his street ends she is %s" % [
				_tag(), _clock, to_corner, how, _crossed_by, stripes, road, lands])

	# --------------------------------------------------------------- the rims ---

	## The halo's own selection over the sources, each handed what lands on her as the baby hands it, and the rims it
	## would light told to the lines. A source's rim share is what `ExcitementHalo._magnitude_for()` reads off its net.
	func _step_the_rims() -> void:
		var here := _player.global_position
		var candidates: Array = []
		_events.excitement_sources().every_source(candidates)
		if _crowd_on:
			_crowd.sources().every_source(candidates)
		var step := WalkThoughtsBySeed.STEP
		var total := 0.0
		for source: ExcitementSource in candidates:
			var contribution := source.contribution_at(here)
			if contribution > 0.0:
				source.accumulate_landed(contribution * step)
		for source: ExcitementSource in candidates:
			total += source.landed()
		_decay_history.append([_clock, Tuning.EXCITEMENT_DECAY_WALKING * step])
		var decay := 0.0
		var kept: Array = []
		for entry: Array in _decay_history:
			var when: float = entry[0]
			if when >= _clock - ExcitementSource.WINDOW:
				kept.append(entry)
				var points: float = entry[1]
				decay += points
		_decay_history = kept
		var lit := {}
		for source: ExcitementSource in ExcitementHalo._select_sources(candidates, here):
			var id := source.body().get_instance_id()
			var net := ExcitementSource.net_landed(source.landed(), total, decay)
			lit[id] = true
			_strength[id] = ExcitementHalo._magnitude_for(net) / EntityHalo.MAX_ALPHA
			_rows[id] = (source.body() as EventInstance).row_id() if source.body() is EventInstance else "crowd"
		for id: int in lit:
			_rim_ticks[id] = int(_rim_ticks.get(id, 0)) + 1
			_rim_last[id] = _clock
			if not _rim_first.has(id):
				_rim_first[id] = _clock
			if _map.is_crossing(_map.world_to_tile(here)):
				_rim_on_a_crosswalk[id] = int(_rim_on_a_crosswalk.get(id, 0)) + 1
		_drawn = lit

	# ------------------------------------------------------------------ the hud ---

	## One frame of the lines, and the text the player would read in it: never two, and how long it runs unbroken.
	func _step_the_hud() -> void:
		if _hud.words_line() != "":
			_words_on_the_line_for += WalkThoughtsBySeed.STEP
		_hud.step(WalkThoughtsBySeed.STEP)
		var teaching := _hud.teaching_line()
		var words := _hud.words_line()
		if teaching != "" and words != "":
			_two_texts += 1
		if teaching != "" or words != "":
			if _stretch_from < 0.0:
				_stretch_from = _clock
		else:
			_close_the_stretch()

	func _close_the_stretch() -> void:
		if _stretch_from < 0.0:
			return
		var length := _clock - _stretch_from
		_stretches.append("%.1f..%.1f" % [_stretch_from, _clock])
		if length > _longest:
			_longest = length
			_longest_from = _stretch_from
		_stretch_from = -1.0

	## What a walk answers and prints beside its lines.
	func _report() -> Dictionary:
		var result := {"seed": _seed, "two_texts": _two_texts, "said": _said, "blocked": _blocked, "first_ask": _first_ask,
				"dog_sent": _dog_sent}
		for id: int in _rim_first:
			var row: String = _rows.get(id, "?")
			if row == "crowd":
				continue
			var on_a_crosswalk := float(_rim_on_a_crosswalk.get(id, 0)) * WalkThoughtsBySeed.STEP
			print("RIM %s: %s drawn %.1f..%.1f, %.1f s in all, %.1f s of them on a crosswalk" % [_tag(), row,
					float(_rim_first[id]), float(_rim_last[id]), float(_rim_ticks[id]) * WalkThoughtsBySeed.STEP,
					on_a_crosswalk])
		print("PARKSHOWS %s: the way to the park counted %d of %d shows" % [_tag(),
				Tuning.HINT_SHOWS_PER_LESSON - _ledger.shows_left(&"way_to_park", Tuning.HINT_SHOWS_PER_LESSON),
				Tuning.HINT_SHOWS_PER_LESSON])
		print("PARKWALK %s: up %d times, %d with an arrow, %d arrows came off, %d pointed away from what she did, %d ticks the arrow was not the route's next step" % [_tag(),
				_park_ups, _park_arrows, _park_offs, _park_wrongs, _park_mismatches])
		print("TEXT %s: longest unbroken stretch %.1f s from %.1f; frames holding two texts %d" % [
				_tag(), _longest, _longest_from, _two_texts])
		var said: Array[String] = []
		for line in _said:
			said.append("%.1f %s/%s %s stood %.1f s%s" % [float(line["at"]), line["case"], line["row"], line["text"],
					float(line["stood"]), " refunded" if bool(line["refunded"]) else ""])
		print("SAID %s: %s" % [_tag(), " | ".join(said) if not said.is_empty() else "nothing"])
		return result

	# ---------------------------------------------------------------- sights etc ---

	## The second a thought of one of `cases` went up about the thing `id`, or -1.0 when none did.
	func _said_about(id: int, cases: Array[StringName]) -> float:
		for line in _thoughts_said:
			if int(line["id"]) == id and cases.has(StringName(line["case"])):
				return float(line["at"])
		return -1.0

	func _note_the_sights() -> void:
		_sights.look(HintFrame.new(_player.global_position, _player.facing_direction(), WalkThoughtsBySeed.STEP, true))
		while true:
			var thing := _sights.nearest()
			if thing == null:
				break
			_sights.spend(thing)
			if thing.case() == SeenCase.Kind.CROSS and not _crossed_for.has(thing.id()):
				_crossed_for[thing.id()] = thing
			if not _sighted.has(thing.id()):
				_sighted[thing.id()] = true
				_sorts.append({"id": thing.id(), "row": thing.row(), "case": thing.case(), "at": _clock})
				_lines.append("%5.1f SIGHT %s/%s, %.0f px away" % [_clock, SeenCase.id_of(thing.case()), thing.row(),
						thing.distance()])

	## Notes what the cross-the-street thought sees of the nearest van within ten tiles, when it changes.
	func _note_the_vans(map: CityMap) -> void:
		var nearest: EventInstance = null
		for instance in _events.instances():
			if instance.is_gone() or not instance.row_id().ends_with("_van") or instance.row_id().contains("ice_cream"):
				continue
			var gap := _player.global_position.distance_to(instance.body_position())
			if gap <= 10.0 * Tuning.TILE_SIZE and (nearest == null
					or gap < _player.global_position.distance_to(nearest.body_position())):
				nearest = instance
		if nearest == null:
			return
		var here := _player.global_position
		var asks := _cross.asks(HintFrame.new(here, _player.facing_direction(), WalkThoughtsBySeed.STEP, true))
		var inward := map.pavement_inward(map.world_to_tile(here))
		var state := "%s tile %s inward %s in view %s asks %s" % [nearest.row_id(), map.world_to_tile(here), inward,
				_events.sees(nearest.global_position), asks]
		if state != _van_state:
			_van_state = state
			_lines.append("%5.1f VAN %s, %.0f px away" % [_clock, state, here.distance_to(nearest.body_position())])

	func _on_up(hint: StringName, direction: Vector2i, about: StringName, thing: int, called: StringName) -> void:
		_close_standing()
		if hint != &"way_to_park":
			_park_standing = false
		var instance := instance_from_id(thing) as EventInstance
		var row := instance.row_id() if instance != null else "-"
		var gap := _player.global_position.distance_to(instance.body_position()) if instance != null else 0.0
		_thoughts_said.append({"id": thing, "hint": hint, "case": about, "at": _clock})
		_standing = "%s/%s/%s" % [hint, about if about != &"" else "-", row]
		_pictures.append("%s [%s]" % [_standing, WalkThoughtsBySeed._Pictures.last_subject.get(hint, "")])
		_standing_from = _clock
		_lines.append("%5.1f UP %s dir %s, %.0f px away, thing at %s, her at %s" % [_clock, _standing, direction, gap,
				_map.world_to_tile(instance.body_position()) if instance != null else Vector2i.ZERO,
				_map.world_to_tile(_player.global_position)])
		_note_the_arrow(hint, direction, about, thing, row)
		if hint != _thought_hint or about != _thought_case or thing != _thought_thing:
			_note_where(hint, about, instance)
			if instance != null:
				_acts.append([thing, _standing, _clock, gap, -1.0, 0.0, 0.0])
			if _mode == WalkThoughtsBySeed.Mode.OBEY and (hint == &"cross_street" or about == &"cross"):
				_obey_at = _clock + _react
		var same := hint == _thought_hint and about == _thought_case and thing == _thought_thing
		_hud.the_thought_stands(hint, direction, about, thing, called)
		if not same:
			_thought_hint = hint
			_thought_case = about
			_thought_thing = thing
			_thought_from = _clock
			_obsolete_at = -1.0
			_words_on_the_line_for = 0.0
		if hint == &"cross_street":
			_note_the_blocked(direction)
		if hint == &"way_to_park" and _park_up < 0.0:
			_park_up = _clock
		if hint == &"way_to_park":
			_note_the_park_arrow(direction)
		if hint == &"walk_wide" and row == "dog_walker" and not _dog_thought_told:
			_dog_thought_told = true
			var heading := _player.velocity.normalized()
			var nearest_stall := INF
			var stall_along := 0.0
			for other in _events.instances():
				if other.row_id() != "market_stall":
					continue
				var to_it := other.body_position() - _player.global_position
				if to_it.length() < nearest_stall:
					nearest_stall = to_it.length()
					stall_along = to_it.dot(heading)
			print("DOGTHOUGHT %s: %s at %.1f, he is %.0f px away, her tile %s; the nearest market stall is %.0f px away, %.0f px %s along her heading" % [
					_tag(), about, _clock, gap, _map.world_to_tile(_player.global_position), nearest_stall, absf(stall_along),
					"ahead" if stall_along > 0.0 else "behind"])
		if hint == &"walk_wide" and about == &"cross" and row == "dog_walker" and _dog_id == 0:
			_dog_id = thing
		if hint == &"walk_wide" and about == &"cross" and row == "dog_walker" and not _crossed_at_the_dog_walker \
				and _mode in [WalkThoughtsBySeed.Mode.CROSSING, WalkThoughtsBySeed.Mode.HIS]:
			_crossed_at_the_dog_walker = true
			_dog_id = thing
			_thought_at = _clock
			_react_at = _clock + _react
			if _react <= 0.0:
				_react_at = -1.0
				_begin_the_crossing()

	## **The arrow a thought went up with** (feathery-sparrow, step B), printed as `ARROW` for a thing to cross for: its second,
	## the row, the direction and the manner (`WALK`, the slim arrow, or `BACK`, the U-turn arrow), her heading, and `AGAINST`
	## where the heading is turned 45 degrees or more away from the way across (`FarSidewalk.is_headed_from_the_far_side()`) (the manner is then `BACK`, else `WALK`). `ARROWOFF` is an arrow
	## that came off a cloud that stands, with the fact that took it off (`GONE_OVER`, `LEFT_THE_STREET`, `QUIET`,
	## `NO_ANSWER`) read from the thing's own street. `ARROWOTHER` is a direction on any other thought bar the three that
	## always carried one (cross the street, turn back, the wrong way) and the way to the park.
	func _note_the_arrow(hint: StringName, direction: Vector2i, about: StringName, thing: int, row: String) -> void:
		var heading := _player.velocity.normalized() if _player.velocity != Vector2.ZERO else Vector2.DOWN
		var manner: String = ThoughtWay.Manner.keys()[WalkThoughtsBySeed._Signs.last_manner]
		if hint == &"walk_wide" and about == &"cross":
			if direction != Vector2i.ZERO:
				_arrow_up[thing] = direction
				var against := -heading.dot(Vector2(direction)) >= absf(heading.dot(Vector2(direction.y, direction.x))) - FarSidewalk.ACROSS_SLACK
				print("ARROW %s: at %.1f %s, way %s, manner %s, her heading %s%s%s" % [_tag(), _clock, row, direction, manner,
						heading.snapped(Vector2(0.01, 0.01)), " AGAINST" if against else "",
						" BARE_ROAD" if _is_bare_road_across(direction) else ""])
			elif _arrow_up.has(thing):
				print("ARROWOFF %s: at %.1f %s, the arrow that went up %s came off: %s" % [_tag(), _clock, row,
						_arrow_up[thing], _fact_that_took_it_off(thing)])
				_arrow_up.erase(thing)
		elif direction != Vector2i.ZERO and hint != &"cross_street" and hint != &"turn_back" and hint != &"back_to_route" \
				and hint != &"way_to_park":
			print("ARROWOTHER %s: at %.1f %s/%s carries %s" % [_tag(), _clock, hint, about, direction])

	## **The way to the park's thought and its arrow** (feathery-sparrow, step A2), printed as `PARKUP` where it goes up (its
	## second, the arrow's direction or `NONE`, her tile) and `PARKOFF` where an arrow comes off a cloud that stands (its second
	## and how long the arrow stood); `PARKWRONG` where, two seconds after an arrow went up, she has walked it backwards (the walk
	## on her place projected on the arrow is under a quarter tile); `PARKWALK` closes each walk with its counts.
	func _note_the_park_arrow(direction: Vector2i) -> void:
		_park_standing = true
		_park_shown = direction
		if _park_on and direction == Vector2i.ZERO:
			_park_on = false
			_park_offs += 1
			var next := _route.way_to_park(_map.world_to_tile(_player.global_position))
			print("PARKOFF %s: at %.1f the arrow that went up %s came off after %.1f s, %s" % [_tag(), _clock, _park_arrow,
					_clock - _park_arrow_from, "her next step turned to %s" % next if next != Vector2i.ZERO else "no next step"])
			return
		_park_ups += 1
		print("PARKUP %s: at %.1f arrow %s, her tile %s" % [_tag(), _clock,
				direction if direction != Vector2i.ZERO else "NONE", _map.world_to_tile(_player.global_position)])
		_park_on = direction != Vector2i.ZERO
		if _park_on:
			_park_arrows += 1
			_park_arrow = direction
			_park_arrow_from = _clock
			_park_arrow_at = _player.global_position
			_park_arrow_judged = false

	## **The step toward the park on the route's last two stretches, held against the map** (`PARKWAY`): for every route tile
	## where `way_on()` has none and `TutorialRoute.way_to_park()` has one, whether the tile one step on is walkable ground and
	## whether it is no further from the park's own ground (`PARKWAYBAD` names each that is not walkable, or leads away from it).
	## `PARKWAY` counts the tiles with a step and those without one in the last box and the end cell.
	func _note_the_park_way(route: TutorialRoute) -> void:
		var with_step := 0
		var without := 0
		var bad := 0
		var park := _map.lattice().block_rect(route.park_block())
		var centre := Vector2(park.get_center())
		for key: Variant in route.ground().keys():
			var tile: Vector2i = key
			if route.way_on(tile) != Vector2i.ZERO:
				continue
			var step := route.way_to_park(tile)
			if step == Vector2i.ZERO:
				without += 1
				continue
			with_step += 1
			var onto := tile + step
			var walkable := Tile.is_walkable(_map.tile_at(onto))
			var nearer := Vector2(onto).distance_to(centre) <= Vector2(tile).distance_to(centre)
			if not walkable or not nearer:
				bad += 1
				print("PARKWAYBAD %s: tile %s step %s walkable %s nearer %s" % [_tag(), tile, step, walkable, nearer])
		_follow_the_line_in(route)
		print("PARKWAY %s: %d route tiles with a step toward the park at the end, %d without, %d bad" % [_tag(), with_step, without, bad])

	## **A walker who follows the arrow straight from where the route's line enters the last box** (`PARKFOLLOW`): from each tile
	## the line enters the box on (a line-ground tile with a way on whose next tile is in the box, which has none), the steps
	## of `way_to_park()` taken one after another; it is `BAD` where it leaves the route's ground, meets no step, or has not
	## reached the park in thirty steps, `STEPS` the steps it took.
	func _follow_the_line_in(route: TutorialRoute) -> void:
		var line := route.line_ground()
		var entries: Array[Vector2i] = []
		for key: Variant in line.keys():
			var tile: Vector2i = key
			var onto := tile + route.way_on(tile)
			if route.way_on(tile) != Vector2i.ZERO and route.way_on(onto) == Vector2i.ZERO and route.runs_over(onto) \
					and route.steps_along(onto) == route.steps_along(tile) + 1 and not entries.has(onto) \
					and not route.has_in_its_park(onto):
				if route.way_to_park(onto) != Vector2i.ZERO:
					entries.append(onto)
		var bad := 0
		var longest := 0
		for entry in entries:
			var at := entry
			var steps := 0
			var left := false
			while not route.has_in_its_park(at) and steps < 30:
				var step := route.way_to_park(at)
				if step == Vector2i.ZERO:
					break
				at += step
				steps += 1
				if not route.runs_over(at) and not route.has_in_its_park(at):
					left = true
					break
			longest = maxi(longest, steps)
			if left or not route.has_in_its_park(at):
				bad += 1
				print("PARKFOLLOWBAD %s: entered the last box at %s, stopped at %s after %d steps, left the route %s" % [_tag(),
						entry, at, steps, left])
		print("PARKFOLLOW %s: %d tiles the line enters the last box on, %d bad, the longest %d steps" % [_tag(), entries.size(), bad,
				longest])

	## **At every tick the park's cloud stands, the arrow it carries is the route's next step from her tile** (`PARKMISMATCH` where
	## it is not, counted in `PARKWALK`).
	func _check_the_park_arrow() -> void:
		if not _park_standing:
			return
		var expected := Vector2i.ZERO if _route.is_walked_again() else _route.way_to_park(_map.world_to_tile(_player.global_position))
		if expected != _park_shown:
			_park_mismatches += 1
			print("PARKMISMATCH %s: at %.1f the cloud carries %s and the route's next step from her tile is %s" % [_tag(), _clock,
					_park_shown, expected])

	## Judges, two seconds after an arrow of the way to the park went up, whether she has walked it backwards.
	func _judge_the_park_arrow() -> void:
		if _park_arrow_judged or _clock - _park_arrow_from < 2.0:
			return
		_park_arrow_judged = true
		var along := (_player.global_position - _park_arrow_at).dot(Vector2(_park_arrow))
		if along < float(Tuning.TILE_SIZE) / 4.0:
			_park_wrongs += 1
			print("PARKWRONG %s: at %.1f the arrow %s, and she has walked %.0f px along it in two seconds" % [_tag(),
					_park_arrow_from, _park_arrow, along])

	## Whether the way across from where she stands, `direction`, runs over no crosswalk's stripes before the far sidewalk: she
	## would step onto bare road (the plan's "arrows over bare road", counted on a walk given no route).
	func _is_bare_road_across(direction: Vector2i) -> bool:
		var from := _player.global_position
		var crossed_road := false
		for step in range(1, 12 * Tuning.TILE_SIZE / 8):
			var tile := _map.world_to_tile(from + Vector2(direction) * float(step * 8))
			var type := _map.tile_at(tile)
			if type == GameEnums.TileType.CROSSING:
				return false
			if type == GameEnums.TileType.ROAD:
				crossed_road = true
			elif crossed_road and type == GameEnums.TileType.SIDEWALK:
				return true
		return false

	## Which of the three facts of the street turned false for the thing sorted *cross* with id `thing`.
	func _fact_that_took_it_off(thing: int) -> String:
		var seen: SeenThing = _crossed_for.get(thing)
		if seen == null or not seen.is_standing():
			return "GONE"
		var at := seen.event().body_position()
		var street := seen.place().street()
		if street.stands_across(at):
			return "GONE_OVER"
		if not street.is_on_her_side(at):
			return "LEFT_THE_STREET"
		if seen.event().loudest_at(street.farthest_lane_abreast_of(at)) <= Tuning.EXCITEMENT_DECAY_WALKING:
			return "QUIET"
		return "NO_ANSWER"

	## Begins the crossing his thought asked for, `WALK_REACT` seconds after it went up (she walks on along her way until
	## then, as a player who reads the thought does).
	func _begin_the_crossing() -> void:
		var dog := instance_from_id(_dog_id) as EventInstance
		if dog == null:
			return
		_stripes_at = Vector2.INF
		_landing_at = Vector2.INF
		if _mode == WalkThoughtsBySeed.Mode.HIS:
			_cross_his_street(dog)
		else:
			_cross_the_street(true)
		if _stripes_at != Vector2.INF:
			_reach = {"from": _thought_at, "stripes_px": gap_to(_stripes_at), "field_then": _dogs_noise_on_her()}

	## EXPERIMENT: prints `DOGSENT` once, the tick lesson (3)'s dog walker exists: where he is, where she is, and the
	## lesson streets' tile rects.
	var _dog_sent_told := false
	func _note_the_dog_walker_sent() -> void:
		if _dog_sent_told:
			return
		for other in _events.instances():
			if other.row_id() != "dog_walker":
				continue
			_dog_sent_told = true
			var streets: Array[String] = []
			for street in _route.lesson_streets():
				streets.append(str(street.tile_rect()))
			# How far along his way past its far end he is created, in px (negative: short of it), and how late after the mark.
			var his_way := _route.way_toward_her_along(TutorialLessons.Lesson.NOISE_WITH_LESS_ROOM, _player.global_position)
			var past := 0.0
			if his_way.size() >= 2:
				past = (other.body_position() - his_way[0]).dot(his_way[1].direction_to(his_way[0]))
			_dog_sent = {"at": _clock, "past": past}
			print("DOGSENT %s: at %.1f he is created at tile %s, she is at tile %s, %.0f px away; lesson streets %s | past %.0f aside %.0f" % [
					_tag(), _clock, _map.world_to_tile(other.body_position()), _map.world_to_tile(_player.global_position),
					gap_to(other.body_position()), ", ".join(streets), past, _aside])
			return

	func gap_to(point: Vector2) -> float:
		return _player.global_position.distance_to(point)

	## Whether the dog walker's noise is on her where she stands (his field at the top of its beat, over zero).
	func _dogs_noise_on_her() -> bool:
		var dog := instance_from_id(_dog_id) as EventInstance
		return dog != null and dog.loudest_at(_player.global_position) > 0.0

	## **The plan's test of the send** (feathery-sparrow): after the crossing is begun, the seconds she takes to reach the
	## crosswalk's stripes and to land on the far side, and whether his noise is on her when she gets to the stripes. A walk
	## whose noise is on her there is one that could not reach the crosswalk before his field reached her. Prints `REACH` once.
	func _step_the_reach() -> void:
		if _react_at >= 0.0 and _clock >= _react_at:
			_react_at = -1.0
			_begin_the_crossing()
		if _dog_id != 0:
			var dog_now := instance_from_id(_dog_id) as EventInstance
			if dog_now != null:
				var loud := dog_now.loudest_at(_player.global_position)
				_whole_peak = maxf(_whole_peak, loud)
				if not _reach.has("landed"):
					_peak = maxf(_peak, loud)
		if _reach.is_empty() or _reach.has("landed"):
			return
		if _dogs_noise_on_her() and not _reach.has("field_first"):
			_reach["field_first"] = _clock - float(_reach["from"])
		if not _reach.has("stripes") and gap_to(_stripes_at) <= Tuning.WALK_SPEED * WalkThoughtsBySeed.STEP:
			_reach["stripes"] = _clock - float(_reach["from"])
			_reach["field_at_stripes"] = _dogs_noise_on_her()
		if gap_to(_landing_at) <= Tuning.WALK_SPEED * WalkThoughtsBySeed.STEP:
			_reach["landed"] = _clock - float(_reach["from"])
			_reach["field_on_landing"] = _dogs_noise_on_her()
			print("REACHPEAK %s: his loudest on her from the thought to the landing %.1f a second (the walking decay is %.1f)" % [_tag(), _peak, Tuning.EXCITEMENT_DECAY_WALKING])
			print("REACH %s: the crossing begun at %.1f s, the stripes %.0f px off, his noise on her then %s; at the stripes after %.1f s, his noise on her %s; landed after %.1f s, his noise on her %s; his noise first on her after %s" % [
					_tag(), float(_reach["from"]), float(_reach["stripes_px"]), _reach["field_then"],
					float(_reach.get("stripes", -1.0)), _reach.get("field_at_stripes", "never reached"),
					float(_reach["landed"]), _reach["field_on_landing"],
					("%.1f s" % float(_reach["field_first"])) if _reach.has("field_first") else "never"])

	## What asks for the `cross_street` thought that just went up, as `CrossStreetWatcher._is_shut_by_a_body()` finds it,
	## and whether its way across goes back over the street she crossed at the dog walker.
	func _note_the_blocked(direction: Vector2i) -> void:
		var frame := HintFrame.new(_player.global_position, _player.facing_direction(), WalkThoughtsBySeed.STEP, true)
		var askers := _askers(frame)
		var way_on := "NOCROSS"
		if _crossed_by != Vector2i.ZERO:
			way_on = "BACK" if direction == -_crossed_by else "ONWARD"
		_blocked.append({"at": _clock, "rows": _rows_of(askers), "way": way_on})
		print("BLOCKED %s: up at %.1f, her tile %s, way across %s (the crossing at the dog walker went %s) %s, asked for by %s" % [
				_tag(), _clock, _map.world_to_tile(_player.global_position), direction, _crossed_by, way_on,
				_named(askers)])

	## The solid bodies in view on her sidewalk's stretch straight ahead that leave her no room, by the watcher's own test
	## (`CrossStreetWatcher._is_shut_by_a_body()`): each one's row, tile and distance.
	func _askers(frame: HintFrame) -> Array[Dictionary]:
		var askers: Array[Dictionary] = []
		var way := HerWay.straight_on(_map, frame.position(), frame.heading())
		var street := FarSidewalk.new(_map, way.start(), way.direction_at(way.start()))
		if not street.is_on_a_sidewalk():
			return askers
		for body in _events.bodies_centred_on(street.her_stretch(way.length())):
			if body.inspects_her() or body.is_a_boom() or not _events.sees_half_of(body):
				continue
			if street.room_beside(body.body_position(), body.solid_reach()) < FarSidewalk.ROOM:
				askers.append({"row": String(body.row_id()), "tile": _map.world_to_tile(body.body_position()),
						"gap": frame.position().distance_to(body.body_position())})
		return askers

	func _rows_of(askers: Array[Dictionary]) -> Array[String]:
		var rows: Array[String] = []
		for asker in askers:
			if not rows.has(String(asker["row"])):
				rows.append(String(asker["row"]))
		rows.sort()
		return rows

	func _named(askers: Array[Dictionary]) -> String:
		var named: Array[String] = []
		for asker in askers:
			named.append("%s at %s, %.0f px" % [asker["row"], asker["tile"], float(asker["gap"])])
		return "; ".join(named) if not named.is_empty() else "NO BODY FOUND"

	## The first tick after the crossing at the dog walker that the watcher asks for the thought, whatever stands on the
	## line: what asks, and what holds the line then. The walk goes through bodies (no physics), so what stands ahead when
	## the thought goes up can be a thing farther along than the one that asked first.
	func _note_the_first_ask() -> void:
		if _crossed_by == Vector2i.ZERO or not _first_ask.is_empty():
			return
		var frame := HintFrame.new(_player.global_position, _player.facing_direction(), WalkThoughtsBySeed.STEP, true)
		if not _cross.asks(frame):
			return
		var askers := _askers(frame)
		_first_ask = {"at": _clock, "rows": _rows_of(askers),
				"holder": "%s/%s" % [_thought_hint, _thought_case] if _thought_hint != &"" else "nothing"}
		print("FIRSTASK %s: the watcher first asks at %.1f, her tile %s, line held by %s, asked for by %s" % [_tag(), _clock,
				_map.world_to_tile(_player.global_position), _first_ask["holder"], _named(askers)])

	func _on_down() -> void:
		_park_standing = false
		_lines.append("%5.1f DOWN" % _clock)
		_close_standing()
		_hud.the_thought_is_down()
		_thought_hint = &""
		_thought_case = &""
		_thought_thing = 0
		_words_on_the_line_for = 0.0

	func _on_leaving(seconds: float) -> void:
		_hud.the_cloud_is_leaving(seconds)

	func _close_standing() -> void:
		if _standing != "":
			_shows.append("%s %.1f..%.1f" % [_standing, _standing_from, _clock])
		_standing = ""

	func _on_trace(_kind: String, text: String) -> void:
		if "obsolete after" in text:
			_lines.append("%5.1f OBSOLETE (%s)" % [_clock, text])
		elif "given back" in text:
			_lines.append("%5.1f GIVEN_BACK (%s)" % [_clock, text])
