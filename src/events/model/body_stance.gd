class_name BodyStance
extends RefCounted
## **How a body built at a point stands on its street**, derived once from the row, the map, the
## build point and the way the body was sited facing, and then handed round: where its center
## stands, whether it lies down the screen, whether a vehicle standing still shows its side, the
## direction its spine lies along, and its pieces where they stand. The dawn's planners
## (`PlanBuilder`, `WalkGround`), the spawner's record of a body, the live event
## (`EventInstance`, `EventBody`), its look and its footprint and the developer's rigs all read
## one value, so a planned body and its built one agree because both are the same derivation.
##
## **A stance is made from a build point and never from another stance** (`of()`, `of_plan()`):
## the point a body is built at is moved to where it stands, and a stance holds the point it was
## moved to. A body that moves to other ground (`EventInstance.move_to()`) is given a stance made
## from the point it is moved to. Standing a point already stood gives the same point, so a
## successor built where its predecessor stood (`EventSpawner.successor_of()`) stands there too.
##
## Two questions stay statics, both about a street rather than a body: where the lattice alone
## stands a body (`stands_without_a_map()`, which a plan, holding no map, asks) and whether a
## street lies down the screen (`lies_vertically_at()`, which the developer's rig asks as well).
##
## The measuring of a row's pictures is not here: `EventFootprints` reads the baked pictures for
## the looks and the siting's drawn box. This reads the row's data and the map.

## The row this stance is of: whether its body drives, how it lies, the pieces it is made of.
var _row: EventDef
## Where its center stands, the build point moved to where the row stands a body.
var _center := Vector2.ZERO
## Whether it lies down the screen rather than across it, the street's own direction.
var _vertical := false
## Whether a vehicle standing still shows its side rather than its end: the moving van stands
## along its street while the burnt car lies across it, and a junction, off-street ground or
## open ground follows its facing.
var _side_on := true
## The way it was sited facing, which a car that drives lies along and a body on a junction or on
## ground outside the lattice takes its side from.
var _facing := Vector2.RIGHT
## The direction its spine lies along on its street, for every row but a car that drives.
var _street_spine := Vector2.RIGHT
## The pieces it is made of laid round the origin along its street's spine, made the first time
## they are asked for and kept: a body that does not drive never turns.
var _round_the_origin: Array[StandingPiece] = []
## Where the tiles lie on the map the stance was made on, `null` for a stance made with no map, whose pieces
## then name no tiles.
var _grid: TileGrid
## Where the streets lie on that map, `null` for a stance made with no map or on a map with no streets.
var _lattice: StreetLattice
## How far up the screen its solid body reaches past its footprint (`SidewalkStance.hidden_behind()`).
var _hidden_behind := 0.0
## From its middle to the middle of the row that stands on the road beside it (`row_on_the_road()`), and that row's
## ground; `null` where there is none.
var _to_the_row := Vector2.ZERO
var _row_ground: GroundShape
## Its sidewalk from the houses to the curb and as far along as the vehicle backed into the house beside it is wide
## (`backs_in_over()`), round its middle as the origin; no area for every other body.
var _backs_in_over := Rect2()

## Whether it stands on a street with no road (`WorldMap.street_kind_at()`): false for a stance made with no map.
var _is_paved := false
## From its center to the middle of the sidewalk it faces along (`aside_to_the_ground_ahead()`).
var _aside := Vector2.ZERO

## Not asked for directly: `of()` and `of_plan()` are how a stance is made.
func _init(row: EventDef, center: Vector2, vertical: bool, side_on: bool,
		facing: Vector2, tile_grid: TileGrid = null, street_lattice: StreetLattice = null) -> void:
	_grid = tile_grid
	_lattice = street_lattice
	_row = row
	_center = center
	_vertical = vertical
	_side_on = side_on
	_facing = facing
	_street_spine = _spine_on_its_street(row, vertical, side_on)
	if row.body().stands_on_its_ground():
		var on_it := _on_its_sidewalk()
		_hidden_behind = on_it.hidden_behind() if on_it != null else 0.0
		if on_it != null and row.body().row_on_the_road() != &"":
			_stand_the_row_on_the_road()
	elif not row.body().vehicles().is_empty() and row.sidewalk_lane() == EventDef.Pavement.AGAINST_THE_BUILDING:
		_back_into_the_house()

## **How a body of `row` built at `at` and sited facing `facing` stands**: its center where
## the row stands it (`_stood_at()`), and, read at that point, the way its street runs
## (`lies_vertically_at()`) and the side a vehicle standing still shows. `EventInstance.setup()`
## and `move_to()` stand the live body from it, the scheduler's and the walk's siting of its band
## and the body's recorded footprint (`EventSpawner.footprint_of()`) read it for a body not
## yet built, so a body moved after dawn stands where the record says it does.
static func of(map: WorldMap, row: EventDef, at: Vector2, facing: Vector2) -> BodyStance:
	var center := _stood_at(map, row, at)
	var stance := BodyStance.new(row, center, lies_vertically_at(map, center),
			_stands_side_on(row.body(), map, center, facing), facing, map.grid(), map.lattice())
	if row.body().loops_as() != &"":
		stance._is_paved = map.street_kind_at(stance.runs_up(), map.world_to_tile(center)) == GameEnums.StreetKind.PEDESTRIAN
	if row.look().has_ground_ahead() and map.is_street(map.world_to_tile(center)):
		stance._aside = _to_the_middle_of_the_sidewalk_along(map, center, facing)
	return stance

## **How a body of `row` built at `at` stands, as far as the lattice says without a map**: the stance `of()` gives it on
## a sidewalk beside a road, where every parked vehicle stands. What a plan, holding no map, reads the ground of its body
## from (`EventPlan.shut_ground()`, `EventPlan.body_ground()`). Two bodies are read a little off: one across the mouth of
## an alley that runs across the screen is laid along it, and one on the road stands on its tile's middle and not on its
## lane's line, up to 16 px off.
static func by_the_lattice(row: EventDef, at: Vector2, facing: Vector2) -> BodyStance:
	var lattice := row.lattice()
	var center := stands_without_a_map(row, at)
	if row.stands_on_its_band_middle():
		center = _across_its_sidewalk(lattice, lattice.offsets_at(lattice.grid().tile_at(at)), row, at)
	var offsets := lattice.offsets_at(lattice.grid().tile_at(center))
	return BodyStance.new(row, center, offsets.y >= 0 and offsets.x < 0,
			_shows_its_side(row.body(), offsets, facing), facing, lattice.grid(), lattice)

## **How a planned body stands once it is built**: `of()` of where its plan was placed
## (`EventPlan.placed_at()`) and the way it is sited facing (`EventPlan.faces()`), the one
## stance the walk's ground, the plan builder (`PlanBuilder.body_stands_at()`) and the route rig
## ask. `EventInstance.setup()` stands the built body from the same point. A plan's route does
## not enter into it: every plan that carries one starts its route where it was placed (the
## director's and the finale's are made at `path[0]`, the plan builder's along-street route
## starts at the placed tile).
static func of_plan(map: WorldMap, plan: EventPlan) -> BodyStance:
	return of(map, plan.row(), plan.placed_at(), plan.faces())

## **Where a body of `row` built at `at` stands, as far as the lattice says without a map**: on
## the kerb beside its carriageway lane when the row stands at its kerb
## (`EventDef.stands_at_its_kerb()`, the open roadblock, `StreetLattice.curb_beside()`), on the middle
## of its street when the row stands there (`EventDef.stands_mid_street()`, the closing roadblock,
## `StreetLattice.street_middle_beside()`), across its sidewalk as the row is parked or backs into a
## building (`EventDef.stands_by_its_lane()`, `SidewalkStance`), otherwise `at`. The one place that
## decides these: `of()` starts from it, and the plan's own reading of
## where its body stands (`EventPlan.body_at()`) asks it. **A plan's own reading stays without
## the move onto a sidewalk band's middle**: that move needs the pavement, which a plan holds no
## map to read (a parked vehicle is only ever put on a sidewalk beside a road, so the lattice is enough
## for one), keeps a body on its own sidewalk, at most half a tile across it, and the day's
## disc readings of a plan read a sidewalk body where it was placed; the kerb changes what a band
## covers, the street's far sidewalk, and so is read here. Where that half tile decides whether a
## sidewalk stays walkable, a reader that holds the map asks `of_plan()` (`OneSidewalkOpenRule`,
## `RouteSidewalkRule`).
static func stands_without_a_map(row: EventDef, at: Vector2) -> Vector2:
	if row.stands_mid_street():
		return row.lattice().street_middle_beside(at)
	if row.stands_at_its_kerb():
		return _in_from_the_kerb(row.lattice(), row.lattice().curb_beside(at))
	if row.stands_by_its_lane():
		return _across_its_sidewalk(row.lattice(), row.lattice().offsets_at(row.lattice().grid().tile_at(at)), row, at)
	return at

## **`at` moved across its sidewalk to where a body of `row` stands on it** (`SidewalkStance`), kept where it is
## along the street; `at` itself on no one street's sidewalk (a junction box, the road, ground off the streets).
## `offsets` is how far into its streets the tile under `at` lies.
## Worked out from the coordinate and not from the tile, as `StreetLattice.curb_beside()` is, so a point already
## there moves nothing.
static func _across_its_sidewalk(lattice: StreetLattice, offsets: Vector2i, row: EventDef,
		at: Vector2) -> Vector2:
	if (offsets.x >= 0) == (offsets.y >= 0):
		return at
	var vertical := offsets.x >= 0
	var street := lattice.streets(vertical)
	var offset := offsets.x if vertical else offsets.y
	if street.is_road(offset):
		return at
	var into := street.into_px(at.x if vertical else at.y)
	return at + (Vector2.RIGHT if vertical else Vector2.DOWN) \
			* (SidewalkStance.of(row, street, offset).middle_px() - into)

## **A body that stands at its kerb stands half its run in from the frontage on its side**, so that
## its band, which reaches its own sidewalk and the road (`BodySpec.Span.KERB_AND_ROAD`: half the
## street less a sidewalk's either way), runs from the frontage to the far kerb and no further:
## `kerb`, a point on a curb line, moved toward the road by half of what the road is wider than a
## sidewalk. That is nothing on a street whose road is as wide as its sidewalk and puts the body
## further into the road the wider the road is, as on the game's streets, whose roads are wider than
## their sidewalks. A point on no curb line of one street
## (a junction box, ground off the streets) is kept. **Asking twice gives the same point**: a point
## so moved is still on the road, and `StreetLattice.curb_beside()` takes it back to the curb it
## came from.
static func _in_from_the_kerb(lattice: StreetLattice, kerb: Vector2) -> Vector2:
	var offsets := lattice.offsets_at(lattice.grid().tile_at(kerb))
	if (offsets.x >= 0) == (offsets.y >= 0):
		return kerb
	var vertical := offsets.x >= 0
	var street := lattice.streets(vertical)
	var coordinate := kerb.x if vertical else kerb.y
	var across := street.into_px(coordinate)
	var toward_the_road := Vector2.ZERO
	if is_equal_approx(across, street.px_of(street.road_start())):
		toward_the_road = Vector2.RIGHT if vertical else Vector2.DOWN
	elif is_equal_approx(across, street.px_of(street.road_end())):
		toward_the_road = Vector2.LEFT if vertical else Vector2.UP
	return kerb + toward_the_road * 0.5 * (street.road_px() - street.sidewalk_px())

# ------------------------------------------------------------------ questions ---

## The row it is the stance of.
func row() -> EventDef:
	return _row

## Where its center stands: the build point moved across its sidewalk to where the row stands on one
## (`SidewalkStance`: a parked vehicle, a body nothing pins to an edge), onto the line of its lane for a body
## in the road, to the kerb beside its carriageway lane for a row that stands at its kerb, and the build
## point itself for any other.
func center() -> Vector2:
	return _center

## Whether it lies down the screen rather than across it, as its street runs
## (`lies_vertically_at()`): never a per-row field, since two rows on the same street face the
## same way for the same reason, and a row that had to say so itself could disagree with the
## street it was actually placed on.
func lies_vertically() -> bool:
	return _vertical

## **Which of the four sidewalks it stands on**, for a thing that is drawn for each (`SidewalkFilling`): the upper one where
## its middle is on no one street's sidewalk (a junction box, open ground), as that picture faces her, or the left one where
## it faces up or down the screen there (the mouth of an alley).
func sidewalk_place() -> SidewalkFilling.Place:
	if _on_its_sidewalk() == null:
		return SidewalkFilling.Place.UPPER if _side_on else SidewalkFilling.Place.LEFT
	var offsets := _lattice.offsets_at(_grid.tile_at(_center))
	if offsets.x >= 0:
		return SidewalkFilling.Place.LEFT if offsets.x < _lattice.streets(true).road_start() else SidewalkFilling.Place.RIGHT
	return SidewalkFilling.Place.UPPER if offsets.y < _lattice.streets(false).road_start() else SidewalkFilling.Place.LOWER

## The picture of what fills its sidewalk there, the way it faces; null for every other body.
func filling_picture() -> SidewalkFilling.Picture:
	if _row.body().fills_as() == &"":
		return null
	return SidewalkFilling.of(_row.body().fills_as()).at(sidewalk_place(), _facing)

## The pictures of what shuts its whole street there; null for every other body.
func street_loop() -> StreetLoop.Loop:
	if _row.body().loops_as() == &"":
		return null
	return StreetLoop.of(_row.body().loops_as()).on_a_street(runs_up(), _is_paved)

## **The ground it is seen to stand on**: the ground it covers, and for what shuts its whole street the cones on the
## sidewalks beside it too (`StreetLoop.reaches_past()`).
func ground_it_is_seen_on() -> ShutGround:
	if _row.body().loops_as() == &"":
		return ground_it_covers()
	var along := Vector2.DOWN if runs_up() else Vector2.RIGHT
	var past := along * StreetLoop.of(_row.body().loops_as()).reaches_past()
	return ShutGround.rect(footprint().grow_individual(past.x, past.y, past.x, past.y))

## Whether the ground of what stands on it lies along a street running up the screen (`BodySpec.shape_on()`).
func runs_up() -> bool:
	return not _side_on

## **The rectangle a parked vehicle, or what fills its sidewalk, keeps her off**, the strip hidden behind it included; no area for any other body.
func parked_ground() -> Rect2:
	if not _row.body().stands_on_its_ground():
		return Rect2()
	var piece := pieces()[0]
	var half := piece.ground_shape().rect_half_extents()
	if absf(piece.axis().y) > absf(piece.axis().x):
		half = Vector2(half.y, half.x)
	return Rect2(piece.center() - half, half * 2.0)

## **The ground a parked vehicle covers**, round its own middle in world space, without the strip hidden behind it: its
## footprint as seen on its street. No area for any other body.
func footprint() -> Rect2:
	var ground := parked_ground()
	return ground.grow_side(SIDE_TOP, -_hidden_behind) if ground.has_area() else ground

## **The ground its body covers as it is seen to stand there**: its pieces (`pieces()`), a parked vehicle without the
## strip hidden behind it, and what stands on the road beside it. What nothing else is put down on
## (`EventPlan.shares_ground_with()`).
func ground_it_covers() -> ShutGround:
	var discs: Array[Vector3] = []
	var rects: Array[Rect2] = []
	for piece in pieces():
		var shape := piece.ground_shape()
		if not shape.is_rect():
			discs.append_array(WalkGround.Solid.new(piece.center(), shape, piece.axis()).discs())
			continue
		var half := shape.rect_half_extents()
		if absf(piece.axis().y) > absf(piece.axis().x):
			half = Vector2(half.y, half.x)
		rects.append(Rect2(piece.center() - half, half * 2.0))
	if _row.body().stands_on_its_ground():
		rects[0] = footprint()
	return ShutGround.new(discs, rects)

## The sidewalk a vehicle backed into the house beside it stands across, from the houses to the curb, round its own middle
## as the origin; no area for every other body.
func backs_in_over() -> Rect2:
	return _backs_in_over

## The box of the row that stands on the road beside it (`BodySpec.row_on_the_road()`), round its own middle as the
## origin; no area where there is none.
func row_on_the_road() -> Rect2:
	if _row_ground == null:
		return Rect2()
	var half := _row_ground.rect_half_extents()
	if is_zero_approx(_to_the_row.y):
		half = Vector2(half.y, half.x)
	return Rect2(_to_the_row - half, half * 2.0)

## **From its center to the point the ground ahead of it is laid out from** (`LookSpec.ground_ahead()`): straight
## across to the middle of the sidewalk it faces along, so that what lies there ends at neither the curb nor the wall.
## Zero for a body that stands on that middle, which is every one off a corner, and for one off the streets.
func aside_to_the_ground_ahead() -> Vector2:
	return _aside

## **The ground ahead of it**, in world space: from its feet to the far edge of what lies there. No area for a row with
## nothing ahead of it.
func ground_ahead() -> Rect2:
	if not _row.look().has_ground_ahead():
		return Rect2()
	var ground := _row.look().ground_ahead(_facing)
	return Rect2(_center + _aside + ground.position, ground.size)

## The part of `ground_ahead()` the heap itself lies on (`LookSpec.heap_ahead()`), in world space. No area for a row with
## nothing ahead of it.
func heap_ahead() -> Rect2:
	if not _row.look().has_ground_ahead():
		return Rect2()
	var heap := _row.look().heap_ahead(_facing)
	return Rect2(_center + _aside + heap.position, heap.size)

## The direction its spine lies along while it heads along `heading`: the heading for a car that
## drives (`EventDef.drives()`; the way it is driving, turned by
## `EventCarDriving.turn_the_body()`), and its street's lay for every other row, whatever the
## heading: a spread-drawn row down the screen on a street laid that way and across it
## otherwise, a stationary vehicle along whichever of the street's axes it shows. Never asked of
## a point shape, where an axis means nothing.
func spine_along(heading: Vector2) -> Vector2:
	if _row.drives():
		return heading.normalized() if not heading.is_zero_approx() else Vector2.RIGHT
	return _street_spine

## **Its pieces where they stand**, each at its own offset along its street's axis from where its
## center stands (`BodySpec.pieces()`, each by its own reading of the picture in use), its spine
## along `spine_along()` the way it was sited facing. Nothing for a row with no body or no ground
## shape. It does not filter a row that moves or a door's body: each caller asks for the rows it
## counts. The one layout of a body not yet built, or built and recorded: the walk's ground, the
## map's record of standing bodies and the route rig ask it, so the three cannot disagree.
func pieces() -> Array[StandingPiece]:
	var none: Array[StandingPiece] = []
	if _row.ground_shape() == null or not _row.has_a_body():
		return none
	return pieces_at(_center, _facing)

## **Its pieces laid out round `center`**, a body that is standing or driving there and heading
## along `heading`: the one layout, which a live body's own footprint and its shadow are laid
## out by round the origin, and a live body's solid pieces by round where it is now. A new array
## every time.
func pieces_at(center: Vector2, heading: Vector2) -> Array[StandingPiece]:
	return _laid_out(center, spine_along(heading))

## Its pieces laid out round the origin along its street's spine, made once and kept: what its
## shadow is drawn from on every frame for a body that does not drive. **Read only**: the array
## is the one the stance keeps, so a caller that changed it would change every later answer. A
## car that drives has its pieces laid out for each heading (`pieces_at()`).
func round_the_origin() -> Array[StandingPiece]:
	if _round_the_origin.is_empty():
		_round_the_origin = _laid_out(Vector2.ZERO, _street_spine)
	return _round_the_origin

## **The sidewalk lanes it leaves her a strip too narrow to pass on**, as the tiles that name them: on the sidewalk its
## center stands on, each lane whose line lies in a strip it leaves free narrower than she is
## (`SidewalkStance.lanes_she_cannot_pass()`, read where across the sidewalk its center stands), in every row along the
## street where its pieces stand on that sidewalk (`pieces()`). The crowd's walkers keep off them
## (`ShutLanes.walkers()`), so that a walker turns round at a parked van where she has to, and does not pass behind it.
## None where its center is on no one street's sidewalk (a junction box, a road, ground off the streets), and none for
## a stance made with no map.
func lanes_beside_it_she_cannot_pass() -> Array[Vector2i]:
	var shut: Array[Vector2i] = []
	var on_it := _on_its_sidewalk()
	if on_it == null or on_it.lanes_she_cannot_pass().is_empty():
		return shut
	var lanes := on_it.lanes_she_cannot_pass()
	var own := _grid.tile_at(_center)
	var offsets := _lattice.offsets_at(own)
	var vertical := offsets.x >= 0
	var street := _lattice.streets(vertical)
	var offset := offsets.x if vertical else offsets.y
	var index := street.index_at(own.x if vertical else own.y)
	var low_side := offset < street.road_start()
	var rows: Array[int] = []
	for piece in pieces():
		for tile in piece.tiles():
			var across := tile.x if vertical else tile.y
			var on := street.offset_at(across)
			var row := tile.y if vertical else tile.x
			if street.index_at(across) == index and on >= 0 and not street.is_road(on) \
					and (on < street.road_start()) == low_side and not rows.has(row):
				rows.append(row)
	var base := street.start_of(index)
	for row in rows:
		for lane in lanes:
			shut.append(Vector2i(base + lane, row) if vertical else Vector2i(row, base + lane))
	return shut

# ---------------------------------------------------------------- private ---

## From `center` straight across to the middle of the sidewalk that runs along `facing` there, which on a corner is
## one of two; zero where none does.
static func _to_the_middle_of_the_sidewalk_along(map: WorldMap, center: Vector2, facing: Vector2) -> Vector2:
	var vertical := absf(facing.y) > absf(facing.x)
	var offsets := map.corridor_offsets(map.world_to_tile(center))
	var offset := offsets.x if vertical else offsets.y
	var street := map.lattice().streets(vertical)
	if offset < 0 or street.is_road(offset):
		return Vector2.ZERO
	var into := street.into_px(center.x if vertical else center.y)
	return (Vector2.RIGHT if vertical else Vector2.DOWN) * (street.sidewalk_middle_px(offset) - into)

## Where it stands across the sidewalk under its middle, or null where that is no sidewalk of one street.
func _on_its_sidewalk() -> SidewalkStance:
	if _lattice == null or _grid == null:
		return null
	var offsets := _lattice.offsets_at(_grid.tile_at(_center))
	if (offsets.x >= 0) == (offsets.y >= 0):
		return null
	var vertical := offsets.x >= 0
	var street := _lattice.streets(vertical)
	var offset := offsets.x if vertical else offsets.y
	if street.is_road(offset):
		return null
	return SidewalkStance.standing_at(_row, street, offset, street.into_px(_center.x if vertical else _center.y))

## Reads the sidewalk a vehicle with its back in the house beside it stands across, its nose at the curb. Only a street
## running up has such a house, east or west of it (`RowGround`).
func _back_into_the_house() -> void:
	if _on_its_sidewalk() == null:
		return
	var offsets := _lattice.offsets_at(_grid.tile_at(_center))
	if offsets.x < 0:
		return
	var street := _lattice.streets(true)
	var wide := VehicleFootprint.of(_row.body().vehicles()[0]).half_width(false)
	var low := street.sidewalk_middle_px(offsets.x) - street.sidewalk_px() * 0.5 - street.into_px(_center.x)
	_backs_in_over = Rect2(low, -wide, street.sidewalk_px(), wide * 2.0)

## Stands what the row has on the road beside it (`BodySpec.row_on_the_road()`) along the curb, on the road, beside its
## middle.
func _stand_the_row_on_the_road() -> void:
	var offsets := _lattice.offsets_at(_grid.tile_at(_center))
	var vertical := offsets.x >= 0
	var street := _lattice.streets(vertical)
	var is_low := (offsets.x if vertical else offsets.y) < street.road_start()
	_row_ground = VehicleFootprint.of(_row.body().row_on_the_road()).shape(vertical)
	var deep := _row_ground.rect_half_extents().y
	var curb := street.px_of(street.road_start() if is_low else street.road_end())
	var across := curb + (deep if is_low else -deep) - street.into_px(_center.x if vertical else _center.y)
	_to_the_row = Vector2(across, 0.0) if vertical else Vector2(0.0, across)

## The pieces of its body each offset along its street's axis from `center`, their spines along
## `spine`.
func _laid_out(center: Vector2, spine: Vector2) -> Array[StandingPiece]:
	var laid: Array[StandingPiece] = []
	if _row.body().stands_on_its_ground():
		var ground := _row.body().shape_on(not _side_on)
		if _hidden_behind > 0.0:
			ground = GroundShape.rect(ground.rect_half_extents() + Vector2(0.0, _hidden_behind * 0.5))
		laid.append(StandingPiece.new(center + Vector2.UP * _hidden_behind * 0.5, ground, spine, _grid))
		if _row_ground != null:
			laid.append(StandingPiece.new(center + _to_the_row, _row_ground, spine, _grid).leaves_its_lane_open())
		return laid
	if _backs_in_over.has_area():
		# What is behind the wall's line is in the house, which is solid itself.
		laid.append(StandingPiece.new(center + _backs_in_over.get_center(),
				GroundShape.rect(_backs_in_over.size * 0.5), Vector2.RIGHT, _grid))
		return laid
	if _row.body().is_one_of_a_row():
		# A wreck is seen from an end on both kinds of street, beside the next one from house to house.
		laid.append(StandingPiece.new(center, VehicleFootprint.of(_row.body().vehicles()[0]).shape(true),
				Vector2.DOWN, _grid))
		return laid
	if _row.drives_at_its_real_size():
		laid.append(StandingPiece.new(center, _row.ground_shape_along(spine), spine, _grid))
		return laid
	for piece in _row.body().pieces():
		laid.append(_standing(piece, center, spine))
	for somebody in _row.body().people_beside():
		laid.append(_standing(somebody, center, spine))
	return laid

## `piece` of a body whose middle is `center`, as it lies on the kind of street the body stands on: a spread lies across
## its street, so one that lies down the screen (`lies_vertically()`) is on a street running across it.
func _standing(piece: BodyPiece, center: Vector2, spine: Vector2) -> StandingPiece:
	return StandingPiece.new(center + piece.middle_on(not _vertical), piece.shape_on(not _vertical),
			spine if piece.lies_as_its_street() else Vector2.RIGHT, _grid)

## Where a body of `row` built at `at` stands: for a row that stands on its band's middle
## (`EventDef.stands_on_its_band_middle()`) across the sidewalk it is on, or on its lane's line where it is
## in the road; otherwise where the lattice puts it (`stands_without_a_map()`).
##
## **A pavement is one piece of walkable ground, not two lanes a body has to fit inside one of.** A planner places a
## body on the middle of one of the sidewalk's tiles, so a body sized against the sidewalk would overhang by what
## lies between that tile's middle and the sidewalk's (PLAYTEST-19). The remedy is the position, not a smaller
## radius, so a body may be as wide as its sidewalk and exactly fill it.
static func _stood_at(map: WorldMap, row: EventDef, at: Vector2) -> Vector2:
	if not row.stands_on_its_band_middle():
		return stands_without_a_map(row, at)
	var tile := map.world_to_tile(at)
	if map.pavement_inward(tile) != Vector2i.ZERO:
		return _across_its_sidewalk(map.lattice(), map.corridor_offsets(tile), row, at)
	# Not a pavement tile, or a junction belonging to both corridors at once, where nothing has one band to be centred
	# on.
	return _on_its_lane(map, at) if map.has_street_lattice() and map.is_carriageway(tile) else at

## **`at` moved across its road onto the line of the lane it is in** (`StreetLane.line()`), where a car's own middle
## runs: on a road wider than two tiles the tile at the curb has its middle nearer the curb than that. `at` itself in a
## junction box and on a tile that names no lane, the middle one of three, and where `at` is not the middle of its tile:
## a body is put on a tile or on a place of its own, and a door's boom on the middle of its road is the second.
static func _on_its_lane(map: WorldMap, at: Vector2) -> Vector2:
	var offsets := map.corridor_offsets(map.world_to_tile(at))
	if (offsets.x >= 0) == (offsets.y >= 0):
		return at
	var vertical := offsets.x >= 0
	var street := map.lattice().streets(vertical)
	var offset := offsets.x if vertical else offsets.y
	var lane := street.lane(offset)
	if lane == null or not lane.is_road():
		return at
	var across := street.into_px(at.x if vertical else at.y)
	if not is_equal_approx(across, (street.px_of(offset) + street.px_of(offset + 1)) * 0.5):
		return at
	return at + (Vector2.RIGHT if vertical else Vector2.DOWN) * (lane.line() - across)

## **A spread's rotation is a property of the street it stands on**, not a field on the row: a
## barrier that lies correctly across a north-south street lies along the kerb — parallel to the
## traffic, blocking nothing — on an east-west one, unless the direction it spreads in changes with
## the street. `StreetLattice.offsets_at()` answers which axis a tile's corridor runs on without
## caring what the tile's *type* is, so a `ROAD` tile (`checkpoint`, a barricade seal across a
## street) is asked exactly the way a `SIDEWALK` tile is, with no second lookup for either
## (`WorldMap.corridor_offsets()`).
##
## A tile whose two coordinates are **both** inside a corridor band is a junction — belonging to
## two streets at once, with no single direction to be wrong about — and a tile whose coordinates
## are **neither** is off any corridor at all: a square, a park, a courtyard. Both keep the spread's
## default lay along local X, the smallest answer for ground that is not a street to lie across.
static func lies_vertically_at(map: WorldMap, at: Vector2) -> bool:
	var tile := map.world_to_tile(at)
	var alley := map.alley_at(tile)
	if alley.has_area():
		# An alley's barrier closes its short mouth, so a horizontal alley gets a vertical
		# spread and a vertical alley keeps the default horizontal spread.
		return alley.size.x > alley.size.y
	var offsets := map.corridor_offsets(tile)
	var on_a_north_south_street := offsets.x >= 0
	var on_an_east_west_street := offsets.y >= 0
	return on_an_east_west_street and not on_a_north_south_street

## Whether a stationary vehicle is seen side-on at this point, which is also which way its body's
## spine lies. The moving van faces along the street and the burnt car lies across it
## (`BodySpec.lies()`), and so does a door's boom, whose arm is a capsule across the carriageway.
## A junction or ground outside the lattice has no single street axis, so the body's own facing
## supplies the coherent default: for a boom, whose facing is its street's along-axis, that lays the
## arm along the road, which is why a boom stands only on a street.
static func _stands_side_on(body: BodySpec, map: WorldMap, at: Vector2, face: Vector2) -> bool:
	return _shows_its_side(body, map.corridor_offsets(map.world_to_tile(at)), face)

## The same of a point `offsets` into its streets.
static func _shows_its_side(body: BodySpec, offsets: Vector2i, face: Vector2) -> bool:
	var on_a_north_south_street := offsets.x >= 0
	var on_an_east_west_street := offsets.y >= 0
	if on_a_north_south_street != on_an_east_west_street:
		var parallel_side := on_an_east_west_street
		return not parallel_side if body.lies() == BodySpec.Lie.ACROSS else parallel_side
	return absf(face.x) >= absf(face.y)

## The direction a row's spine lies along on its street, for every row but a car that drives: a
## spread-drawn row, down the screen on a street laid that way (`vertical`) and across it
## otherwise, or the one stationary-vehicle row wide enough to be a segment (`moving_van`, see
## `GroundShape.band()` on that row), along whichever of the street's axes it is drawn on
## (`side_on`).
static func _spine_on_its_street(row: EventDef, vertical: bool, side_on: bool) -> Vector2:
	var lies := row.body().lies()
	if lies == BodySpec.Lie.SPREAD or lies == BodySpec.Lie.ALONG:
		return Vector2.DOWN if vertical else Vector2.RIGHT
	return Vector2.RIGHT if side_on else Vector2.DOWN
