extends RefCounted
## **What each of the counter's states takes to be said** (`count.gd`): from what was read of a thing on one step, by the
## name of the reading, to the facts it comes to. It asks nothing of the game, so a made-up step says what a real one would:
## the column `not_by` of `game/recordings/moments.tsv` holds one for every moment, and `count.sh check` tries them.
##
## A reading left out is false, zero or empty. A thing waits, brakes or turns by what the game itself goes by, never
## by its standing still or by a mark that stays behind once it is over.

const CAR_CLOSE_PX := 128.0
const WALKER_CLOSE_PX := 40.0
const FAST_PX_PER_SECOND := 80.0
## The tiles of the road, a crosswalk among them.
const ON_THE_ROAD: Array[String] = ["road", "crossing"]
## A step of hers that covers less than this is a stand, and one that covers more than `MOVED_PX` no step of her own.
const STOOD_PX := 0.25
const MOVED_PX := 48.0
## A car or a walker that moved further than this in one step was put down anew.
const PUT_DOWN_PX := 64.0
## A car or a walker that turns back does it where it is: one that moved further in that step was put there.
const TURNS_WITHIN_PX := 16.0
## Slower than this, in px a second, a thing stands; and what lets a car go no faster than `HELD_AT` holds it there.
const STANDS_AT := 1.0
const HELD_AT := 2.0
## A slide goes on for so many steps in a row, one more than a turn of hers takes, and at so many degrees off the way she
## pushes. A body stops her or turns her aside where she pushes into it by this share of her push: one she only stands
## beside does neither.
const SLIDES_FOR := 8.0
const SLIDES_OFF := 10.0
const PUSHES_INTO := 0.3
## Two standing cars are the two of one queue where the ground between them is what the hinder one was told, within this.
const STOPS_WITHIN_PX := 4.0


## The facts of one step of `kind` read as `read`, or none for a kind nobody reads.
static func of(kind: String, read: Dictionary) -> PackedStringArray:
	match kind:
		"car": return car(read)
		"walker": return walker(read)
		"park": return park(read)
		"closure": return closure(read)
		"her": return her(read)
		"baby": return baby(read)
		"event": return event(read)
		"does": return does(read)
		"plan": return plan(read)
		"badges": return badges(read)
		"walk": return walk(read)
		"carried": return carried(read)
	return PackedStringArray()


static func kinds() -> Array[String]:
	return ["car", "walker", "park", "closure", "her", "baby", "event", "does", "plan", "badges", "walk", "carried"]


static func _is(read: Dictionary, what: String) -> bool:
	return bool(read.get(what, false))


static func _far(read: Dictionary, what: String, otherwise := 0.0) -> float:
	return float(read.get(what, otherwise))


static func _word(read: Dictionary, what: String) -> String:
	return str(read.get(what, ""))


## A car: how fast it goes and how far from her, whether it comes down or stands for her, and how fast each thing it gives
## way to lets it go, of which it obeys the slowest (`CarStrategy._give_way()`). It brakes for her only while it goes slower
## than a step ago and nothing else asks more of it, and it has passed her once it goes away from her again.
static func car(read: Dictionary) -> PackedStringArray:
	var says := PackedStringArray()
	var stands := _far(read, "speed") < STANDS_AT
	var slows := _far(read, "speed") < _far(read, "speed_before")
	if _is(read, "in_sight") and not stands:
		says.append("car:drives")
	if stands:
		says.append("car:standing")
	var behind := _far(read, "behind_a_car", INF)
	var gate := _far(read, "at_a_gate", INF)
	var junction := _far(read, "at_a_junction", INF)
	var crosswalk := _far(read, "at_a_crosswalk", INF)
	var slowest := minf(minf(behind, gate), minf(junction, crosswalk))
	if _is(read, "stops_for_her"):
		if slows and _far(read, "for_her", INF) <= slowest:
			says.append("car:brakes_for_her")
	elif not slows and not _is(read, "has_stopped_for_her") and _far(read, "distance") < CAR_CLOSE_PX \
			and _far(read, "distance") > _far(read, "distance_before", INF) and _far(read, "speed") > FAST_PX_PER_SECOND:
		says.append("car:passes_her_without_braking")
	if stands and not _is(read, "stops_for_her"):
		if slowest > HELD_AT:
			pass
		elif behind == slowest:
			# What it leaves room for can be the place another turns into, with nobody there yet.
			if _is(read, "leader_stands"):
				says.append("car:queues_behind_another")
		elif gate == slowest:
			says.append("car:waits_at_a_gate")
		elif crosswalk == slowest or _is(read, "people_first") and not _is(read, "red"):
			says.append("car:waits_for_people")
		elif _is(read, "red"):
			says.append("car:waits_at_a_red_light")
		elif not _is(read, "for_her_beyond"):
			says.append("car:gives_way_at_a_junction")
	if _is(read, "in_the_arc") and not _is(read, "about_face"):
		says.append("car:turns")
	if _is(read, "turned_back"):
		says.append("car:turns_round")
	if _is(read, "put_down") and _is(read, "in_sight"):
		says.append("car:comes_into_the_street")
	return says


## A walker. One inside a hut is not drawn, so he only is inside. He stands where his step covered nothing, and makes way for
## her only where it is she he makes way for: he does it for the figures of events too.
static func walker(read: Dictionary) -> PackedStringArray:
	var door := _word(read, "door")
	if door == "inspection":
		return PackedStringArray(["walker:door:inspection"])
	var says := PackedStringArray()
	var stands := _far(read, "covered", INF) < STOOD_PX
	if _is(read, "in_sight"):
		says.append("walker:near")
	if _far(read, "distance") < WALKER_CLOSE_PX:
		says.append("walker:close")
	if _is(read, "touched") and not _is(read, "was_touched"):
		says.append("walker:bumped")
	if door == "emerging" or door == "waiting" and stands:
		says.append("walker:door:%s" % door)
	if _is(read, "at_the_curb") and stands:
		says.append("walker:waits_at_the_curb")
	if _is(read, "goes_round_a_body"):
		if not stands:
			says.append("walker:detours")
	elif _far(read, "sidestep") > 0.0 and _is(read, "for_her") and not stands:
		says.append("walker:steps_aside")
	# One held at the curb or by a hut goes by that, whatever he was asked before.
	if _far(read, "yields_for") > 0.0 and _is(read, "for_her") and not _is(read, "at_the_curb") and door != "waiting":
		if _is(read, "hurries") and not stands:
			says.append("walker:hurries_out_of_the_way")
		elif stands and not _is(read, "hurries"):
			says.append("walker:lets_her_by")
	if _is(read, "turned_back") and not _is(read, "refuses_a_door"):
		says.append("walker:turns_back")
	if _is(read, "startled"):
		says.append("walker:startled")
	if stands and _far(read, "speed") < STANDS_AT:
		says.append("walker:stands")
	if _is(read, "put_down") and _is(read, "in_sight"):
		says.append("walker:comes_into_the_street")
	return says


## Whether what moved `jumped` px in one step was put down anew: not one a hut took in or let out, who goes through it.
static func is_put_down(jumped: float, door: String) -> bool:
	return jumped > PUT_DOWN_PX and door != "inspection" and door != "emerging"


## Whether what went `before` along its street and `jumped` px in this step goes the other way along the same one `now`: each
## is the street, whether it runs up the screen, and the way along it, 1 or -1.
static func turned_back(before: Vector3i, now: Vector3i, jumped: float) -> bool:
	return before.x == now.x and before.y == now.y and before.z == -now.z and now.z != 0 and jumped < TURNS_WITHIN_PX


## Somebody of a park. One who got up and went leaves the bench or the swing, with nobody on it.
static func park(read: Dictionary) -> PackedStringArray:
	var says := PackedStringArray()
	if not _is(read, "in_view") or _is(read, "gone"):
		return says
	if _is(read, "walks_out"):
		says.append("park:walks_out")
		return says
	says.append("park:%s" % _word(read, "pose"))
	if _is(read, "changed"):
		says.append("park:moves")
	return says


## A street closed for the day, by what closed it: she sees it where some of a barrier's ground is in view.
static func closure(read: Dictionary) -> PackedStringArray:
	if not _is(read, "in_view"):
		return PackedStringArray()
	return PackedStringArray(["closure:seen %s" % _word(read, "id")])


## Whether her step went along what she met: she pushes into it, goes on, and another way than she pushes.
static func goes_along(read: Dictionary) -> bool:
	return _is(read, "pressed") and _far(read, "own") >= STOOD_PX and _far(read, "covered", INF) < INF \
			and _far(read, "into") >= PUSHES_INTO and _far(read, "off") >= SLIDES_OFF


## Her: what her own step came to, `own` the px of the step itself and `covered` those with what a shove added. One held, led
## or put down goes nowhere by herself, so she neither walks, runs nor stands, and what she met before is old.
static func her(read: Dictionary) -> PackedStringArray:
	var says := PackedStringArray()
	var covered := _far(read, "covered", INF)
	var is_put := covered > MOVED_PX and covered < INF
	if is_put:
		says.append("her:moved")
		if _far(read, "section") == 1.0:
			says.append("escape:1:through_a_door")
	for mark: String in ["detained", "led", "hidden", "carrying", "camera_focused"]:
		if _is(read, mark):
			says.append("her:%s" % mark)
	if _is(read, "shoved") and _far(read, "pushed") >= STOOD_PX and not is_put:
		says.append("her:shoved")
	if _word(read, "alert") != "" and _word(read, "alert") != "none":
		says.append("her:alert:%s" % _word(read, "alert"))
	if _is(read, "shoved") or _is(read, "detained") or _is(read, "led") or _word(read, "met").begins_with("event "):
		says.append("her:touched")
	if _is(read, "detained") or _is(read, "led") or _is(read, "hidden") or is_put or covered == INF:
		return says
	var goes := _far(read, "own") >= STOOD_PX
	var stands := not goes and covered < STOOD_PX
	if goes and _is(read, "runs"):
		says.append("her:running")
	elif goes and _is(read, "pressed") and not _is(read, "idle"):
		says.append("her:walking")
	elif stands and _is(read, "idle") and not _is(read, "pressed"):
		says.append("her:standing")
	if _word(read, "met") != "":
		if goes_along(read) and _far(read, "slid_for") >= SLIDES_FOR:
			says.append("her:slides %s" % _word(read, "met"))
		elif stands and _is(read, "pressed") and _far(read, "into") >= PUSHES_INTO:
			says.append("her:blocked %s" % _word(read, "met"))
	var tile := _word(read, "tile")
	var from := _word(read, "came_from")
	if goes and tile != "":
		says.append("her:on:%s" % tile)
		if from == "home" and tile != "home":
			says.append("her:leaves_her_door")
		if tile in ON_THE_ROAD and from != "" and from not in ON_THE_ROAD:
			says.append("her:steps_onto_the_road")
		if _is(read, "on_calm") and from != "" and not _is(read, "was_on_calm"):
			says.append("her:steps_onto_calm_ground")
	return says


## The baby: `was` is its state a step ago, on the same walk. One put to sleep before the walk, or awake again with the next
## morning, neither falls asleep nor wakes.
static func baby(read: Dictionary) -> PackedStringArray:
	var state := _word(read, "state")
	var says := PackedStringArray()
	if state != "":
		says.append("baby:%s" % state)
	if state == "asleep" and _word(read, "was") == "awake":
		says.append("baby:falls_asleep")
	elif state == "awake" and _word(read, "was") == "asleep":
		says.append("baby:wakes")
	if state != "" and state != "crying":
		says.append("baby:cue:%s" % _word(read, "cue"))
	# Standing drains sleep there is, and one held stands by no wish of hers.
	if _word(read, "stall") == "standing still":
		if _is(read, "sleep_falls") and not _is(read, "held"):
			says.append("baby:stall:standing still")
	elif _word(read, "stall") != "":
		says.append("baby:stall:%s" % _word(read, "stall"))
	if _far(read, "self_incoming") > 0.0:
		says.append("baby:fed_by_her_own_running_or_the_alley")
	if _word(read, "hears") != "" and _far(read, "incoming") > 0.0:
		says.append("baby:fed_by_row:%s" % _word(read, "hears"))
	if _is(read, "fed_by_others"):
		says.append("baby:fed_by_others")
	if _is(read, "on_calm") and state == "awake" and _is(read, "falls"):
		says.append("baby:soothed_awake_on_calm_ground")
	return says


## A live event: its phase as the event itself keeps it. Neither seen nor heard it says nothing, but that it warns where
## a badge is up for it; `pending` is a warning for something not in the world yet.
static func event(read: Dictionary) -> PackedStringArray:
	var says := PackedStringArray()
	var phase := _word(read, "phase")
	if phase == "done":
		return says
	if not _is(read, "in_sight") and not _is(read, "heard") and not (_is(read, "badge") and phase == "warning"):
		return says
	says.append("row:%s:%s" % [_word(read, "id"), phase])
	if _far(read, "section") != 0.0:
		says.append("escape:%d:row:%s:%s" % [int(_far(read, "section")), _word(read, "id"), phase])
	return says


## What a live event in her sight or hearing does. A part of it that is there all its life says nothing by being there.
static func does(read: Dictionary) -> PackedStringArray:
	var says := PackedStringArray()
	var id := _word(read, "id")
	var moving := _far(read, "pace") > 0.0
	var phase := _word(read, "phase")
	var is_under_way := phase == "active" or phase == "parked"
	var facts := {
		"barrier_post": _is(read, "left_its_barrier") and moving and phase != "spent",
		"roadblock_far_guard": _is(read, "far_guard_walks"),
		"bump": _is(read, "aside"),
		"car_driving": _is(read, "drives") and moving and phase != "leaving",
		"car_stands_for_her": _is(read, "drives") and _is(read, "stands_for_her") and _is(read, "has_driven"),
		"car_berth": _is(read, "drives") and _is(read, "over") and moving,
		"departure": phase == "leaving",
		"route_walk": _is(read, "on_a_route") and moving and phase != "leaving",
		"door_queue": _is(read, "waits_at_a_hut"),
		"trailing_back": _is(read, "is_long") and moving and _is(read, "its_back_swings"),
		"flock": _is(read, "is_a_flock") and is_under_way,
		"grab_running": _is(read, "runs_at_somebody") and not _is(read, "holds_somebody"),
		"grab_holding": _is(read, "holds_somebody"),
		"hold": _is(read, "holds_her"),
		"investigation": _is(read, "has_men_out"),
		"officer_stops_her": phase == "stopped",
		"officer_walks_back": _is(read, "walks_back") and phase == "leaving" and moving,
		"pursuit": _is(read, "chases"),
		"pursuit_given_up": _is(read, "gave_up") and _is(read, "outrun"),
		"seen_warning": _is(read, "warns_once_seen") and _is(read, "warning_is_over"),
		"set_off_run": _is(read, "is_set_off") and moving and phase == "active",
		"trail": _is(read, "has_a_trail") and moving,
		"notice_run": _is(read, "notices_her") and is_under_way,
	}
	for what: String in facts:
		if facts[what]:
			says.append("behaviour:%s %s" % [what, id])
	return says


## A plan of the day whose place is in her sight: a seal, a wall's body or a door's.
static func plan(read: Dictionary) -> PackedStringArray:
	var says := PackedStringArray()
	if not _is(read, "in_view") or _is(read, "spent"):
		return says
	for what: String in ["seal", "wall", "door"]:
		if _is(read, what):
			says.append("%s:near" % what)
	return says


## The badge of one name, and the HUD's arrow of one name.
static func badges(read: Dictionary) -> PackedStringArray:
	var says := PackedStringArray()
	if _is(read, "up"):
		says.append("badge:up %s" % _word(read, "id"))
	elif _is(read, "was_up"):
		says.append("badge:down %s" % _word(read, "id"))
	if _is(read, "arrow_shown"):
		says.append("arrow:%s" % _word(read, "id"))
	return says


## The screen in front of the walk, and the pause.
static func walk(read: Dictionary) -> PackedStringArray:
	var says := PackedStringArray(["flow:%s" % _word(read, "mode")])
	if _is(read, "walks") and _is(read, "pause_open"):
		says.append("flow:paused")
	elif _is(read, "walks") and _is(read, "was_paused"):
		says.append("flow:resumed")
	return says


## A walk that goes on after a day's end: which day, how the one before ended, and what the run held at that day's
## dawn (`dawn_`), at its end (`end_`) and now.
static func carried(read: Dictionary) -> PackedStringArray:
	var says := PackedStringArray()
	var day := _far(read, "day")
	var walked := _far(read, "walked")
	if _is(read, "won") and day == walked + 1.0:
		says.append("carried:the_next_day")
		if _word(read, "spent") != _word(read, "dawn_spent"):
			says.append("carried:what_the_day_left")
		if _far(read, "tasks") != _far(read, "dawn_tasks"):
			says.append("carried:the_tasks_done")
	elif not _is(read, "won") and day == walked:
		says.append("carried:the_day_again")
		if _word(read, "end_spent") != _word(read, "dawn_spent") and _word(read, "spent") == _word(read, "dawn_spent"):
			says.append("carried:what_a_lost_day_gives_back")
	return says
