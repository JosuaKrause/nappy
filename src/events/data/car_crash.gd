class_name CarCrash
extends RefCounted
## **The car crash as its models have it, on each kind of street** (`on()`): two cars nose to nose, each lying along the
## street it drove on, what lies on the road round them, their steam, the two drivers out of their cars and arguing beside them, and somebody
## looking on from each sidewalk. The pictures are at 25 px to a metre (`art/illustrated/car-crash/`;
## `docs/GRAPHICS.md`, "Car-accident seal").
##
## **The cars shut the road and each sidewalk stays open** ("the car crash single pedestrian lane on each side is
## fine", the playtest amber-lemur): the ground of the cars reaches from curb to curb, less than she needs left over,
## and onto neither sidewalk (`cars()`). Everybody stands clear of them and of the way past, and is solid where his feet
## are (`people()`): who looks on stands on the side of the houses, where no street tree, lamp or mailbox does, and takes
## the lane there, so that whoever of the crowd comes past has the one along the curb.
##
## The people and the steam go by one clock, the scene's own: the argument and what those looking on do take 9.8
## seconds, the steam 2.4.
##
## Data, with no scene: the pictures are named and never loaded.

## The atlas group that holds every picture here and its shadow.
const PAGE := &"car_crash"
const _FOLDER := "illustrated/car-crash/"
## How long a picture shows, in seconds.
const STEP := 0.05
## How much of the ground somebody stands on, in px from the middle of his feet.
const _A_STANCE := 8.0
## The pictures of the steam's loop, and for how many steps each shows: a puff rises 31 px in a loop, 13 px a second.
const _STEAM := 24
const _A_PUFF_HOLDS := 2
## Where the feet are on the canvas of everybody's pictures, and on the one of their shadows.
const _FEET := Vector2(21.0, 39.0)
const _FEET_OF_THE_SHADOW := Vector2(35.0, 4.0)

# Which picture somebody shows and for how many steps, in turn.
## The red car's driver points at the other car, at his own, throws up his arms, then folds them and shakes his head.
const _RED: Array[int] = [
	2, 11, 3, 4, 2, 7, 3, 5, 2, 7, 4, 22, 6, 3, 5, 15, 6, 4, 0, 45, 1, 10, 0, 16, 6, 4, 5, 18, 6, 4, 0, 10, 1, 7, 3, 4,
]
## The blue car's driver listens and shakes his head, then spreads his hands and points back.
const _BLUE: Array[int] = [
	0, 15, 1, 7, 2, 5, 1, 7, 2, 6, 0, 34, 3, 4, 4, 16, 5, 15, 3, 4, 6, 25, 7, 22, 1, 6, 2, 5, 1, 4, 0, 21,
]
## Somebody films with a phone, following to both sides, and looks at the picture.
const _FILMS: Array[int] = [0, 52, 1, 30, 0, 34, 2, 36, 0, 18, 3, 26]
## Somebody holds a hand to the mouth and shakes the head.
const _SHOCKED: Array[int] = [0, 46, 1, 9, 0, 5, 2, 9, 1, 9, 0, 52, 3, 40, 0, 26]

## The ground of each car as seen, its tires and sills, from the middle of the road: the red one's, then the blue one's.
const _CARS_UP: Array[Rect2] = [Rect2(-5.0, -2.0, 56.0, 43.0), Rect2(-51.0, -41.0, 53.0, 51.0)]
const _CARS_ACROSS: Array[Rect2] = [Rect2(-63.0, -3.0, 66.0, 36.0), Rect2(-15.0, -33.0, 78.0, 34.0)]
## Where everybody stands: the red car's driver, the blue one's, who films and who holds a hand to the mouth.
const _PEOPLE_UP: Array[Vector2] = [Vector2(24.0, -62.0), Vector2(-3.0, -64.0), Vector2(-112.0, 14.0), Vector2(112.0, -12.0)]
const _PEOPLE_ACROSS: Array[Vector2] = [Vector2(102.0, 14.0), Vector2(75.0, 12.0), Vector2(6.0, 94.0), Vector2(30.0, -98.0)]


## The scene on one kind of street. A place is in px from the middle of the road, x to the right and y down.
class Scene extends RefCounted:
	var _way: String
	var _middle: Vector2
	var _middle_of_the_shadow: Vector2
	var _middle_of_the_road: Vector2
	var _front: float
	var _mark: Vector2
	var _steam: PlacePerson
	var _people: Array[PlacePerson] = []
	var _feet: Array[Vector2]

	func _init(way: String, feet: Array[Vector2], steam_middle: Vector2) -> void:
		_way = way
		_feet = feet
		var puffs: Array[int] = []
		for n in _STEAM:
			for step in _A_PUFF_HOLDS:
				puffs.append(n)
		_steam = PlacePerson.new(_FOLDER + way + "_steam", steam_middle, puffs, STEP)
		var rounds: Array[PackedInt32Array] = [_RED, _BLUE, _FILMS, _SHOCKED]
		for n in feet.size():
			_people.append(PlacePerson.new(_FOLDER + "people/%s_%s" % [way, ["red", "blue", "phone", "mouth"][n]],
					_FEET - feet[n], _step_by_step(rounds[n]), STEP).with_shadows(_FEET_OF_THE_SHADOW - feet[n]))

	## The picture of the two cars, and its point on the middle of the road.
	func picture() -> String:
		return _FOLDER + _way

	func middle() -> Vector2:
		return _middle

	## Their long shadow, and the same point of it.
	func shadow() -> StringName:
		return StringName(picture() + "_shadow")

	func middle_of_the_shadow() -> Vector2:
		return _middle_of_the_shadow

	## What lies on the road, under everybody's feet: the marks of the wheels, water and oil, glass and what came off.
	func on_the_road() -> String:
		return picture() + "_road"

	func middle_of_the_road() -> Vector2:
		return _middle_of_the_road

	## How far below the middle of the road the cars are sorted among whoever walks: at the foot of the blue one, the further
	## up the screen, so that whoever stands on the road before it is in front of it. The red one ends lower, where nobody is.
	func front() -> float:
		return _front

	## Where the caret over the scene has its foot (`EventLook._mark_foot()`): over the blue car, clear of everybody's head.
	func mark_foot() -> Vector2:
		return _mark

	## The steam that rises from the hoods, in pictures of its own.
	func steam() -> PlacePerson:
		return _steam

	## Everybody round the cars: the red car's driver, the blue one's and the two who look on.
	func people() -> Array[PlacePerson]:
		return _people

	## Where the feet of each of them are, index for index.
	func feet() -> Array[Vector2]:
		return _feet

	## Every picture of the scene, shadows apart.
	func pictures() -> Array[String]:
		var found: Array[String] = [picture(), on_the_road()]
		found.append_array(_steam.pictures())
		for one in _people:
			found.append_array(one.pictures())
		return found

	## A round written as pictures and how long each shows, one entry for each step.
	static func _step_by_step(held: PackedInt32Array) -> Array[int]:
		var shown: Array[int] = []
		for at in range(0, held.size(), 2):
			for step in held[at + 1]:
				shown.append(held[at])
		return shown


static var _up := _on_a_street_up()
static var _across := _on_a_street_across()


## The scene on a street running up the screen where `runs_up`, and on one running across it otherwise.
static func on(runs_up: bool) -> Scene:
	return _up if runs_up else _across


## The two cars, each solid on its own ground.
static func cars() -> Array[BodyPiece]:
	var pieces: Array[BodyPiece] = []
	for n in _CARS_UP.size():
		pieces.append(BodyPiece.covering(_CARS_UP[n], _CARS_ACROSS[n]))
	return pieces


## Everybody round them, each solid where he stands.
static func people() -> Array[BodyPiece]:
	var pieces: Array[BodyPiece] = []
	for n in _PEOPLE_UP.size():
		pieces.append(BodyPiece.somebody_at(_PEOPLE_UP[n], _PEOPLE_ACROSS[n], _A_STANCE))
	return pieces


static func _on_a_street_up() -> Scene:
	var scene := Scene.new("up", _PEOPLE_UP, Vector2(27.0, 71.0))
	scene._middle = Vector2(55.0, 65.0)
	scene._middle_of_the_shadow = Vector2(64.0, 47.0)
	scene._middle_of_the_road = Vector2(55.0, 115.0)
	scene._front = 10.0
	scene._mark = Vector2(-34.0, -22.0)
	return scene


static func _on_a_street_across() -> Scene:
	var scene := Scene.new("across", _PEOPLE_ACROSS, Vector2(43.0, 64.0))
	scene._middle = Vector2(78.0, 57.0)
	scene._middle_of_the_shadow = Vector2(85.0, 34.0)
	scene._middle_of_the_road = Vector2(178.0, 35.0)
	scene._front = 10.0
	scene._mark = Vector2(32.0, -16.0)
	return scene
