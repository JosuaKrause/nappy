class_name SidewalkPeople
extends RefCounted
## **Who is at the restaurant's tables and behind the market stall**: the guests
## talk, eat and drink, the waiter waits and the seller sells, each in pictures rendered from their model and laid on the
## picture of the empty place (`SidewalkFilling`), in a round of eight seconds. Each table begins its round somewhere else in
## it, so no two of a restaurant move in step.
##
## They have no shadow of their own: the place's holds everybody's, and nobody leaves the spot. The two sidewalks of a street
## show the same people the same way, so they share the pictures, but for the waiter of the left one, before whose foot
## no chair stands.
##
## Data, with no scene: the pictures are named and never loaded.

## The atlas group that holds every picture here.
const PAGE := &"sidewalk_people"
const _FOLDER := "illustrated/sidewalk-fillings/people/"
## How long a picture shows, in seconds.
const _STEP := 0.1

# Which picture shows in each step of a round.
## Of somebody who tells with both hands, nods and listens.
const _TALKS: Array[int] = [
	0, 0, 0, 0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 6, 5, 12, 7, 13, 14, 14, 14, 9, 15, 16, 17, 18, 0, 0, 0, 0, 0, 0,
	0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 1, 19, 20, 21, 22, 23, 0, 0, 0, 0, 0, 0, 0, 0, 1, 24, 25, 26, 27, 27, 27, 27,
	27, 27, 5, 28, 25, 29, 0, 0, 0, 0, 0, 0,
]
## Of somebody who nods, answers and leans back.
const _LISTENS: Array[int] = [
	0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 0, 0, 2, 3, 4, 5, 6, 3, 2, 7, 8, 5, 9, 10, 0, 0, 0, 0, 2, 11, 12, 13, 14, 15,
	16, 17, 18, 19, 20, 21, 22, 14, 23, 24, 25, 26, 0, 0, 1, 0, 0, 0, 0, 0, 2, 27, 28, 29, 30, 31, 31, 31, 31, 31, 31,
	31, 31, 31, 31, 31, 32, 30, 33, 34, 35, 0, 0, 0,
]
## Of somebody who looks round, takes the glass, drinks and sets it down where it stood.
const _DRINKS: Array[int] = [
	0, 0, 0, 0, 0, 0, 1, 0, 0, 0, 2, 3, 4, 5, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 7, 8, 9, 2, 10, 11, 12, 13, 14,
	14, 15, 16, 17, 18, 19, 20, 21, 22, 22, 22, 22, 22, 22, 23, 22, 22, 24, 25, 26, 19, 27, 17, 28, 14, 14, 15, 29,
	30, 31, 32, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0,
]
## Of somebody who eats, and looks up in between with the fork in the hand.
const _EATS: Array[int] = [
	0, 1, 2, 3, 4, 1, 0, 1, 2, 3, 5, 6, 7, 7, 7, 0, 8, 9, 10, 11, 12, 13, 13, 13, 13, 14, 15, 16, 17, 18, 7, 7, 7, 7,
	0, 19, 20, 21, 22, 23, 24, 25, 26, 26, 26, 26, 26, 26, 26, 26, 27, 26, 26, 26, 26, 28, 29, 30, 22, 31, 32, 33, 0,
	34, 35, 36, 3, 37, 38, 39, 0, 39, 38, 37, 3, 36, 35, 34, 7, 7,
]
## Of the waiter, who looks to both sides and bows a little.
const _WAITS: Array[int] = [
	0, 0, 0, 0, 0, 0, 1, 0, 2, 3, 4, 5, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 7, 4, 3, 2, 8, 9, 10, 11,
	12, 12, 12, 12, 12, 12, 12, 13, 14, 15, 16, 17, 0, 1, 0, 0, 0, 2, 18, 19, 20, 21, 21, 21, 21, 21, 21, 21, 21, 21,
	21, 21, 21, 21, 22, 23, 24, 0, 0, 0, 0, 0, 0,
]
## Of the seller, who takes two pieces of fruit out of the crate, bags them and looks round.
const _SELLS: Array[int] = [
	0, 0, 0, 0, 0, 0, 1, 0, 0, 2, 3, 4, 5, 6, 7, 7, 8, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17, 18, 19, 20, 21, 22, 2,
	23, 24, 25, 26, 7, 7, 8, 8, 27, 28, 29, 12, 30, 31, 15, 16, 17, 18, 32, 33, 34, 2, 35, 36, 37, 38, 38, 38, 38, 38,
	38, 38, 38, 38, 38, 38, 39, 40, 0, 0, 0, 0, 0, 0, 0, 0, 0,
]


## The guests and the waiter on both sidewalks of a street running across the screen, in the order they are drawn, whoever
## sits further back first.
static func at_the_tables_across() -> Array[PlacePerson]:
	return [
		_person("restaurant_across_waiter", Vector2(-29.0, 54.0), _WAITS, 2),
		_person("restaurant_across_guest_g", Vector2(66.0, 45.0), _DRINKS, 47),
		_person("restaurant_across_guest_f2", Vector2(24.0, 46.0), _LISTENS, 33),
		_person("restaurant_across_guest_e", Vector2(-5.0, 45.0), _TALKS, 33),
		_person("restaurant_across_guest_a", Vector2(65.0, 12.0), _TALKS),
		_person("restaurant_across_guest_b", Vector2(38.0, 12.0), _LISTENS),
		_person("restaurant_across_guest_c", Vector2(-5.0, 12.0), _DRINKS, 4),
		_person("restaurant_across_guest_d", Vector2(-21.0, 12.0), _EATS, 22),
		_person("restaurant_across_guest_f", Vector2(-49.0, 12.0), _LISTENS, 22),
	]


## The same on the left sidewalk of a street running up the screen.
static func at_the_tables_on_the_left() -> Array[PlacePerson]:
	return [
		_person("restaurant_up_guest_e", Vector2(-5.0, 57.0), _TALKS, 22),
		_person("restaurant_left_waiter", Vector2(24.0, 50.0), _WAITS, 2),
		_person("restaurant_up_guest_d", Vector2(-9.0, 35.0), _EATS, 22),
		_person("restaurant_up_guest_b", Vector2(-5.0, 22.0), _LISTENS),
		_person("restaurant_up_guest_c", Vector2(29.0, 22.0), _DRINKS, 4),
		_person("restaurant_up_guest_a", Vector2(-6.0, -1.0), _TALKS),
	]


## The same on its right one.
static func at_the_tables_on_the_right() -> Array[PlacePerson]:
	return [
		_person("restaurant_up_guest_e", Vector2(30.0, 57.0), _TALKS, 22),
		_person("restaurant_up_waiter", Vector2(-1.0, 50.0), _WAITS, 2),
		_person("restaurant_up_guest_d", Vector2(26.0, 35.0), _EATS, 22),
		_person("restaurant_up_guest_b", Vector2(30.0, 22.0), _LISTENS),
		_person("restaurant_up_guest_c", Vector2(-9.0, 22.0), _DRINKS, 4),
		_person("restaurant_up_guest_a", Vector2(29.0, -1.0), _TALKS),
	]


## The seller of the stall whose counter looks `way` on the map, named as the stall's picture is.
static func behind_the_stall(way: StringName) -> Array[PlacePerson]:
	match way:
		&"west": return [_person("stall_west_seller", Vector2(27.0, 14.0), _SELLS)]
		&"east": return [_person("stall_east_seller", Vector2(-7.0, 14.0), _SELLS)]
		&"north": return [_person("stall_north_seller", Vector2(0.0, 30.0), _SELLS)]
		&"south": return [_person("stall_south_seller", Vector2(20.0, 38.0), _SELLS)]
	return []


static func _person(named: String, middle: Vector2, shown_in_a_round: Array[int], begins := 0) -> PlacePerson:
	return PlacePerson.new(_FOLDER + named, middle, shown_in_a_round, _STEP, begins)
