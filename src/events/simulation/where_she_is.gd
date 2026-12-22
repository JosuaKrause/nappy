class_name WhereSheIs
extends RefCounted
## **Where she is this tick, for every live event and its parts**: where she stands, where her
## pram's body is, what she can see, whether she runs, whether the baby is awake, and whether a
## district door's hold has her. `EventManager` finds her once a physics tick and tells it in one
## call carrying the tick's whole word (`tell()`); every live event is handed it when it is set up
## (`EventInstance.setup()`) and hands it on to its behaviours and its excitement source. A fact
## found once in one place and handed around (inbox #1156 in gray-dolphin): an event never looks
## her up, it is handed a point, and everything it does with the point is a distance.
##
## **Nowhere** (`nowhere()`) is what it answers before anybody has told it anything, and what a
## live event is handed where nobody names one (a rig): no position (`Vector2.INF`), no pram, no
## view, not running, the baby awake, no door holding her.
##
## **A live event hears the word through a handle of its own** (`handle_for_an_event()`), made
## when the event is set up, **whatever made it and whenever in the tick**:
##
## - **it hears the word told so far and every word after.** A car made where she stands holds its
##   body back round her from its first frame (`EventInstance._ready()`), and an officer let out
##   after the tick's word, a successor set off inside an event's step and a door's guard know all
##   six facts before the next word;
## - **with nobody in the world nothing is told**, and a handle keeps answering the last word.
##
## **Nothing else tells an event where she is**: its point is the manager's word and no other, so
## two things never disagree about where she stands. `forget()` starts a walk over.

var _at := Vector2.INF
var _pram_at := Vector2.INF
var _view: VisibleView = null
var _running := false
var _awake := true
var _held := false
var _wish: CrosswalkWish = null
var _going := Vector2.ZERO

## The word a handle hears (`handle_for_an_event()`), or null for the one the manager tells,
## which answers from its own.
var _word: WhereSheIs = null

## One nobody has told anything: it answers nowhere until it is told.
static func nowhere() -> WhereSheIs:
	return WhereSheIs.new()

## **The tick's whole word**, told once a physics tick by `EventManager._tell_them_where_she_is()`
## with her in the world: her position, her pram's body (`Vector2.INF` while she carries the
## baby), what she can see (the day's one `VisibleView`, looked through the camera this tick),
## whether she runs, whether the baby is awake, and whether a door's hold
## has her; whether she wants to cross at a crosswalk, as the crowd follows it; and her velocity. What is not given is
## what nowhere answers.
func tell(at: Vector2, pram_at := Vector2.INF, view: VisibleView = null, running := false,
		awake := true, held := false, wish: CrosswalkWish = null, going := Vector2.ZERO) -> void:
	_at = at
	_pram_at = pram_at
	_view = view
	_running = running
	_awake = awake
	_held = held
	_wish = wish
	_going = going

## **A handle for one live event**, on the same word: it answers the word told so far and every
## word after it (nowhere until the first is told).
func handle_for_an_event() -> WhereSheIs:
	var handle := WhereSheIs.new()
	handle._word = _told()
	return handle

## **Forgets every word as a walk begins or ends** (`EventManager.start_day()`, `start_recipe()`
## and `stand_down()`, which all reach `_clear()`): back to nowhere in place, since every handle
## keeps this object, so an event streamed in before the walk's first word does not hear the last
## walk's. A point an event saw itself expires with it.
func forget() -> void:
	_at = Vector2.INF
	_pram_at = Vector2.INF
	_view = null
	_running = false
	_awake = true
	_held = false
	_wish = null
	_going = Vector2.ZERO

## Where she stands, in world space, or `Vector2.INF` for nowhere.
func at() -> Vector2:
	var word := _told()
	return word._at

## Where she stands if she wants to cross the street that runs up the screen (`vertical`) or across it at a crosswalk
## (`CrosswalkWish.over()`), and `Vector2.INF` if not. Where nobody was told what she wants (a rig, a world with no
## crowd), wherever she is counts.
func wants_to_cross_at(vertical: bool) -> Vector2:
	var word := _told()
	return word._wish.over(vertical) if word._wish else word._at

## Whether, wanting to cross that street, she is on its road or walks to it, as against standing at the curb
## (`CrosswalkWish.is_stepping_out()`). Taken for granted where nobody was told what she wants.
func steps_out(vertical: bool) -> bool:
	var word := _told()
	return word._wish == null or word._wish.is_stepping_out(vertical)

## Whether she is level with a crosswalk over that street, on its road or a sidewalk (`CrosswalkWish.beside()`), and
## false where nobody was told what she wants.
func is_beside_a_crosswalk(vertical: bool) -> bool:
	var word := _told()
	return word._wish != null and word._wish.beside(vertical) != Vector2.INF

## Where her pram's own body is (`Stroller.PRAM_BODY_RADIUS`, on her circumference along her
## facing), or `Vector2.INF` with no pram: nowhere, or the escape's carrying.
func pram_at() -> Vector2:
	var word := _told()
	return word._pram_at

## The ground she stands on, her pram's with it, which a vehicle must not touch (`VehicleTouch`); null for nowhere.
func ground() -> HerGround:
	var word := _told()
	if word._at == Vector2.INF:
		return null
	return HerGround.new(word._at, word._pram_at, Stroller.PRAM_BODY_RADIUS)

## How fast she goes, and which way.
func going() -> Vector2:
	var word := _told()
	return word._going

## What she can see this tick (`VisibleView`): the camera's view, less the bottom corners the
## joystick scheme's controls cover. Null where nothing has looked through a camera.
func view() -> VisibleView:
	var word := _told()
	return word._view

## Whether she is running right now.
func is_running() -> bool:
	var word := _told()
	return word._running

## Whether the baby is awake right now: awake with nobody to ask.
func baby_is_awake() -> bool:
	var word := _told()
	return word._awake

## Whether a district door's hold has her this tick (`EventManager.door_holding_her_at()`).
func is_held_at_a_door() -> bool:
	var word := _told()
	return word._held

func _told() -> WhereSheIs:
	return _word if _word else self
