extends RefCounted
## Asks every modelled figure of the old game for every pose it has, facing each of the eight ways, at many grounds: which
## picture and shadow show, where they lie and what they fill; every way of standing; and the legs of one who turns.
## `crates/figures/src/modelled_old_game.rs` reads it and asks `ports::ModelledFigure` the same.

const RecordingGroundShadow := preload("res://tests/recording_ground_shadow.gd")

## px of ground, and for what is done on the spot the seconds of it.
const FEW: Array[float] = [0.0, 3.1, 7.9, 13.37, 22.0, 41.7, 96.3, 250.5]
## How far the large set goes and how finely, and some far beyond.
const MANY_STEPS := 450
const MANY_APART := 0.9
const FAR: Array[float] = [10000.3, 123456.7]
## The first three figures have pictures of themselves standing and reaching, which their gaits do not name.
const WHO_STANDS := 3
## The small set keeps one of so many of what is asked, a number that shares no divisor with how many grounds, ways and
## ways of standing there are, so that all of them come up. The large set keeps all.
const ONE_IN_OF_THE_SMALL := 11
const ONE_IN_OF_THE_STANDS := 7

var _every := 1
var _every_stand := 1
var _asked := 0
var _stood := 0
var _out := StreamPeerBuffer.new()
var _library := AtlasLibrary.new()


func record(_tree: SceneTree, folder: String, large: bool) -> void:
	_every = 1 if large else ONE_IN_OF_THE_SMALL
	_every_stand = 1 if large else ONE_IN_OF_THE_STANDS
	for sector in 8:
		_out.put_double(ModelledFigure.ground_seen(sector))
	var grounds: Array[float] = FEW.duplicate()
	if large:
		for step in MANY_STEPS:
			grounds.append(float(step) * MANY_APART)
		grounds.append_array(FAR)
	var figures: Array[ModelledFigure] = [ModelledFigure.policeman(), ModelledFigure.robber(), ModelledFigure.guard(),
			ModelledFigure.shouter(), ModelledFigure.dog_walker(), ModelledFigure.walked_dog(),
			ModelledFigure.loose_dog(), ModelledFigure.charging_dog()]
	for number in figures.size():
		var figure := figures[number]
		var poses: Array[int] = []
		if number < WHO_STANDS:
			poses = [ModelledFigure.Pose.STANDING, ModelledFigure.Pose.ALERT, ModelledFigure.Pose.LUNGING]
		var gaits: Dictionary = figure.get("_gaits")
		for pose: int in gaits.keys():
			poses.append(pose)
		for pose in poses:
			for sector in 8:
				for ground in grounds:
					_pose(number, figure, pose, gaits.has(pose), sector, ground)
				# A bound's flights are passed through finely.
				if number >= 6 and gaits.has(pose) and pose != ModelledFigure.Pose.JOGGING:
					var cycle := figure.ground_a_cycle(pose as ModelledFigure.Pose, sector) if _is_a_bound(pose) else 0.0
					if cycle > 0.0:
						for step in 40:
							_pose(number, figure, pose, true, sector, cycle * float(step) / 39.0)
		if number < WHO_STANDS:
			_stands(number, figure)
	_legs(large)
	var file := FileAccess.open(folder.path_join("modelled.bin"), FileAccess.WRITE)
	file.store_buffer(_out.data_array)
	file.close()


func _is_a_bound(pose: int) -> bool:
	return pose == ModelledFigure.Pose.RUNNING or pose == ModelledFigure.Pose.RUNNING_BARKING


func _pose(number: int, figure: ModelledFigure, asked: int, is_gait: bool, sector: int, ground: float) -> void:
	var pose := asked as ModelledFigure.Pose
	_asked += 1
	if _asked % _every != 0:
		return
	_out.put_u8(1)
	_out.put_u8(number)
	_out.put_u8(pose)
	_out.put_u8(sector)
	_out.put_double(ground)
	_name(figure.picture(pose, sector, ground))
	_out.put_u8(1 if figure.is_mirrored(pose, sector) else 0)
	_out.put_32(figure.frame(pose, ground))
	_out.put_u8(1 if figure.is_passing(pose, ground) else 0)
	_out.put_u8(1 if figure.steps_between_ticks(pose) else 0)
	# The old script asks a gait for both, and ends with an error for a pose that is none.
	_out.put_double(figure.ground_a_cycle(pose, sector) if is_gait else 0.0)
	_out.put_double(figure.into_a_cycle(pose, sector, ground) if is_gait else 0.0)
	_place(figure.foot())
	_place(figure.off_his_ground(pose, sector, ground))
	var shadow: RecordingGroundShadow = RecordingGroundShadow.new(_library)
	shadow.begin_cast()
	figure.cast_on(shadow, pose, sector, ground)
	shadow.end_cast()
	_name(String(shadow.picture()))
	_place(shadow.picture_box().position)
	shadow.free()
	_rect(figure.filled(pose, sector, ground))
	_rect(figure.shadow_filled(pose, sector, ground))


func _stands(number: int, figure: ModelledFigure) -> void:
	var stands := StandingMotion.new()
	for sector in 8:
		for weight in 3:
			for breath in 2:
				for looks in 3:
					for eyes in 2:
						_stood += 1
						if _stood % _every_stand != 0:
							continue
						stands.set("_weight", weight)
						stands.set("_breathes_out", breath == 1)
						stands.set("_look", looks)
						stands.set("_eyes_shut", eyes == 1)
						_out.put_u8(2)
						for byte: int in [number, sector, weight, breath, looks, eyes]:
							_out.put_u8(byte)
						_name(figure.picture(ModelledFigure.Pose.STANDING, sector, 5.0, stands))


## One who goes on and turns now and then.
func _legs(large: bool) -> void:
	var legs := ModelledFigure.Legs.new()
	var covered := 0.0
	var sector := 0
	for step in (4000 if large else 60):
		covered += float(step % 7) * 1.13
		if step % 5 == 0:
			sector = posmod(sector + step % 11 - 3, 8)
		_out.put_u8(3)
		_out.put_u8(sector)
		_out.put_double(covered)
		_out.put_double(legs.ground(covered, sector))


## A picture's name without the folder all of them are in.
func _name(named: String) -> void:
	_out.put_utf8_string(named.trim_prefix("illustrated/"))


func _place(at: Vector2) -> void:
	_out.put_float(at.x)
	_out.put_float(at.y)


func _rect(rect: Rect2) -> void:
	_place(rect.position)
	_place(rect.size)
