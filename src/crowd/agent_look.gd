class_name AgentLook
extends RefCounted
## How a crowd member looks: the picture it is drawn in, the state that picture keeps, and what the
## redraw gate reads of it. `WalkerLook` and `CarLook` answer for their kind, and a `CrowdAgent`
## installs one beside the kind's `LaneStrategy` when it takes its kind, so the agent never asks
## which kind it is to draw.
##
## **A look reads the agent and never writes it.** It holds the state only the picture has (the
## sector last drawn, a walker's stride, a car's travelled ground) and reads the agent's lane state,
## `velocity()` and `heading()` for the rest.
##
## **The sector is `EightDirection`'s own indexing**, clockwise from east, held through the
## boundary by `EightDirection.update()`'s hysteresis. Asking for it twice from the same starting
## sector and the same heading answers the same way, so the drawing and every halo ring atop it may
## ask again; what is not idempotent (a stride, a travelled distance) is advanced once a tick at most and
## never by the drawing: by `advance()` on a tick that follows one the agent was on the screen for, and by
## `advance_unseen()` on the others, where a look may keep less.

## The agent this look belongs to.
var _agent: CrowdAgent

## The sector currently drawn, as `EightDirection` indexes it. Starts facing south.
var view := 2

func _init(agent: CrowdAgent) -> void:
	_agent = agent

## A `StringName` for a path in one of the tables below: they hold plain `String`s because a `const`
## `Dictionary` cannot hold a `StringName` literal the type checker keeps, and this is the one
## conversion between that and what `AtlasLibrary.region()` and `AtlasTable.native_size()` take.
static func region_of(name: String) -> StringName:
	return StringName(name)

## Takes what the picture keeps for as long as the agent wears one coat, from `roll`, a number of the
## agent's own seed.
func dress(_roll: int) -> void:
	pass

## Called when the agent comes back in at the field's edge, with `roll` read as `dress()` reads it. A look whose
## picture is decided afresh for each coming in answers it; the others keep what they wear.
func come_in_anew(_roll: int) -> void:
	pass

## The colour the agent's coat or paint is drawn in, given `rolled`, the one it rolled from `palette()`. A look that
## dresses the agent in a colour of its own, a taxi's yellow, answers that, and every other answers `rolled`. Asked
## once the agent has been dressed (`dress()`), and kept by the agent until it is dressed again.
func paint(rolled: Color) -> Color:
	return rolled

## Starts the look's own state afresh for a placement.
func restart() -> void:
	pass

## Advances what the picture keeps by `covered`, the ground this tick took the agent over. Called by the
## mover's strategy and never from the drawing, on the ticks that follow one the agent was on the screen for;
## the others go to `advance_unseen()`.
func advance(_covered: Vector2) -> void:
	pass

## Whether what `picture()` last answered changes from one drawn frame to the next and not only with a tick,
## so that it is drawn anew in every frame while it is on the screen.
func changes_between_ticks() -> bool:
	return false

## Shows the picture as it is `into_the_tick`, 0 to 1, from the last tick but one to the last, which is
## where the engine draws the agent. Asked only of a look that `changes_between_ticks()`.
func show_between_ticks(_into_the_tick: float) -> void:
	pass

## Whether the picture is mirrored for the sector drawn.
func flipped() -> bool:
	return EightDirection.is_mirrored(view)

## The quantised half of the redraw key — the sector, the mirror (0 or 1) and a third term, the
## frame of the walk for a walker, the step of the wheels and the bob for a car — advancing the
## sector from `moving`, the agent's `velocity()` that the caller already holds.
func picture(_moving: Vector2) -> Vector3i:
	return Vector3i(view, 1 if flipped() else 0, 0)

## `advance()` for a tick nobody sees the agent on: a look may keep less than the whole of it.
func advance_unseen(covered: Vector2) -> void:
	advance(covered)

## Keeps what `picture()` goes by, at the end of a tick the agent is off the screen on: it comes back facing the way
## it has stepped or been turned since.
func goes_unseen() -> void:
	picture(_agent.velocity())

## The continuous half of the redraw key. Zero when nothing the look draws reads the live heading.
func heading_key() -> Vector2i:
	return Vector2i.ZERO

## The lift the body rides right now, in px.
func bob() -> float:
	return 0.0

## How far over its node its caret's lowest point is drawn, for one that wears one (`carets()`).
func caret_height() -> float:
	return 0.0

## Whether this look is marked by a caret when the agent is a danger, which is the redraw gate's
## second reason to redraw.
func carets() -> bool:
	return false

## How far the picture reaches past `_along()` along the agent's axis, which a placement leaves
## inside the map.
func entry_clearance(_vertical: bool) -> float:
	return 0.0

## The palette the agent's coat or paint is rolled from.
func palette() -> Array:
	return []

## Draws the body onto `canvas`. `EntityHalo` calls it once per ring offset to trace the
## silhouette, and the ordinary frame once at the agent itself.
func draw_body(_canvas: CanvasItem) -> void:
	pass

## Casts the shadow the agent has as it is drawn now onto `shadow`: the long one rendered from its
## model. Called with every redraw of the body, so the two are of one view and one instant.
func cast_on(_shadow: GroundShadow) -> void:
	pass

## The level ovals under this agent with it at `at` in its own frame: the one oval of
## its own ground shape (`GroundShape.shadow_ovals()`) for anything not on wheels. Its shadow under
## `--polygon-shadows`.
func shadow_ovals(at: Vector2) -> Array[Rect2]:
	return _agent.shape().shadow_ovals(at)

## `shadow_ovals()` as polygons, what an agent that draws nothing from the shadow page fills.
func shadow_outlines(at: Vector2) -> Array[PackedVector2Array]:
	var outlines: Array[PackedVector2Array] = []
	for oval in shadow_ovals(at):
		outlines.append(GroundShape.oval_outline(oval))
	return outlines
