class_name Prop
extends ScenerySprite
## Small scenery. Feet-anchored like everything else, so it y-sorts against the player:
## she passes behind a tree's canopy and in front of its trunk.

enum Kind { TREE, BOLLARD, STREET_TREE, SACK, SACK_PILE, STATUE, FOUNTAIN }

## Region names in the "decoration" atlas group (`CityDecals.DECORATION_ATLAS`), whose lifetime
## is the city's: `City.build()` acquires the group on its library before any prop is spawned and
## `City._exit_tree()` releases it, so every region asked for below is always available. **A bollard is on the
## street's kit instead** (`FixtureSprite.GROUP`, held the same way): a row of them stands down the screen beside the
## lamps, the lights and the fence round street works, and what is sorted between them is one draw call from one page. A tree's
## pictures and its ground shape are `TreePictures`', which the street trees' planner reads too.
const BOLLARD := &"props/bollard"
const STATUE := &"props/statue"
const FOUNTAIN := &"props/fountain"

## **The radius of the footing of a quiet square's statue or fountain**, in px round the point the prop
## stands at, the square's centre: the base's own ground circle in both pictures (a basin's rim, a
## statue's lower step), and the circle her body is stopped by *(minty-hedgehog 11: "fountain and statue
## should block at their footing")*. Above 22.6px, the distance from the centre to the middle of each of
## the four tiles round it, so the body covers the very tiles the map records as solid
## (`CityGenerator.MONUMENT_FOOTING_TILES`, `GroundShape.tiles_under()`).
const MONUMENT_FOOTING_RADIUS := 26.0
## Where a statue's or a fountain's picture stands, from the footing's centre: its bottom edge 2px below
## the footing's south point, the margin both pictures leave under the base so its outline is not cut.
## The prop stands at the centre rather than at the picture's foot, so it sorts against her at the
## middle of its base: she passes behind the statue north of it and in front of it south of it.
const _MONUMENT_FOOT := Vector2(0.0, MONUMENT_FOOTING_RADIUS + 2.0)

@export var _kind := Kind.TREE
## Deterministic per-prop variation, so a park does not shimmer between frames.
@export var _variant := 0
@export var _scale_factor := 1.0
## The sack or heap it is drawn as, a name of `TrashKit`; "" for every other prop.
var _garbage := &""
## What of a large heap stops her, from its ground point; empty for every other prop.
var _heap: Array[Rect2] = []
## The city's library (`AtlasLibrary`), handed before the prop is added: the city holds the
## decoration group on it, and the prop draws its regions from it.
var atlas: AtlasLibrary

## Dresses the prop before it is added: drawn from `library` as `as_kind`, with `with_variant` and
## `scaled` varying its look (a park tree's scale: a street tree is drawn at its picture's own size
## whatever it is dressed with). See `atlas`, `kind()`, `variant()` and `scale_factor()`.
func dress(library: AtlasLibrary, as_kind: Kind, with_variant := 0, scaled := 1.0) -> void:
	atlas = library
	_kind = as_kind
	_variant = with_variant
	_scale_factor = scaled

## Dresses the prop as the sack or heap `placed`, where it stands: its picture and its long shadow from `library`'s
## garbage page (`TrashKit`), which the city holds on the days that have any.
func dress_as_garbage(library: AtlasLibrary, placed: GarbageSacks.Placed) -> void:
	dress(library, Kind.SACK_PILE if placed.site().is_a_pile() else Kind.SACK)
	_garbage = placed.picture()
	position = placed.at()
	for rect in placed.body():
		_heap.append(Rect2(rect.position - placed.at(), rect.size))

## What the prop is.
func kind() -> Kind:
	return _kind

## The prop's deterministic variation: which of two tree pictures it draws, and which way round.
func variant() -> int:
	return _variant

## How much larger than its picture's own size the prop is drawn.
func scale_factor() -> float:
	return _scale_factor

## This prop's own ground shape — a point for a tree, a street tree or the bollard, sized off the
## same texture fraction the shadow uses, and for a sack or a heap a point as wide as half the ground it covers; a point of
## `MONUMENT_FOOTING_RADIUS` for a statue or a fountain. Computed once `_ready()`
## fires, by which point the prop has been dressed (`dress()`), and read for the shadow
## (`shadow_outlines()`). **No prop has a
## body** except the bollard, a square's statue or fountain (`_add_body()`) and the large garbage heap (`_add_the_heap()`). A tree on a pavement is walked past exactly
## like a tree in a park *(2026-09-12, the
## player, PLAYTEST-58.md: "trees shouldn't have a hitbox at all. trees in parks don't why should
## the ones in the street be treated differently?")*; a sack or a small heap carries none either, so the
## ground under it stays exactly as walkable as the pavement or alley it stands on (`GarbageSacks`).
var _shape: GroundShape

## The prop's shadow, drawn from the shadow page (`GroundShadow`) as a child, or null while the
## library draws shadows as polygons (`--polygon-shadows`) and the prop fills its own. A prop's
## shadow never changes, so it is cast once.
var _shadow: GroundShadow = null

## The body of a post, a statue, a fountain or a large heap, once `_ready()` has made it; null for every other prop.
var _body: StaticBody2D

## The collision shape of the prop's body, or null for a prop with none (every prop but a post, a
## statue, a fountain and a large heap): the circle its ground contact is drawn as, and of a heap its sacks' ground.
func body_shape() -> Shape2D:
	return null if _body == null else (_body.get_child(0) as CollisionShape2D).shape

func _ready() -> void:
	_shape = _compute_shape()
	if _kind in [Kind.BOLLARD, Kind.STATUE, Kind.FOUNTAIN]:
		_add_body()
	if not _heap.is_empty():
		_add_the_heap()
	if _is_a_monument():
		return
	_shadow = GroundShadow.under(self, atlas)
	if _shadow != null and _garbage != &"":
		_shadow.cast_picture(TrashKit.shadow(_garbage), -TrashKit.shadow_ground_point(_garbage))
	elif _shadow != null:
		_shadow.cast(_shadow_ovals(Vector2.ZERO))

## **The props with a body: a precinct's post, and a quiet square's statue or fountain.** A
## `StaticBody2D` holding `_shape`'s own collision resource, so the body is the ground contact the
## prop is drawn with (one shape per object, M61) rather than a second number: a post's shadow, and
## the base's ground circle a statue or a fountain is drawn on (`MONUMENT_FOOTING_RADIUS`), which she
## walks round while the rest of it is drawn over her as she passes behind. A tree, a sack and a small heap stay bodiless; a post
## stops her *(2026-10-10, the player, azure-puffin, on the bollards: "it will make the middle of
## the road impassable when going from street to pedestrian road. that's okay. this is intended")*,
## and `CityMap.BOLLARD_SPACING` keeps every gap between posts narrower than her body, so a row of
## them shuts the carriageway band while the pavements beside it stay open. Open to overturn: the
## radius is the shadow's 0.4 of the 12px picture (4.8px), not the picture's 6px rim.
func _add_body() -> void:
	var body := StaticBody2D.new()
	body.name = "BollardBody" if _kind == Kind.BOLLARD else "FootingBody"
	_body = body
	var collision := CollisionShape2D.new()
	collision.shape = _shape.collision_shape()
	body.add_child(collision)
	add_child(body)

## **The body of a large heap**: the ground its sacks and its chair cover, on to the wall it leans on
## (`GarbageSacks.Placed.body()`), the same the map records its tiles from, so that she, the crowd and whoever chases her
## walk round one thing.
func _add_the_heap() -> void:
	_body = StaticBody2D.new()
	_body.name = "HeapBody"
	for rect in _heap:
		var collision := CollisionShape2D.new()
		collision.shape = GroundShape.rect(rect.size * 0.5).collision_shape()
		collision.position = rect.get_center()
		_body.add_child(collision)
	add_child(_body)

## A post's ground shape: a point of 0.4 of the 12px picture (4.8px), the one definition its body,
## its shadow and anything planning round it (`RouteRigPlanner`, the route rig's planner) read.
static func bollard_shape() -> GroundShape:
	return GroundShape.point(AtlasTable.baked().native_size(BOLLARD).x * 0.4)

func _compute_shape() -> GroundShape:
	match _kind:
		Kind.TREE:
			return TreePictures.shape(_variant, _scale_factor)
		Kind.STREET_TREE:
			return TreePictures.street_tree_shape(_variant)
		Kind.BOLLARD:
			return bollard_shape()
		Kind.SACK, Kind.SACK_PILE:
			return GroundShape.point(TrashKit.covers(_garbage).size.x * 0.5)
		Kind.STATUE, Kind.FOUNTAIN:
			return GroundShape.point(MONUMENT_FOOTING_RADIUS)
		_:
			return GroundShape.point(0.0)

func _draw() -> void:
	if not residence().is_resident():
		return
	match _kind:
		Kind.TREE:
			_draw_tree()
		Kind.BOLLARD:
			_draw_shadow()
			Sprites.draw_standing(self, atlas.region(BOLLARD), Vector2.ZERO)
		Kind.SACK, Kind.SACK_PILE:
			_draw_shadow()
			draw_texture(atlas.region(TrashKit.picture(_garbage)), -TrashKit.ground_point(_garbage))
		Kind.STREET_TREE:
			_draw_street_tree()
		Kind.STATUE:
			Sprites.draw_standing(self, atlas.region(STATUE), _MONUMENT_FOOT)
		Kind.FOUNTAIN:
			Sprites.draw_standing(self, atlas.region(FOUNTAIN), _MONUMENT_FOOT)

## Whether this is a quiet square's statue or fountain, whose picture draws its own shadow round its
## base: the base's ground circle covers the whole of the oval a point of its radius would cast, so a
## shadow node under it would draw nothing anybody sees.
func _is_a_monument() -> bool:
	return _kind == Kind.STATUE or _kind == Kind.FOUNTAIN

## Fills this prop's shadow where it stands when it has no node of its own for it
## (`--polygon-shadows`): the one place every kind of prop draws a shadow through, so the drawing and
## the debug view's trace (`shadow_outlines()`) read one thing.
func _draw_shadow() -> void:
	if _shadow != null:
		return
	for outline in shadow_outlines(Vector2.ZERO):
		draw_colored_polygon(outline, Palette.SHADOW)

## The level ovals this prop's shadow is with it standing at `at`, what its `GroundShadow` draws:
## the ones `shadow_outlines()` traces, so the picture and the debug view's trace are one datum.
func _shadow_ovals(at: Vector2) -> Array[Rect2]:
	if _shape == null or not _shape.casts_a_shadow() or _is_a_monument():
		var none: Array[Rect2] = []
		return none
	return _shape.shadow_ovals(at)

## The ground this prop's shadow covers standing at `at`, what `_draw()` fills and the debug view's
## shadow layer (`DebugLayers`, `--layers 2`) traces: the ground shape's own outline, a tree's oval
## lying at its trunk's foot. Empty for a shape too small to cast one
## (`GroundShape.casts_a_shadow()`).
func shadow_outlines(at: Vector2) -> Array[PackedVector2Array]:
	var outlines: Array[PackedVector2Array] = []
	if _shape == null or not _shape.casts_a_shadow() or _is_a_monument():
		return outlines
	outlines.append(_shape.shadow_outline(at))
	return outlines

## Two tree shapes and a mirror, so ten trees in a park are not one silhouette repeated.
func _draw_tree() -> void:
	_draw_tree_at(TreePictures.drawn_size(_variant, _scale_factor))

## The same standing tree every park tree draws, at its picture's own size whatever the prop was
## dressed with (`TreePictures.street_tree_size()`). The street tree's pit is a ground decal owned
## by `CityDecals`, so it stays under the player and other entities.
func _draw_street_tree() -> void:
	_draw_tree_at(TreePictures.street_tree_size(_variant))

## A tree picture drawn `size` large, with its shadow. The size is read off the region table rather
## than off the drawn texture: a region reports its source's own size.
func _draw_tree_at(size: Vector2) -> void:
	_draw_shadow()
	Sprites.draw_standing(self, atlas.region(TreePictures.region(_variant)), Vector2.ZERO, size,
			absi(_variant) % 4 < 2)
