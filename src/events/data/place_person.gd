class_name PlacePerson
extends RefCounted
## **Somebody who stays at one place in the street and moves there**: pictures rendered from their model, laid on the
## picture of the place, and a round that says which of them shows in each of its steps. The dug-up sidewalk's workers
## (`SiteCrew`), the restaurant's guests and waiter and the market stall's seller (`SidewalkPeople`) are such.
##
## The time is the place's own and handed in, so a place whose clock stands still shows everybody holding still.
##
## Data, with no scene: the pictures are named and never loaded.

var _named: String
var _middle: Vector2
var _shown: Array[int]
var _step: float
var _begins: int
var _middle_of_the_shadow := Vector2.INF


## Pictures `named` with a number after it, whose point `middle_of_the_ground` lies on the middle of the place's ground;
## which of them shows in each step of a round, `step` seconds long; and how many steps into it they are when it begins.
func _init(named: String, middle_of_the_ground: Vector2, shown_in_a_round: Array[int], step: float, begins := 0) -> void:
	_named = named
	_middle = middle_of_the_ground
	_shown = shown_in_a_round
	_step = step
	_begins = begins


## The same person with a shadow of its own under each picture, that point of its canvas on the middle of the ground.
func with_shadows(on_the_shadow: Vector2) -> PlacePerson:
	_middle_of_the_shadow = on_the_shadow
	return self


func has_shadows() -> bool:
	return _middle_of_the_shadow != Vector2.INF


## The point of the pictures' canvas, from the top left, that lies on the middle of the place's ground.
func middle() -> Vector2:
	return _middle


## The same point of the shadows' canvas.
func middle_of_the_shadow() -> Vector2:
	return _middle_of_the_shadow


## Their picture `now` seconds into the place's day.
func picture(now: float) -> String:
	return _numbered(_shown[(step_at(now) + _begins) % _shown.size()])


## The shadow that lies under it, for somebody who has one (`has_shadows()`).
func shadow(now: float) -> StringName:
	return StringName(picture(now) + "_shadow")


## Every picture of theirs, shadows apart.
func pictures() -> Array[String]:
	var found: Array[String] = []
	for which: int in _shown.max() + 1:
		found.append(_numbered(which))
	return found


## How many steps have begun `now` seconds into the place's day.
func step_at(now: float) -> int:
	return maxi(0, floori(now / _step))


## How long a round is, in seconds.
func round_seconds() -> float:
	return _shown.size() * _step


func _numbered(which: int) -> String:
	return "%s_%03d" % [_named, which]
