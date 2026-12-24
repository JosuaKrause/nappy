class_name SiteCrew
extends RefCounted
## **The two who may work at a dug-up sidewalk** (`at()`): one digs and one leans on his shovel and looks round. Each has
## pictures rendered from his model, a shadow with each, and a round of 10.8 seconds that says which of them shows in every
## `STEP`. The site is whole without them, so half of the sites have nobody
## (inbox #2736 in amber-marten: "randomly with and without crew").
##
## Data, with no scene: the pictures are named and never loaded.

## The atlas group that holds every picture here and its shadow.
const PAGE := &"dug_up_crew"
const _FOLDER := "illustrated/sidewalk-fillings/crew/"
## How long a picture shows, in seconds.
const STEP := 0.05

## Which picture of the one who looks round shows in each step of the round.
const _LOOKS: Array[int] = [
	0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 1, 2, 2, 3, 3, 3, 3, 4, 4, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
	0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 5, 5, 6, 6, 7, 7, 8, 8, 9, 9, 10, 10, 11,
	11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 11, 12, 12, 13, 13,
	14, 14, 15, 15, 16, 16, 17, 17, 17, 17, 17, 17, 17, 17, 17, 17, 17, 17, 17, 17, 17, 17, 17, 17, 17, 17, 17,
	17, 17, 17, 17, 17, 17, 17, 17, 17, 17, 17, 18, 18, 19, 19, 20, 20, 21, 21, 22, 22, 0, 0, 0, 0, 0, 0, 0, 0, 0,
	0, 0, 0, 23, 23, 24, 24, 25, 25, 26, 27, 27, 28, 28, 29, 29, 30, 30, 30, 30, 31, 31, 32, 32, 33, 33, 34, 34,
	34, 34, 35, 35, 36, 36, 27, 27, 37, 37, 38, 38, 39, 39, 40, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
]
## The same of the one who digs.
const _DIGS: Array[int] = [
	0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12, 12, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 23, 24, 25, 26, 27,
	28, 29, 30, 31, 32, 33, 34, 35, 36, 37, 38, 39, 39, 40, 41, 42, 43, 44, 45, 46, 47, 48, 49, 50, 51, 52, 53,
	54, 55, 56, 57, 58, 59, 60, 61, 62, 63, 64, 65, 66, 66, 67, 68, 69, 70, 71, 72, 73, 74, 75, 76, 77, 78, 78,
	78, 79, 80, 81, 82, 83, 84, 85, 86, 87, 88, 89, 90, 91, 92, 93, 94, 95, 96, 97, 98, 99, 100, 101, 102, 103,
	104, 105, 105, 106, 107, 108, 109, 110, 111, 112, 113, 114, 115, 116, 117, 117, 118, 118, 119, 120, 121, 122,
	123, 124, 125, 126, 127, 128, 129, 130, 131, 132, 133, 134, 135, 136, 137, 138, 139, 140, 141, 142, 143, 143,
	144, 144, 145, 145, 146, 146, 147, 148, 149, 150, 151, 152, 153, 154, 155, 155, 156, 156, 157, 157, 158, 158,
	159, 159, 160, 160, 161, 161, 162, 163, 164, 165, 166, 167, 168, 169, 170, 170, 171, 171, 172, 173, 174, 175,
	176, 177, 178, 179, 180, 180, 181, 182, 183, 184, 185, 186, 187, 188, 189, 190, 191, 192,
]


## One of the two at a site: his pictures, and the point of each that lies on the middle of the site's ground.
class Worker extends RefCounted:
	var _named: String
	var _middle: Vector2
	var _middle_of_the_shadow: Vector2
	var _shown: Array[int]

	func _init(named: String, middle_of_the_ground: Vector2, on_the_shadow: Vector2, shown_in_a_round: Array[int]) -> void:
		_named = _FOLDER + named
		_middle = middle_of_the_ground
		_middle_of_the_shadow = on_the_shadow
		_shown = shown_in_a_round

	func middle() -> Vector2:
		return _middle

	func middle_of_the_shadow() -> Vector2:
		return _middle_of_the_shadow

	## His picture `now` seconds into the site's day.
	func picture(now: float) -> String:
		return "%s_%03d" % [_named, _shown[SiteCrew.step_at(now) % _shown.size()]]

	## The shadow that lies under it.
	func shadow(now: float) -> StringName:
		return StringName(picture(now) + "_shadow")

	## Every picture of his, shadows apart.
	func pictures() -> Array[String]:
		var found: Array[String] = []
		for which: int in _shown.max() + 1:
			found.append("%s_%03d" % [_named, which])
		return found


static var _across: Array[Worker] = [
	Worker.new("dug_up_across_looks", Vector2(-9.0, 80.0), Vector2(17.0, 60.0), _LOOKS),
	Worker.new("dug_up_across_digs", Vector2(65.0, 53.0), Vector2(91.0, 33.0), _DIGS),
]
static var _up: Array[Worker] = [
	Worker.new("dug_up_up_looks", Vector2(22.0, 96.0), Vector2(48.0, 76.0), _LOOKS),
	Worker.new("dug_up_up_digs", Vector2(22.0, 48.0), Vector2(48.0, 28.0), _DIGS),
]


## The two at a site on a street running up the screen where `runs_up`, and across it otherwise, in the order they are drawn.
static func at(runs_up: bool) -> Array[Worker]:
	return _up if runs_up else _across


## How many steps have begun `now` seconds into the site's day.
static func step_at(now: float) -> int:
	return maxi(0, floori(now / STEP))


## How long a round is, in seconds: both go round in the same time.
static func round_seconds() -> float:
	return _DIGS.size() * STEP
