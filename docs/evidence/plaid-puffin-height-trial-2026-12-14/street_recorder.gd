extends RefCounted
## Writes down every picture the game draws standing on the street, as a list of cards: which part of
## which atlas page, where in the world, and where its feet are, beside the feet it is sorted at. The
## count (`height_census.gd`) reads the cards, and `save()` writes them for the trial's own street.
##
## How high a pixel of a card is over the street, by what the card shows (`Card.rises`):
## - `up`: the card stands on one line of the ground, its feet: the pixel's rows over them;
## - `map`: the crowd's car, off the pictures `car_heights.py` read from its model;
## - `box`: any other vehicle, a wall `wall` rows high with a level roof behind it. A guess, since
##   those pictures carry no heights: 16 rows for the patrol car, 24 for a van or a truck;
## - `roof`: a building's roof, `wall` over the street at every pixel.
## The ground a pixel belongs to, as a row of the world (`ground_row()`), is its own row plus that height,
## so the higher of two pixels at one place is the one with the greater ground row.

const CAR_STEPS := 16.0

class Card extends RefCounted:
	var page := ""
	var source := Rect2()
	var rect := Rect2()
	var mirrored := false
	var tint := Color.WHITE
	var foot := 0.0
	var rises := "up"
	var wall := 0.0
	var heights: Image = null
	var picture: Image = null

	## The texel of the page shown at `at`, or (-1, -1) outside the card.
	func texel(at: Vector2) -> Vector2i:
		if not rect.has_point(at):
			return Vector2i(-1, -1)
		var share := (at - rect.position) / rect.size
		if mirrored:
			share.x = 1.0 - share.x
		return Vector2i((source.position + share * source.size).floor())

	func alpha_at(at: Vector2) -> float:
		var spot := texel(at)
		if spot.x < 0 or picture == null:
			return 0.0
		return picture.get_pixelv(spot.clamp(Vector2i.ZERO, picture.get_size() - Vector2i.ONE)).a * tint.a

	func ground_row(at: Vector2) -> float:
		match rises:
			"map":
				var spot := texel(at) - Vector2i(source.position)
				return at.y + heights.get_pixelv(spot.clamp(Vector2i.ZERO,
						heights.get_size() - Vector2i.ONE)).r * 255.0 / CAR_STEPS
			"box":
				return minf(foot, at.y + wall)
			"roof":
				return at.y + wall
			"round":
				return _on_the_round_base(at)
		return foot

	## The row of a statue or a fountain: what stands in the middle stands at the middle, and the rest
	## is its round base, as high as `wall`, whose near side stands on the circle's near edge.
	func _on_the_round_base(at: Vector2) -> float:
		var across := at.x - rect.get_center().x
		var over := at.y + wall
		if absf(across) <= PILLAR and over < foot:
			return foot
		var radius := Prop.MONUMENT_FOOTING_RADIUS
		return minf(over, foot + sqrt(maxf(radius * radius - across * across, 0.0)))

## One thing the game sorts as a whole: what it is, the row it is sorted at and its place in the tree,
## and its cards in the order it draws them.
class Thing extends RefCounted:
	var kind := ""
	var id := 0
	var row := 0.0
	var place := 0
	var cards: Array[Card] = []
	var box := Rect2()

	func add(card: Card) -> void:
		box = card.rect if cards.is_empty() else box.merge(card.rect)
		cards.append(card)

	## Whether every card stands on the one line the thing is sorted at, so that no rule of height can
	## draw it otherwise against another such thing.
	func is_plain() -> bool:
		for card in cards:
			if card.rises != "up" or absf(card.foot - row) > 0.5:
				return false
		return true

## What the events are made to draw through: it paints as the game's does and writes each picture down.
class Scribe extends EventDrawer:
	var cards := {}
	var passes := {}
	var sheet: Callable

	func _note(canvas: CanvasItem, picture: String, rect: Rect2, source: Rect2, foot: float,
			mirrored: bool, tint: Color) -> void:
		var key := canvas.get_instance_id()
		if int(passes.get(key, -1)) != Engine.get_process_frames():
			passes[key] = Engine.get_process_frames()
			cards[key] = [] as Array[Card]
		var texture := EventPictures.drawn(_atlas, picture)
		var card := Card.new()
		sheet.call(card, texture)
		if source.has_area():
			card.source = Rect2(card.source.position + source.position, source.size)
		var lift := Sprites.base_transform_of(canvas).origin
		card.rect = Rect2(rect.position + lift, rect.size)
		card.foot = foot
		card.mirrored = mirrored
		card.tint = tint
		card.set_meta(&"picture", picture)
		var list: Array = cards[key]
		list.append(card)

	## Overrides EventDrawer.stand.
	func stand(canvas: CanvasItem, picture: String, foot: Vector2, size := Vector2.ZERO,
			mirrored := false, colour := Color.WHITE) -> void:
		super.stand(canvas, picture, foot, size, mirrored, colour)
		var extent := size if size != Vector2.ZERO else EventPictures.native_size(picture)
		_note(canvas, picture, Sprites.standing_rect(foot, extent), Rect2(), foot.y, mirrored, colour)

	## Overrides EventDrawer.paint.
	func paint(canvas: CanvasItem, picture: String, rect: Rect2, colour := Color.WHITE) -> void:
		super.paint(canvas, picture, rect, colour)
		_note(canvas, picture, rect, Rect2(), 0.0, false, colour)

	## Overrides EventDrawer.paint_band.
	func paint_band(canvas: CanvasItem, picture: String, whole: Rect2, band: Rect2) -> void:
		super.paint_band(canvas, picture, whole, band)
		var texels := EventPictures.native_size(picture) / whole.size
		_note(canvas, picture, band, Rect2((band.position - whole.position) * texels,
				band.size * texels), 0.0, false, Color.WHITE)

## What a building's front and roof are painted through while a street is written down.
class FrontScribe extends FrontDrawer:
	var cards := {}
	var sheet: Callable

	## Overrides FrontDrawer.paint.
	func paint(canvas: CanvasItem, picture: StringName, at: Vector2, colour := Color.WHITE) -> void:
		super.paint(canvas, picture, at, colour)
		_note(canvas, picture, Rect2(at, _atlas.region(picture).get_size()), false, colour)

	## Overrides FrontDrawer.stand.
	func stand(canvas: CanvasItem, picture: StringName, foot: Vector2, mirrored := false) -> void:
		super.stand(canvas, picture, foot, mirrored)
		_note(canvas, picture, Sprites.standing_rect(foot, _atlas.region(picture).get_size()), mirrored,
				Color.WHITE)

	func _note(canvas: CanvasItem, picture: StringName, rect: Rect2, mirrored: bool,
			tint: Color) -> void:
		var card := Card.new()
		sheet.call(card, _atlas.region(picture))
		card.rect = rect
		card.mirrored = mirrored
		card.tint = tint
		var list: Array = cards.get_or_add(canvas.get_instance_id(), [])
		list.append(card)

## How high the statue's lower step and the fountain's rim are, and half the width of what stands in the
## middle of either, read off their pictures.
const STATUE_STEP := 6.0
const FOUNTAIN_RIM := 9.0
const PILLAR := 10.0

const CAR_WALL := 16.0
const VAN_WALL := 24.0

var atlas := AtlasLibrary.new()
var scribe: Scribe
var fronts: FrontScribe
## The kinds among what stands on the street that have no card here, so that no count has them, by how
## many times one was near the view.
var unread := {}
var _heard := {}
var _pages := {}
var _page_names := {}
var _car_heights := {}

func _init(heights_folder: String) -> void:
	for group: StringName in [&"crowd", &"events", &"buildings", &"shadows", &"mother", &"father",
			&"stroller", &"street_kit", &"decoration"]:
		atlas.acquire(group)
	scribe = Scribe.new(atlas)
	scribe.sheet = _fill
	fronts = FrontScribe.new(atlas)
	fronts.sheet = _fill
	for view: String in ["side", "front", "back", "front_diagonal", "back_diagonal"]:
		_car_heights[view] = Image.load_from_file(heights_folder.path_join("car_%s_height.png" % view))

## The page and the part of it `texture` is, written on `card`.
func _fill(card: Card, texture: AtlasTexture) -> void:
	var page := texture.atlas
	var key := page.get_rid()
	if not _pages.has(key):
		var image := page.get_image()
		if image.is_compressed():
			image.decompress()
		_pages[key] = image
		_page_names[key] = page.resource_path.get_file().get_basename()
	card.page = _page_names[key]
	card.picture = _pages[key]
	card.source = texture.region

func _stood(region: StringName, at: Vector2, mirrored := false, tint := Color.WHITE,
		size := Vector2.ZERO) -> Card:
	var texture := atlas.region(region)
	var card := Card.new()
	_fill(card, texture)
	card.rect = Sprites.standing_rect(at, size if size != Vector2.ZERO else texture.get_size())
	card.mirrored = mirrored
	card.tint = tint
	card.foot = at.y
	return card

## Has every event drawn on the street draw through the scribe, the ones that came since included.
func listen_to(entities: Node) -> void:
	for child in entities.get_children():
		if child is EventInstance:
			var look: EventLook = child.get("_look")
			if look != null and look.get("_drawer") != scribe:
				look.set("_drawer", scribe)
				(child as EventInstance).queue_redraw()
				for slice: Node2D in look.get("_slices") if look is SpreadLook else []:
					slice.queue_redraw()
		elif _is_an_events_part(child) and not _heard.has(child.get_instance_id()):
			# Drawn before its event was made to draw through the scribe, or about to be.
			_heard[child.get_instance_id()] = true
			(child as Node2D).queue_redraw()

## Everything that stands on the street within `view`, in the order the game draws it.
func things_in(city: City, player: Stroller, view: Rect2) -> Array[Thing]:
	var found: Array[Thing] = []
	var entities := city.layers().node(DrawLayer.Layer.ENTITIES)
	var place := 0
	for child in entities.get_children():
		place += 1
		var node := child as Node2D
		if node == null or not node.is_visible_in_tree():
			continue
		if not (node is Building) and not view.grow(140.0).has_point(node.global_position):
			continue
		var thing := Thing.new()
		thing.id = node.get_instance_id()
		thing.row = node.global_position.y
		thing.place = place
		_write_down(thing, node, player)
		if thing.cards.is_empty():
			if not (node is EventInstance or _is_an_events_part(node)):
				unread[thing.kind] = int(unread.get(thing.kind, 0)) + 1
		elif thing.box.intersects(view):
			found.append(thing)
	if player.get_parent() != entities and found.all(func(t: Thing) -> bool: return t.kind != "her"):
		push_error("she is not among the entities")
	found.sort_custom(func(a: Thing, b: Thing) -> bool:
		return a.row < b.row if a.row != b.row else a.place < b.place)
	return found

## A node of an event's own beside the event's: a slice of what is long, a guarded
## roadblock's band with the guards posted at it, the guard who walks off.
func _is_an_events_part(node: Node) -> bool:
	return node is SpreadLook.Slice or node is RoadblockLook.RoadblockBand \
			or node is RoadblockLook.FarGuard

func _write_down(thing: Thing, node: Node2D, player: Stroller) -> void:
	var at := node.global_position
	thing.kind = _kind_of(node)
	if node == player:
		_write_her(thing, player, at)
	elif node is CrowdAgent:
		_write_the_crowd(thing, node as CrowdAgent, at)
	elif node is Building:
		_write_a_building(thing, node as Building)
	elif node is EventInstance or _is_an_events_part(node):
		_write_an_event(thing, node, at)
	elif node is Prop:
		_write_a_prop(thing, node as Prop, at)
	elif node is ParkFigure:
		_write_a_park_figure(thing, node as ParkFigure, at)
	elif node is ClosureMarker:
		_write_a_closure(thing, node as ClosureMarker, at)
	elif node is QuayLantern:
		thing.kind = "quay lantern"
		thing.add(_stood(QuayLantern.LANTERN, at))
	elif node is QuayRail:
		_write_the_rail(thing, node as QuayRail, at, player.global_position)
	elif node is TrafficLight:
		thing.kind = "signal"
		var up: bool = node.get("arm_is_vertical")
		var away: bool = node.get("_faces_away")
		var head := TrafficLight.HEAD_BACK if up and away else (TrafficLight.HEAD if up
				else TrafficLight.HEAD_SIDE)
		thing.add(_stood(head, at, bool(node.get("_mirrored")) and not (up and away)))

## What a node is, by its script's class, for one this does not know how to read.
func _kind_of(node: Node2D) -> String:
	var script: Script = node.get_script()
	if script == null:
		return "%s called %s" % [node.get_class(), str(node.name).rstrip("0123456789").get_slice("@", 1) \
				if "@" in str(node.name) else str(node.name).rstrip("0123456789")]
	return str(script.get_global_name()) if script.get_global_name() != &"" \
			else "%s called %s" % [node.get_class(), node.name]

func _write_a_park_figure(thing: Thing, figure: ParkFigure, at: Vector2) -> void:
	thing.kind = "person in a park"
	var flip: bool = figure.get("_flip")
	if figure.pose() == ParkPeople.Pose.SITTING:
		thing.add(_stood(ParkPeople.BENCH, at, flip))
	if not figure.is_gone():
		thing.add(_stood(ParkPeople.body_of(figure.pose()), at, flip, figure.coat()))

## A panel of a closed street's barrier, or what lies in the street behind it: a wreck is as deep as a car,
## its height a guess, and the rest is read as standing.
func _write_a_closure(thing: Thing, marker: ClosureMarker, at: Vector2) -> void:
	var piece: int = marker.get("_piece")
	var across: bool = marker.get("_across")
	var kind: int = marker.get("_kind")
	thing.kind = "closed street's barrier"
	if piece == ClosureMarker.Piece.TOWER:
		thing.kind = "closed street's crane tower"
		var tower := _stood(ClosureMarker.tower_picture(kind, across), at)
		tower.rect = ClosureMarker.tower_rect(kind)
		tower.rect.position += at
		thing.add(tower)
	elif piece == ClosureMarker.Piece.CAUSE:
		var picture := ClosureMarker.cause_picture(kind, across)
		if picture == &"":
			thing.kind = "closed street with nothing in it"
			return
		thing.kind = "closed street's " + (RoadClosure.Kind.keys()[kind] as String).to_lower()
		var card := _stood(picture, at + ClosureMarker.cause_feet(kind, across))
		if kind == RoadClosure.Kind.CRASH:
			card.rises = "box"
			card.wall = CAR_WALL
		thing.add(card)
	else:
		var span: float = marker.get("_span")
		var rise: float = marker.get("_rise")
		var name := ClosureMarker.FENCE_ACROSS if across else ClosureMarker.FENCE_ALONG
		var size := atlas.region(name).get_size()
		var card := _stood(name, at + Vector2(0.0, 0.0 if across else -rise), false, Color.WHITE,
				Vector2(span, size.y) if across else Vector2(size.x, span))
		card.foot = at.y
		thing.add(card)

## The segments of the rail near her, each standing on the posts' foot line.
func _write_the_rail(thing: Thing, rail: QuayRail, at: Vector2, near: Vector2) -> void:
	thing.kind = "quay rail"
	var size := atlas.region(QuayRail.RAIL).get_size()
	for segment in ceili(float(rail.get("_length")) / size.x):
		var west := at.x + size.x * segment
		if absf(west - near.x) > 400.0:
			continue
		var card := _stood(QuayRail.RAIL, at)
		card.rect = Rect2(Vector2(west, at.y - QuayRail.FOOT_IN_PICTURE), size)
		thing.add(card)

func _write_her(thing: Thing, player: Stroller, at: Vector2) -> void:
	thing.kind = "her and the stroller"
	var gait := clampf(player.velocity.length() / Tuning.WALK_SPEED, 0.0, 1.6)
	var pose := player.pose(gait)
	var her := Card.new()
	_fill(her, pose.mother_texture() as AtlasTexture)
	her.rect = Sprites.standing_rect(at, her.source.size)
	her.foot = at.y
	her.mirrored = pose.mirrored
	if player.is_carrying():
		thing.add(her)
		return
	var pram := Card.new()
	_fill(pram, pose.pram_texture() as AtlasTexture)
	pram.rect = Sprites.standing_rect(at + pose.pram_offset, pose.pram_size)
	pram.foot = at.y + pose.pram_offset.y
	pram.mirrored = pose.mirrored
	if player.facing_direction().y < 0.0:
		thing.add(pram)
		thing.add(her)
	else:
		thing.add(her)
		thing.add(pram)

func _write_the_crowd(thing: Thing, agent: CrowdAgent, at: Vector2) -> void:
	var look: AgentLook = agent.get("_look")
	var drawn := look.picture(agent.velocity())
	var flip := drawn.y == 1
	if look is CarLook:
		thing.kind = "car"
		var view: String = CarLook.VIEW_BY_SECTOR[drawn.x]
		var foot := at + CarLook.body_anchor(view, agent.heading())
		var bob := Vector2(0.0, look.bob())
		for layer: Dictionary in [CarLook.BODY_BY_VIEW, CarLook.TRIM_BY_VIEW, CarLook.WHEELS_BY_VIEW]:
			var wheels := layer == CarLook.WHEELS_BY_VIEW
			var card := _stood(StringName(layer[view] as String), foot if wheels else foot + bob, flip,
					agent.clothing_colour() if layer == CarLook.BODY_BY_VIEW else Color.WHITE)
			card.rises = "map"
			card.heights = _car_heights[view]
			card.set_meta(&"view", view)
			thing.add(card)
		return
	thing.kind = "walker"
	var figure: WalkerFigure = look.get("_figure")
	for layer: String in ["body", "trim"]:
		var card := _stood(figure._region(layer, drawn.x, drawn.z),
				at + Vector2(0.0, WalkerFigure.BELOW_THE_GROUND_POINT), EightDirection.is_mirrored(drawn.x),
				agent.clothing_colour() if layer == "body" else Color.WHITE)
		card.foot = at.y
		thing.add(card)

func _write_a_building(thing: Thing, building: Building) -> void:
	thing.kind = "building"
	var size := Vector2(building.columns(), building.wall_tiles() + building.roof_tiles()) * Building.TILE
	var wall := float(building.wall_tiles() * Building.TILE)
	var corner := building.global_position - Vector2(size.x * 0.5, size.y)
	var roof := Card.new()
	roof.rect = Rect2(corner, Vector2(size.x, size.y - wall))
	roof.rises = "roof"
	roof.wall = wall
	var front := Card.new()
	front.rect = Rect2(corner + Vector2(0.0, size.y - wall), Vector2(size.x, wall))
	front.foot = building.global_position.y
	thing.add(roof)
	thing.add(front)

func _write_a_prop(thing: Thing, prop: Prop, at: Vector2) -> void:
	thing.kind = "prop " + (Prop.Kind.keys()[prop.kind()] as String).to_lower()
	var variant: int = prop.get("_variant")
	match prop.kind():
		Prop.Kind.TREE:
			thing.add(_stood(TreePictures.region(variant), at, absi(variant) % 4 < 2, Color.WHITE,
					TreePictures.drawn_size(variant, prop.get("_scale_factor"))))
		Prop.Kind.STREET_TREE:
			thing.add(_stood(TreePictures.region(variant), at, absi(variant) % 4 < 2, Color.WHITE,
					TreePictures.street_tree_size(variant)))
		Prop.Kind.PLAYGROUND_FRAME:
			thing.add(_stood(Prop.SWING_FRAME, at))
		Prop.Kind.BOLLARD:
			thing.add(_stood(Prop.BOLLARD, at))
		Prop.Kind.SACK:
			thing.add(_stood(Prop.SACK, at))
		Prop.Kind.SACK_PILE:
			thing.add(_stood(Prop.SACK_PILE, at))
		Prop.Kind.STATUE, Prop.Kind.FOUNTAIN:
			var statue := prop.kind() == Prop.Kind.STATUE
			var card := _stood(Prop.STATUE if statue else Prop.FOUNTAIN, at + Prop._MONUMENT_FOOT)
			card.foot = at.y
			card.rises = "round"
			card.wall = STATUE_STEP if statue else FOUNTAIN_RIM
			thing.add(card)

const CARS: Array[EventDef.Look] = [EventDef.Look.POLICE_CAR, EventDef.Look.BURNT_OUT_CAR]
const VANS: Array[EventDef.Look] = [EventDef.Look.DELIVERY_VAN, EventDef.Look.FIRE_ENGINE,
	EventDef.Look.ICE_CREAM_VAN, EventDef.Look.LORRY, EventDef.Look.UNMARKED_VAN,
	EventDef.Look.RIOT_VAN, EventDef.Look.ARMY_TRUCK, EventDef.Look.MOVING_VAN, EventDef.Look.REPAIR_VAN]

func _write_an_event(thing: Thing, node: Node2D, at: Vector2) -> void:
	var event := node as EventInstance
	var part := ""
	if event == null:
		var look: WeakRef = node.get("_look")
		var owner: EventLook = look.get_ref()
		if owner == null:
			return
		event = owner.get("event")
		part = ", a slice" if node is SpreadLook.Slice else ", a part"
	if event == null or event.is_gone():
		return
	thing.kind = "event " + event.row_id() + part
	var spec: LookSpec = (event.get("_look") as EventLook).get("_look")
	var picture := spec.picture()
	var birds := event.birds() if picture == EventDef.Look.BIRDS else ([] as Array[EventFlock.Bird])
	var notes := (scribe.cards.get(node.get_instance_id(), []) as Array).duplicate()
	if node is SpreadLook.Slice and node.get("_front") != null:
		notes.append_array(scribe.cards.get((node.get("_front") as Node).get_instance_id(), []) as Array)
	for note: Card in notes:
		var card := Card.new()
		card.page = note.page
		card.source = note.source
		card.picture = note.picture
		card.mirrored = note.mirrored
		card.tint = note.tint
		card.rect = Rect2(note.rect.position + at, note.rect.size)
		card.foot = note.foot + at.y
		for bird in birds:
			if absf(bird.at().x - note.rect.get_center().x) < 0.01 \
					and absf(bird.at().y - bird.lift() - note.foot) < 0.01:
				card.foot = bird.at().y + at.y
		if picture in CARS or picture in VANS:
			card.rises = "box"
			card.wall = CAR_WALL if picture in CARS else VAN_WALL
		thing.add(card)

# ------------------------------------------------------------------ a street written down ---

## What is drawn within `view` as one JSON text: the things in the game's order with their cards, and the
## shadows on the street. Buildings are written cell by cell, which needs them to have drawn through
## `fronts` (`paint_the_fronts()`, a frame before).
func save(things: Array[Thing], city: City, view: Rect2) -> String:
	var out := {"view": _four(view), "things": [], "shadows": []}
	for thing in things:
		var written := {"kind": thing.kind, "row": thing.row, "cards": []}
		var cards := thing.cards
		if thing.kind == "building":
			cards = _cells_of(instance_from_id(thing.id) as Building)
		for card in cards:
			if not card.rect.intersects(view) or card.page.is_empty():
				continue
			var line := {"page": card.page, "source": _four(card.source), "rect": _four(card.rect),
				"foot": snappedf(card.foot, 0.001), "rises": card.rises}
			if card.mirrored:
				line["mirrored"] = true
			if card.tint != Color.WHITE:
				line["tint"] = card.tint.to_html()
			if card.wall > 0.0:
				line["wall"] = card.wall
			if card.has_meta(&"view"):
				line["view"] = card.get_meta(&"view")
			(written["cards"] as Array).append(line)
		(out["things"] as Array).append(written)
	for node: Node in city.find_children("*", "Node2D", true, false):
		if node is GroundShadow and (node as Node2D).is_visible_in_tree():
			_write_a_shadow(out["shadows"], node as GroundShadow, view)
	return JSON.stringify(out)

func _write_a_shadow(into: Array, shadow: GroundShadow, view: Rect2) -> void:
	var name: StringName = shadow.get("_picture")
	var pieces: Array[Rect2] = []
	if name != &"":
		pieces.append(Rect2(shadow.get("_picture_at") as Vector2, atlas.region(name).get_size()))
	else:
		name = GroundShape.SHADOW_OVAL_PICTURE
		pieces.assign(shadow.get("_ovals") as Array)
	for piece in pieces:
		piece.position += shadow.global_position
		if piece.intersects(view):
			into.append({"source": _four(atlas.region(name).region), "rect": _four(piece)})

## Has every building redraw through `fronts`, so that the next frame writes its cells down.
func paint_the_fronts(city: City) -> void:
	fronts.cards.clear()
	for building in city.buildings():
		building.set("_front_drawer", fronts)
		building.queue_redraw()

func _cells_of(building: Building) -> Array[Card]:
	var cells: Array[Card] = []
	var wall := float(building.wall_tiles() * Building.TILE)
	for card: Card in fronts.cards.get(building.get_instance_id(), []):
		var on_the_roof := card.rect.end.y <= -wall + 0.5
		card.rect.position += building.global_position
		card.foot = building.global_position.y
		if on_the_roof:
			card.rises = "roof"
			card.wall = wall
		cells.append(card)
	for child in building.get_children():
		if child is Building.RoofObject and int(child.get("duct_links")) < 0:
			var unit := child as Node2D
			var card := _stood(unit.get("texture_key"), unit.global_position, false, Color.WHITE,
					atlas.region(unit.get("texture_key")).get_size() * unit.scale)
			card.foot = unit.global_position.y + wall
			cells.append(card)
	return cells

func _four(rect: Rect2) -> Array:
	return [snappedf(rect.position.x, 0.001), snappedf(rect.position.y, 0.001),
		snappedf(rect.size.x, 0.001), snappedf(rect.size.y, 0.001)]
