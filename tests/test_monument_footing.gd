extends RefCounted
## A quiet square's statue or fountain stops her at its footing, and its body is the footing the map
## records as solid *(minty-hedgehog 11: "fountain and statue should block at their footing")*.
##
## **Why her real body is here**: the footing is a `Prop` with a `StaticBody2D`, and what the design
## promises (she walks round the base, never through it, and passes beside it) is a promise between
## that body and hers, which only the physics engine answers, so the two are combined, as
## `tests/test_bollards.gd` combines a post and her rig. A check reads the `Prop` only through
## `body_shape()`. **No city is built and no map is generated**: where the generator puts a footing
## and that the map records its tiles as solid is `tests/test_generator.gd`'s, and that the city
## dresses one at each square's centre is `tests/test_blocks.gd`'s.

const STEP := 4.0
const RUN_UP := 120.0
## Where the statue or the fountain stands in these checks: a tile corner, as a square's centre is.
const CENTRE := Vector2(10.0, 10.0) * Tuning.TILE_SIZE

func run(t: TestRunner) -> void:
	_test_a_statue_and_a_fountain_have_a_body_round_their_base(t)
	_test_the_body_covers_the_footing_the_map_records(t)
	_test_she_walks_round_the_base_from_every_side(t)

func _prop(t: TestRunner, kind: Prop.Kind, at := Vector2.ZERO) -> Prop:
	var prop := Prop.new()
	prop.dress(null, kind)
	prop.position = at
	t.add_child(prop)
	return prop

## Both have a body, and it is the circle their base is drawn on (`Prop.MONUMENT_FOOTING_RADIUS`), so
## the base she sees is the base that stops her.
func _test_a_statue_and_a_fountain_have_a_body_round_their_base(t: TestRunner) -> void:
	for kind: Prop.Kind in [Prop.Kind.STATUE, Prop.Kind.FOUNTAIN]:
		var prop := _prop(t, kind)
		var circle := prop.body_shape() as CircleShape2D
		t.check(circle != null and is_equal_approx(circle.radius, Prop.MONUMENT_FOOTING_RADIUS),
				"Prop.Kind %d has a body, the circle its base is drawn on" % kind)
		prop.free()

## The body standing at a square's centre covers the middle of exactly the tiles the generator records
## as the footing (`CityGenerator.MONUMENT_FOOTING_TILES` a side round the centre, which
## `CityMap.index_posts()` lays as solid), so what stops her and what stops a pursuer's step, a flood
## or a placement are one footing.
func _test_the_body_covers_the_footing_the_map_records(t: TestRunner) -> void:
	var prop := _prop(t, Prop.Kind.FOUNTAIN, CENTRE)
	var circle := prop.body_shape() as CircleShape2D
	var covered := {}
	for tile in GroundShape.point(circle.radius).tiles_under(TileGrid.even(), CENTRE):
		covered[tile] = true
	var side := CityGenerator.MONUMENT_FOOTING_TILES
	var corner := Vector2i(CENTRE / Tuning.TILE_SIZE)
	var footing := {}
	for y in side:
		for x in side:
			footing[corner - Vector2i.ONE * (side / 2) + Vector2i(x, y)] = true
	var same := covered.size() == footing.size()
	for tile: Vector2i in footing:
		same = same and covered.has(tile)
	t.check(same, "the body covers the middle of the footing's %d tiles and no other (%s)"
			% [footing.size(), covered.keys()])
	prop.free()

## Walking straight at the base from any of eight sides, she is stopped outside it, her own body never
## inside the footing; walking past it a little wider than her body and the base, she goes by.
func _test_she_walks_round_the_base_from_every_side(t: TestRunner) -> void:
	var holder := Node2D.new()
	t.add_child(holder)
	var fountain := Prop.new()
	fountain.dress(null, Prop.Kind.FOUNTAIN)
	fountain.position = CENTRE
	holder.add_child(fountain)
	var closest_allowed := Prop.MONUMENT_FOOTING_RADIUS + Tuning.PLAYER_BODY_RADIUS
	for step in 8:
		var heading := Vector2.RIGHT.rotated(TAU * float(step) / 8.0)
		var start := CENTRE - heading * RUN_UP
		var walked := _walk(t, start, heading, RUN_UP * 2.0)
		var nearest := RUN_UP - walked
		t.check(walked < RUN_UP and nearest >= closest_allowed - STEP,
				"walking at the fountain heading %.0f degrees she stops %.0fpx from its centre, outside its %.0fpx footing and her body"
				% [rad_to_deg(heading.angle()), nearest, closest_allowed])
		var beside := heading.orthogonal() * (closest_allowed + 10.0)
		var past := _walk(t, start + beside, heading, RUN_UP * 2.0, heading.orthogonal())
		t.check(past >= RUN_UP * 2.0,
				"walking past the fountain heading %.0f degrees, %.0fpx to its side, she goes by (%.0f of %.0fpx)"
				% [rad_to_deg(heading.angle()), closest_allowed + 10.0, past, RUN_UP * 2.0])
	holder.free()

## Sweeps a copy of her real rig from `from` along `heading` for `distance`, with the pram body on her
## circumference toward `facing` as `_physics_process()` puts it; returns how far she got.
func _walk(t: TestRunner, from: Vector2, heading: Vector2, distance: float,
		facing := Vector2.ZERO) -> float:
	if facing == Vector2.ZERO:
		facing = heading
	var packed: PackedScene = load("res://scenes/player/stroller.tscn")
	var player: Stroller = packed.instantiate()
	t.add_child(player)
	player.set_physics_process(false)
	player.global_position = from
	var pram := player.get_node("PramCollisionShape2D") as CollisionShape2D
	pram.position = facing * Tuning.PLAYER_BODY_RADIUS
	var walked := 0.0
	while walked < distance:
		if player.move_and_collide(heading * STEP) != null:
			break
		walked += STEP
	player.free()
	return walked
