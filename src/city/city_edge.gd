class_name CityEdge
extends ScenerySprite
## Where the main road leaves the map: a tunnel at the north end of the spine, in a front of cut stone in the
## mountainside, and a hanging bridge at the south end. Each carries its name on a plate, NORTH TUNNEL and SOUTH BRIDGE.
##
## **She can walk into one, and a car will kill her there.** That is the point: it makes the end of
## the map an emergent end rather than an artificial one. A wall says *the game stops here*; a
## tunnel and a bridge say *the city goes on and this is how you would leave it*, and
## they are lethal for the reason every other stretch of carriageway is lethal, which the player
## has already learnt. Nothing new was needed for the danger; only for the sentence.
##
## **It does not move a walkable tile.** The exits are the last stretch of the spine as it already
## exists, which she can already stand on and already be killed on; what is added is the thing at
## the end of it. That matters because the walkable set is asserted tile for tile across every
## seed and block arc, and because a route out of the city must never count as a route to a calm
## area — see `tests/test_blocks.gd` and `docs/CITY.md`.
##
## **Each way out is several pieces, told apart by which side of a car and of her they are on** (`Piece`, `layer()`):
##
## - **The tunnel's front stands on the map's edge among the walkers**, but only its lowest 50 px and what is beside the
##   arch. **Everything of it higher than that lies over the entities**, with the dark inside: a sprite is anchored on
##   its base, so a northbound car's origin is its rear bumper, and sorted by its feet its nose would lie over the arch's
##   crown until the whole car is past the edge. Nobody's body reaches 50 px up, so nobody's head is under it; what stands
##   higher over somebody, her exclamation mark, her thought and the caret over a thing, is drawn over it (below).
## - **Every mark is over everything here.** The pieces that lie over the entities are on `DrawLayer.Layer.OVERHANGS`, under
##   the warning layer her marks are on, and they say what they cover (`covered_area()`), where the caret over a car or an
##   event is raised to the warning layer too (`Overhangs`). **Whatever is still wholly in the full dark inside
##   (`full_dark()`) has no caret**: it would stand on the mountainside with nothing under it.
## - **The dark inside darkens a car a step at a time** as its nose goes in and is whole after `TUNNEL_DEPTH_TILES`; the
##   stone and the mountain over the arch cover it from there on, where the traffic takes it away and puts it in.
## - **The bridge's deck and its shadow are in the building layer**, under the entities, because they are ground: a car
##   leaving over the bridge is *on* the deck. **The towers, their beams and the cables lie over the entities**, since a car
##   passes under a beam; the stone the bridge comes ashore on stands among them.
##
## **The lamps go by the city's own switch** (`StreetLamps`, `shine()`, `use_power()`): the lanterns at both ways out burn when
## the street lamps do and lay the same light on the ground; the lamps inside the tunnel burn by day too, as a tunnel's do,
## and all of them are out while the city has no power, in the whole escape *(PLAYTEST-119: "yes all lights should go
## out. that actually applies also to the escape sequence")*.

## Which piece of the edge a node draws. Which way out of the city she takes is not this: that is
## `CityExit.Kind`, the value the finale, the day and the texts key on, while these are the drawing's own parts.
enum Piece {
	TUNNEL,         ## North: the foot of the front, and the mountain beside it.
	TUNNEL_INSIDE,  ## North: the walk on either side of the road inside.
	TUNNEL_OVER,    ## North: the dark inside with its lamps, and the front and the mountain over the arch.
	BRIDGE,         ## South: the deck and the shadow it throws on the water.
	BRIDGE_ENDS,    ## South: the stone the bridge comes ashore on, with a lantern on either side.
	BRIDGE_OVER,    ## South: the towers, the plate and the cables.
}

## The page all of them are on, and the folder their names begin with.
const GROUP := &"city_edge"
const _FOLDER := "illustrated/city-edge/"

## How many tiles of road run under the portal before the dark has swallowed them. **The picture of the dark and this
## number describe the same hole**, so one moves with the other. `City._border_source` carries the carriageway exactly
## this far out of the map.
const TUNNEL_DEPTH_TILES := 2
## That depth in px: how far north of the map's edge the dark is whole.
const DARK_FROM_PX := TUNNEL_DEPTH_TILES * float(Tuning.TILE_SIZE)

## How far the bridge deck is driven and walked south of the map, in px: a car on the spine
## stays on it (`CarStrategy.BRIDGE_RUN`) for as long as any view could show it.
const BRIDGE_DECK_PX := 1280.0
## How much further it is drawn: she is walked to `BRIDGE_DECK_PX` in the escape, and there the view reaches on past her by
## half its height, the camera's lead and what that grows by, so the bridge goes on out of the last picture.
const _DECK_DRAWN_ON := 512.0

## How far north of the map's edge the front and the mountain over the arch lie over the traffic, in px: the room a car
## has to be put in and taken away unseen (`CarStrategy`).
const ROOF_PX := 384.0
## How wide and how high the front with its mountain is, from the middle of the road at the map's edge.
const _FRONT := Rect2(-320.0, -ROOF_PX, 640.0, ROOF_PX + 10.0)

## Where on each picture that is drawn once the ground point lies: the middle of the road at the map's edge, or for the
## bridge's tower and its plate the middle of the road at the tower. In the picture's own px, as `things.json` beside the
## models has them (`docs/evidence/curly-walrus-the-tunnel-and-the-bridge-2026-12-24/`).
const _FEET := {
	&"tunnel_west": Vector2(320, 384), &"tunnel_east": Vector2(-150, 384), &"tunnel_feet": Vector2(150, 50),
	&"tunnel_inside": Vector2(84, 92), &"tunnel_dark": Vector2(84, 92), &"tunnel_dark_off": Vector2(84, 92),
	&"tunnel_lamps": Vector2(84, 92), &"tunnel_lamps_off": Vector2(84, 92), &"tunnel_over": Vector2(150, 384),
	&"tunnel_glow_west": Vector2(150, 90), &"tunnel_glow_east": Vector2(-50, 90),
	&"bridge_landing_west": Vector2(124, 52), &"bridge_landing_east": Vector2(-62, 52),
	&"bridge_glow_west": Vector2(124, 52), &"bridge_glow_east": Vector2(-62, 52),
	&"bridge_tower": Vector2(128, 245), &"bridge_sign": Vector2(128, 245),
}

## How far from the middle of the road the stone the bridge comes ashore on reaches, where the quay's rail ends.
const BRIDGE_ENDS_HALF := 119.0

## Where the first tower stands, south of the map's edge, and how far it is from one to the next.
const _FIRST_TOWER := 330.0
const _TOWERS_APART := 680.0
## The two cables on their picture, the one at the west and then the one at the east, `_CABLE` px wide each, and where they
## hang from the middle of the road. Its first `_CABLES_ASHORE` px reach from the shore to the first tower's picture and
## the rest from one tower's picture to the next.
const _CABLE := 12.0
const _CABLES_AT: Array[float] = [-89.0, 77.0]
const _CABLES_ASHORE := 85.0
## The shadow on the water, at half its size: `_SHADOW_WEST` px of it lie west of the deck and the rest east, from these
## places on. It comes round with the towers from `_SHADOW_FIRST` on. What the deck hides of it is not on the picture.
const _SHADOW_SCALE := 2.0
const _SHADOW_WEST := 220.0
const _SHADOWS_AT: Array[float] = [-290.0, 70.0]
const _SHADOW_FIRST := 338.0

## The light a lantern lays on the ground, a street lamp's own, and where its middle lies for the lantern at the west; the
## one at the east lies as far on the other side.
const _POOL := &"props/street_lamp_light"
const _POOL_GROUP := &"street_kit"
const _TUNNEL_POOL := Vector2(-123.0, 12.0)
const _BRIDGE_POOL := Vector2(-97.0, -10.0)

@export var piece := Piece.TUNNEL
## The baked atlas pages this exit draws from (`AtlasLibrary`), handed by the city before it is
## added; an exit nobody handed one (a suite's) makes its own when it first enters the tree.
var _atlas: AtlasLibrary = null
var _drawer: SceneryDrawer = null
## The two lanterns of a piece that has them, and the lamps inside the tunnel.
var _lanterns: Array[LampLight] = []
var _inside: LampShine = null
var _powered := true

## Dresses the piece before it is added: drawn from `library` through `drawer`, as `as_piece`.
func dress(library: AtlasLibrary, drawer: SceneryDrawer, as_piece: Piece) -> void:
	_atlas = library
	_drawer = drawer
	piece = as_piece
	match piece:
		Piece.TUNNEL:
			_hang_lanterns(&"tunnel_glow_west", &"tunnel_glow_east", _TUNNEL_POOL)
		Piece.BRIDGE_ENDS:
			_hang_lanterns(&"bridge_glow_west", &"bridge_glow_east", _BRIDGE_POOL)
		Piece.TUNNEL_OVER:
			_inside = LampShine.new(_atlas, _drawer, _region(&"tunnel_lamps"), _rect_of(&"tunnel_lamps"), false)
			_inside.name = "LampsInside"
			_inside.visible = true
			add_child(_inside)

func _hang_lanterns(west: StringName, east: StringName, pool: Vector2) -> void:
	var size := AtlasTable.baked().native_size(_POOL)
	for glass: StringName in [west, east]:
		var at := pool if glass == west else Vector2(-pool.x, pool.y)
		_lanterns.append(LampLight.new(self, _atlas, _drawer, _region(glass), _rect_of(glass), _POOL, Rect2(at - size * 0.5, size)))

func _ready() -> void:
	_draw_the_lights_near(residence().is_resident())

## `AtlasLibrary` reference-counts, so every piece of every exit holding the pages is one load each.
func _enter_tree() -> void:
	if _atlas == null:
		_atlas = AtlasLibrary.new()
	if _drawer == null:
		_drawer = SceneryDrawer.new()
	_atlas.acquire(GROUP)
	_atlas.acquire(_POOL_GROUP)

func _exit_tree() -> void:
	_atlas.release(GROUP)
	_atlas.release(_POOL_GROUP)

## The layer this piece belongs in (`DrawLayer.Layer`).
func layer() -> int:
	match piece:
		Piece.TUNNEL_OVER, Piece.BRIDGE_OVER:
			return DrawLayer.Layer.OVERHANGS
		Piece.TUNNEL_INSIDE, Piece.BRIDGE:
			return DrawLayer.Layer.BUILDINGS
	return DrawLayer.Layer.ENTITIES

## What this piece stands over, in its own px, for the pieces on the layer over the entities (`Overhangs`): the dark
## and the front over the arch, or everything from the shore on for the towers and their cables. Empty for the rest.
func covered_area() -> Rect2:
	match piece:
		Piece.TUNNEL_OVER:
			return _rect_of(&"tunnel_over").merge(_rect_of(&"tunnel_dark"))
		Piece.BRIDGE_OVER:
			var wide := AtlasTable.baked().native_size(_region(&"bridge_tower")).x
			return Rect2(-wide * 0.5, 0.0, wide, _drawn_long())
	return Rect2()

## The ground inside the tunnel where nothing can be seen, in this piece's own px: from where the dark is whole, as deep as
## a car is ever put in, across the front. Empty for every other piece.
func full_dark() -> Rect2:
	if piece != Piece.TUNNEL_OVER:
		return Rect2()
	return Rect2(_FRONT.position.x, -ROOF_PX, _FRONT.size.x, ROOF_PX - DARK_FROM_PX)

## Whether lanterns hang on this piece, which then hears the street lamps' switch.
func has_lanterns() -> bool:
	return not _lanterns.is_empty()

## Lights the lanterns or puts them out: `strength` is how strong their light on the ground is, 0 for out.
func shine(strength: float) -> void:
	for lantern in _lanterns:
		lantern.shine(strength)

## Hands the piece the city's power, which the lamps inside the tunnel burn on whatever the light.
func use_power(on: bool) -> void:
	_powered = on
	if _inside != null:
		_inside.visible = on
	queue_redraw()

## Overrides ScenerySprite._apply_residence.
func _apply_residence(resident: bool) -> void:
	super(resident)
	_draw_the_lights_near(resident)

func _draw_the_lights_near(near: bool) -> void:
	for lantern in _lanterns:
		lantern.draw_near(near)
	if _inside != null:
		_inside.draw_near(near)

func _draw() -> void:
	if not residence().is_resident():
		return
	match piece:
		Piece.TUNNEL:
			for part: StringName in [&"tunnel_west", &"tunnel_east", &"tunnel_feet"]:
				_lay(part)
		Piece.TUNNEL_INSIDE:
			_lay(&"tunnel_inside")
		Piece.TUNNEL_OVER:
			_lay(&"tunnel_dark" if _powered else &"tunnel_dark_off")
			if not _powered:
				_lay(&"tunnel_lamps_off")
			_lay(&"tunnel_over")
		Piece.BRIDGE:
			_lay_the_shadow()
			_lay_the_deck()
		Piece.BRIDGE_ENDS:
			_lay(&"bridge_landing_west")
			_lay(&"bridge_landing_east")
		Piece.BRIDGE_OVER:
			_hang_the_bridge()

## The deck, laid end to end: one picture is a block long, and the last picture of the escape
## shows the road carrying on over the water, so the deck never stops short of the frame.
func _lay_the_deck() -> void:
	var deck := _atlas.region(_region(&"bridge_deck"))
	var extent := deck.get_size()
	for row in ceili(_drawn_long() / extent.y):
		_drawer.draw(self, deck, Rect2(Vector2(-extent.x * 0.5, extent.y * row), extent), Rect2())

## What the bridge throws on the water beside it, in the color of the city's shadows.
func _lay_the_shadow() -> void:
	var picture := _atlas.region(_region(&"bridge_shadow"))
	var size := picture.get_size() * _SHADOW_SCALE
	var from := 0.0
	var on_picture := 0.0
	while from < _drawn_long():
		var long := minf(size.y - on_picture, _drawn_long() - from)
		for side in _SHADOWS_AT.size():
			var left := 0.0 if side == 0 else _SHADOW_WEST
			var wide := _SHADOW_WEST if side == 0 else size.x - _SHADOW_WEST
			_drawer.draw(self, picture, Rect2(_SHADOWS_AT[side], from, wide, long),
					Rect2(Vector2(left, on_picture) / _SHADOW_SCALE, Vector2(wide, long) / _SHADOW_SCALE), Palette.SHADOW)
		from += long
		on_picture = _SHADOW_FIRST

## The towers, the plate with the bridge's name on the first one, and the cables between.
func _hang_the_bridge() -> void:
	var cables := _atlas.region(_region(&"bridge_cables"))
	var tower_high := AtlasTable.baked().native_size(_region(&"bridge_tower")).y
	var between := _TOWERS_APART - tower_high
	_lay_the_cables(cables, 0.0, Rect2(0.0, 0.0, _CABLE, _CABLES_ASHORE))
	var at := _FIRST_TOWER
	while at < _drawn_long():
		_lay(&"bridge_tower", Vector2(0.0, at))
		var top := at - (_FEET[&"bridge_tower"] as Vector2).y
		_lay_the_cables(cables, top + tower_high, Rect2(0.0, _CABLES_ASHORE, _CABLE, between))
		at += _TOWERS_APART
	_lay(&"bridge_sign", Vector2(0.0, _FIRST_TOWER))

## The cable at either side from `top` down: `part` of the picture for the one at the west, and as much beside it for the
## one at the east.
func _lay_the_cables(cables: Texture2D, top: float, part: Rect2) -> void:
	part.size.y = minf(part.size.y, _drawn_long() - top)
	for side in _CABLES_AT.size():
		_drawer.draw(self, cables, Rect2(Vector2(_CABLES_AT[side], top), part.size),
				Rect2(part.position + Vector2(_CABLE * side, 0.0), part.size))

static func _drawn_long() -> float:
	return BRIDGE_DECK_PX + _DECK_DRAWN_ON

## The piece's own stretch for the residency test, in place of the 512px square every other
## structure uses: without it the bridge would unload while its far end is still in view, and the front while the mountain
## beside it is.
##
## Overrides ScenerySprite._scenery_bounds.
func _scenery_bounds() -> Rect2:
	match piece:
		Piece.TUNNEL, Piece.TUNNEL_INSIDE, Piece.TUNNEL_OVER:
			return Rect2(global_position + _FRONT.position, _FRONT.size)
		Piece.BRIDGE_ENDS:
			return super._scenery_bounds()
	return Rect2(global_position + Vector2(_SHADOWS_AT[0], -256.0), Vector2(-_SHADOWS_AT[0] * 2.0, _drawn_long() + 512.0))

## Draws one picture whole, its ground point at `at`.
func _lay(named: StringName, at := Vector2.ZERO) -> void:
	var rect := _rect_of(named)
	_drawer.draw(self, _atlas.region(_region(named)), Rect2(rect.position + at, rect.size), Rect2())

func _rect_of(named: StringName) -> Rect2:
	var foot: Vector2 = _FEET[named]
	return Rect2(-foot, AtlasTable.baked().native_size(_region(named)))

static func _region(named: StringName) -> StringName:
	return StringName(_FOLDER + named)
