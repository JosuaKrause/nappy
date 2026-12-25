class_name ParkPersonLook
extends RefCounted
## **One of a park's people as they are drawn**: who they are, which way they face, and the pictures of
## them, rendered from the modelled pedestrian and a modelled child (`art/illustrated/park-people/`, made by
## `docs/evidence/jolly-penguin-the-parks-people-move-2026-12-19/people.py`).
##
## **A person is three pictures, one over the other**: the coat, in greys and the same for everybody, tinted
## with the person's own colour; the hands, legs and shoes of one person; and the head of one person. So a
## blink is another head, a breath another coat with the head a pixel higher, and nobody needs a picture of
## every look in every pose. All three are drawn on one canvas item, and the long shadow on another
## (`GroundShadow`), which falls the one way whichever way the person faces.
##
## Holds no moment: what the person does now is their clock's (`ParkPersonClock`), handed in with every
## drawing. The figure at rest (`ParkFigure`) and a child walking out of a closed park (`ParkLeaver`) are each
## drawn by one, so the child who gets up is the child who played.

## The grown-ups and the children, by the word their pictures carry.
const GROWN_UPS: Array[StringName] = [&"brown", &"gray", &"long", &"curls"]
const CHILDREN: Array[StringName] = [&"fair", &"tails"]
## Who stands with a paper cup in the hand; the others' arms hang loose.
const WITH_A_CUP: Array[StringName] = [&"gray", &"long"]

const SOUTH := ParkSeat.SOUTH
const EAST := ParkSeat.EAST
const WEST := ParkSeat.WEST
const NORTH := ParkSeat.NORTH
## The way a child on foot is drawn for each of `EightDirection`'s sectors.
const WAY_BY_SECTOR: Array[StringName] = [EAST, EAST, SOUTH, WEST, WEST, WEST, NORTH, EAST]

const _PICTURES := "illustrated/park-people/%s"
const _SHADOWS := "illustrated/long-shadows/park_%s"

# Where the person's ground point is on each canvas, in px from its top left corner, as the render writes it
# beside the pictures (`art/illustrated/park-people/places.json`), and for a head the middle of it.
const GROUND := {
	ParkPeople.Pose.SITTING: Vector2(9.0, 22.0),
	ParkPeople.Pose.STANDING: Vector2(11.0, 30.0),
	ParkPeople.Pose.CHILD: Vector2(15.0, 12.0),
}
const GROUND_ON_FOOT := Vector2(8.0, 17.0)
const MIDDLE_OF_A_HEAD := Vector2(8.0, 7.0)
const SHADOW_GROUND := {
	ParkPeople.Pose.STANDING: Vector2(26.0, 3.0),
	ParkPeople.Pose.CHILD: Vector2(16.0, 5.0),
}
const SHADOW_GROUND_ON_FOOT := Vector2(18.0, 4.0)

## Where the middle of the head is from the ground point, in px, by the way the person faces and the pose
## (the render's `heads`). While the chest is up it is a pixel higher (`BREATH`).
const HEAD_AT := {
	&"south_rests": Vector2(0.0, -23.0),
	&"south_leans": Vector2(0.0, -17.0),
	&"south_crosses": Vector2(0.0, -23.0),
	&"south_to_lean_1": Vector2(0.0, -22.0),
	&"south_to_lean_2": Vector2(0.0, -21.0),
	&"south_to_lean_3": Vector2(0.0, -19.0),
	&"south_to_cross_1": Vector2(0.0, -23.0),
	&"south_to_cross_2": Vector2(0.0, -23.0),
	&"south_to_cross_3": Vector2(0.0, -23.0),
	&"south_stands": Vector2(0.0, -27.0),
	&"south_weight_left": Vector2(2.0, -27.0),
	&"south_weight_right": Vector2(-2.0, -27.0),
	&"east_stands": Vector2(0.0, -28.0),
	&"east_weight_left": Vector2(0.0, -28.0),
	&"east_weight_right": Vector2(0.0, -26.0),
	&"west_stands": Vector2(0.0, -28.0),
	&"west_weight_left": Vector2(0.0, -26.0),
	&"west_weight_right": Vector2(0.0, -28.0),
	&"south_digs_1": Vector2(0.0, -9.0),
	&"south_digs_2": Vector2(0.0, -10.0),
	&"south_digs_3": Vector2(0.0, -10.0),
	&"south_digs_4": Vector2(0.0, -10.0),
	&"south_smooths_1": Vector2(0.0, -10.0),
	&"south_smooths_2": Vector2(0.0, -10.0),
	&"south_smooths_3": Vector2(0.0, -10.0),
	&"east_digs_1": Vector2(3.0, -11.0),
	&"east_digs_2": Vector2(3.0, -11.0),
	&"east_digs_3": Vector2(2.0, -12.0),
	&"east_digs_4": Vector2(2.0, -12.0),
	&"east_smooths_1": Vector2(3.0, -11.0),
	&"east_smooths_2": Vector2(3.0, -11.0),
	&"east_smooths_3": Vector2(3.0, -11.0),
	&"west_digs_1": Vector2(-3.0, -11.0),
	&"west_digs_2": Vector2(-3.0, -11.0),
	&"west_digs_3": Vector2(-2.0, -12.0),
	&"west_digs_4": Vector2(-2.0, -12.0),
	&"west_smooths_1": Vector2(-3.0, -11.0),
	&"west_smooths_2": Vector2(-3.0, -11.0),
	&"west_smooths_3": Vector2(-3.0, -11.0),
}
## The same for a child on foot.
const HEAD_ON_FOOT_AT := {
	&"south_stands": Vector2(0.0, -16.0),
	&"south_steps_1": Vector2(0.0, -16.0),
	&"south_steps_2": Vector2(0.0, -16.0),
	&"east_stands": Vector2(1.0, -17.0),
	&"east_steps_1": Vector2(1.0, -16.0),
	&"east_steps_2": Vector2(1.0, -16.0),
	&"west_stands": Vector2(-1.0, -17.0),
	&"west_steps_1": Vector2(-1.0, -16.0),
	&"west_steps_2": Vector2(-1.0, -16.0),
	&"north_stands": Vector2(0.0, -17.0),
	&"north_steps_1": Vector2(0.0, -17.0),
	&"north_steps_2": Vector2(0.0, -17.0),
}
const BREATH := Vector2(0.0, -1.0)

## Everything any of these pictures covers, the shadows included, from where the person is placed: what the
## scenery's residency and the drawn view are asked about.
const REACH := Rect2(-36.0, -42.0, 62.0, 74.0)

## The walk of a child on foot: a step, both feet together, the other step and together again, over the
## ground two of its steps cover, in px.
const WALK: Array[StringName] = [&"steps_1", &"stands", &"steps_2", &"stands"]
const WALK_CYCLE := 26.0

var _kind: ParkPeople.Pose
var _who: StringName
var _way: StringName
var _play: StringName

## Somebody of `kind`: `who` of `GROWN_UPS` or `CHILDREN`, facing `way`, and for a child at which of
## `ParkPersonClock.PLAYS`.
func _init(kind: ParkPeople.Pose, who: StringName, way: StringName,
		play: StringName = ParkPersonClock.PLAYS[0]) -> void:
	_kind = kind
	_who = who
	_way = way
	_play = play

## Whether they sit, stand or play.
func kind() -> ParkPeople.Pose:
	return _kind

## Which of the modelled people they are.
func who() -> StringName:
	return _who

## The way they face.
func way() -> StringName:
	return _way

## Whether they are one of `CHILDREN`.
func is_a_child() -> bool:
	return _who in CHILDREN

## Whether what they do is somebody else's half as well, so that their time may never stop for one of them alone.
func keeps_time_with_another() -> bool:
	return _kind in [ParkPeople.Pose.CHILD_SWINGING, ParkPeople.Pose.CHILD_PUSHING]

## A clock for this person, which is all of theirs that moves; `together` as `ParkPeople.Placed.together()` has it.
func clock(roll: int, together := 0) -> ParkPersonClock:
	return ParkPersonClock.new(_kind, roll, _play, together)

# ------------------------------------------------------------------ at rest ---

## Draws the person onto `canvas` as `clock` has them, the place they are in at its origin and the coat in
## `coat`; who sits is drawn on their bench. `picture_of` answers a region name with its picture
## (`AtlasLibrary.region()`), and `drawer` lays it.
func draw_on(canvas: CanvasItem, drawer: SceneryDrawer, picture_of: Callable, clock_now: ParkPersonClock,
		coat: Color) -> void:
	if keeps_time_with_another():
		_draw_at_the_swings(canvas, drawer, picture_of, clock_now, coat)
		return
	if _kind == ParkPeople.Pose.SITTING:
		draw_what_stays(canvas, drawer, picture_of)
		if _way != SOUTH:
			_draw_on_the_bench(canvas, drawer, picture_of, clock_now, coat)
			return
	var pose := clock_now.pose()
	var held := _held(pose)
	var up := clock_now.breathes_in()
	var head: Vector2 = HEAD_AT["%s_%s" % [_way, pose]]
	var ground: Vector2 = GROUND[_kind]
	_put(canvas, drawer, picture_of, "%s%s_coat" % [held, "_in" if up else ""], -ground, coat)
	_put(canvas, drawer, picture_of, "%s_trim_%s" % [held, _who], -ground)
	_put(canvas, drawer, picture_of, "head_%s_%s_%s" % [_way, _who, clock_now.look()],
			head + (BREATH if up else Vector2.ZERO) - MIDDLE_OF_A_HEAD)

## Draws who sits facing a side or away from the viewer, and what of the bench stands before them (`ParkKit`).
func _draw_on_the_bench(canvas: CanvasItem, drawer: SceneryDrawer, picture_of: Callable, clock_now: ParkPersonClock,
		coat: Color) -> void:
	var pose := clock_now.pose()
	var up := clock_now.breathes_in()
	_lay(canvas, drawer, picture_of, ParkKit.coat(_way, pose, up), -ParkKit.SITTER_GROUND, coat)
	_lay(canvas, drawer, picture_of, ParkKit.trim(_way, pose, _who), -ParkKit.SITTER_GROUND)
	_lay(canvas, drawer, picture_of, ParkKit.head(_way, _who, clock_now.look()),
			ParkKit.head_at(_way, pose) + (BREATH if up else Vector2.ZERO) - MIDDLE_OF_A_HEAD)
	_lay(canvas, drawer, picture_of, ParkKit.before_the_sitter(_way), -ParkKit.BENCH_GROUND)

## Draws who swings, over the seat and its chains, or who pushes.
func _draw_at_the_swings(canvas: CanvasItem, drawer: SceneryDrawer, picture_of: Callable, clock_now: ParkPersonClock,
		coat: Color) -> void:
	var pose := clock_now.pose()
	var up := Vector2.ZERO
	var ground := ParkSwing.PUSHER_GROUND
	if _kind == ParkPeople.Pose.CHILD_SWINGING:
		up = ParkSwing.BEFORE_THE_FRAME
		ground = ParkSwing.CHILD_GROUND
		_lay(canvas, drawer, picture_of, ParkSwing.seat(pose), -ParkSwing.SEAT_GROUND - up)
	_lay(canvas, drawer, picture_of, ParkSwing.coat(pose), -ground - up, coat)
	_lay(canvas, drawer, picture_of, ParkSwing.trim(pose, _who), -ground - up)
	_put(canvas, drawer, picture_of, "head_%s_%s_%s" % [_way, _who, clock_now.look()],
			ParkSwing.head_at(pose) - MIDDLE_OF_A_HEAD - up)

## Draws what is left where they were once they have got up: the bench, the seat of the swing, or the pail and the dug sand.
func draw_what_stays(canvas: CanvasItem, drawer: SceneryDrawer, picture_of: Callable) -> void:
	match _kind:
		ParkPeople.Pose.SITTING:
			_lay(canvas, drawer, picture_of, ParkKit.bench(_way), -ParkKit.BENCH_GROUND)
		ParkPeople.Pose.CHILD_SWINGING:
			_lay(canvas, drawer, picture_of, ParkSwing.seat_left(), -ParkSwing.SEAT_GROUND - ParkSwing.BEFORE_THE_FRAME)
		ParkPeople.Pose.CHILD:
			var ground: Vector2 = GROUND[_kind]
			_put(canvas, drawer, picture_of, "child_%s_%s_left" % [_way, _play], -ground)

## Casts onto `shadow` the long shadow of the person in `pose`, with their bench's or their pail's in the same
## picture. On the way between two ways of sitting it is the shadow of the nearest pose there is one of.
func cast_on(shadow: GroundShadow, pose: StringName) -> void:
	match _kind:
		ParkPeople.Pose.SITTING:
			shadow.cast_picture(ParkKit.shadow(_way, pose), -ParkKit.SHADOW_GROUND)
		ParkPeople.Pose.STANDING:
			_cast(shadow, _held(pose))
		ParkPeople.Pose.CHILD:
			_cast(shadow, "child_%s_%s" % [_way, _play])
		ParkPeople.Pose.CHILD_SWINGING:
			shadow.cast_picture(ParkSwing.shadow(pose), -ParkSwing.CHILD_SHADOW_GROUND - ParkSwing.BEFORE_THE_FRAME)
		ParkPeople.Pose.CHILD_PUSHING:
			shadow.cast_picture(ParkSwing.shadow(pose), -ParkSwing.PUSHER_SHADOW_GROUND)

## Casts onto `shadow` the shadow of what `draw_what_stays()` draws, which for somebody who stood is none.
func cast_what_stays(shadow: GroundShadow) -> void:
	match _kind:
		ParkPeople.Pose.SITTING:
			shadow.cast_picture(ParkKit.shadow(_way, &""), -ParkKit.SHADOW_GROUND)
		ParkPeople.Pose.CHILD_SWINGING:
			shadow.cast_picture(ParkSwing.shadow_left(), -ParkSwing.CHILD_SHADOW_GROUND - ParkSwing.BEFORE_THE_FRAME)
		ParkPeople.Pose.STANDING, ParkPeople.Pose.CHILD_PUSHING:
			var none: Array[Rect2] = []
			shadow.cast(none)
		ParkPeople.Pose.CHILD:
			_cast(shadow, "child_%s_%s_left" % [_way, _play])

func _cast(shadow: GroundShadow, named: String) -> void:
	var ground: Vector2 = SHADOW_GROUND[_kind]
	shadow.cast_picture(StringName(_SHADOWS % named), -ground)

## The word the pictures of this person in `pose` begin with.
func _held(pose: StringName) -> String:
	match _kind:
		ParkPeople.Pose.SITTING:
			return "sitter_%s_%s" % [_way, pose]
		ParkPeople.Pose.STANDING:
			return "stander_%s_%s_%s" % [_way, pose, "cup" if _who in WITH_A_CUP else "loose"]
	return "child_%s_%s" % [_way, pose]

# ------------------------------------------------------------ a child on foot ---

## The frame of a child's walk after `ground` px of it, an index into `WALK`.
static func walking_frame(ground: float) -> int:
	return int(fposmod(ground, WALK_CYCLE) / WALK_CYCLE * WALK.size()) % WALK.size()

## The frame of a child who has stopped, both feet together.
const STANDING_FRAME := 1

## Draws this child on foot, facing `sector` at `frame` of its walk, as `draw_on()` draws it at play.
func draw_on_foot(canvas: CanvasItem, drawer: SceneryDrawer, picture_of: Callable, sector: int,
		frame: int, coat: Color) -> void:
	var facing := WAY_BY_SECTOR[sector]
	var pose := WALK[frame]
	var head: Vector2 = HEAD_ON_FOOT_AT["%s_%s" % [facing, pose]]
	_put(canvas, drawer, picture_of, "child_%s_%s_coat" % [facing, pose], -GROUND_ON_FOOT, coat)
	_put(canvas, drawer, picture_of, "child_%s_%s_trim_%s" % [facing, pose, _who], -GROUND_ON_FOOT)
	_put(canvas, drawer, picture_of, "head_%s_%s_%s" % [facing, _who, ParkPersonClock.AHEAD],
			head - MIDDLE_OF_A_HEAD)

## Casts onto `shadow` the long shadow of the child `draw_on_foot()` draws at the same `sector` and `frame`.
func cast_on_foot(shadow: GroundShadow, sector: int, frame: int) -> void:
	shadow.cast_picture(StringName(_SHADOWS % "child_%s_%s" % [WAY_BY_SECTOR[sector], WALK[frame]]),
			-SHADOW_GROUND_ON_FOOT)

static func _put(canvas: CanvasItem, drawer: SceneryDrawer, picture_of: Callable, named: String, at: Vector2,
		tint := Color.WHITE) -> void:
	_lay(canvas, drawer, picture_of, StringName(_PICTURES % named), at, tint)

static func _lay(canvas: CanvasItem, drawer: SceneryDrawer, picture_of: Callable, region: StringName, at: Vector2,
		tint := Color.WHITE) -> void:
	var picture: AtlasTexture = picture_of.call(region)
	drawer.draw(canvas, picture, Rect2(at, picture.get_size()), Rect2(), tint)
