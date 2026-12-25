extends RefCounted
## **Nothing of a roadblock or a checkpoint is drawn over a man who stands in front of it, and a man behind the army's fence is
## seen through it**: the police's and the army's, on a
## street running up and on one running across, in every form the game stands one in: the one that shuts its street, the open
## one from either curb, the three bodies of the wall between two districts, an alley's mouth, and a checkpoint's booths with
## the boom between them, lowered and raised.
##
## Modules are combined because the guarantee spans them: where a row's pieces lie (`RoadblockPieces`), how they are cut and
## sorted (`RoadblockLook`), where a man stands (`EventFootprints`) and what the pictures show there, and of a wall or a door
## three bodies side by side. It reads the drawn pictures off a recording drawer and the baked pages, on streets laid as the
## game lays its own (`SpanningStreets`), with nothing else of a city.

const DrawnEvent := preload("res://tests/drawn_event.gd")
const BakedRegions := preload("res://tests/baked_regions.gd")
const EastWestStreet := preload("res://tests/east_west_street.gd")
const NorthSouthStreet := preload("res://tests/north_south_street.gd")

## How much of him, in px up from his feet, is his boots. A man behind a row that lies across the screen has the wire on the
## ground behind it nearer to the viewer than himself, and that may stand before his boots and nothing above them.
const HIS_BOOTS := 9.0
## Beside a row that lies down the screen, and before one, a loop of wire that lies nearer than he does may touch a toe: this
## many px and no more.
const A_TOE := 2
## How much of him, in px down from the top of his helmet, is his head: nothing lies over it, wherever he stands.
const HIS_HEAD := 12.0
## How far up from his feet, in px, his belt is. Behind the army's fence its rail and the two wires next to it run together there;
## above it lie mesh and single wires alone.
const HIS_BELT := 18.0

func run(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	atlas.acquire(BarrierKit.PAGE)
	atlas.acquire(ModelledFigure.ATLAS_GROUP)
	for day: int in [BarrierKit.ARMY_FROM_DAY - 1, BarrierKit.ARMY_FROM_DAY]:
		for runs_up: bool in [false, true]:
			var whose := "the %s, street running %s" % ["army's" if day == BarrierKit.ARMY_FROM_DAY else "police's", "up" if runs_up else "across"]
			var lattice := Lattices.game()
			var map := SpanningStreets.map_of(lattice)
			var segment := SpanningStreets.street_of(lattice, not runs_up)
			var rows := RunCity.rows_on(lattice)
			var wall := SealPlanner.place_hard_on(rows, map, segment, "roadblock", true)
			var road := wall[StreetSpread.ROAD].placed_at()
			var to_the_curb := (Vector2.RIGHT if runs_up else Vector2.DOWN) \
					* (segment.section().road_px() * 0.5 - segment.section().sidewalk_px() * 0.25)
			await _check(t, atlas, "%s, shutting it" % whose, map, [EventPlan.new(rows.by_id("closing_roadblock"), road)], day, 2)
			await _check(t, atlas, "%s, open below or on the right" % whose, map, [EventPlan.new(rows.by_id("roadblock"), road - to_the_curb)], day, 2)
			await _check(t, atlas, "%s, open above or on the left" % whose, map, [EventPlan.new(rows.by_id("roadblock"), road + to_the_curb)], day, 2)
			await _check(t, atlas, "%s, a wall between two districts" % whose, map, wall, day, 4)
			var mouth := SealPlanner.sealed_draft(rows.by_id("roadblock"), true)
			mouth.body(rows.by_id("roadblock").body().reshaped(GroundShape.point(SealPlanner.alley_mouth_body_reach(lattice, not runs_up))))
			var alley: WorldMap = NorthSouthStreet.new() if runs_up else EastWestStreet.new()
			var in_a_block := lattice.grid().middle_of(lattice.box_rect(Vector2i(1, 1)).end + Vector2i(3, 3))
			await _check(t, atlas, "%s, an alley's mouth" % whose, alley, [EventPlan.new(mouth.build(), in_a_block)], day, 2)
			for raised: bool in [false, true]:
				var door: Array[EventPlan] = []
				var gate := GateState.new(road, true)
				gate.set_boom_up(raised)
				for i in wall.size():
					var its := EventPlan.new(SealPlanner.sealed_variant(rows.by_id("checkpoint_gate" if i == StreetSpread.ROAD else "checkpoint_hut"), true),
							wall[i].placed_at())
					its.face(Vector2.DOWN if runs_up else Vector2.RIGHT)
					if i == StreetSpread.ROAD:
						its.stand_as_the_boom_of(gate)
					door.append(its)
				await _check(t, atlas, "%s, a checkpoint with its boom %s" % [whose, "up" if raised else "down"], map, door, day, 2)
	atlas.release(ModelledFigure.ATLAS_GROUP)
	atlas.release(BarrierKit.PAGE)

## Every man of `bodies`, stood together on `map`: how much of him what is sorted in front of him hides.
func _check(t: TestRunner, atlas: AtlasLibrary, what: String, map: WorldMap, bodies: Array[EventPlan], day: int, men: int) -> void:
	var stood: Array[EventInstance] = []
	for plan in bodies:
		stood.append(DrawnEvent.build(t, plan.row(), false, null, map, plan.placed_at(), plan.faces(), null, null, day, plan.gate()))
	await DrawnEvent.frames(t)
	var row: Array[Dictionary] = []
	var guards: Array[Dictionary] = []
	for instance in stood:
		for entry in DrawnEvent.shown(instance):
			var group := AtlasTable.baked().group_of(StringName(entry.picture as String))
			if group == BarrierKit.PAGE:
				row.append(entry)
			elif group == ModelledFigure.ATLAS_GROUP:
				guards.append(entry)
	t.check(guards.size() == men and not row.is_empty(), "%s: %d men stand at it (%d)" % [what, men, guards.size()])
	for him in guards:
		var hidden := 0
		var above_his_boots := 0
		var solid := 0
		var on_his_head := 0
		var by := ""
		var feet := (him.canvas as Node2D).global_position
		for part in row:
			for at in _hides(atlas, part, him):
				hidden += 1
				solid += 1 if at.y < feet.y - HIS_BELT and _is_solid(atlas, part, at) else 0
				on_his_head += 1 if at.y < _top_of(atlas, him) + HIS_HEAD else 0
				above_his_boots += 1 if at.y < feet.y - HIS_BOOTS else 0
				if not by.contains(part.picture as String):
					by += " " + (part.picture as String)
		var from_the_row := feet - stood[0].body_position()
		var stands_behind_it := not stood[0].runs_vertically() and from_the_row.y < 0.0
		if stands_behind_it and day >= BarrierKit.ARMY_FROM_DAY and not stood[0].row_id().begins_with("checkpoint"):
			t.check(solid == 0 and on_his_head == 0,
					"%s: the man at %s is seen through the fence (%d px of him under mesh and wire, %d above his belt under something solid, %d on his head, by%s)"
					% [what, from_the_row, hidden, solid, on_his_head, by])
			continue
		t.check(above_his_boots == 0 and (stands_behind_it or hidden <= A_TOE),
				"%s: the man at %s is not drawn over (%d px of him, %d of them above his boots, by%s)"
				% [what, from_the_row, hidden, above_his_boots, by])
	for instance in stood:
		instance.free()

## Whether what `part` shows at `at` in the world is a body and not mesh, wire or a rail one sees past: it and every pixel round
## it are opaque.
static func _is_solid(atlas: AtlasLibrary, part: Dictionary, at: Vector2) -> bool:
	var picture := BakedRegions.picture(atlas.page_image(BarrierKit.PAGE), StringName(part.picture as String))
	var here := Vector2i((at - (part.rect as Rect2).position - (part.canvas as Node2D).global_position).round())
	for y in range(here.y - 1, here.y + 2):
		for x in range(here.x - 1, here.x + 2):
			if not Rect2i(Vector2i.ZERO, picture.get_size()).has_point(Vector2i(x, y)) or picture.get_pixel(x, y).a <= 0.5:
				return false
	return true

## The world y of the top row of `him` that shows anything.
static func _top_of(atlas: AtlasLibrary, him: Dictionary) -> float:
	var picture := BakedRegions.picture(atlas.page_image(ModelledFigure.ATLAS_GROUP), StringName(him.picture as String))
	return (him.rect as Rect2).position.y + (him.canvas as Node2D).global_position.y + picture.get_used_rect().position.y

## Where in the world an opaque pixel of `him` lies under an opaque one of `part`: nowhere if `part` is sorted behind him or is
## drawn before him on his own canvas.
##
## **A part level with his feet counts as covering him**, though the game may draw him over it: canvases at one y are drawn in
## the order they stand in the tree, and a man added after the part lies on top. The count does not lean on that order.
static func _hides(atlas: AtlasLibrary, part: Dictionary, him: Dictionary) -> Array[Vector2]:
	var hidden: Array[Vector2] = []
	var its := part.canvas as Node2D
	var his := him.canvas as Node2D
	if its == his or its.global_position.y < his.global_position.y:
		return hidden
	var over: Rect2 = part.rect
	if part.kind == &"band":
		over = over.intersection(part.band as Rect2)
	over.position += its.global_position
	var row_at := (part.rect as Rect2).position + its.global_position
	var man_at := (him.rect as Rect2).position + his.global_position
	var both := over.intersection(Rect2(man_at, (him.rect as Rect2).size))
	var row_shows := BakedRegions.picture(atlas.page_image(BarrierKit.PAGE), StringName(part.picture as String))
	var man_shows := BakedRegions.picture(atlas.page_image(ModelledFigure.ATLAS_GROUP), StringName(him.picture as String))
	for y in range(roundi(both.position.y), roundi(both.end.y)):
		for x in range(roundi(both.position.x), roundi(both.end.x)):
			var on_him := Vector2i((Vector2(x, y) - man_at).round())
			if him.mirrored:
				on_him.x = man_shows.get_width() - 1 - on_him.x
			if man_shows.get_pixelv(on_him).a > 0.5 and row_shows.get_pixelv(Vector2i((Vector2(x, y) - row_at).round())).a > 0.5:
				hidden.append(Vector2(x, y))
	return hidden
