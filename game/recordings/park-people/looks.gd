extends RefCounted
## Every picture a person of a park can be drawn with, whatever their clock: each kind, each of who they may be, each
## way they may face, each pose, look and breath, and what is left once they have gone; and a child walking out, turned
## every way. `crates/park-people/src/old_game.rs` reads `looks.answers`:
##   d <kind> <who> <way> <play> <pose> <look> <up> <gone> : <lines>
##   f <who> <facing x> <facing y> <walked or -> : <lines>

const Lines := preload("lines.gd")

const SITTING: Array[StringName] = [&"rests", &"leans", &"crosses", &"to_lean_1", &"to_lean_2", &"to_lean_3",
	&"to_cross_1", &"to_cross_2", &"to_cross_3"]
const STANDING: Array[StringName] = [&"weight_left", &"weight_right", &"stands"]
const COAT := Color(0.25, 0.5, 0.75)

var _lines := Lines.new()


func record(folder: String, _large: bool, root: Node) -> void:
	_lines.open(folder.path_join("looks.answers"))
	_lines.library.acquire(&"crowd")
	_lines.library.acquire(&"park")
	var canvas := Node2D.new()
	root.add_child(canvas)
	var four: Array[StringName] = [ParkPersonLook.SOUTH, ParkPersonLook.EAST, ParkPersonLook.WEST,
		ParkPersonLook.NORTH]
	var three: Array[StringName] = [ParkPersonLook.SOUTH, ParkPersonLook.EAST, ParkPersonLook.WEST]
	var south: Array[StringName] = [ParkPersonLook.SOUTH]
	for who in ParkPersonLook.GROWN_UPS:
		for way in four:
			for pose in SITTING:
				_every_look(canvas, ParkPeople.Pose.SITTING, who, way, &"digs", pose)
		for way in three:
			for pose in STANDING:
				_every_look(canvas, ParkPeople.Pose.STANDING, who, way, &"digs", pose)
	for who in ParkPersonLook.CHILDREN:
		for way in three:
			for play in ParkPersonClock.PLAYS:
				var poses: Array[StringName] = []
				for part: Array in ParkPersonClock.STROKES[play]:
					var pose: StringName = part[0]
					if not poses.has(pose):
						poses.append(pose)
				for pose in poses:
					_every_look(canvas, ParkPeople.Pose.CHILD, who, way, play, pose)
		for way in south:
			for number in ParkSwing.PICTURES:
				_every_look(canvas, ParkPeople.Pose.CHILD_SWINGING, who, way, &"digs",
						StringName("swings_%d" % number))
			for number in ParkSwing.PICTURES / 2 + 1:
				_one(canvas, ParkPeople.Pose.CHILD_SWINGING, who, way, &"digs", StringName("left_%d" % number),
						ParkPersonClock.AHEAD, false, true)
			for number in 7:
				_every_look(canvas, ParkPeople.Pose.CHILD_PUSHING, who, way, &"digs", StringName("pushes_%d" % number))
	_on_foot(canvas)
	_lines.out.close()
	canvas.free()


func _every_look(canvas: Node2D, kind: ParkPeople.Pose, who: StringName, way: StringName, play: StringName,
		pose: StringName) -> void:
	for look: StringName in [ParkPersonClock.AHEAD, ParkPersonClock.EYES_SHUT, &"left", &"right"]:
		for up: bool in [false, true]:
			# The chest comes up only in who sits or stands, and in no picture on the way between two ways of sitting.
			if up and (kind > ParkPeople.Pose.STANDING or ParkPersonClock.is_on_the_way(pose)):
				continue
			_one(canvas, kind, who, way, play, pose, look, up, false)
	if not (kind == ParkPeople.Pose.CHILD_SWINGING):
		_one(canvas, kind, who, way, play, pose, ParkPersonClock.AHEAD, false, true)


func _one(canvas: Node2D, kind: ParkPeople.Pose, who: StringName, way: StringName, play: StringName,
		pose: StringName, look: StringName, up: bool, gone: bool) -> void:
	var person := ParkPersonLook.new(kind, who, way, play)
	var drawer := _lines.sinks.scenery()
	var shadow := _lines.shadow()
	if gone:
		person.draw_what_stays(canvas, drawer, _lines.library.region, pose)
		person.cast_what_stays(shadow, pose)
	else:
		var clock := person.clock(1)
		clock.set("_pose", pose)
		clock.set("_chest_up", up)
		clock.set("_look", look)
		person.draw_on(canvas, drawer, _lines.library.region, clock, COAT)
		person.cast_on(shadow, pose)
	var found := _lines.shadow_lines(shadow)
	found.append_array(_lines.laid_lines(COAT))
	_lines.out.store_line("d %d %s %s %s %s %s %d %d : %s" % [kind, who, way, play, pose, look, int(up), int(gone),
			Lines.numbers(found)])
	shadow.free()


func _on_foot(canvas: Node2D) -> void:
	var facings: Array[Vector2] = []
	for sector in 8:
		facings.append(EightDirection.way(sector))
	facings.append_array([Vector2(0.9, 0.5), Vector2(-0.2, -1.0), Vector2(-3.0, 1.1)])
	for who in ParkPersonLook.CHILDREN:
		var person := ParkPersonLook.new(ParkPeople.Pose.CHILD, who, ParkPersonLook.SOUTH)
		for facing in facings:
			for walked: float in [-1.0, 0.0, 6.4, 6.5, 12.9, 13.0, 19.6, 25.9, 26.0, 40.0, 1000.3]:
				var sector := EightDirection.nearest(facing)
				var frame := ParkPersonLook.STANDING_FRAME if walked < 0.0 else ParkPersonLook.walking_frame(walked)
				var drawer := _lines.sinks.scenery()
				var shadow := _lines.shadow()
				person.cast_on_foot(shadow, sector, frame)
				person.draw_on_foot(canvas, drawer, _lines.library.region, sector, frame, COAT)
				var found := _lines.shadow_lines(shadow)
				found.append_array(_lines.laid_lines(COAT))
				_lines.out.store_line("f %s %s %s %s : %s" % [who, Lines.f32(facing.x), Lines.f32(facing.y),
						"-" if walked < 0.0 else Lines.f64(walked), Lines.numbers(found)])
				shadow.free()
