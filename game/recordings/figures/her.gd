extends RefCounted
## Walks her as the old game does and writes down, for each tick, what her look is made from and what it came to: the
## pictures of the parent and the stroller and where their feet stand, the shadows, the tints, the two marks and whether
## any of her lies over a few places. `crates/figures/src/her_look/old_game.rs` reads it.
##
## Her ticks are run by hand, one after the other, inside one physics frame, so nothing else of a tree moves her.

const SCENE: PackedScene = preload("res://scenes/player/stroller.tscn")
const HOME := Vector2(1000.0, 1000.0)
const TICK := 1.0 / 30.0
## The places asked about, from where she stands: over her head, beside her, under her feet and far off.
const ASKED: Array[Rect2] = [
	Rect2(-4.0, -48.0, 8.0, 8.0), Rect2(24.0, -20.0, 10.0, 10.0),
	Rect2(-4.0, 6.0, 8.0, 8.0), Rect2(60.0, -20.0, 10.0, 10.0),
]
## The names her look may ask for.
const PREFIXES: Array[String] = [
	"illustrated/mother/", "illustrated/father/", "illustrated/mother-carrying/", "illustrated/father-carrying/",
	"illustrated/stroller/", "props/alert", "props/baby_",
]

var _tree: SceneTree
var _names: Array[String] = []
var _out := StreamPeerBuffer.new()
var _library := AtlasLibrary.new()


func record(tree: SceneTree, folder: String, large: bool) -> void:
	_tree = tree
	_write_names(folder)
	_walks(300 if large else 45)
	_turns_on_the_spot()
	_runs(3 if large else 1)
	_others(3 if large else 1)
	_marks()
	_doorway_and_hut()
	var file := FileAccess.open(folder.path_join("her.bin"), FileAccess.WRITE)
	file.store_buffer(_out.data_array)
	file.close()


## Every name of her pictures the sheets hold, with its size and where its part lies, sorted.
func _write_names(folder: String) -> void:
	var table := AtlasTable.baked()
	for group: StringName in table.groups():
		_library.acquire(group)
	var regions: Dictionary = table.get("_regions")
	for key: StringName in regions.keys():
		var name := String(key)
		for prefix in PREFIXES:
			if name.begins_with(prefix):
				_names.append(name)
				break
	_names.sort()
	var lines: PackedStringArray = []
	for name in _names:
		var region := _library.region(StringName(name))
		var size := region.get_size()
		lines.append("%s %d %d %d %d %d %d" % [name, int(size.x), int(size.y), int(region.margin.position.x),
				int(region.margin.position.y), int(region.region.size.x), int(region.region.size.y)])
	var file := FileAccess.open(folder.path_join("names.txt"), FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	file.close()


func _rig(father: bool, carrying: bool) -> Stroller:
	var rig: Stroller = SCENE.instantiate()
	rig.draw_as_father(father)
	if carrying:
		rig.use_carrying_rig()
	rig.use_atlas(_library)
	rig.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_tree.root.add_child(rig)
	rig.set_physics_process(false)
	rig.set_process(false)
	rig.get_node("Baby").set_physics_process(false)
	rig.reset_at(HOME)
	return rig


## One tick and the picture `between` of the way into it, written down.
func _tick(rig: Stroller, between: float) -> void:
	rig._physics_process(TICK)
	_write(rig, between, Baby.Cue.NONE)


## `ticks` of her walking or running `way`, every other one looked at between two ticks.
func _go(rig: Stroller, way: Vector2, speed: float, ticks: int) -> void:
	rig.lead(way, speed)
	for tick in ticks:
		_tick(rig, 0.35 if tick % 2 == 1 else 1.0)


func _stop(rig: Stroller, ticks: int) -> void:
	rig.release()
	for tick in ticks:
		_tick(rig, 0.6 if tick % 2 == 1 else 1.0)


func _walks(ticks: int) -> void:
	var rig := _rig(false, false)
	for way in 16:
		var heading := Vector2.from_angle(way * TAU / 16.0)
		rig.reset_at(HOME, heading)
		rig._figure.restart()
		_go(rig, heading, Tuning.WALK_SPEED, ticks)
		_stop(rig, 6)
	rig.free()


## Barely moving she stands and turns, a way at a time.
func _turns_on_the_spot() -> void:
	var rig := _rig(false, false)
	rig.reset_at(HOME)
	rig._figure.restart()
	for way in 17:
		_go(rig, Vector2.from_angle(way * TAU / 16.0), 0.5, 6)
	for way: int in [8, 3, 12, 0, 9]:
		_go(rig, Vector2.from_angle(way * TAU / 16.0 + 0.05), 0.5, 7)
	rig.free()


func _runs(times: int) -> void:
	var rig := _rig(false, false)
	for way: int in [0, 4, 9, 14]:
		var heading := Vector2.from_angle(way * TAU / 16.0)
		rig.reset_at(HOME, heading)
		rig._figure.restart()
		_go(rig, heading, Tuning.WALK_SPEED, 15)
		_go(rig, heading, Tuning.RUN_SPEED, 30 * times)
		_go(rig, heading, Tuning.WALK_SPEED, 15)
		_stop(rig, 8)
	rig.free()


## The father pushing, and both of them carrying, each way they are drawn in.
func _others(times: int) -> void:
	for figure: Array in [[true, false, 8], [false, true, 8], [true, true, 8]]:
		var father: bool = figure[0]
		var carrying: bool = figure[1]
		var ways: int = figure[2]
		var rig := _rig(father, carrying)
		for way in ways:
			var heading := Vector2.from_angle(way * TAU / ways)
			rig.reset_at(HOME, heading)
			rig._figure.restart()
			_go(rig, heading, Tuning.WALK_SPEED, 20 * times)
			_go(rig, heading, Tuning.RUN_SPEED, 20 * times)
			_stop(rig, 6)
		rig.free()


## Both marks, over every way she can stand in.
func _marks() -> void:
	for figure: Array in [[false, false, 16], [false, true, 8]]:
		var father: bool = figure[0]
		var carrying: bool = figure[1]
		var ways: int = figure[2]
		var rig := _rig(father, carrying)
		for way in ways:
			rig.reset_at(HOME, Vector2.from_angle(way * TAU / ways))
			rig._figure.restart()
			_tick(rig, 1.0)
			for cue: Baby.Cue in [Baby.Cue.NONE, Baby.Cue.UNSETTLED, Baby.Cue.NEARLY_CRYING, Baby.Cue.ASLEEP,
					Baby.Cue.STIRRING]:
				for alert: Stroller.Alert in [Stroller.Alert.NONE, Stroller.Alert.SOON, Stroller.Alert.NOW]:
					for phase: float in [0.0, 0.2, 0.33]:
						rig._alert = alert
						rig._alert_left = 1.0
						rig._alert_phase = phase
						_write(rig, 1.0, cue)
			rig.go_into_the_dark(0.4)
			_write(rig, 1.0, Baby.Cue.ASLEEP)
		rig.free()


## Out of a house's door, and into a hut.
func _doorway_and_hut() -> void:
	var rig := _rig(false, false)
	var doorway := Rect2(990.0, 950.0, 20.0, 50.0)
	rig.come_from_behind(doorway, Vector2(1000.0, 918.0))
	rig.lead(Vector2.DOWN, Tuning.WALK_SPEED)
	rig._alert = Stroller.Alert.SOON
	rig._alert_left = 1000.0
	for tick in 40:
		_tick(rig, 1.0)
	rig.release()
	rig.hide_for_inspection()
	for tick in 3:
		_tick(rig, 1.0)
	rig.free()


func _bits(value: bool) -> int:
	return 1 if value else 0


func _place(value: Vector2) -> void:
	_out.put_float(value.x)
	_out.put_float(value.y)


func _rect(value: Rect2) -> void:
	_place(value.position)
	_place(value.size)


func _color(value: Color) -> void:
	_out.put_float(value.r)
	_out.put_float(value.g)
	_out.put_float(value.b)
	_out.put_float(value.a)


func _picture(name: String, foot: Vector2) -> void:
	var line := _names.find(name)
	assert(line >= 0, "a picture the sheets do not hold: %s" % name)
	_out.put_u16(line)
	_place(foot)


## The two marks as `Stroller._draw_baby_cue()` and `_draw_alert()` lay them, for this cue: a canvas cannot be asked
## what it was handed, so their lines are written out here over her own answers.
func _marks_of(rig: Stroller, at: Vector2, cue: Baby.Cue) -> Array:
	var marks := []
	if not rig.visible or not rig._marks.visible:
		return marks
	if cue != Baby.Cue.NONE:
		var path := Stroller.BABY_ZZZ
		var flashing := false
		match cue:
			Baby.Cue.UNSETTLED:
				path = Stroller.BABY_FUSS
			Baby.Cue.NEARLY_CRYING:
				path = Stroller.BABY_CRY
				flashing = true
			Baby.Cue.STIRRING:
				flashing = true
		if not (flashing and fmod(rig._alert_phase * Stroller.BABY_CUE_FLASHES_PER_SECOND, 1.0) > 0.6):
			var aside := rig.baby_cue_aside()
			var breath := 0.0 if flashing else sin(rig._alert_phase * TAU) * Stroller.BABY_CUE_BREATH
			marks.append([path, at + rig._indicator_anchor(path,
					rig.pram_draw_offset() + Vector2(aside, -rig.baby_cue_lift() + breath))])
	if rig.alert_level() != Stroller.Alert.NONE:
		var rate := Stroller.CLOSE_FLASHES_PER_SECOND if rig._alert == Stroller.Alert.NOW \
				else Stroller.ALERT_FLASHES_PER_SECOND
		if fmod(rig._alert_phase * rate, 1.0) <= 0.55:
			var mark := Stroller.ALERT_CLOSE if rig._alert == Stroller.Alert.NOW else Stroller.ALERT
			marks.append([mark, at + Vector2(0.0, -Stroller.ALERT_HEIGHT)])
	return marks


## What her look is made from after this tick, and what the old game draws of it `between` of the way into it.
func _write(rig: Stroller, between: float, cue: Baby.Cue) -> void:
	var figure: ParentFigure = rig._figure
	var pushing := figure as PushingFigure
	var pace := rig._pace()
	var gait := clampf(pace, 0.0, 1.6)
	var runs := Stroller._runs_at(gait)
	# As `_process()` does for a planted gait; any other is drawn as the tick left it.
	figure._step._shown = figure._step.at_the_tick()
	if figure.is_planted(pace, Stroller._runs_at(pace)):
		figure.show_between_ticks(between)
	rig._stand_the_shadows()
	var at := rig._drawn_from.lerp(rig.global_position, between)
	var doorway := rig._doorway
	_out.put_u8(_bits(rig._is_male) | _bits(rig.is_carrying()) << 1 | _bits(rig.visible) << 2 | _bits(runs) << 3
			| _bits(doorway.has_area()) << 4)
	_out.put_u8(rig._view_direction)
	_out.put_u8(cue)
	_out.put_u8(rig.alert_level())
	_place(rig._drawn_from)
	_place(rig.global_position)
	_place(rig.facing_direction())
	_out.put_double(gait)
	_out.put_double(figure._step.at_the_tick())
	_out.put_double(figure._step._last_tick)
	_place(figure._cycle_ahead)
	_out.put_double(pushing._rolled if pushing else 0.0)
	_out.put_double(rig._alert_phase)
	_out.put_double(1.0 - rig._marks.self_modulate.a)
	_out.put_double(between)
	if doorway.has_area():
		_rect(doorway)
	var drawn := rig.pose(gait)
	_picture(drawn.parent_source, at + drawn.parent_foot)
	_out.put_u8(_bits(pushing != null))
	if pushing:
		_picture(drawn.pram_source, at + drawn.pram_foot)
		_out.put_u8(_bits(PushingFigure.is_stroller_farther(rig._view_direction)))
	_color(rig.self_modulate)
	var ovals: Array[Rect2] = []
	var node := at + rig._shadow.position
	for oval in rig.shape().shadow_ovals(Vector2.ZERO):
		ovals.append(Rect2(oval.position + node, oval.size))
	if rig._pram_shadow.visible:
		node = at + rig._pram_shadow.position
		for oval in rig.pram_shape().shadow_ovals(rig.pram_draw_offset()):
			ovals.append(Rect2(oval.position + node, oval.size))
	_out.put_u8(ovals.size())
	for oval in ovals:
		_rect(oval)
	var marks := _marks_of(rig, at, cue)
	_out.put_u8(marks.size())
	for mark: Array in marks:
		var path: String = mark[0]
		var foot: Vector2 = mark[1]
		_picture(path, foot)
		_color(rig._marks.self_modulate)
	# Asked at the tick itself alone, which is where a rig that is not interpolated draws her.
	var covers := 0
	if between == 1.0:
		covers = 16
		for i in ASKED.size():
			if rig.draws_over(Rect2(rig.global_position + ASKED[i].position, ASKED[i].size)):
				covers |= 1 << i
	_out.put_u8(covers)
