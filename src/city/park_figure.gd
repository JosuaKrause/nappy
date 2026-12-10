class_name ParkFigure
extends ScenerySprite
## **One of a park's people** (`ParkPeople`): a still figure seated on a bench, standing on the grass
## or at play on the playground, drawn in the crowd walker's idiom (a coat layer tinted with its own
## colour from the crowd's coats and an untinted trim above it), so the park's people read as the
## city's ordinary people at rest and never as one of the day's events, which have to stand out.
##
## **Scenery and nothing else**: no body, no field, no noise, and no crowd agent. Nothing it does
## reaches the baby, who sums the events' and the crowd's sources
## (`WorldContext.excitement_sources_at()`), and it is neither, so a park with people in it is
## exactly as quiet as one without. Registered with the scenery residency as the park's trees are
## (`City.people_the_parks()`), so it is prepared with the ground round it and drawn from the first
## frame that shows it.
##
## **It leaves only with what empties its park** (`step_away()`): day 12's cordon walks the people it
## can see out through its last gap and takes the rest away out of her sight (`ParkCordon`). A
## seated person's bench stays where it stood.

## The radius of each pose's contact shadow, round its feet.
const PERSON_SHADOW := {
	ParkPeople.Pose.SITTING: 5.0,
	ParkPeople.Pose.STANDING: 6.5,
	ParkPeople.Pose.CHILD: 4.5,
}
## The bench's ground, a segment between its two legs (`art/props/park_bench.svg`'s legs stand
## 12px either side of the middle), whose shadow is one oval under each leg, as the swing frame's
## is under each A-frame.
const BENCH_HALF_LENGTH := 12.0
const BENCH_DEPTH := 3.0
## How far past its picture the figure's shadow may reach, for the residency's bounds.
const SHADOW_MARGIN := 6.0

## The city's library (`AtlasLibrary`), whose crowd page the figure draws from and holds a
## reference on while it is in the tree.
var _atlas: AtlasLibrary
var _pose := ParkPeople.Pose.STANDING
var _coat := Color.WHITE
var _flip := false
## Whether the person has got up and gone (`step_away()`).
var _gone := false
## The contact shadow, drawn from the shadow page (`GroundShadow`) as a child, or null while the
## library draws shadows as polygons (`--polygon-shadows`) and the figure fills its own.
var _shadow: GroundShadow = null

## Dresses the figure before it is added: drawn from `library` as `placed` says, standing where it
## says.
func dress(library: AtlasLibrary, placed: ParkPeople.Placed) -> void:
	_atlas = library
	_pose = placed.pose()
	_coat = placed.coat()
	_flip = placed.is_flipped()
	position = placed.at()

## How the figure is drawn.
func pose() -> ParkPeople.Pose:
	return _pose

## The colour its coat is tinted with.
func coat() -> Color:
	return _coat

## Whether the person has got up and gone, leaving a seated person's bench.
func is_gone() -> bool:
	return _gone

## **The person gets up and goes**: drawn no more, and their shadow with them, for the rest of the
## day; a seated person's bench and its shadow stay. The next morning's dressing stands the park's
## people again (`City.people_the_parks()`).
func step_away() -> void:
	if _gone:
		return
	_gone = true
	_cast()
	queue_redraw()

## The crowd's page, which the figure's pictures are baked on (`ParkPeople.BODY`), held while it
## is in the tree, as every drawing node holds the page it draws from.
const CROWD_ATLAS := &"crowd"

func _enter_tree() -> void:
	_atlas.acquire(CROWD_ATLAS)

func _exit_tree() -> void:
	_atlas.release(CROWD_ATLAS)

func _ready() -> void:
	_shadow = GroundShadow.under(self, _atlas)
	_cast()

func _cast() -> void:
	if _shadow != null:
		_shadow.cast(_shadow_ovals())

## The level ovals of the figure's shadow: one under each leg of a bench, and one under the person
## while they are there.
func _shadow_ovals() -> Array[Rect2]:
	var ovals: Array[Rect2] = []
	if _pose == ParkPeople.Pose.SITTING:
		ovals.append_array(_bench_shape().paired_shadow_ovals(Vector2.ZERO, Vector2.RIGHT, 0.0))
	if not _gone:
		ovals.append_array(_person_shape().shadow_ovals(Vector2.ZERO))
	return ovals

func _bench_shape() -> GroundShape:
	return GroundShape.segment(BENCH_HALF_LENGTH, BENCH_DEPTH)

func _person_shape() -> GroundShape:
	var radius: float = PERSON_SHADOW[_pose]
	return GroundShape.point(radius)

func _draw() -> void:
	if not residence().is_resident():
		return
	if _shadow == null:
		if _pose == ParkPeople.Pose.SITTING:
			draw_colored_polygon(_bench_shape().shadow_outline(Vector2.ZERO), Palette.SHADOW)
		if not _gone:
			draw_colored_polygon(_person_shape().shadow_outline(Vector2.ZERO), Palette.SHADOW)
	if _pose == ParkPeople.Pose.SITTING:
		Sprites.draw_standing(self, _atlas.region(ParkPeople.BENCH), Vector2.ZERO, Vector2.ZERO,
				_flip)
	if _gone:
		return
	# The coat is tinted with the person's own colour and the trim above it is not: two baked
	# regions, so tinting one never touches the other's pixels, as a crowd walker is drawn.
	Sprites.draw_standing(self, _atlas.region(ParkPeople.body_of(_pose)), Vector2.ZERO,
			Vector2.ZERO, _flip, _coat)
	Sprites.draw_standing(self, _atlas.region(ParkPeople.trim_of(_pose)), Vector2.ZERO,
			Vector2.ZERO, _flip)

## Its picture, the bench included, and the shadow past it.
##
## Overrides ScenerySprite._scenery_bounds.
func _scenery_bounds() -> Rect2:
	return ParkPeople.drawn_rect(_pose, global_position).grow(SHADOW_MARGIN)
