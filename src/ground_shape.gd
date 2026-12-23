class_name GroundShape
extends RefCounted
## One ground-plane shape for an object, independent of its picture — the datum the shadow and
## the collision body are both derived from. See docs/TODO.md, M61, "one shape per object", and
## docs/EVENTS.md, "Solid things are solid".
##
## A shape is a **spine** plus a **radius**: the spine is either a point or a segment of
## half-length along local +X, and the radius is the rounding around it. That gives a disc
## (point spine) and a capsule (segment spine). **A third kind, a rectangle, exists only because
## a building's footprint is one** — its half extents, an axis-aligned box in the object's own
## frame — and nothing else in the game uses it: every other obstructing thing reduces to a
## point or a band, which is why `band()` below still hands out only those two. There is still
## no polygon.
##
## **The excitement field is the Minkowski sum of this datum and a kernel** — `field_distance()`
## and `field_outline()` below, read by an event's field (`EventInstance.field_at()`), a crowd
## body's (`CrowdExcitement`) and the debug view's fields layer. A disc kernel for a stationary
## body (`distance_to_spine()`, the ordinary case) and an ellipse for a moving one
## (`eccentric_distance()`, eccentricity from speed) are the only two kernels built: nobody
## computes the general capsule-and-ellipse sum, because every emitting segment row in the
## catalogue is stationary but one, and that one — the patrol car — is priced as the point at its
## centre while it moves, its body lying inside its own field's core. See
## docs/EVENTS.md, "The emission model".

## Which of the three kinds this shape is. A point and a segment could still be told apart by
## its half-length being positive, the way this file did before the rectangle existed, but a
## rectangle needs its own tag — nothing about its half extents alone says "this is the one in
## use" the way a positive half-length does for a segment.
enum Kind { POINT, SEGMENT, RECT }

var _kind := Kind.POINT
## The spine's half-length along local +X. Zero for a point or a rectangle.
var _half_length := 0.0
## The rounding around the spine — the shape's half-thickness perpendicular to it. Zero for a
## rectangle, whose own half-thickness is the smaller of its half extents.
var _radius := 0.0
## Half-width and half-depth of a rectangle, in the object's own frame, local X by local Y. Zero
## for a point or a segment.
var _half_extents := Vector2.ZERO

## Whether this is a rectangle (a building's lot), which lies its own frame rather than a spine.
func is_rect() -> bool:
	return _kind == Kind.RECT

## Whether this is a segment: a spine with a rounding around it (a band, a fence, a car).
func is_segment() -> bool:
	return _kind == Kind.SEGMENT

## The spine's half-length (zero for a point or a rectangle).
func spine_half_length() -> float:
	return _half_length

## The rounding around the spine, the half-thickness across it (zero for a rectangle).
func rounding_radius() -> float:
	return _radius

## A rectangle's half-width and half-depth in its own frame (zero for a point or a segment).
func rect_half_extents() -> Vector2:
	return _half_extents

func _init(half_length_in: float, radius_in: float) -> void:
	_half_length = half_length_in
	_radius = radius_in

## A point shape: the disc every stationary point object in the game already draws and collides
## as.
static func point(radius_in: float) -> GroundShape:
	var shape := GroundShape.new(0.0, radius_in)
	shape._kind = Kind.POINT
	return shape

## A segment shape: a spine of `half_length_in` along local +X, rounded by `radius_in` — the
## capsule a spread-drawn row or a wide vehicle reduces to.
static func segment(half_length_in: float, radius_in: float) -> GroundShape:
	var shape := GroundShape.new(half_length_in, radius_in)
	shape._kind = Kind.SEGMENT
	return shape

## A rectangle shape: `half_extents_in` in the object's own frame — a building's footprint, halved.
## The only caller today is `Building`; nothing else in the game has a footprint that is not
## already a point or a band.
static func rect(half_extents_in: Vector2) -> GroundShape:
	var shape := GroundShape.new(0.0, 0.0)
	shape._kind = Kind.RECT
	shape._half_extents = half_extents_in
	return shape

## The fixed rounding a spread-drawn or stationary-vehicle row's segment carries, whatever its own
## reach — see `band()`. **Both halves of why 24, together**: a 48px-thick band on the middle of a
## pavement of 72px or 80px leaves 12px or 16px a side, under the 28px she is wide (`Tuning.PLAYER_BODY_RADIUS`), so every pavement
## a band blocks today stays blocked; and a capsule of a given reach lies entirely inside the disc
## of the same reach it replaces (a capsule's every point is within `reach()` of its own centre,
## same as a circle's), so every reachability guarantee stated over `obstructs_within()` as a disc
## radius holds for the capsule by inclusion.
const BAND_RADIUS := 24.0

## The same shape `factor` times as large every way: what a body read off a picture of one size stands on where
## the picture is drawn at another (`BodyPiece.on_a_road_of()`).
func scaled(factor: float) -> GroundShape:
	match _kind:
		Kind.SEGMENT:
			return GroundShape.segment(_half_length * factor, _radius * factor)
		Kind.RECT:
			return GroundShape.rect(_half_extents * factor)
	return GroundShape.point(_radius * factor)

## The shape a row whose silhouette's total reach along its own long axis is `reach` reduces to:
## a segment of `BAND_RADIUS` rounding once there is enough of it to have a spine at all, and
## otherwise simply a point of `reach` — "nothing changes" for a row too narrow to be a band in
## the first place. See `BAND_RADIUS` for why 24 is the fixed rounding rather than a per-row
## number.
static func band(reach: float) -> GroundShape:
	if reach > BAND_RADIUS:
		return GroundShape.segment(reach - BAND_RADIUS, BAND_RADIUS)
	return GroundShape.point(reach)

## The furthest any point of the shape lies from its own origin — the worst axis a planner has to
## clear, and the number every disc-shaped guarantee in the game (`obstructs_within()`, a lethal
## radius, a park's obstruction allowance) is stated over. A rectangle's is its half-diagonal, the
## corner rather than an edge.
func reach() -> float:
	if _kind == Kind.RECT:
		return _half_extents.length()
	return _half_length + _radius

## Every tile of the lattice this shape's own body stands on when it is placed at `at` in world
## space, lying along `axis` — turned into the tiles `CityMap.obstructed_tiles` records so the
## crowd can ask about a body it cannot see.
##
## **A tile is in when the body covers the middle of it, and the middle is the whole of the rule.**
## A walker goes down a lane a tile wide, `CrowdLanes.SIDEWALK_LANE_SPREAD` (8px) either side of its
## middle, so a tile whose centre the body leaves clear still has a line down it to walk,
## and a tile whose centre it covers has none — which is exactly the question a walker asks of
## this record. A car's lane may be wider than a tile and is asked by its own line, the same rule read
## for a lane (`ShutLanes`). Counting every tile a body merely *touches* reads a 22px body
## whose middle is 18px from the kerb, and which reaches four pixels over it, as a whole lane of
## carriageway taken, and turns every car on the street for something standing on the pavement.
##
## **The tile the body's own centre stands on is always in**, whatever its rounding reaches: a
## body is on the ground underneath it. It is what stops a small body dropped near a tile corner —
## a 14px disc is 22px from the nearest tile centre there — from standing on no ground at all.
##
## **Exact for any `axis`**, cardinal or not: the tile centre is rotated into the shape's own frame
## and measured against the spine, the same `distance_to_spine()` the field is priced over, rather
## than against the spine's axis-aligned bounding box. **The tiles are those of `grid`**,
## the grid of the map the body stands on (`WorldMap.grid()`): a street's tiles need not be 32 px.
func tiles_under(grid: TileGrid, at: Vector2, axis: Vector2 = Vector2.RIGHT) -> Array[Vector2i]:
	var along := axis.normalized()
	var core := _spine_half_extents(along)
	var covered: Array[Vector2i] = []
	covered.append(grid.tile_at(at))
	var reach := core + Vector2(_radius, _radius)
	var low := grid.tile_at(at - reach)
	var high := grid.tile_at(at + reach)
	for y in range(low.y, high.y + 1):
		for x in range(low.x, high.x + 1):
			var here := Vector2i(x, y)
			if here == covered[0]:
				continue
			if covers(grid.middle_of(here), at, along):
				covered.append(here)
	return covered

## Whether this shape's own body covers `point` when it is placed at `at`, lying along `axis`: exact for any
## `axis`, as `tiles_under()` asks it of the middle of every tile.
func covers(point: Vector2, at: Vector2, axis: Vector2 = Vector2.RIGHT) -> bool:
	return distance_to_spine((point - at).rotated(-axis.angle())) <= _radius

## **The point of this shape's own body nearest `point`**, when it is placed at `at`, lying along `axis`: `point`
## itself where the body covers it. Asked of a point or a segment, as `reaches_over()` is.
func nearest_to(point: Vector2, at: Vector2, axis: Vector2 = Vector2.RIGHT) -> Vector2:
	if _kind == Kind.RECT:
		var half := _spine_half_extents(axis.normalized())
		return point.clamp(at - half, at + half)
	var along := axis.normalized()
	var on_spine := at + along * clampf((point - at).dot(along), -_half_length, _half_length)
	return on_spine + (point - on_spine).limit_length(_radius)

## **Whether this shape's own body reaches over `ground`**, a world rect, when it is placed at `at`, lying
## along `axis`: exact for any `axis`, and false where the two only touch. A rectangle is asked
## lying along the screen's own axes, as a parked vehicle does.
func reaches_over(ground: Rect2, at: Vector2, axis: Vector2 = Vector2.RIGHT) -> bool:
	if _kind == Kind.RECT:
		var half := _spine_half_extents(axis.normalized())
		return Rect2(at - half, half * 2.0).intersects(ground)
	var from := at - axis.normalized() * _half_length
	var to := at + axis.normalized() * _half_length
	if ground.has_point(from):
		return true
	var corners: Array[Vector2] = [ground.position, Vector2(ground.end.x, ground.position.y), ground.end,
			Vector2(ground.position.x, ground.end.y)]
	for i in 4:
		var between := Geometry2D.get_closest_points_between_segments(from, to, corners[i], corners[(i + 1) % 4])
		if between[0].distance_to(between[1]) < _radius:
			return true
	return false

## The half-extents, in world axes, of the box the rounding is applied around: the origin for a
## point, the spine for a segment, the whole rectangle for a rect (which carries its rounding in
## the box itself and has a rounding radius of zero).
func _spine_half_extents(along: Vector2) -> Vector2:
	match _kind:
		Kind.RECT:
			var across_axis := Vector2(-along.y, along.x)
			return Vector2(
					absf(along.x) * _half_extents.x + absf(across_axis.x) * _half_extents.y,
					absf(along.y) * _half_extents.x + absf(across_axis.y) * _half_extents.y)
		Kind.SEGMENT:
			return Vector2(absf(along.x), absf(along.y)) * _half_length
		_:
			return Vector2.ZERO

## Distance from a local point to the spine: zero on the spine itself, the perpendicular distance
## beside a segment's middle, and the Euclidean distance to the nearer end once `local` is past
## it. Zero for a point shape, whose spine is the origin. Zero anywhere inside a rectangle, and the
## ordinary point-to-box distance outside it. What `field_distance()` below prices a stationary
## emitter's field over — a point body's field is exactly the circle this always gave, and a
## segment's is the capsule it always gave, the field's core and outer radii meaning distance from
## the spine rather than from the centre.
func distance_to_spine(local: Vector2) -> float:
	match _kind:
		Kind.RECT:
			var dx := maxf(absf(local.x) - _half_extents.x, 0.0)
			var dy := maxf(absf(local.y) - _half_extents.y, 0.0)
			return Vector2(dx, dy).length()
		Kind.SEGMENT:
			var clamped_x := clampf(local.x, -_half_length, _half_length)
			return local.distance_to(Vector2(clamped_x, 0.0))
		_:
			return local.length()

# ---------------------------------------------------------------------- the field ---
# The excitement field is `body ⊕ kernel` — this shape (the body) offset outward by a disc
# standing still or an ellipse moving, eccentricity from speed. See docs/EVENTS.md, "The emission
# model", and docs/MECHANICS.md, "Excitement falloff".

## The distance `Field.falloff()` prices this shape's field at, from `at` (its own centre, in
## world space) to `point`, given the emitter's current `velocity` — zero for a stationary body, in
## which case this is `distance_to_spine()` in the shape's own frame (rotated by `axis`, the same
## one the shadow and the collision body use): a point body's field is the circle it always was,
## and a segment's is a capsule about the spine. Nonzero, and the body is set aside — **moving
## objects are points** (see the class doc) — and this is `eccentric_distance()` instead, the
## emitter itself at one focus of an ellipse rather than at its centre.
func field_distance(at: Vector2, axis: Vector2, velocity: Vector2, point: Vector2) -> float:
	if velocity.is_zero_approx():
		return distance_to_spine((point - at).rotated(-axis.angle()))
	return eccentric_distance(at, velocity, point)

## The effective distance under a moving emitter's own field: a conic with its **focus at `from`**
## — *"the entity itself lives in one of the focus points"* — rather than its centre, so the field
## reaches further ahead of the emitter than behind it. `e` is `Field.eccentricity()` of
## `velocity`'s own speed; `θ` is the angle between `velocity` and the vector to `point`.
##
## **The resting disc's own width is what the ellipse keeps** — *"the stretching should retain
## the area so an unstretched car field should be the same width with shorter height", "if anything
## the moving size should be bigger than the rest size"* — so the boundary at level `R` is
## `r(θ) = R / (1 − e·cosθ)`: exactly `R` abeam (`θ = π/2`) whatever the speed, `R · Tuning.
## Field.scale(e)` (`R/(1−e)`) dead ahead, `R/(1+e)` behind. Inverting that for the level a given
## `r` sits on: `d_eff = r · (1 − e·cosθ)`, with no `Field.scale()` term of its own — the growth
## `Field.scale()` gives the boundary is exactly what cancels out of its own inverse, which is why
## only `_eccentric_field_outline()` below calls it directly. Zero `velocity` (or a `point` sitting
## on `from`) falls back to the plain Euclidean distance a disc always used.
static func eccentric_distance(from: Vector2, velocity: Vector2, point: Vector2) -> float:
	if velocity.is_zero_approx():
		return from.distance_to(point)
	var to_point := point - from
	var r := to_point.length()
	if is_zero_approx(r):
		return 0.0
	var e := Field.eccentricity(velocity.length())
	var cos_theta := velocity.normalized().dot(to_point) / r
	return r * (1.0 - e * cos_theta)

## The level set `field_distance()` reaches `level` at — the actual boundary `Field.falloff()`
## draws for this shape, read by the debug view's fields layer (`DebugLayers`, see
## docs/TELEMETRY.md, "The debug view") so a screenshot cannot disagree with the arithmetic. Same
## split as `field_distance()`: stationary is this shape's own boundary (a circle for a point, a
## stadium for a segment, both at radius `level`); moving sets the shape aside and traces the polar
## ellipse `eccentric_distance()` inverts, focus at `at`, abeam reach `level` and forward reach
## `level · Field.scale(e)` along `velocity`.
func field_outline(at: Vector2, axis: Vector2, velocity: Vector2, level: float,
		samples: int = _ELLIPSE_SAMPLES) -> PackedVector2Array:
	if not velocity.is_zero_approx():
		return _eccentric_field_outline(at, velocity, level, samples)
	if _kind == Kind.SEGMENT:
		return _stadium_field_outline(at, axis, level, samples)
	return _circle_field_outline(at, level, samples)

## The field boundary for a point or a moving emitter at `at`, without a body of its own to be
## offset by — the shape `DebugLayers` reads for a crowd agent (always a point in field terms) and
## for one bird of a flock (its own position, its own velocity), neither of which owns a
## `GroundShape` worth asking.
static func field_outline_at(at: Vector2, velocity: Vector2, level: float,
		samples: int = _ELLIPSE_SAMPLES) -> PackedVector2Array:
	return GroundShape.point(0.0).field_outline(at, Vector2.RIGHT, velocity, level, samples)

func _circle_field_outline(centre: Vector2, level: float, samples: int) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in samples:
		var angle := TAU * float(i) / float(samples)
		points.append(centre + Vector2(cos(angle), sin(angle)) * level)
	return points

## A stadium at radius `level` about this shape's own spine — the same two-cap-and-two-sides
## construction `DebugLayers._capsule_outline` draws for a body, at the field's `level` instead of
## the body's own rounding radius.
func _stadium_field_outline(at: Vector2, axis: Vector2, level: float, samples: int
		) -> PackedVector2Array:
	var along := axis.normalized()
	var base := along.angle()
	var lead := at + along * _half_length
	var trail := at - along * _half_length
	var half_samples := maxi(2, samples / 2)
	var points := PackedVector2Array()
	for i in half_samples + 1:
		var a := base - PI * 0.5 + PI * float(i) / float(half_samples)
		points.append(lead + Vector2(cos(a), sin(a)) * level)
	for i in half_samples + 1:
		var a := base + PI * 0.5 + PI * float(i) / float(half_samples)
		points.append(trail + Vector2(cos(a), sin(a)) * level)
	return points

## The polar ellipse `eccentric_distance()` inverts: `r(θ) = level / (1 − e·cosθ)`, sampled at
## `samples` angles `θ` around `velocity`'s own heading, so the drawn boundary is the exact level
## set the falloff prices rather than a circle standing in for it. `level · Field.scale(e)`
## is the conic's own scale `L(e) = R/(1−e)` — see that function's docstring — so the boundary holds
## `level` exactly abeam at every speed and reaches `level · Field.scale(e)` dead ahead.
func _eccentric_field_outline(at: Vector2, velocity: Vector2, level: float, samples: int
		) -> PackedVector2Array:
	var e := Field.eccentricity(velocity.length())
	var l := level * Field.scale(e)
	var heading_angle := velocity.angle()
	var points := PackedVector2Array()
	for i in samples:
		var theta := TAU * float(i) / float(samples)
		var r := l * (1.0 - e) / (1.0 - e * cos(theta))
		var world_angle := heading_angle + theta
		points.append(at + Vector2(cos(world_angle), sin(world_angle)) * r)
	return points

## This shape's own collision resource: a `CircleShape2D` for a point, a `CapsuleShape2D`
## (the rounding radius, `height = 2 * reach()`) for a segment, a `RectangleShape2D` (`size` twice
## the half extents) for a rectangle.
##
## **Godot's capsule stands along local Y.** A caller that wants this shape's segment lying along
## its own local X — the axis every other method here treats as "along the spine" — has to rotate
## the `CollisionShape2D` it hangs this off by `+90°`, or more generally by the spine's own axis
## angle minus 90° when that axis is not X itself. A rectangle's own X/Y are already the frame it
## was built in, so nothing analogous applies to it — `Building` never rotates its own body.
func collision_shape() -> Shape2D:
	match _kind:
		Kind.POINT:
			var circle := CircleShape2D.new()
			circle.radius = _radius
			return circle
		Kind.RECT:
			var rectangle := RectangleShape2D.new()
			rectangle.size = _half_extents * 2.0
			return rectangle
		_:
			var capsule := CapsuleShape2D.new()
			capsule.radius = _radius
			capsule.height = 2.0 * reach()
			return capsule

## The ground-plane squash every point contact shadow in the game already draws with: the oblique
## view's own foreshortening of a shadow lying flat on the ground, not a per-object choice —
## a point's ellipse is `radius` wide and `radius * SHADOW_SQUASH` tall.
const SHADOW_SQUASH := 0.4

const _ELLIPSE_SAMPLES := 28

## The polygon this shape's shadow is, at `at`: what an object fills inside its own drawing
## (`--polygon-shadows`, and a capsule or a rectangle, which no picture on the shadow page is) and
## what the debug view's shadow layer (`DebugLayers`) traces, one geometry for both so the two
## cannot drift apart. A shadow narrower than a pixel has none to fill (`casts_a_shadow()`).
##
## For a point this is exactly the contact-shadow ellipse every point object in the game already
## casts, so every point shadow is visually unchanged by this shape existing. For a segment, the
## spine is rotated by `axis` **on the ground plane, unsquashed** — the ground itself is drawn
## 1:1, tiles are square, so there is no foreshortening to apply to a direction lying flat on it —
## an ellipse is placed at each end, and the convex hull of the two ellipses' outlines is the
## result: a north-south band therefore gets a tall thin shadow spanning its whole length, rather
## than the single oval every shape stood on before this. For a rectangle, the four corners are
## rotated by `axis` the same way the segment's spine is, and **then** squashed on Y by
## `SHADOW_SQUASH` — the point case's own foreshortening, applied after the rotation rather than to
## the rectangle's own local frame, so a rectangle turned to face `axis` still reads as lying flat
## in the same oblique view every other shadow does.
func shadow_outline(at: Vector2, axis: Vector2 = Vector2.RIGHT) -> PackedVector2Array:
	match _kind:
		Kind.POINT:
			return oval_outline(_point_oval(at))
		Kind.RECT:
			return _rect_points(at, axis)
		_:
			var along := axis.normalized()
			var points := PackedVector2Array()
			points.append_array(_ellipse_points(at + along * _half_length))
			points.append_array(_ellipse_points(at - along * _half_length))
			return Geometry2D.convex_hull(points)

## Whether this shape's shadow covers a pixel at all. A radius that has shrunk toward zero — a
## bird's contact shadow fading as it climbs to `BIRD_SHADOW_CEILING`, anything else that scales a
## shadow away — collapses every sample of the outline onto one point, and the renderer refuses
## the polygon with "Invalid polygon data, triangulation failed" once a frame for as long as it
## lasts. Nothing is lost by skipping it: it would have covered no pixel.
func casts_a_shadow() -> bool:
	return _radius >= MIN_DRAWN_SHADOW_RADIUS

## Half a pixel: below this every sample of the outline rounds onto the same point.
const MIN_DRAWN_SHADOW_RADIUS := 0.5

# ------------------------------------------------------- the shadow of what it stands on ---
# A thing standing on wheels or legs casts its shadow where they meet the ground, never across its
# whole picture (minty-hedgehog 1; azure-koala 10): one oval per pair of wheels or legs, each lying
# across the thing at its axle or its A-frame, rather than the one oval or capsule
# `shadow_outline()` gives everything else.

## How far a point-shaped vehicle's two wheel pairs stand from its centre, and how far each reaches
## to either side, as a share of its radius. A point has no spine to put an axle at either end of,
## and its radius is its reach every way at once, longer than the vehicle is wide: 0.6 puts the
## parked delivery van's two pairs (22px radius) 13px either side of its centre, where its side
## view draws its tyres, and the army truck's (26px) 16px either side, between its front axle and
## its rear pair.
const POINT_WHEEL_SHARE := 0.6

## How far each wheel pair's oval reaches along the vehicle, as a share of the smaller of how far
## the pair stands from the vehicle's centre and how far it reaches to either side: under one, so
## the two ovals never meet and read as two patches of ground under two pairs of tyres rather than
## one slab under the body — the crowd car's reach 6.6px either side of its axle, a little more
## than its tyres' 5px radius.
const WHEEL_OVAL_SHARE := 0.6

## How far behind the nearer wheel pair the other is drawn, as a share of how far behind it the
## ground puts it. The vehicle pictures foreshorten what lies behind: a diagonal view draws its far
## tyre about 0.6 of the ground's distance above its near one (the crowd car's 8px where the ground
## has 15.6px, the parked van's 10px where it has 18.6px), and a far pair laid at its full distance
## stands clear of the body beside the roof. End on, the far pair is under the body either way.
const WHEEL_DEPTH := 0.6

## The ovals a vehicle's shadow is, one per wheel pair (the looks' `shadow_ovals()` hand them to the
## shadow node), for a vehicle centred on `at` and lying along `axis`, whose picture stands `ground_line` below `at` — the drop from its centre to the
## bottom row of its picture: zero for one drawn standing on its own node, the southern reach of its
## body for a car drawn over its body (`CarLook.ground_line()`, `EventLook.body_anchor()`).
##
## A segment's two wheel pairs are its spine's two ends and reach its rounding to either side; a
## point's stand `POINT_WHEEL_SHARE` of its radius from its centre and reach as far to either side.
## **The nearer pair is set down on the picture's ground line and the other behind it, its depth
## foreshortened by `WHEEL_DEPTH`** as the pictures draw it: side on, both pairs stand on the ground
## line under the two tyres the picture draws; end on, the near pair lies along the bottom of the
## picture and the far one behind it, under the body; on a diagonal the far pair lies under the far
## tyre the picture draws.
##
## **Each oval lies flat and level on the screen, as every point shadow does**: as wide as the pair
## looks from where the picture is drawn (its reach to either side times `|across.x|`, plus its own
## reach along the vehicle times `|along.x|`), so a pair seen side on is a tyre's width and one seen
## end on the vehicle's width, and as deep as the point shadow of something the vehicle's width
## (`SHADOW_SQUASH` of its reach to either side) in every view, centred on the pair, so it reaches a
## little below the tyres the way every standing thing's shadow reaches a little below its feet. A
## rectangle has no wheels and gives its ordinary outline.
func paired_shadow_ovals(at: Vector2, axis: Vector2, ground_line: float) -> Array[Rect2]:
	var ovals: Array[Rect2] = []
	if _kind == Kind.RECT:
		return ovals
	var along := axis.normalized() if not axis.is_zero_approx() else Vector2.RIGHT
	var across := Vector2(-along.y, along.x)
	var from_centre := _half_length if _kind == Kind.SEGMENT else _radius * POINT_WHEEL_SHARE
	var to_either_side := _radius if _kind == Kind.SEGMENT else _radius * POINT_WHEEL_SHARE
	var along_the_pair := minf(from_centre, to_either_side) * WHEEL_OVAL_SHARE
	var half := Vector2(absf(across.x) * to_either_side + absf(along.x) * along_the_pair,
			to_either_side * SHADOW_SQUASH)
	var nearer := absf(along.y) * from_centre
	for end: float in [-1.0, 1.0]:
		var axle := along * from_centre * end
		var behind := (axle.y - nearer) * WHEEL_DEPTH
		ovals.append(_oval(at + Vector2(axle.x, behind + ground_line), half))
	return ovals

## The same ovals as polygons, what the debug view traces and what a drawing that is not on the
## shadow page fills; a rectangle has no wheels and gives its ordinary outline.
func paired_shadow_outlines(at: Vector2, axis: Vector2, ground_line: float
		) -> Array[PackedVector2Array]:
	var outlines: Array[PackedVector2Array] = []
	if _kind == Kind.RECT:
		outlines.append(shadow_outline(at, axis))
		return outlines
	for oval in paired_shadow_ovals(at, axis, ground_line):
		outlines.append(oval_outline(oval))
	return outlines

func _ellipse_points(centre: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in _ELLIPSE_SAMPLES:
		var angle := TAU * float(i) / float(_ELLIPSE_SAMPLES)
		points.append(centre + Vector2(cos(angle), sin(angle)) * _radius)
	return points

## The level oval a point's shadow is, centred on `centre`: the circle squashed on Y by
## `SHADOW_SQUASH`, the oblique view's own foreshortening of a shadow lying flat on the ground.
func _point_oval(centre: Vector2) -> Rect2:
	return _oval(centre, Vector2(_radius, _radius * SHADOW_SQUASH))

## The level oval of half extents `half` round `centre`, as the rectangle that holds it.
static func _oval(centre: Vector2, half: Vector2) -> Rect2:
	return Rect2(centre - half, half * 2.0)

## The polygon of a level oval (`_oval()`'s rectangle): the ellipse sampled at `_ELLIPSE_SAMPLES`
## points, what an object fills when it draws its own shadow and the debug view traces.
static func oval_outline(oval: Rect2) -> PackedVector2Array:
	var centre := oval.get_center()
	var half := oval.size * 0.5
	var points := PackedVector2Array()
	for i in _ELLIPSE_SAMPLES:
		var angle := TAU * float(i) / float(_ELLIPSE_SAMPLES)
		points.append(centre + Vector2(cos(angle) * half.x, sin(angle) * half.y))
	return points

# ------------------------------------------------------------- the shadow's picture ---

## The atlas group the shadow picture is baked into (`assets/atlases/membership.json`'s
## `shadows`), a page of its own: every shadow drawn from it shares one texture, so the shadows
## the shadow draw layer holds (`DrawLayer.Layer.SHADOWS`) are batched together rather than each
## being a draw call between the sprites around it, as a filled polygon is.
const SHADOW_GROUP := &"shadows"

## The region the one shadow picture is baked under. **Every shadow that is a level oval is the same
## picture**: a point's ellipse and a wheel pair's are circles squashed and stretched to their own
## width and depth, so one circle serves all of them, drawn into each oval's rectangle.
const SHADOW_OVAL_PICTURE := &"shadows/oval"

## The radius the circle is baked at. Larger than any oval the game casts reaches (the army truck's
## wheel pair, 16px), so a shadow is drawn smaller than its picture, never larger, which under the
## project's nearest-neighbour filter keeps the hard edge the polygon had instead of enlarging the
## picture's pixels.
const SHADOW_PICTURE_RADIUS := 48

## How many samples a side each pixel of the baked picture is covered by: 16 samples a pixel, so the
## edge's coverage steps are finer than the alpha `Palette.SHADOW` draws them at.
const _PICTURE_SUPERSAMPLES := 4

## The level ovals this shape's shadow is with the shape at `at`, for a shape whose shadow is one
## oval (a point), empty for a shape too small to cast one (`casts_a_shadow()`) and for a capsule or
## a rectangle, whose shadows are polygons (`shadow_outline()`) that no picture on the shadow page
## draws (a capsule's length and a rectangle's corners are turned to any axis). A vehicle's ovals are `paired_shadow_ovals()`.
func shadow_ovals(at: Vector2) -> Array[Rect2]:
	var ovals: Array[Rect2] = []
	if _kind == Kind.POINT and casts_a_shadow():
		ovals.append(_point_oval(at))
	return ovals

## **The shadow picture, drawn at bake time**: a white disc of `SHADOW_PICTURE_RADIUS`, each pixel's
## alpha the share of its samples inside the disc, tinted `Palette.SHADOW` where it is drawn. White
## to the transparent edge, so a filtered sample at the rim never pulls in a dark fringe.
## `tools/bake_atlases.gd` is the caller; nothing in the running game rasterizes.
static func shadow_oval_image() -> Image:
	var side := 2 * SHADOW_PICTURE_RADIUS
	var image := Image.create(side, side, false, Image.FORMAT_RGBA8)
	var centre := Vector2(SHADOW_PICTURE_RADIUS, SHADOW_PICTURE_RADIUS)
	var step := 1.0 / float(_PICTURE_SUPERSAMPLES)
	var samples := float(_PICTURE_SUPERSAMPLES * _PICTURE_SUPERSAMPLES)
	var radius_squared := float(SHADOW_PICTURE_RADIUS * SHADOW_PICTURE_RADIUS)
	for y in side:
		for x in side:
			var inside := 0
			for sy in _PICTURE_SUPERSAMPLES:
				for sx in _PICTURE_SUPERSAMPLES:
					var at := Vector2(x + (sx + 0.5) * step, y + (sy + 0.5) * step)
					if at.distance_squared_to(centre) <= radius_squared:
						inside += 1
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, float(inside) / samples))
	return image

## The rectangle's four corners, rotated by `axis` about `at` and then squashed on Y — see
## `shadow_outline()`'s own docstring for why the squash comes after the rotation rather than before
## it. Wound consistently (not by nested sign loops, which would cross the two diagonals into a
## bowtie) so `draw_colored_polygon` fills the quad rather than half of it twice.
func _rect_points(at: Vector2, axis: Vector2) -> PackedVector2Array:
	var along := axis.normalized()
	var across_axis := Vector2(-along.y, along.x)
	var corners: Array[Vector2] = [
		Vector2(-_half_extents.x, -_half_extents.y),
		Vector2(_half_extents.x, -_half_extents.y),
		Vector2(_half_extents.x, _half_extents.y),
		Vector2(-_half_extents.x, _half_extents.y),
	]
	var points := PackedVector2Array()
	for corner in corners:
		var rotated := along * corner.x + across_axis * corner.y
		points.append(at + Vector2(rotated.x, rotated.y * SHADOW_SQUASH))
	return points
