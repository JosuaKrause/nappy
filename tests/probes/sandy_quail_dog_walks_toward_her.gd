class_name SandyQuailDogWalksTowardHer
extends RefCounted
## Measurement probe for day 1's lesson (3): the dog walker who comes walking toward her down the street after the bend,
## his dog quiet at first (`EventDirector.LESSON_DOG_QUIET_SECONDS`, `LESSON_DOG_QUIET_WITHIN`). Not a suite: it prints
## numbers and runs only by name:
##
##     tools/test.sh probes/sandy_quail_dog_walks_toward_her.gd
##
## Each run seed's city (`WALK_SEEDS`, 1 to 20 by default) is walked once per kind of walker, over
## `WalkThoughtsBySeed.Walk`, on the bare day (no crowd), and the walk ends once he is behind her or she has walked the far
## sidewalk for five seconds. A `DOG` line per walk says:
##
## - which way his street runs on the screen from the corner, and how far from her he is created;
## - `sight`: the seconds from there until the whole of him is in the picture, and how far off he is then;
## - `thought`: the seconds from that sight to the thought about him, and what other thought went up after it;
## - `bark`: the seconds from the sight to the end of his quiet, and how far off he is then (`-` for none);
## - `beside`: the seconds from the sight until she is beside him, for one who walks on;
## - `over`: the seconds from the thought until she stands on the far sidewalk, and how far along the street the crosswalks
##   behind and before her are as the thought goes up;
## - `cost`: the most her bar stands at, started empty as he comes into the picture and fed his noise and the walking
##   decay, never below empty, as the game's bar is (`Baby._update_excitement()`). The walk steps at the game's physics
##   tick, since a step of a tenth of a second overstates what a late crosser pays.
##
## The kinds: `on` walks on past him; `0.5`, `1.0` and `1.5` cross straight over the street that many seconds after the
## thought, walking on until then; `read` stands two seconds and crosses; `near` turns at the near corner and walks on;
## `curb` and `wall` walk the two edges of the sidewalk and cross after 1.0; `run` runs on, `run0.5` runs and crosses.

const KINDS: Array[String] = ["on", "0.5", "1.0", "1.5", "read", "near", "near1.0", "curb", "wall", "run", "run0.5"]
## How far from her sidewalk's middle the two edges are walked, in px.
const ASIDE := 18.0

func run(t: TestRunner) -> void:
	var asked := OS.get_environment("WALK_SEEDS")
	var seeds := asked.split(":") if asked.contains(":") else PackedStringArray(["1", "20"])
	var only := OS.get_environment("DOG_KINDS")
	for seed_value in range(int(seeds[0]), int(seeds[1]) + 1):
		for kind in KINDS:
			if only == "" or only.split(",").has(kind):
				Lesson.new(t, seed_value, kind).walk()
	t.check(true, "a probe asserts nothing")

class Lesson extends WalkThoughtsBySeed.Walk:
	var _kind: String
	var _dog: EventInstance = null
	var _sent_at := 0.0
	var _sent_gap := 0.0
	var _seen_at := -1.0
	var _seen_gap := 0.0
	var _told_at := -1.0
	var _bark_at := -1.0
	var _bark_gap := 0.0
	var _beside_at := -1.0
	var _over_at := -1.0
	var _crosswalks := ""
	var _sum := 0.0
	var _cost := 0.0
	var _along := Vector2.ZERO
	var _across := Vector2.ZERO
	var _far := Vector2.ZERO
	var _done := false
	var _moved_aside := false

	func _init(t: TestRunner, seed_value: int, kind: String) -> void:
		super(t, seed_value, 1, false, WalkThoughtsBySeed.Mode.HOLD)
		_kind = kind
		_step = 1.0 / Engine.physics_ticks_per_second
		OS.set_environment("WALK_BEND", "" if kind.begins_with("near") else "over")
		OS.set_environment("WALK_STAND", "1")
		_pace = (Tuning.RUN_SPEED / Tuning.WALK_SPEED if kind.begins_with("run") else 1.0) * _pace

	## Overrides WalkThoughtsBySeed.Walk._step_the_acts.
	func _step_the_acts() -> void:
		super()
		var her := _player.global_position
		if _dog == null:
			for other in _events.instances():
				if other.row_id() == "dog_walker" and _route.is_on_lesson(TutorialLessons.Lesson.NOISE_WITH_LESS_ROOM,
						_map.world_to_tile(other.global_position)):
					_dog = other
					_sent_at = _clock
					_sent_gap = other.global_position.distance_to(her)
					_along = HerWay.axis_of(other.global_position - her)
			return
		if _done:
			return
		if not _moved_aside and (_kind == "curb" or _kind == "wall") \
				and _route.is_on_lesson(TutorialLessons.Lesson.NOISE_WITH_LESS_ROOM, _map.world_to_tile(her)):
			_moved_aside = true
			var aside := _way_across() * (ASIDE if _kind == "curb" else -ASIDE)
			for i in range(_index, mini(_index + 1, _path.size())):
				_path[i] += aside
		var ahead := (_dog.global_position - her).dot(_along)
		if _seen_at < 0.0 and _events.sees_plainly(_dog):
			_seen_at = _clock
			_seen_gap = ahead
		if _seen_at < 0.0:
			return
		_sum = maxf(_sum + (_dog.field_at(her, _dog.current_intensity(), Vector2.INF) - Tuning.EXCITEMENT_DECAY_WALKING) * _step, 0.0)
		_cost = maxf(_cost, _sum)
		if _bark_at < 0.0 and not _dog.is_telegraphing():
			_bark_at = _clock
			_bark_gap = her.distance_to(_dog.global_position)
		if _told_at < 0.0 and _standing_is_about_him():
			_told_at = _clock
			_across = _way_across()
			var back := 0
			while back < 20 and not _map.is_crossing(_map.world_to_tile(her + _across * 80.0 - _along * back * 32.0)):
				back += 1
			var on := 0
			while on < 20 and not _map.is_crossing(_map.world_to_tile(her + _across * 80.0 + _along * on * 32.0)):
				on += 1
			_crosswalks = "back %d on %d" % [back * 32, on * 32]
			var after := 2.0 if _kind == "read" else float(_kind.trim_prefix("near").trim_prefix("run"))
			if _kind == "curb" or _kind == "wall":
				after = 1.0
			if after > 0.0:
				_obey_at = _clock + after
				_stands_to_read = _kind == "read"
		if _beside_at < 0.0 and ahead <= 0.0:
			_beside_at = _clock
		if _far != Vector2.ZERO and _over_at < 0.0 and absf((her - _far).dot(_across)) < 40.0:
			_over_at = _clock
		if (_over_at > 0.0 and _clock > _over_at + 5.0) or ahead < -160.0:
			_say()

	func _standing_is_about_him() -> bool:
		return not _acts.is_empty() and int(_acts[-1][0]) == _dog.get_instance_id()

	func _way_across() -> Vector2:
		var her := _player.global_position
		return Vector2(FarSidewalk.new(_map, HerWay.straight_on(_map, her, _along).start(), _along).way_across())

	## Straight over the street from where she stands, and on along its far sidewalk.
	##
	## Overrides WalkThoughtsBySeed.Walk._obey.
	func _obey() -> void:
		var street := _route.lesson_streets()[1]
		var to := INF
		for band in _map.lattice().sidewalk_bands(street.tile_rect(), street.horizontal):
			var centre := _map.tile_rect_to_world(band).get_center()
			var off := (centre - _player.global_position).dot(_across)
			if off > 40.0:
				to = off
		_far = _player.global_position + _across * to
		_path = [_far, _far + _along * 900.0]
		_index = 0

	func _say() -> void:
		_done = true
		var later: Array[String] = []
		var all: Array[String] = _shows.duplicate()
		all.append(_standing)
		for show: String in all:
			if show.contains("zebra") or show.contains("cross_street") or show.contains("turn_back"):
				later.append(show)
		print("DOG seed %d %s %s sent %.0f sight %.1f gap %.0f thought %.1f bark %s beside %s over %s crosswalks %s cost %.1f after [%s]" % [
				_seed, _kind, "up" if _along.y < 0.0 else "down", _sent_gap, _seen_at - _sent_at, _seen_gap,
				_told_at - _seen_at if _told_at > 0.0 else -1.0,
				"%.1f at %.0f" % [_bark_at - _seen_at, _bark_gap] if _bark_at > 0.0 else "-",
				"%.1f" % (_beside_at - _seen_at) if _beside_at > 0.0 else "-",
				"%.1f" % (_over_at - _told_at) if _over_at > 0.0 else "-", _crosswalks, _cost, ", ".join(later)])
		_path = []
		_index = 0

	## Overrides WalkThoughtsBySeed.Walk._report.
	func _report() -> Dictionary:
		if not _done:
			print("DOG seed %d %s UNFINISHED sent %s seen %s told %s" % [_seed, _kind, _dog != null, _seen_at > 0.0, _told_at > 0.0])
		return {}
