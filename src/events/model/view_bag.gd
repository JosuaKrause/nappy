class_name ViewBag
extends RefCounted
## **One view's bag** (inbox #1185 in gentle-owl: "each of the views has their own bag to draw from", "all possible
## events for that view multiplied by their probability/weight. empty is also a possible event"):
## every row possible in the view as many times as its weight, and the empty event, drawn without
## putting back and filled again once it runs empty, as every marble bag of the game is
## (`MarbleBag`, PLAYTEST-125). Each unit draws from its own, one bag of the fill of the unit's view
## and kind of ground, which `UnitFills.bag_for()` makes it (`UnitDraw`).
##
## **A draw considers only what the unit drawing accepts** (`come_up()`, `take()`, `refuse()`): a row the unit's earlier
## draws or its locations' own ground leave invalid is not considered, and stays in the bag for the
## next draw (inbox #1185 in gentle-owl: "the bag itself doesn't change just that the invalid events
## don't get considered when drawing"; `MarbleDraw`). And **each row's share is scaled by its weight
## in the unit** (`scale`, the largest of what the unit's locations weigh it; the player's "yes" to a
## weight per location that scales its view bag's weights, inbox #1185 in gentle-owl), so a
## precinct's street draws its rows more often than an ordinary street.
##
## Kept as how many of each marble are left rather than a list of marbles, since a draw weighs every
## row the unit accepts by its count and its scale, and the empty marbles outnumber the rest many
## times over. Its own stream: a draw takes nothing from any other. Model: no node.

## The empty event's marble.
const EMPTY := ""

var _fill := {}
var _left := {}
var _rng := RandomNumberGenerator.new()
## Whether a draw is under way: begun at a `come_up()`, ended by a `take()` or by `EMPTY` coming up.
var _under_way := false
## Which fill the draw under way is on: 0 for the first, 1 once a second was added.
var _round := 0
## The marbles refused in the draw under way.
var _refused := {}
## The marble that is up, where `_is_up`.
var _up := ""
var _is_up := false

## A bag of `fill` (a marble -> how many of it one fill holds, `EMPTY` among them) on its own stream
## off `seed_value`.
func _init(fill: Dictionary, seed_value: int) -> void:
	_fill = fill.duplicate()
	_left = fill.duplicate()
	_rng.seed = seed_value

## **The next marble to come up in the draw under way**, a draw begun where none is: the bag is
## filled again where it holds nothing and nothing is refused yet. Each marble is weighed by how
## many of it are left and by `scale` (the marble, a weight; 1 for the empty event), and rolled for
## once. A row's marble then waits for `take()` or `refuse()`, so the caller asks what it accepts
## between the two, and the draw can stop there. **`EMPTY` ends the draw**: taken where the empty
## event itself came up (always accepted), and nothing taken where two fills hold nothing accepted.
## A bag with nothing accepted left is given a second fill beside what it still holds, so the
## marbles refused stay for the draws after it.
func come_up(scale: Callable) -> String:
	assert(not _is_up, "ViewBag.come_up(): the marble that is up is taken or refused first")
	if not _under_way:
		if _total() <= 0:
			_left = _fill.duplicate()
		_refused = {}
		_round = 0
		_under_way = true
	while true:
		var pick: Variant = _weighed(_refused, scale)
		if pick == null:
			if _round == 0:
				_round = 1
				for marble: String in _fill:
					_left[marble] = int(_left.get(marble, 0)) + int(_fill[marble])
				continue
			_under_way = false
			return EMPTY
		var marble: String = pick
		if marble == EMPTY:
			_left[marble] = int(_left[marble]) - 1
			_under_way = false
			return EMPTY
		_up = marble
		_is_up = true
		return marble
	return EMPTY

## **Takes the marble that is up out of the bag**, which ends the draw.
func take() -> void:
	assert(_is_up, "ViewBag.take(): no marble is up")
	_left[_up] = int(_left[_up]) - 1
	_is_up = false
	_under_way = false

## **Refuses the marble that is up**: it is not considered again in this draw and stays in the bag
## for the next. The draw goes on at the next `come_up()`.
func refuse() -> void:
	assert(_is_up, "ViewBag.refuse(): no marble is up")
	_refused[_up] = true
	_is_up = false

## One marble left, weighed by its count and its scale, none refused, or null where none is.
func _weighed(refused: Dictionary, scale: Callable) -> Variant:
	var total := 0.0
	var weights := {}
	for marble: String in _left:
		var count := int(_left[marble])
		if count <= 0 or refused.has(marble):
			continue
		var weight := float(count) * (1.0 if marble == EMPTY else float(scale.call(marble)))
		if weight <= 0.0:
			continue
		weights[marble] = weight
		total += weight
	if total <= 0.0:
		return null
	var roll := _rng.randf() * total
	var last: Variant = null
	for marble: String in weights:
		roll -= float(weights[marble])
		last = marble
		if roll <= 0.0:
			return marble
	return last

func _total() -> int:
	var total := 0
	for marble: String in _left:
		total += int(_left[marble])
	return total
