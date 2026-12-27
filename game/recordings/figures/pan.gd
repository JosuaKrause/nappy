extends RefCounted
## Lays out the cars of camera ways as the old game's timetable does, over lanes that stand open by a rule written here
## and again in `crates/figures/src/pan_timetable/old_game.rs`, which reads it: every entry, what is handed out as the
## shot runs, what the picture shows, and where the row of draws stands after.

const ROOMS: Array[float] = [200.0, 420.0]


## A straight way, which has no room for a car that would come from far behind its start.
class Way extends CameraWay:
	var start := Vector2.ZERO
	var pace := Vector2.ZERO
	var lasts := 0.0

	## Overrides CameraWay.ends_at.
	func ends_at() -> float:
		return lasts

	## Overrides CameraWay.point_at.
	func point_at(moment: float) -> Vector2:
		return start + pace * moment

	## Overrides CameraWay.lets_a_car_drive.
	func lets_a_car_drive(from: Vector2, velocity: Vector2, since: float, until: float) -> bool:
		return not (from.x < start.x - 250.0 and velocity.x > 0.0) and until - since < 5.0


## Every lane of a corridor that is a fifth is shut whole, every even one has a band dug up, and the rest is open.
class Places extends LanePlaces:
	func _init() -> void:
		super(null, null)

	## Overrides LanePlaces.stretches_within.
	func stretches_within(lane: LaneRun, bounds: Vector2) -> Array[Vector2]:
		var found: Array[Vector2] = []
		if lane.corridor() % 5 == 3:
			return found
		if lane.corridor() % 2 == 1:
			found.append(bounds)
			return found
		for stretch: Vector2 in [Vector2(bounds.x, minf(bounds.y, 2000.0)), Vector2(maxf(bounds.x, 2300.0), bounds.y)]:
			if stretch.x < stretch.y:
				found.append(stretch)
		return found

	## Overrides LanePlaces.place_within.
	func place_within(lane: LaneRun, bounds: Vector2, roll: float) -> float:
		if lane.corridor() % 5 == 3:
			return NAN
		return bounds.x + (bounds.y - bounds.x) * roll


var _out := StreamPeerBuffer.new()


func record(_tree: SceneTree, folder: String, large: bool) -> void:
	var shots := 24 if large else 4
	for number in shots:
		_shot(number)
	var file := FileAccess.open(folder.path_join("pan.bin"), FileAccess.WRITE)
	file.store_buffer(_out.data_array)
	file.close()


func _shot(number: int) -> void:
	var draws := RandomNumberGenerator.new()
	draws.seed = hash("shot %d" % number)
	var way := Way.new()
	way.start = Vector2(600.0 + 173.0 * float(number % 7), 800.0 + 211.0 * float(number % 5))
	var paces: Array[Vector2] = [Vector2(220.0, 0.0), Vector2(0.0, 190.0), Vector2(150.0, 130.0), Vector2(-240.0, 40.0)]
	way.pace = paces[number % 4]
	way.lasts = 3.0 + float(number % 3) * 2.3
	var room := ROOMS[number % 2]
	var timetable := PanTimetable.new(Lattices.game(), Places.new(), way, room, draws)
	_out.put_u32(number)
	_out.put_64(draws.seed)
	_out.put_64(draws.state)
	_place(way.start)
	_place(way.pace)
	_out.put_double(way.lasts)
	_out.put_double(room)
	var entries: Array = timetable.get("_entries")
	_out.put_u16(entries.size())
	for entry: PanTimetable.Entry in entries:
		_entry(entry)
	var now := 0.0
	while now < way.lasts + 1.0:
		var entry := timetable.next(now)
		while entry != null:
			_out.put_u8(1)
			_entry(entry)
			entry = timetable.next(now)
		_out.put_u8(0)
		var shown := timetable.picture_at(now)
		_place(shown.position)
		_place(shown.size)
		var beside := way.point_at(now) + Vector2(Tuning.VIEW_HALF_EXTENT.x + 40.0 + 20.0 * now, 0.0)
		_place(beside)
		_out.put_u8(1 if timetable.is_unseen(beside, now) else 0)
		now += 0.37


func _entry(entry: PanTimetable.Entry) -> void:
	var lane := entry.lane()
	_out.put_u8(1 if lane.is_vertical() else 0)
	_out.put_32(lane.corridor())
	_out.put_32(lane.offset())
	_out.put_double(lane.direction())
	_out.put_double(entry.speed())
	_out.put_double(entry.since())
	_out.put_double(entry.enters())
	_out.put_double(entry.leaves())
	_out.put_double(entry.along_at(entry.since()))
	_place(entry.point_at(entry.enters()))


func _place(value: Vector2) -> void:
	_out.put_float(value.x)
	_out.put_float(value.y)
