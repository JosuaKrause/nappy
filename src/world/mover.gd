class_name Mover
extends RefCounted
## Who is asking whether a piece of ground can be walked or driven: which layers of a map's
## blocked record stop it (`BlockedLayer`), and how wide it is. The one argument
## `CityMap.passable()`, `CityMap.clear_line()` and every `Navigator` call take, so "can this
## mover stand here" has one answer per mover rather than one per caller.
##
## **The layers are the solids of the world, in the order they are laid down.** The ground itself
## (a building, the void round an authored stretch, off the map), a precinct's posts, today's
## closures (the fenced park's ground included), the tiles a soft seal shuts to walkers, and the
## tiles under a stationary solid body, with the lanes of the road it shuts beside them, since a lane is
## as wide as its street makes it and a tile is not, and the ground a walker of the crowd keeps off for it: its tiles
## and the lanes of a sidewalk it leaves too narrow a strip on. A mover names the ones that stop it: a figure on foot is
## stopped by the first five, a car by all but the soft seals, which take only the pavement, a walker of the crowd by
## the closures, the soft seals and its own ground, and a plan of the city as built by the first two alone.
##
## A mover is a value: the shared ones (`lattice()`, `on_foot()`, ...) are built once and never
## changed, so a caller that wants a different radius asks for its own.

## The ground's own tile type: a building, the void round an authored stretch, off the map.
const GROUND := 1
## A precinct's posts (`CityMap.post_tiles()`).
const POSTS := 2
## Today's closures and the fenced park's ground (`CityMap.closed_tile_set()`).
const CLOSED := 4
## The pavement tiles a soft seal shuts to walkers (`CityMap.soft_sealed_tiles()`).
const SOFT_SEALS := 8
## The tiles under a stationary solid body (`CityMap.obstructed_tiles`).
const BODIES := 16
## Street ground only — pavement, carriageway or crossing (`CityMap.is_street()`): what a car keeps
## to when it has to find its own way.
const STREETS := 32
## The lane tiles a stationary solid body shuts to the cars of the streets running up the screen
## (`ShutLanes.up()`): asked by a car of its own lane's tile, and of no other ground.
const LANES_UP := 64
## The same of the streets running across the screen (`ShutLanes.across()`).
const LANES_ACROSS := 128
## **The ground a walker of the crowd keeps off for the bodies standing today**: the tiles under them, as `BODIES`, and
## the sidewalk lane tiles beside them whose line lies in a strip a body leaves free that she cannot pass
## (`ShutLanes.walkers()`). Asked by a walker of the crowd in place of `BODIES`, so its question costs the one lookup
## that one did, and by nobody who walks by a body of their own, whom the strip stops or lets through as it stops her.
## A layer of the day like those of `TODAY`: a walker standing in it may walk off it (`LEFT_FROM_INSIDE`).
const WALKER_GROUND := 256
## The tiles under those of the bodies that stay where they are when a figure is put down on them: all of `BODIES` but a
## large garbage heap, which goes from under whoever comes to stand there (`CityDressing.make_way_for()`). Asked in place of
## `BODIES` by whoever chooses such a figure's place (`put_down()`), and by nobody who walks.
const BODIES_THAT_STAY := 512
## The layers a day puts down, as against the ground, the posts and the streets, which are the city
## as built. A mover standing on one may walk off it, and a line from inside one may see out of it
## (`CityMap.clear_line()`), since a figure placed on a solid has to be able to leave it.
const TODAY := CLOSED | SOFT_SEALS | BODIES
## Every layer the day's blocked record holds: the ones above, the cars' lanes and the walkers' ground, which stop no figure
## on foot. An event car is asked for tile by tile (`vehicle()`), and the lane it drives apart (`WayOn`).
const ON_RECORD := TODAY | LANES_UP | LANES_ACROSS | WALKER_GROUND | BODIES_THAT_STAY
## The layers of the day a mover standing in may walk off and a line from inside may see out of
## (`WorldMap.step_is_clear()`, `Navigator.step()`): `TODAY` and the crowd walkers' ground, which a pushed walker of the
## crowd keeps off (`Crowd._bump()`), and the bodies as `put_down()` asks about them.
const LEFT_FROM_INSIDE := TODAY | WALKER_GROUND | BODIES_THAT_STAY

## The layers that stop this mover, `GROUND | POSTS | ...`.
var _blocked_by := GROUND | POSTS
## How far its body reaches round the point it stands on, in px: a step is refused when this much
## past where it would land is solid (`Navigator.step()`).
var _radius := 0.0

func _init(layers := GROUND | POSTS, body_radius := 0.0) -> void:
	_blocked_by = layers
	_radius = body_radius

## Every layer this mover is stopped by, as the bits of the layer constants above.
func layers_blocked() -> int:
	return _blocked_by

## The reach of the mover's body round its feet; zero for a point.
func body_reach() -> float:
	return _radius

## Whether `layer` (one of the constants above) stops this mover.
func is_blocked_by(layer: int) -> bool:
	return _blocked_by & layer != 0

## The mover of no body stopped by `layers`, shared: one is built per set of layers and handed to
## every caller that asks, so a question asked every frame by hundreds of walkers builds nothing.
static func of(layers: int) -> Mover:
	if not _shared.has(layers):
		_shared[layers] = Mover.new(layers)
	return _shared[layers]

## **The city as it is built**: the ground and the posts, nothing a day puts down. What every plan
## that guarantees the city stays walkable floods over (`CityMap.walk_field_from()`,
## `ReachabilityGrid`), and what `CityMap.is_walkable()` answers.
static func lattice() -> Mover:
	return of(GROUND | POSTS)

## The ground alone, posts left open: the lattice the route tree grows on (`RouteTree`), where a
## route crossing a mouth's row of posts is a detour by the pavement inside the same junction box.
static func ground() -> Mover:
	return of(GROUND)

## **A figure on foot**: stopped by everything that stops her — the ground, the posts, today's
## closures, the soft seals and every stationary body. What every event figure walks as, and what
## the red arrow's sweep and a placement that has to be reachable today ask.
static func on_foot(body_radius := 0.0) -> Mover:
	if is_zero_approx(body_radius):
		return of(GROUND | POSTS | TODAY)
	return Mover.new(GROUND | POSTS | TODAY, body_radius)

## **A figure on foot whose place is being chosen**: stopped by what stops `on_foot()`, less the garbage, which gives way to
## it once it stands (`BODIES_THAT_STAY`). So no heap refuses it a place, and none hides one end of a line asked with this
## from the other. A way walked to a place still goes round the heaps (`on_foot()`), so whoever chooses a place by a way may
## choose another than with none about.
static func put_down() -> Mover:
	return of(GROUND | POSTS | CLOSED | SOFT_SEALS | BODIES_THAT_STAY)

## **A car that drives**: stopped by the ground, the posts, today's closures and every stationary
## body, and kept to street ground. A soft seal takes only the pavements, so its carriageway stays
## open to a car (`CityMap.soft_sealed_tiles()`).
static func vehicle(body_radius := 0.0) -> Mover:
	return Mover.new(GROUND | POSTS | CLOSED | BODIES | STREETS, body_radius)

## **The lanes the bodies shut to a crowd car** driving along a street that runs up the screen where
## `vertical`, or across it: what stops it of what stands in the street, asked of its lane's own tile.
static func in_a_lane(vertical: bool, layers := 0) -> Mover:
	return of(layers | (LANES_UP if vertical else LANES_ACROSS))

static var _shared := {}
