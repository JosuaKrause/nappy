class_name ViewBag
extends RefCounted
## **One view's bag** (inbox #1185 in gentle-owl: "each of the views has their own bag to draw from", "all possible
## events for that view multiplied by their probability/weight. empty is also a possible event"):
## every row possible in the view as many times as its weight, and the empty event, drawn without
## putting back and filled again once it runs empty, as every marble bag of the game is
## (`MarbleBag`, PLAYTEST-125). Each unit draws from its own, one bag of the fill of the unit's view
## and kind of ground, which `UnitFills.bag_for()` makes it (`UnitDraw`).
##
## **A draw considers only what the unit drawing accepts** (`begin_draw()`, `next_to_ask()`, `take()`,
## `refuse()`): a row the unit's earlier
## draws or its locations' own ground leave invalid is not considered, and stays in the bag for the
## next draw (inbox #1185 in gentle-owl: "the bag itself doesn't change just that the invalid events
## don't get considered when drawing"; `MarbleDraw`). And **each row's share is scaled by its weight
## in the unit** (`scale`, the largest of what the unit's locations weigh it; the player's "yes" to a
## weight per location that scales its view bag's weights, inbox #1185 in gentle-owl), so a
## precinct's street draws its rows more often than an ordinary street.
##
## Kept as how many of each marble are left rather than a list of marbles, since a draw weighs every
## row the unit accepts by its count and its scale, and the empty marbles outnumber the rest many
## times over. Its own stream: a draw takes nothing from any other.
##
## **A bag has one draw under way at a time**: the marbles left are what the draw takes from, so two
## draws taking turns from one bag would each leave the other a different bag and answer other
## marbles than either would drawn after the other, and the bag's own record of the draw
## (what it was refused, its round) is the one draw's. Each unit draws from a bag of its own
## (`UnitFills.bag_for()`); the one bag units share, the escape's (`WholeWalkBag`), is drawn by
## units one after another, whole, at dawn (`UnitDraw.draw_in_their_order()`), never over ticks.
## `begin_draw()` asserts none is under way. Model: no node.

## The empty event's marble.
const EMPTY := ""

var _fill := {}
var _left := {}
var _rng := RandomNumberGenerator.new()
## The marbles the draw under way has asked and the bag's unit refused (`begin_draw()`).
var _refused := {}
## Which of the draw's two rounds is under way: the second begins once the first has weighed every
## marble and found none accepted.
var _round := 0
## Whether a draw is under way: begun, and not yet over with a marble taken or none left to ask.
var _under_way := false

## A bag of `fill` (a marble -> how many of it one fill holds, `EMPTY` among them) on its own stream
## off `seed_value`.
func _init(fill: Dictionary, seed_value: int) -> void:
	_fill = fill.duplicate()
	_left = fill.duplicate()
	_rng.seed = seed_value

## **Starts a draw**, which is made one marble asked at a time (`next_to_ask()`, then `take()` or
## `refuse()` of what comes up, until one is taken): each marble weighed by how many of it are left
## and by `scale` (the marble, a weight; 1 for the empty event), the empty event always accepted. A
## marble is asked of its unit only once it comes up, and once per marble at most: one it refuses is
## not considered again in the draw, which draws exactly as weighing only the accepted ones from
## the start would. A bag with nothing it accepts left is given a second fill beside what it still
## holds, so the marbles refused here stay for the draws after it; the empty event where even
## that holds nothing accepted. A unit draws its marbles a piece at a time (`MarbleDraw`), so the
## steps are the interface and a draw is no one call.
func begin_draw() -> void:
	assert(not _under_way, "ViewBag.begin_draw(): a draw is under way on this bag already")
	_under_way = true
	if _total() <= 0:
		_left = _fill.duplicate()
	_refused = {}
	_round = 0

## **The next marble the draw under way weighs**, which its unit is asked whether it accepts
## (`take()` where it does, `refuse()` where it does not); the empty event is always accepted. Null
## where none is left to ask in either fill: the draw is over, with the empty event and nothing
## taken. The second fill is added, once, when none is left to ask in the first.
func next_to_ask(scale: Callable) -> Variant:
	while true:
		var pick: Variant = _weighed(_refused, scale)
		if pick != null:
			return pick
		if _round > 0:
			_under_way = false
			return null
		_round = 1
		for kind: String in _fill:
			_left[kind] = int(_left.get(kind, 0)) + int(_fill[kind])
	return null

## Takes `marble` out of the bag: the draw under way is over with it.
func take(marble: String) -> void:
	_under_way = false
	_left[marble] = int(_left[marble]) - 1

## Leaves `marble` in the bag, refused by its unit: it is not asked again in the draw under way.
func refuse(marble: String) -> void:
	_refused[marble] = true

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
