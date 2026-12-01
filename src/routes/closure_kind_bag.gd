class_name ClosureKindBag
extends RefCounted
## **What closes each street of a day, drawn from a bag of kind marbles without replacement**, the
## way the route events are drawn from a marble bag, in place of an independent weighted roll per
## street. *(golden-newt, gentle-owl #1189.)* A day's closures are a handful, so an independent roll
## could close three of them as roadworks and show none of the other kinds; a bag shows each kind its
## marbles' worth before it shows one twice.
##
## **A kind has `MARBLES_PER_WEIGHT` marbles for each point of its weight** in `RoadClosure.KINDS`
## (roadworks five, a fallen tree three, an accident four, a cordon seven, rubble eight), only the
## kinds the day has reached (`RoadClosure.kinds_on()`). Each draw takes one marble out; when no kind
## the street may have is left in the bag, it is filled again.
##
## **`FALLEN_TREE` is offered only where a tree stood** (docs/CITY.md, "Road closures") and weighs
## `FALLEN_TREE_STREET_BIAS` times its marbles on a street that has one: the gate and the bias are the
## street's, so a treeless street leaves the fallen tree's marbles in the bag for the next.

## How many marbles one point of a kind's weight is.
const MARBLES_PER_WEIGHT := 5.0

## What a street that has trees multiplies a fallen tree's marbles by. **The gate is what the player
## asked for and the weight is what keeps the kind visible**: tree-lined streets are a small fraction
## of the city, and a day closes a handful of streets, so a fallen tree at its plain weight against
## roadworks and an accident would be a picture almost nobody ever meets.
const FALLEN_TREE_STREET_BIAS := 6.0

var _kinds: Array[int] = []
var _left := {}

func _init(kinds: Array[int]) -> void:
	_kinds = kinds
	_fill()

## The marbles of `kind` in the bag now.
func _marbles_left(kind: int) -> int:
	var left: int = _left.get(kind, 0)
	return left

## The kinds a street may have been closed by, among those with a marble in the bag: the bag is
## filled again first when none is left. Never empty, since the roadworks are on every day.
func offered(street_has_trees: bool) -> Array[int]:
	var found := _offered(street_has_trees)
	if found.is_empty():
		_fill()
		found = _offered(street_has_trees)
	return found

## How heavily `kind` weighs in the draw for a street: its marbles left, times the bias for a fallen
## tree on a street with trees.
func weight_of(kind: int, street_has_trees: bool) -> float:
	var weight := float(_marbles_left(kind))
	if kind == RoadClosure.Kind.FALLEN_TREE and street_has_trees:
		weight *= FALLEN_TREE_STREET_BIAS
	return weight

## Takes the marble of `kind` the draw chose out of the bag.
func take(kind: int) -> void:
	_left[kind] = _marbles_left(kind) - 1

func _offered(street_has_trees: bool) -> Array[int]:
	var found: Array[int] = []
	for kind in _kinds:
		if kind == RoadClosure.Kind.FALLEN_TREE and not street_has_trees:
			continue
		if _marbles_left(kind) > 0:
			found.append(kind)
	return found

func _fill() -> void:
	_left.clear()
	for kind in _kinds:
		_left[kind] = roundi(float(RoadClosure.KINDS[kind]["weight"]) * MARBLES_PER_WEIGHT)
