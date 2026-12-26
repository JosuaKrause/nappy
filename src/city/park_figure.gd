class_name ParkFigure
extends ScenerySprite
## **One of a park's people** (`ParkPeople`): seated on a bench, standing on the grass or a child at the
## playground, drawn from the modelled people (`ParkPersonLook`) in a coat tinted with one of the crowd's
## own colours, so the park's people read as the city's ordinary people at rest and never as one of the
## day's events, which have to stand out.
##
## **Each has a small motion of their own** (`ParkPersonClock`): a blink, a breath, a turn of the head, now
## and then another way of sitting or standing, and a child digs or smooths a heap of sand. It says nothing:
## it is the same whether she is near or far, and no cue is made of it.
##
## **Scenery and nothing else**: no body, no field, no noise, and no crowd agent. Nothing it does
## reaches the baby, who sums the events' and the crowd's sources
## (`WorldContext.excitement_sources_at()`), and it is neither, so a park with people in it is
## exactly as quiet as one without. Registered with the scenery residency as the park's trees are
## (`City.people_the_parks()`), so it is prepared with the ground round it and drawn from the first
## frame that shows it.
##
## **What it costs is a redraw when something of it changes, and only on the screen.** It is asked nothing
## while the residency has freed it, and while it is resident but off the drawn view (`DrawnView`) it keeps
## its time and draws nothing; on the first frame back in the view, whose margin no one sees, it is run on to
## now and drawn once.
##
## **It leaves only with what empties its park** (`step_away()`): day 12's cordon walks the people it
## can see out through its last gap and takes the rest away out of her sight (`ParkCordon`). A
## seated person's bench stays where it stood, and so do a child's pail and dug sand. A child on a swing sits on until the seat
## hangs straight down (`gets_up_in()`); the seat then swings out and comes to rest, and with that nothing of the figure is asked
## again.
##
## **Who pushes keeps the time of who swings** (`keep_time_with()`), since they are one movement of two figures and the
## residency may prepare one of them some frames before the other.

## The radius of each pose's shadow round its feet while shadows are drawn as polygons
## (`--polygon-shadows`).
const PERSON_SHADOW := {
	ParkPeople.Pose.SITTING: 5.0,
	ParkPeople.Pose.STANDING: 6.5,
	ParkPeople.Pose.CHILD: 4.5,
	ParkPeople.Pose.CHILD_SWINGING: 4.5,
	ParkPeople.Pose.CHILD_PUSHING: 4.5,
}
## The city's library (`AtlasLibrary`), whose crowd page the figure draws from and holds a
## reference on while it is in the tree.
var _atlas: AtlasLibrary
var _look: ParkPersonLook
var _coat := Color.WHITE
## The person's own clock, and the seconds it has been asked about: the time this figure has been resident.
var _clock: ParkPersonClock
var _now := 0.0
## Whoever this one's time is taken from while they are there, null for everybody but who pushes a swing.
var _keeps_time_with: ParkFigure = null
## The screen's drawn view, handed in, which decides whether a change is drawn now.
var _view: DrawnView
## What lays the pictures on the figure's canvas, the city's own, handed in (`SceneryDrawer`).
var _drawer: SceneryDrawer
## Whether the person has got up and gone (`step_away()`).
var _gone := false
## The shadow, drawn from the shadow page (`GroundShadow`) as a child, or null while the
## library draws shadows as polygons (`--polygon-shadows`) and the figure fills its own.
var _shadow: GroundShadow = null

## Dresses the figure before it is added: drawn from `library` as `placed` says, standing where it
## says, and moving only where `view` shows it, its pictures laid through `drawer`. A view with no screen
## shows everything.
func dress(library: AtlasLibrary, placed: ParkPeople.Placed, view := DrawnView.new(),
		drawer := SceneryDrawer.new()) -> void:
	_atlas = library
	_look = placed.look()
	_coat = placed.coat()
	_clock = _look.clock(placed.roll(), placed.together())
	_view = view
	_drawer = drawer
	position = placed.at()

## Hands in who swings where this one pushes: from here on, and until they have gone, their time is this one's.
func keep_time_with(who_swings: ParkFigure) -> void:
	_keeps_time_with = who_swings

## Who they are and the way they face.
func look() -> ParkPersonLook:
	return _look

## The colour its coat is tinted with.
func coat() -> Color:
	return _coat

## Whether the person has got up and gone, leaving a seated person's bench.
func is_gone() -> bool:
	return _gone

## In how many seconds from now, `after` at the soonest, the person may get up: `after` for everybody but who swings, who sits
## on until the seat hangs straight down, so that they step off it rather than drop from where it is high
## (`ParkPersonClock.gets_up_at()`).
func gets_up_in(after: float) -> float:
	return _clock.gets_up_at(_now + after) - _now

## **The person gets up and goes**: drawn no more, and their shadow with them, for the rest of the
## day; a seated person's bench and a child's pail and sand stay, with their shadows, and the seat of a swing swings out. The next morning's
## dressing stands the park's people again (`City.people_the_parks()`).
func step_away() -> void:
	if _gone:
		return
	_gone = true
	_clock.run_to(_now)
	_clock.get_up()
	_move_only_while_here()
	_cast()
	queue_redraw()

## The crowd's page, which the figure's pictures are baked on, held while it is in the tree, as every
## drawing node holds the page it draws from.
const CROWD_ATLAS := &"crowd"

## Every page it draws from: the crowd's, and for who sits the park's, which has the bench.
func _pages() -> Array[StringName]:
	return [CROWD_ATLAS, ParkThing.PARK_ATLAS] if _look.kind() == ParkPeople.Pose.SITTING else [CROWD_ATLAS]

func _enter_tree() -> void:
	for page in _pages():
		_atlas.acquire(page)

func _exit_tree() -> void:
	for page in _pages():
		_atlas.release(page)

func _ready() -> void:
	_shadow = GroundShadow.under(self, _atlas)
	_cast()
	_move_only_while_here()

func _process(delta: float) -> void:
	_now = _now + delta if _keeps_time_with == null or _keeps_time_with.is_gone() else _keeps_time_with._now
	if _now < _clock.next_change() or not _view.shows(self, ParkPersonLook.REACH):
		return
	if _clock.run_to(_now):
		_cast()
		queue_redraw()
	if _gone:
		_move_only_while_here()

## Nobody is asked anything while the residency has freed their pictures, or once they have gone and nothing they left moves.
func _move_only_while_here() -> void:
	set_process(residence().is_resident() and _clock.next_change() < INF)

## Overrides ScenerySprite._apply_residence.
func _apply_residence(resident: bool) -> void:
	super(resident)
	_move_only_while_here()

func _cast() -> void:
	if _shadow == null:
		return
	if _gone:
		_look.cast_what_stays(_shadow, _clock.pose())
	else:
		_look.cast_on(_shadow, _clock.pose())

func _draw() -> void:
	if not residence().is_resident():
		return
	if _shadow == null:
		_fill_the_shadows()
	if _gone:
		_look.draw_what_stays(self, _drawer, _atlas.region, _clock.pose())
	else:
		_look.draw_on(self, _drawer, _atlas.region, _clock, _coat)

## The shadows as polygons, under `--polygon-shadows`.
func _fill_the_shadows() -> void:
	if _look.kind() == ParkPeople.Pose.SITTING:
		var foot := ParkSeat.foot(_look.way())
		draw_colored_polygon(GroundShape.rect(foot.size * 0.5).shadow_outline(foot.get_center()), Palette.SHADOW)
	if not _gone:
		var radius: float = PERSON_SHADOW[_look.kind()]
		draw_colored_polygon(GroundShape.point(radius).shadow_outline(Vector2.ZERO), Palette.SHADOW)

## Everything its pictures and their shadows cover.
##
## Overrides ScenerySprite._scenery_bounds.
func _scenery_bounds() -> Rect2:
	return Rect2(global_position + ParkPersonLook.REACH.position, ParkPersonLook.REACH.size)
