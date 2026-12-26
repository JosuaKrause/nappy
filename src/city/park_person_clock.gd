class_name ParkPersonClock
extends RefCounted
## **What one of a park's people does when**: the blink, the turn of the head, the breath and the
## change of pose, each after a wait drawn anew, so nobody in a park is a statue and no two of them
## move in step *(inbox #2418 in speckled-marmot: "all of them should have some motion or animation.
## even if it's just a blink or something")*.
##
## **A clock of the person's own.** Every wait is drawn from the person's `roll`
## (`ParkPeople.Placed.roll()`, worked out from the run's city and the place they are in), and the
## clock is told the time and nothing else: where she is never reaches it, since a head that turned as
## she came near, or a person who stirred, would be a warning. No pose lifts a hand over the elbow, and
## nothing flashes.
##
## **The same roll is the same clock, however often it is asked.** The breath, the look and the pose
## each draw from a stream of their own, so a person left alone for a minute and then run on to now is
## where they would have been had every frame asked (`run_to()`): nothing is owed and nothing jumps.
##
## **Who swings and who pushes are one movement**: both take the time of the swing from one number of their own
## (`together`), so the hands are at the back when the seat comes to them, while each blinks by themselves.
##
## Pure: no node, no scene and no engine clock.

## The looks of a head, by the word their pictures carry: ahead, eyes shut, and turned a little to
## either side.
const AHEAD := &"open"
const EYES_SHUT := &"shut"
const TURNED: Array[StringName] = [&"left", &"right"]

## How long the eyes stay shut, and how long from the start of one blink to the next, in seconds.
const BLINK := 0.17
const BETWEEN_BLINKS := Vector2(2.5, 5.5)
## How long a turned head is held, how long after it the next blink comes, and how long after that
## blink's turn the next turn is due.
const HELD_TURN := Vector2(1.2, 2.8)
const AFTER_A_TURN := Vector2(0.6, 2.5)
const BETWEEN_TURNS := Vector2(4.0, 8.0)
## A breath in and out, and the share of it the chest is up for.
const BREATH := Vector2(3.0, 4.4)
const BREATH_IN_SHARE := 0.45
## How long one way of sitting is kept, and how long each of the three pictures on the way to another is shown.
const SEATED := Vector2(5.0, 10.0)
const SHIFTING := 0.15
## How long the weight is on one leg, and how long on both on its way to the other.
const ON_ONE_LEG := Vector2(3.0, 6.0)
const ON_BOTH_LEGS := 0.3
## A child's rest between its strokes, how many strokes there are, and how much slower or faster than
## `STROKES` one goes.
const CHILD_RESTS := Vector2(0.8, 2.6)
const STROKES_AT_ONCE := Vector2i(2, 4)
const PACE := Vector2(0.9, 1.2)

## The two ways a child plays in the sand: digging with a shovel, a pail beside it, and smoothing a
## heap with both hands. Each has the pose it rests in and one stroke, a pose and how long it is held.
const PLAYS: Array[StringName] = [&"digs", &"smooths"]
const RESTS_IN := {&"digs": &"digs_2", &"smooths": &"smooths_1"}
const STROKES := {
	&"digs": [[&"digs_1", 0.45], [&"digs_2", 0.3], [&"digs_3", 0.35], [&"digs_4", 0.5],
			[&"digs_3", 0.25]],
	&"smooths": [[&"smooths_2", 0.5], [&"smooths_1", 0.25], [&"smooths_3", 0.5],
			[&"smooths_1", 0.25]],
}
## The three ways of sitting. Leaning forward and crossing the legs are each reached from resting
## against the back, through three pictures named `to_lean_` or `to_cross_` and their number.
const RESTS := &"rests"
const LEANS := &"leans"
const CROSSES := &"crosses"
const _ON_THE_WAY := {LEANS: "to_lean_%d", CROSSES: "to_cross_%d"}
## The stances of somebody standing: the weight on either leg, and on both between the two.
const ON_A_LEG: Array[StringName] = [&"weight_left", &"weight_right"]
const ON_BOTH := &"stands"

## A pose and how long it is held.
class Held extends RefCounted:
	var _pose: StringName
	var _seconds: float

	func _init(held_pose: StringName, for_seconds: float) -> void:
		_pose = held_pose
		_seconds = for_seconds

	func pose() -> StringName:
		return _pose

	func seconds() -> float:
		return _seconds

var _kind: ParkPeople.Pose
var _play: StringName

## The chance each of the three draws from.
var _breath_chance := RandomNumberGenerator.new()
var _look_chance := RandomNumberGenerator.new()
var _pose_chance := RandomNumberGenerator.new()

var _chest_up := false
var _breath := 0.0
var _breath_changes := INF

var _look := AHEAD
var _look_changes := 0.0
var _turn_due := 0.0
## Which side the head turns to next, an index into `TURNED`.
var _side := 0

## The pose now, the last one that was kept for a while, the one before it, and what comes next.
var _pose: StringName
var _settled: StringName
var _settled_before: StringName
var _pose_changes := 0.0
var _coming: Array[Held] = []
## One swing there and back of who swings or who pushes, empty for everybody else.
var _round: Array[Held] = []

var _next_change := 0.0

## The clock of somebody of `kind`, at the start of their day. `play` is which of `PLAYS` a child is at,
## and nobody else's; `together` is what who swings and who pushes share (`ParkPeople.Placed.together()`).
func _init(kind: ParkPeople.Pose, roll: int, play: StringName = PLAYS[0], together := 0) -> void:
	_kind = kind
	_play = play
	_breath_chance.seed = hash([roll, "breath"])
	_look_chance.seed = hash([roll, "look"])
	_pose_chance.seed = hash([roll, "pose"])
	if kind in [ParkPeople.Pose.SITTING, ParkPeople.Pose.STANDING]:
		_breath = _between(_breath_chance, BREATH)
		_breath_changes = _breath_chance.randf_range(0.0, _breath * (1.0 - BREATH_IN_SHARE))
	_look_changes = _look_chance.randf_range(0.0, BETWEEN_BLINKS.y)
	_turn_due = _look_chance.randf_range(0.0, BETWEEN_TURNS.y)
	_side = _look_chance.randi_range(0, 1)
	# Some way into the first pose already, so a park's people do not all begin one together.
	match kind:
		ParkPeople.Pose.SITTING:
			_settled = [RESTS, LEANS, CROSSES][_pose_chance.randi_range(0, 2)]
			_pose_changes = _pose_chance.randf_range(0.0, SEATED.y)
		ParkPeople.Pose.STANDING:
			_settled = ON_A_LEG[_pose_chance.randi_range(0, 1)]
			_pose_changes = _pose_chance.randf_range(0.0, ON_ONE_LEG.y)
		ParkPeople.Pose.CHILD_SWINGING, ParkPeople.Pose.CHILD_PUSHING:
			_pose_chance.seed = hash([together, "swing"])
			var pace := _between(_pose_chance, ParkSwing.PACE)
			_round = ParkSwing.swinging(pace) if kind == ParkPeople.Pose.CHILD_SWINGING else ParkSwing.pushing(pace)
			_pose_changes = -_pose_chance.randf() * ParkSwing.THERE_AND_BACK * pace
			while _pose_changes <= 0.0:
				_pose_on()
			_settled = _pose
		_:
			_settled = RESTS_IN[play]
			_pose_changes = _pose_chance.randf_range(0.0, CHILD_RESTS.y)
	_pose = _settled
	_mark_the_next_change()

## How the person is held now: one of the poses their pictures are named by.
func pose() -> StringName:
	return _pose

## Whether the chest is up. Not on the way between two ways of sitting, where no picture has it.
func breathes_in() -> bool:
	return _chest_up and not is_on_the_way(_pose)

## What the head does now: `AHEAD`, `EYES_SHUT` or one of `TURNED`.
func look() -> StringName:
	return _look

## The moment the next of the three changes, in the seconds `run_to()` is told: until then nothing about
## the person does.
func next_change() -> float:
	return _next_change

## **The first moment from `from` on, in the seconds `run_to()` is told, at which whoever it is may get up**: `from` itself for
## everybody but who swings, who sits on until the seat hangs straight down (`ParkSwing.hangs_straight()`), less than half a
## swing more. It changes nothing.
func gets_up_at(from: float) -> float:
	if _kind != ParkPeople.Pose.CHILD_SWINGING:
		return from
	var at_pose := _pose
	var starts := -INF
	var ends := _pose_changes
	var coming: Array[Held] = _coming.duplicate()
	while ends <= from or not ParkSwing.hangs_straight(at_pose):
		if coming.is_empty():
			coming.append_array(_round)
		var held: Held = coming.pop_front()
		at_pose = held.pose()
		starts = ends
		ends += held.seconds()
	return maxf(from, starts)

## Whoever it is gets up and goes: nothing of them changes any more, and what goes on is the seat of a swing, which
## swings out (`ParkSwing.swinging_out()`).
func get_up() -> void:
	_breath_changes = INF
	_look_changes = INF
	if _kind == ParkPeople.Pose.CHILD_SWINGING:
		_coming = ParkSwing.swinging_out(_pose)
		_pose_on()
	else:
		_pose_changes = INF
	_mark_the_next_change()

## Runs the clock on to `now`, seconds since it began, and answers whether the person is to be drawn
## anew. A `now` the clock has already reached changes nothing.
func run_to(now: float) -> bool:
	if now < _next_change:
		return false
	var before: Array = [_pose, breathes_in(), _look]
	while _breath_changes <= now:
		_chest_up = not _chest_up
		_breath_changes += _breath * (BREATH_IN_SHARE if _chest_up else 1.0 - BREATH_IN_SHARE)
	while _look_changes <= now:
		_look_on()
	while _pose_changes <= now:
		_pose_on()
	_mark_the_next_change()
	return before != [_pose, breathes_in(), _look]

## Whether `somebodys_pose` is one of the pictures between two ways of sitting.
static func is_on_the_way(somebodys_pose: StringName) -> bool:
	return somebodys_pose.begins_with("to_")

func _mark_the_next_change() -> void:
	_next_change = minf(_breath_changes, minf(_look_changes, _pose_changes))

## The next change of the look: a blink or a turn begins, or the one that stands ends.
func _look_on() -> void:
	if _look == EYES_SHUT:
		_look = AHEAD
		_look_changes += _between(_look_chance, BETWEEN_BLINKS) - BLINK
	elif _look != AHEAD:
		_look = AHEAD
		_look_changes += _between(_look_chance, AFTER_A_TURN)
		_turn_due = _look_changes + _between(_look_chance, BETWEEN_TURNS)
	elif _look_changes >= _turn_due:
		_look = TURNED[_side]
		_side = 1 - _side
		_look_changes += _between(_look_chance, HELD_TURN)
	else:
		_look = EYES_SHUT
		_look_changes += BLINK

## The next pose, worked out a stretch at a time.
func _pose_on() -> void:
	if _coming.is_empty():
		match _kind:
			ParkPeople.Pose.SITTING:
				_sit_another_way()
			ParkPeople.Pose.STANDING:
				_coming.append(Held.new(ON_BOTH, ON_BOTH_LEGS))
				_settle_in(ON_A_LEG[1 - ON_A_LEG.find(_settled)], ON_ONE_LEG)
			ParkPeople.Pose.CHILD_SWINGING, ParkPeople.Pose.CHILD_PUSHING:
				_coming.append_array(_round)
			_:
				_play_on()
	var held: Held = _coming.pop_front()
	_pose = held.pose()
	_pose_changes += held.seconds()

## From resting against the back to leaning or to crossed legs, whichever it was not the last time, and
## from either back to resting.
func _sit_another_way() -> void:
	var going_to := RESTS
	var by := _settled
	var order: Array[int] = [3, 2, 1]
	if _settled == RESTS:
		going_to = [LEANS, CROSSES][_pose_chance.randi_range(0, 1)]
		if _settled_before != &"":
			going_to = CROSSES if _settled_before == LEANS else LEANS
		by = going_to
		order = [1, 2, 3]
	var way: String = _ON_THE_WAY[by]
	for number in order:
		_coming.append(Held.new(StringName(way % number), SHIFTING))
	_settle_in(going_to, SEATED)

func _settle_in(new_pose: StringName, seconds: Vector2) -> void:
	_settled_before = _settled
	_settled = new_pose
	_coming.append(Held.new(new_pose, _between(_pose_chance, seconds)))

## A few strokes and a rest.
func _play_on() -> void:
	var stroke: Array = STROKES[_play]
	for _n in _pose_chance.randi_range(STROKES_AT_ONCE.x, STROKES_AT_ONCE.y):
		var pace := _between(_pose_chance, PACE)
		for part: Array in stroke:
			var held: float = part[1]
			var held_pose: StringName = part[0]
			_coming.append(Held.new(held_pose, held * pace))
	_coming.append(Held.new(_settled, _between(_pose_chance, CHILD_RESTS)))

static func _between(chance: RandomNumberGenerator, ends: Vector2) -> float:
	return chance.randf_range(ends.x, ends.y)
