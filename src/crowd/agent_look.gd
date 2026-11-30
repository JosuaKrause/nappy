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
## ask again; what is not idempotent (a stride, a travelled distance) is advanced by `advance()`,
## once per tick, and never by the drawing.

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

## Starts the look's own state afresh for a placement.
func restart() -> void:
	pass

## Advances what the picture keeps by the ground this tick covered at `moving`, the agent's
## `velocity()`. Called once per tick by the mover's strategy, never from the drawing.
func advance(_moving: Vector2, _delta: float) -> void:
	pass

## Whether the picture is mirrored for the sector drawn.
func flipped() -> bool:
	return EightDirection.is_mirrored(view)

## The quantised half of the redraw key — the sector, the mirror (0 or 1) and a third term, the
## gait frame for a walker and the body's bob for a car — advancing the sector from `moving`, the
## agent's `velocity()` that the caller already holds.
func picture(_moving: Vector2) -> Vector3i:
	return Vector3i(view, 1 if flipped() else 0, 0)

## The continuous half of the redraw key. Zero when nothing the look draws reads the live heading.
func heading_key() -> Vector2i:
	return Vector2i.ZERO

## The lift the body rides right now, in px.
func bob() -> float:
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

## The baked regions of the picture drawn now, back to front and untinted: the layers `draw_body()`
## lays for the sector held (`view`), which asking does not advance. Empty for a look that draws
## nothing.
func silhouette() -> Array[StringName]:
	return []

## The colour each of `silhouette()`'s layers is drawn in: the body (its first layer) in the agent's
## coat or paint, as `draw_body()` tints it, every layer above it untinted.
func silhouette_tints() -> Array[Color]:
	var tints: Array[Color] = []
	for i in silhouette().size():
		tints.append(_agent.clothing_colour() if i == 0 else Color.WHITE)
	return tints

## Draws the body onto `canvas`. `EntityHalo` calls it once per ring offset to trace the
## silhouette, and the ordinary frame once at the agent itself.
func draw_body(_canvas: CanvasItem) -> void:
	pass

## The level ovals this agent's shadow is, with the agent at `at` in its own frame: the one oval of
## its own ground shape (`GroundShape.shadow_ovals()`) for anything not on wheels. What its
## `GroundShadow` draws from the shadow page.
func shadow_ovals(at: Vector2) -> Array[Rect2]:
	return _agent.shape().shadow_ovals(at)

## The ground this agent's shadow covers with the agent at `at`: `shadow_ovals()` as polygons, what
## the debug view's shadow layer traces, so what is traced and what is drawn cannot disagree.
func shadow_outlines(at: Vector2) -> Array[PackedVector2Array]:
	var outlines: Array[PackedVector2Array] = []
	for oval in shadow_ovals(at):
		outlines.append(GroundShape.oval_outline(oval))
	return outlines
