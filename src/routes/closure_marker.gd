class_name ClosureMarker
extends ScenerySprite
## One piece of a road closure: the thing lying in the middle of the street, what stands up from it, or a panel of a
## shut park's fence (`ParkFenceMarker`). The barriers of a closed street and its roadworks are rendered from a model
## (`StreetFillingSprite`).
##
## A fence is drawn as many small feet-anchored nodes rather than as one wide one, because
## one that runs *away* from the camera has to
## y-sort in front of the player at its near end and behind her at its far one, and a single node can only be at
## one y. Each panel is its own node at its own y, so the whole line sorts correctly for
## free.

enum Piece {
	FENCE,   ## One panel of a shut park's fence.
	SIGN,    ## The panel in the middle, with the sign on it.
	CAUSE,   ## What closed the street, lying in the middle of it.
	POST,    ## The post a run of barrier ends on, or turns a corner on (`RoadClosure.posts()`): only `ParkFenceMarker` draws it, since a street's line has no posts.
	TOWER,   ## What stands up from the cause, over the roofs behind it (`TOWERS`).
}

## Every picture below is a region name on the `street_kit` atlas group — `_enter_tree()`/
## `_exit_tree()` acquire and release it on `_atlas`, so `_atlas.region()` only ever runs while it
## is held. **`FENCE_ACROSS`'s own native width is read elsewhere through `AtlasTable.native_size()`**
## — the city's panel pitch, which is measured before any marker exists.
const FENCE_ACROSS := &"closures/barrier_across"
## The sign the turn-back thought draws on its panel of barrier (`HintPictures`).
const SIGN := &"closures/sign_closed"

## What each kind leaves in the road, drawn lying left to right across the screen, which is
## across a north-south street. `CORDON` has nothing: an order is not an object, and the
## barriers are the whole of it.
const CAUSES := {
	RoadClosure.Kind.FALLEN_TREE: &"closures/fallen_tree",
	RoadClosure.Kind.CRASH: &"closures/crashed_car",
	RoadClosure.Kind.RUBBLE: &"closures/rubble",
}

## The same causes lying down the screen, away from the camera, which is across an east-west
## street. Each is a picture of its own in the game's projection rather than a `CAUSES` picture
## turned, since turning one would lay its upright parts — a root plate, a car, a heap — on their
## sides. Every one lies along the bottom of its canvas over the same length of road its `CAUSES`
## picture spans, which is what `cause_feet()` centres on the street. `CRANE` is here alone: a
## crane closes only an east-west street (`RoadClosure.takes_a_crane()`), and its base lies along
## `_CRANE_LIES_ALONG` of its road.
const CAUSES_VERTICAL := {
	RoadClosure.Kind.FALLEN_TREE: &"closures/fallen_tree_vertical",
	RoadClosure.Kind.CRASH: &"closures/crashed_car_vertical",
	RoadClosure.Kind.RUBBLE: &"closures/rubble_vertical",
	RoadClosure.Kind.CRANE: &"closures/crane_vertical",
}

## What stands up from a cause lying down the screen, for a kind that has more than lies in the road:
## the crane's tower, standing on the top edge of its base's picture, where the base's mast section
## ends. It rises over the roofs of the block behind the street, whose feet are north of its own,
## which is what lets the closed street be read from the next street north. It is a piece of its own
## rather than part of the base's picture so that the base keeps every convention a cause has, its
## shadow sized from the base and never from the wide tower.
const TOWERS := {
	RoadClosure.Kind.CRANE: &"closures/crane_tower",
}

## Which piece of the closure this is, told by the city through `stand_as()`.
var _piece := Piece.FENCE
## What closed the street (`RoadClosure.Kind`), told through `stand_as()`; it picks the cause's
## picture.
var _kind: int = RoadClosure.Kind.ROADWORKS
## True when the closure runs left to right across the screen, which it does on a north-south
## street (`RoadClosure.barrier_runs_across()`): it picks the barrier panel and the picture of the
## cause alike. Told through `stand_as()`.
var _across := true
## Width of one fence panel, so a line of them covers the street exactly (`cover_slice()`).
var _span := 22.0
## The baked atlas pages this piece draws from (`AtlasLibrary`), handed by the city through
## `use_atlas()` before it is added; a piece nobody handed one (a suite's) makes its own when it
## first enters the tree.
var _atlas: AtlasLibrary = null
## What every picture of this piece is laid through (`SceneryDrawer`), handed by the city through
## `draw_through()` before it is added; a piece nobody handed one (a suite's) makes its own when it
## first enters the tree. The shadows are no picture and are drawn on the piece directly.
var _drawer: SceneryDrawer = null

## Tells this which piece of a closure it is, once, before it enters the tree: `piece`, what
## closed the street (`closure_kind`, an `int` for the reason `cause_feet()` gives) and whether
## the closure `lies_across` the screen (`RoadClosure.barrier_runs_across()`).
func stand_as(piece: Piece, closure_kind: int, lies_across: bool) -> void:
	_piece = piece
	_kind = closure_kind
	_across = lies_across

## Hands this what its pictures are laid through, once, before it enters the tree.
func draw_through(drawer: SceneryDrawer) -> void:
	_drawer = drawer

## Hands this the atlas library its pictures are read from, once, before it enters the tree.
func use_atlas(library: AtlasLibrary) -> void:
	_atlas = library

## Fits a panel to its slice of a run of fence, once, before it enters the tree: `width` pixels of the run, so its panels cover it
## edge to edge.
func cover_slice(width: float) -> void:
	_span = width

## Acquires the `street_kit` group before anything here can be drawn — see `Building.
## _enter_tree()`'s own doc for why this is paired with `_exit_tree()` rather than folded into
## `_ready()`. `AtlasLibrary` reference-counts, so `CityEdge`, `TrafficLight` and this class
## acquiring the same group independently is still one page load.
func _ready() -> void:
	if _piece == Piece.CAUSE and _across and cause_picture(_kind, _across) != &"":
		_shadow = GroundShadow.under(self, _atlas)
		if _shadow != null:
			_shadow.cast(_cause_shape().shadow_ovals(Vector2.ZERO))

## The cause's shadow when it lies across the screen, drawn from the shadow page
## (`GroundShadow`) as a child: one oval. Null for every other piece, for a cause lying down the
## screen (its shadow is a capsule, which no picture on the page is) and while the library draws
## shadows as polygons (`--polygon-shadows`).
var _shadow: GroundShadow = null

func _enter_tree() -> void:
	if _atlas == null:
		_atlas = AtlasLibrary.new()
	if _drawer == null:
		_drawer = SceneryDrawer.new()
	_atlas.acquire(&"street_kit")

func _exit_tree() -> void:
	_atlas.release(&"street_kit")

func _draw() -> void:
	if not residence().is_resident():
		return
	match _piece:
		Piece.CAUSE:
			_draw_cause()
		Piece.TOWER:
			_drawer.draw(self, _atlas.region(tower_picture(_kind, _across)), tower_rect(_kind),
					Rect2())
		_:
			_draw_panel()

## Lays `texture` through the drawer, standing with the middle of its bottom edge on `at`, at its
## own size or at `size` (the rect `Sprites.draw_standing()` fills for an unmirrored picture).
func _stand(texture: Texture2D, at: Vector2, size := Vector2.ZERO) -> void:
	var extent := size if size != Vector2.ZERO else texture.get_size()
	_drawer.draw(self, texture, Rect2(at - Vector2(extent.x * 0.5, extent.y), extent), Rect2())

## What closed the street, centred on the street's middle with its own contact shadow under it.
## Lying across the screen it stands on this node with a point shadow as wide as 0.64 of its
## picture; lying down the screen its shadow is a band down the screen instead, as long as 0.64
## of the road it lies along and as wide as the point shadow of a picture its own width would be.
func _draw_cause() -> void:
	var name := cause_picture(_kind, _across)
	if name == &"":
		return
	var texture := _atlas.region(name)
	if _shadow == null:
		var shape := _cause_shape()
		if shape.casts_a_shadow():
			draw_colored_polygon(shape.shadow_outline(Vector2.ZERO, Vector2.DOWN), Palette.SHADOW)
	_stand(texture, cause_feet(_kind, _across))

## The ground shape of what closed the street: a point lying across the screen, a segment down the
## road lying along it. `x * 0.32` is a cause's own point shape's radius, read off its own picture
## the same way a tree's is.
func _cause_shape() -> GroundShape:
	var radius := float(AtlasTable.baked().native_size(cause_picture(_kind, _across)).x) * 0.32
	if _across:
		return GroundShape.point(radius)
	return GroundShape.segment(maxf(0.0, _lie(_kind) * 0.32 - radius), radius)

## The picture a cause is drawn with: its `CAUSES` one lying across the screen, its
## `CAUSES_VERTICAL` one lying down it, and `&""` for a kind that leaves nothing in the road.
static func cause_picture(cause_kind: int, lies_across: bool) -> StringName:
	var table: Dictionary = CAUSES if lies_across else CAUSES_VERTICAL
	return table.get(cause_kind, &"")

## Where a cause's picture stands, relative to the street's middle. Lying across the screen its
## feet are the middle; lying down the screen it spans the length of road its `CAUSES` picture
## spans across, up from its feet, so its feet stand half that below the middle and the length is
## centred on it. `int` rather than `RoadClosure.Kind`: see the **godot** skill on cross-script
## enums.
static func cause_feet(cause_kind: int, lies_across: bool) -> Vector2:
	if lies_across or not CAUSES_VERTICAL.has(cause_kind):
		return Vector2.ZERO
	return Vector2(0.0, _lie(cause_kind) * 0.5)

## The length of road the base of a crane lies along, in px, which has no picture lying across the screen to say it.
const _CRANE_LIES_ALONG := 64.0

## The length of road a cause lying down the screen lies along: the width of its picture lying across
## the screen, or, for a kind with no such picture, the crane's own.
static func _lie(cause_kind: int) -> float:
	if not CAUSES.has(cause_kind):
		return _CRANE_LIES_ALONG
	return float(AtlasTable.baked().native_size(CAUSES[cause_kind]).x)

## The picture that stands up from a cause (`TOWERS`), lying down the screen only, and `&""` for a
## kind with none and on a north-south street.
static func tower_picture(cause_kind: int, lies_across: bool) -> StringName:
	if lies_across:
		return &""
	return TOWERS.get(cause_kind, &"")

## Where a kind's tower is drawn, relative to the street's middle: the middle of its bottom edge on
## the top edge of its base's picture, which stands on `cause_feet()`. An empty rect for a kind with
## no tower. The tower's own rectangle, which the planner's suite holds against the ground under it
## (nothing walkable but the closed street) and the block behind it (its top inside).
static func tower_rect(cause_kind: int) -> Rect2:
	var picture := tower_picture(cause_kind, false)
	if picture == &"":
		return Rect2()
	var size := Vector2(AtlasTable.baked().native_size(picture))
	var base := float(AtlasTable.baked().native_size(CAUSES_VERTICAL[cause_kind]).y)
	var foot := cause_feet(cause_kind, false) - Vector2(0.0, base)
	return Rect2(foot - Vector2(size.x * 0.5, size.y), size)

## One panel of a fence that runs left to right, stretched to exactly the width it is covering. A gap between panels would be a
## lie about where the player can walk, which is the same rule the event barriers follow. One that runs away from the camera is
## `ParkFenceMarker`'s own to draw.
func _draw_panel() -> void:
	var texture := _atlas.region(FENCE_ACROSS)
	_stand(texture, Vector2.ZERO, Vector2(_span, texture.get_size().y))
