class_name CityEdge
extends ScenerySprite
## Where the main road leaves the map: a tunnel at the north end of the spine, with the dark ramp
## inside its opening, and a bridge at the south end.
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
## Two things about how they are drawn, and both are about which side of a car they are on:
##
## - **The tunnel is two pieces, and only the dark inside it is above the traffic.** A car going
##   under the mountain is *under* it: darkened a step at a time inside the portal's opening as
##   its nose goes in, then hidden by the mountain painted over the rest of the border band, and
##   recycled out of sight rather than blinking out in plain view. **Y-sorting cannot do the
##   darkening**, because a sprite is anchored on its base — a northbound car's origin is its rear
##   bumper, so it sorts in front of a piece anchored on the map edge until the whole car is past
##   the edge, and then flips behind it in one frame: bright, then black. So `TUNNEL_DARK`, the
##   ramp inside the opening, goes in a layer over the entities (`overhangs()`), where it lands on
##   whatever is under it. **The portal's face and the mountain over it stay y-sorted** on the map
##   edge, because a face over the traffic would also be over the heads of the walkers on the
##   pavement in front of it; a car far enough in to be under the mountain has its origin past the
##   edge and sorts behind them on its own.
## - **The bridge and the road are in the building layer**, under the entities, because they are
##   ground: a car leaving over the bridge is *on* the deck, and a deck that sorted against it
##   would sometimes be painted over the car.

## Which piece of the edge a node draws. Which way out of the city she takes is not this: that is
## `CityExit.Kind`, the value the finale, the day and the texts key on, while these are the
## drawing's own parts, the tunnel being two of them.
enum Piece {
	TUNNEL,   ## North: the portal's face, and the mountain over the road beyond it.
	TUNNEL_DARK,  ## North: the dark inside the portal's opening, over whatever drives into it.
	BRIDGE,   ## South: the deck runs out between two parapets.
}

## Region names on the `street_kit` atlas group — `_enter_tree()`/`_exit_tree()` acquire and
## release it alongside `ground`, below.
const TUNNEL := &"props/tunnel_mouth"
const BRIDGE := &"props/bridge_deck"
## The same tile the border paints north of the city, so the roof this piece puts over the tunnel
## is pixel for pixel the mountainside around it. On the `ground` atlas group rather than
## `street_kit`, because the ground compositor already holds every tile picture there — nothing
## else acquires `ground` yet (the compositor's own move is a later pull request), so this class
## acquires it itself, the same way it acquires `street_kit`.
const MOUNTAIN := &"tiles/mountain"

## How many tiles of road run under the portal before the dark has swallowed them: the height of
## the opening in `tunnel_mouth.svg`, in tiles. **The art and this number describe the same
## hole**, so one moves with the other. `City._border_source` carries the carriageway exactly
## this far out of the map and paints mountain beyond it — the road ends where the opening does,
## and above the portal there is only rock.
const TUNNEL_DEPTH_TILES := 2

## How far the bridge deck runs south of the map, in px: a view that asks for the water beyond
## the border still sees the deck carrying on between its parapets, and a car on the spine
## stays on it (`CarStrategy.BRIDGE_RUN`) for as long as any view could show it.
const BRIDGE_DECK_PX := 1280.0

## The height of one step of the darkening ramp, in px. A quarter of a tile, so the road goes
## into the dark as a gradient rather than in two jumps, and a car's own length spans several
## steps — it is visibly darker at the front than at the back while it is going in.
const RAMP_STEP_PX := 8.0

@export var piece := Piece.TUNNEL
## The street that leaves the city here, the main road's: how wide the dark and the rock over it are.
var _street: StreetSection
## How deep the border band it stands in is, in tiles (`CityMap.outside_depth()`): how far the rock over the dark runs.
var _depth: int
## The baked atlas pages this exit draws from (`AtlasLibrary`), handed by the city before it is
## added; an exit nobody handed one (a suite's) makes its own when it first enters the tree.
var _atlas: AtlasLibrary = null

## Dresses the piece before it is added: drawn from `library` as `as_piece`, over a street of
## `street`'s width, in a border `depth` tiles deep.
func dress(library: AtlasLibrary, as_piece: Piece, street: StreetSection, depth: int) -> void:
	_atlas = library
	_street = street
	_depth = depth
	piece = as_piece

## `AtlasLibrary` reference-counts, so acquiring both groups on every piece of every exit is one
## page load each, regardless of how many `CityEdge` instances the city spawns.
func _enter_tree() -> void:
	if _atlas == null:
		_atlas = AtlasLibrary.new()
	_atlas.acquire(&"street_kit")
	_atlas.acquire(&"ground")

func _exit_tree() -> void:
	_atlas.release(&"street_kit")
	_atlas.release(&"ground")

## Whether this piece belongs in a layer over the entities.
func overhangs() -> bool:
	return piece == Piece.TUNNEL_DARK

## Whether this piece belongs in the y-sorted entity layer rather than under it.
func occludes() -> bool:
	return piece == Piece.TUNNEL

func _draw() -> void:
	if not residence().is_resident():
		return
	match piece:
		Piece.TUNNEL:
			_blit(TUNNEL, Vector2(-0.5, -1.0))
			_roof_the_tunnel()
		Piece.TUNNEL_DARK:
			_swallow_the_road()
		Piece.BRIDGE:
			_lay_the_deck()

## The deck, laid end to end for `BRIDGE_DECK_PX`: one picture is a block long, and a view past the
## border shows the road carrying on over the water, so the deck never stops short of the frame.
func _lay_the_deck() -> void:
	var texture := _atlas.region(BRIDGE)
	var extent := texture.get_size()
	var rows := int(ceil(BRIDGE_DECK_PX / extent.y))
	for row in rows:
		draw_texture_rect(texture, Rect2(Vector2(-extent.x * 0.5, extent.y * row), extent), false)

## The deck's own stretch for the residency test, in place of the 512px square every other
## structure uses: without it the deck would unload while its far end is still in view.
##
## Overrides ScenerySprite._scenery_bounds.
func _scenery_bounds() -> Rect2:
	if piece != Piece.BRIDGE:
		return super._scenery_bounds()
	return Rect2(global_position + Vector2(-128.0, -256.0), Vector2(256.0, BRIDGE_DECK_PX + 256.0))

## The carriageway darkening a step at a time as it runs into the portal's opening.
##
## `City._paint_outside_the_map` carries the spine's road `TUNNEL_DEPTH_TILES` out through the
## border rather than burying it in rock, and this is what turns that stretch into a tunnel rather
## than a road with a picture at the end. One rect per `RAMP_STEP_PX` inside the opening, alpha
## climbing linearly to opaque at the ceiling, so the road does not stop being a road at any
## particular pixel — it just stops being visible. **The whole fade happens inside the mouth**: the
## first step is just past the last kerb and the last is fully dark, so nothing of the road shows
## above the portal, and a car going in is gone by the time it reaches the top of the opening.
##
## Only as wide as the carriageway, because that is all the road there is: the pavements stop at
## the city, and the opening's own side walls are part of the portal art.
##
## Drawn here rather than as pre-darkened tiles in the tileset because the ramp is a property of
## the *portal* — the art's opening and `TUNNEL_DEPTH_TILES` describe the same hole, and the
## tileset knows nothing of it — and drawn by its own piece in the layer over the traffic, so a
## car's nose darkens before its tail does.
func _swallow_the_road() -> void:
	var depth := TUNNEL_DEPTH_TILES * float(Tuning.TILE_SIZE)
	var width := _street.road_px()
	var steps := int(depth / RAMP_STEP_PX)
	for step in steps:
		var alpha := float(step + 1) / float(steps)
		draw_rect(Rect2(-width * 0.5, -RAMP_STEP_PX * float(step + 1), width, RAMP_STEP_PX),
				Color(0.05, 0.04, 0.04, alpha))

## The mountain over the tunnel, between the top of the portal and the far edge of the border band.
##
## The ground already paints mountain there — `City._border_source` stops the road at the
## opening — but the ground is *under* the traffic, and a car coming out of the tunnel is put
## inside the dark and under this roof (`CarStrategy.entry_room()`), further than the portal
## is tall. This is the lid: the same tile the border uses, blitted on the tile grid so it is
## indistinguishable from the ground around it, in the y-sorted layer where a car that far past
## the edge sorts behind it. Without it the car is dark inside the mouth and then bright on top
## of the mountain.
##
## The whole corridor's width rather than the carriageway's, so a sprite hanging over its lane is
## covered too; the pavement columns are mountain underneath anyway, so the extra paint changes
## nothing a player can see.
func _roof_the_tunnel() -> void:
	var tile := float(Tuning.TILE_SIZE)
	var columns := _street.width()
	var portal_rows := AtlasTable.baked().native_size(TUNNEL).y / Tuning.TILE_SIZE
	var left := -columns * tile * 0.5
	var mountain := _atlas.region(MOUNTAIN)
	for row in range(portal_rows, _depth):
		for column in columns:
			draw_texture_rect(mountain,
					Rect2(left + column * tile, -tile * float(row + 1), tile, tile), false)

## Draws a texture at the node's own origin, with `anchor` saying which of its corners that origin
## is — `(-0.5, -1)` is bottom-centre, `(0, -0.5)` is the middle of its west edge, and so on.
## Written out rather than reusing `Sprites.draw_standing`, which only knows the feet-anchored
## case: an exit that leaves eastward is anchored on its side, not on its base.
func _blit(name: StringName, anchor: Vector2) -> void:
	var texture := _atlas.region(name)
	var extent := texture.get_size()
	draw_texture_rect(texture, Rect2(extent * anchor, extent), false)
