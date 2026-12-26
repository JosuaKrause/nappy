class_name EventFootprints
extends RefCounted
## **Where a row's pictures and body stand, measured off the pictures themselves**: the box its
## picture fills, everything it can put on the screen, its solid footprint, the posted roadblock
## guard's feet and his warning picture. Static and stateless, so the spawner and the scheduler ask
## it of a row before any instance exists, and an instance asks it of its own row with the street it stands
## on (`EventInstance.drawn_box()`). Where a body stands and which way it lies is `BodyStance`'s.
##
## Everything here reads the row's data and `EventPictures`' measurements; nothing reads a look or an
## instance's drawing, so siting and drawing agree because both read this one class.

## The box a row's own picture fills standing on its feet at the origin — `drawn_box_of()` before an
## instance exists, and without the run a spread covers, which only an instance's own street decides.
## Empty for a row that draws nothing of its own in the world (`LookSpec.is_drawn_in_the_world()`:
## no picture, or the explosion's, drawn only in its badge). A vehicle rendered from a model says how
## big it is taken to be (`ModelledVehicle.standing_size()`), whatever canvas it is drawn on, and a parked one is the
## longest and highest it may be as its ground's table has it (`VehicleFootprint.seen_from_the_side()`), until it
## stands on a street (`parked_box_of()`).
static func box_of(row: EventDef) -> Rect2:
	if not row.look().is_drawn_in_the_world():
		return Rect2()
	if not row.body().vehicles().is_empty():
		var size := Vector2.ZERO
		for vehicle in row.body().vehicles():
			size = size.max(VehicleFootprint.seen_from_the_side(vehicle))
		# Of one with its back in a house the street shows what stands on the sidewalk.
		if row.sidewalk_lane() == EventDef.Pavement.AGAINST_THE_BUILDING:
			size.x = minf(size.x, row.lattice().streets(true).sidewalk_px())
		return _standing_box(row.picture(), size)
	var modelled := EventPictures.modelled_vehicle(row.picture())
	if modelled != null:
		return _standing_box(row.picture(), modelled.standing_size())
	if EventPictures.icon_for(row.picture()).is_empty():
		return Rect2()
	return _standing_box(row.picture(), EventPictures.stands_as(row.picture()))

## The box a picture of `look` of `size` fills at the origin: on its feet, bottom-centre, or
## round its middle for a look whose picture is registered there (the crater, a hole rather than a
## thing standing; `EventPictures.is_registered_on_its_middle()`, the picture table's own fact).
static func _standing_box(look: EventDef.Look, size: Vector2) -> Rect2:
	if EventPictures.is_registered_on_its_middle(look):
		return Rect2(-size * 0.5, size)
	return Rect2(-size.x * 0.5, -size.y, size.x, size.y)

## The box, in an instance's own space, that what a row draws roughly fills: its own picture
## (`box_of()`) standing on its feet at the origin, stretched along the run a
## spread or a rank standing along its street (`BodySpec.along_its_street()`) covers on a
## street laid down the screen (`spread_vertical`) or
## across it, and grown by the wheel of a flock, and for the man a van lets out for a passer-by by where the
## passer-by he holds stands beside him. An empty box for a row that draws nothing of its own
## (`Look.NONE`). Not pixel-exact — no halo, no badge, no bob, the view a mover is drawn in this frame
## aside — and it does not need to be: `EncounterWatch` asks only whether most of it is in view.
static func drawn_box_of(row: EventDef, spread_vertical: bool) -> Rect2:
	var box := box_of(row)
	if not box.has_area():
		return Rect2()
	var size := box.size
	box = _with_the_drop(row, box)
	var half := row.body().drawn_width() * 0.5
	var lies := row.body().lies()
	if lies == BodySpec.Lie.SPREAD and spread_vertical:
		box = box.merge(Rect2(-size.x * 0.5, -half, size.x, half * 2.0))
	elif lies == BodySpec.Lie.SPREAD or lies == BodySpec.Lie.ALONG:
		box = box.merge(Rect2(-half, -size.y, half * 2.0, size.y))
	if row.is_a_flock():
		box = box.grow(row.flock().spread())
	if row.is_after_a_passer_by():
		# The passer-by he walks back with, from where the walker stood to beside him.
		box = box.merge(EventPictures.held_passer_by_box(row.pursuit().take().contact()))
	return box

## **The box a parked vehicle's picture fills where it stands**, round its middle as the origin (`stance`): the ground it
## covers on its street and its roof over that, so on a street running up it is as narrow as the vehicle is wide and
## reaches from its near end to the roof of its far one. Its canvas's margins, its mirrors among them, are a few px more.
static func parked_box_of(stance: BodyStance) -> Rect2:
	var loop := stance.street_loop()
	if loop != null:
		var box := Rect2()
		for part in loop.parts():
			var canvas := Rect2(-part.middle(), EventPictures.native_size(part.pictures()[0]))
			box = canvas if not box.has_area() else box.merge(canvas)
		return box
	var high := 0.0
	for vehicle in stance.row().body().vehicles():
		high = maxf(high, VehicleFootprint.of(vehicle).high_as_seen())
	var ground := stance.footprint()
	if stance.row().body().fills_as() != &"":
		# Its picture reaches as far over its ground as its canvas does.
		var above := stance.filling_picture().middle().y
		high = maxf(0.0, above - (stance.center().y - ground.position.y))
	return Rect2(ground.position - stance.center(), ground.size).grow_side(SIDE_TOP, high)

## **Everything a row can put on the screen**, standing on its feet at the origin, whichever way it
## faces: the union of every picture its look can draw (`EventPictures.family_sources()` — a cyclist
## coming down the screen draws its front view, not the side view its badge shows) wherever it can
## stand (the picture of a car that drives is lowered over its body, `_picture_drop_of()`), its body
## shadow (a disc of its shape's radius at its feet) and the long one of a man drawn from a model
## (`ModelledFigure.shadow_box()`) or of a vehicle that drives, each way it can head (`ModelledVehicle.shadow_box()`),
## what is drawn all round its feet (`EventPictures.drawn_round_its_feet()`), what it trails (`LookSpec.trails_behind()`: the
## loose dog's lead, a strip east and west of its feet; a pack strung out behind its leader or the
## policeman behind the robber, any way round it, `EventPictures.trails_along_its_heading()`), the bob and the excitement halo's rim (`EntityHalo.HALO_MARGIN`). What a thing arriving from off screen is placed
## wholly outside the camera's view by (`SpawnSiting.just_out_of_sight()`), so nothing of it
## shows on the frame it exists (inbox #598 in olive-hedgehog). And for a row that can be marked —
## anything with a field or a lethal reach — the danger caret above its feet at its tallest
## (`EventPictures.largest_mark_rect()`), which stands well above the picture. **And what it leaves
## where it goes off** (`EventDef.leaves_behind()`, the escape's explosion's crater), which comes
## the moment it goes off, so a thing created out of her sight leaves nothing in her view either.
## Empty for a row with no picture that leaves nothing. A row whose picture is drawn only in its
## badge (the explosion) has that picture counted as though it stood at its feet, which only makes
## a check that it is out of sight stricter.
static func footprint_of(row: EventDef) -> Rect2:
	var box := _own_footprint_of(row)
	var left := row.left_behind()
	if left == null:
		return box
	var its := _own_footprint_of(left)
	return its if not box.has_area() else box.merge(its)

## `footprint_of()` with room all round for what the step a thing takes on the tick it is made, before it is first
## drawn (`EventManager`'s own step), brings nearer beyond the room the footprint has already: what a place it comes
## to out of her sight is worked out with, so that a fast one is not in her view on its first frame. The step is a
## tick's seconds, `Engine.time_scale` over the ticks a second, at its fastest, with the bob of that step.
##
## **No more than that**: somebody walking away from a pursuer is gained on by 51 px a second, so every pixel here
## is a fiftieth of a second more between the badge and the day-3 dog, whose half second the player approved.
static func arriving_footprint_of(row: EventDef) -> Rect2:
	var box := footprint_of(row)
	if not box.has_area():
		return box
	var step := maxf(row.speed(), row.chase_speed()) * Engine.time_scale / float(Engine.physics_ticks_per_second)
	var bob := absf(sin(step * EventPictures.BOB_PER_PX)) * EventPictures.BOB_HEIGHT
	return box.grow(maxf(step + bob - _ROOM_FOR_BOB_AND_RIM, 0.0))

## The room `footprint_of()` keeps all round a picture, for its bob and the excitement halo's rim.
const _ROOM_FOR_BOB_AND_RIM := EventPictures.BOB_HEIGHT + EntityHalo.HALO_MARGIN

## `footprint_of()` without what the row leaves behind: everything its own look can put on the
## screen.
static func _own_footprint_of(row: EventDef) -> Rect2:
	var box := Rect2()
	var any := false
	var figures := EventPictures.modelled(row.picture())
	# One whose look draws it smaller while it arrives is put down by that size and not by all its pictures can fill.
	var arrives := Vector2.ZERO if row.waits_for_her() else EventPictures.arrives_as(row.picture())
	if arrives != Vector2.ZERO:
		figures = []
		box = _standing_box(row.picture(), arrives)
		any = true
	for figure in figures:
		var his := wherever_he_stands(row, figure.box())
		box = his if not any else box.merge(his)
		any = true
	var round_its_feet := EventPictures.drawn_round_its_feet(row.picture(), row.look().trails_behind())
	if round_its_feet.has_area():
		box = round_its_feet if not any else box.merge(round_its_feet)
		any = true
	for kit in BarrierKit.drawn_as(row.picture()):
		var its := Rect2(-kit.middle(), EventPictures.native_size(kit.picture()))
		box = its if not any else box.merge(its)
		any = true
	for picture in _pictures_of(row):
		var size := EventPictures.native_size(picture)
		if size.x <= 0.0 or size.y <= 0.0:
			continue
		var one := _standing_box(row.picture(), size)
		box = one if not any else box.merge(one)
		any = true
	if not any:
		return box_of(row)
	box = _with_the_drop(row, box)
	if row.look().casts_a_shadow() and row.ground_shape() != null:
		var r := row.body().half_along_its_street(false) if row.has_a_body() else row.ground_shape().rounding_radius()
		box = box.merge(Rect2(-r, -r, r * 2.0, r * 2.0))
	var trail := row.look().trails_behind()
	if trail > 0.0 and EventPictures.trails_along_its_heading(row.picture()):
		box = box.grow(trail)
	else:
		trail = 0.0
	for figure in figures:
		box = box.merge(wherever_he_stands(row, figure.shadow_box()).grow(trail))
	var vehicle := EventPictures.modelled_vehicle(row.picture())
	if vehicle != null and row.drives():
		for sector in GroundShadow.WAYS.size():
			var heading := Vector2.from_angle(TAU * float(sector) / float(GroundShadow.WAYS.size()))
			box = box.merge(vehicle.shadow_box(sector, row.vehicle_ground().southern_reach(heading)))
	# Room for the bob and the rim of the picture, and for the step it takes on the tick it is made, before
	# it is first drawn (`EventManager`'s own step), which is shorter than the two together and is what the
	# long shadow needs of it. The danger caret's rectangle gets the same room all round, since the step
	# brings it nearer her as it does the rest.
	box = box.grow(_ROOM_FOR_BOB_AND_RIM)
	if row.has_a_field() or row.ends_the_day():
		box = box.merge(_with_the_drop(row, EventPictures.largest_mark_rect().grow(_ROOM_FOR_BOB_AND_RIM)))
	return box

## `box`, of somebody `row` draws from a model (`EventPictures.modelled()`), at every place he is drawn at from
## the row's own: on it, for a man who is the event; beside the hut, for a checkpoint's guard, whichever way its
## doorway is (`hut_guard_beside()`); and for a roadblock's also at each of its posts, whichever way the band lies
## (`guard_post_offset()`).
static func wherever_he_stands(row: EventDef, box: Rect2) -> Rect2:
	match row.picture():
		EventDef.Look.CHECKPOINT_HUT:
			return _moved(box, hut_guard_beside(Vector2i.DOWN)).merge(_moved(box, hut_guard_beside(Vector2i.RIGHT)))
		EventDef.Look.ROADBLOCK, EventDef.Look.CLOSING_ROADBLOCK:
			var all := box
			for vertical: bool in [false, true]:
				for side: int in [-1, 1]:
					all = all.merge(_moved(box, guard_post_offset(vertical, side)))
			return all
	return box

static func _moved(box: Rect2, by: Vector2) -> Rect2:
	return Rect2(box.position + by, box.size)

## Every picture `row` can be drawn in: its look's family, or for a vehicle that stands those of the vehicles it may be.
static func _pictures_of(row: EventDef) -> Array[String]:
	if not BarrierKit.drawn_as(row.picture()).is_empty():
		return []
	if row.body().vehicles().is_empty():
		return EventPictures.family_sources(row.picture())
	var found: Array[String] = []
	for vehicle in row.body().vehicles():
		var kit := VehicleKit.of(vehicle)
		for way in kit.headings():
			found.append(kit.body(way))
	return found

## The furthest below its own node a row's picture is ever drawn: a car's body reach, pointed
## straight down the screen, and its look's largest canvas margin (`EventLook.body_anchor()`); zero
## for every other row, whose pictures stand on the node. `footprint_of()` and `drawn_box_of()` add it.
static func _picture_drop_of(row: EventDef) -> float:
	if not EventPictures.is_anchored_over_its_body(row.picture()) or row.ground_shape() == null:
		return 0.0
	var margins := EventPictures.canvas_margins(row.picture())
	var margin := 0.0
	for view: String in margins:
		margin = maxf(margin, float(margins[view]))
	return row.ground_shape().reach() + margin

## `box` and the same box lowered by `_picture_drop_of(row)`, together: every place between the
## two a picture can stand as its heading turns.
static func _with_the_drop(row: EventDef, box: Rect2) -> Rect2:
	var drop := _picture_drop_of(row)
	if drop <= 0.0:
		return box
	return box.merge(Rect2(box.position + Vector2(0.0, drop), box.size))

# ------------------------------------------------------------------- the body ---

## **A row's solid footprint**, its origin at the row's own: one piece per `BodySpec.pieces()`
## entry — one at the origin carrying its shape for every row that declares none, a car per
## piece for the crash — each offset along the street's axis by the piece's own reading of
## whichever picture is in use, its spine along the stance's (`BodyStance.spine_along()`, asked
## with `heading`, which only a car that drives lies along). Laid out by
## `BodyStance.pieces_at()` round the origin, the layout the blocked record
## (`EventSpawner.footprint_of()`) takes through `BodyStance.pieces()`, so the body and the
## record are one solid. The physics body (`EventBody.go_down()`) comes from here.
static func solid_footprint_of(stance: BodyStance, heading: Vector2) -> Footprint:
	var footprint := Footprint.new()
	for piece in stance.pieces_at(Vector2.ZERO, heading):
		footprint.add(piece.ground_shape(), piece.center(), piece.axis())
	return footprint

# ------------------------------------------------------------ the guard post ---

## `+1` or `-1`: which side of a band laid along `vertical`'s axis the offset `toward` falls on,
## across it. Level with the band's own line counts as `+1`.
static func guard_side_toward(vertical: bool, toward: Vector2) -> int:
	var across := toward.x if vertical else toward.y
	return -1 if across < 0.0 else 1

## How far from the middle of its row a roadblock's man stands: to either side of one that lies down the screen, in the
## place the army's wire on the ground leaves for him, and above and below one that lies across it, where he is
## `EventPictures.GUARD_STANDS_POSTED_AS` tall and his head stays clear of the barriers' foot.
##
## **They decide how late she may still turn and run**: the further out he stands, the nearer he is to her as he sets off.
const GUARD_POST_BESIDE := 23.0
const GUARD_POST_BEHIND := 32.0
const GUARD_POST_BEFORE := EventPictures.GUARD_STANDS_POSTED_AS.y + 2.0

## **Where a posted roadblock guard's feet stand relative to the band's centre: beside it, never
## over it** (PLAYTEST-135 2), on `side`: level with its middle to the east or west where the row lies down
## the screen (`vertical`), and behind or before its middle where it lies across. The signs stand further along the row. The
## same for the police's and the army's.
static func guard_post_offset(vertical: bool, side: int) -> Vector2:
	if vertical:
		return Vector2(signf(side) * GUARD_POST_BESIDE, 0.0)
	return Vector2(0.0, GUARD_POST_BEFORE if side > 0 else -GUARD_POST_BEHIND)

## Which way a posted guard faces: straight out from the barrier on his own side, towards where she
## would come from — so the turn to face her the frame the near one notices her is still a turn.
static func guard_post_heading(vertical: bool, side: int) -> Vector2:
	var outward := Vector2.RIGHT if vertical else Vector2.DOWN
	return outward * (-1.0 if side < 0 else 1.0)

# ---------------------------------------------------------------- the warning ---

## The largest of a row's warning pictures (`LookSpec.warning_picture()`): what the dog
## (`EventPictures.CHARGING_DOG_WARNS_AS`) and the robber are taken to fill (`EventPictures.ROBBER_WARNS_AS`), or what the guard is with his hand raised
## (`EventPictures.GUARD_WARNS_AS`) for anyone else drawn standing in a warning.
static func warning_picture_size(look: LookSpec) -> Vector2:
	match look.warning_picture():
		LookSpec.WarningPicture.ROBBER_ALERT:
			return EventPictures.ROBBER_WARNS_AS
		LookSpec.WarningPicture.DOG_ALERT:
			return EventPictures.CHARGING_DOG_WARNS_AS
	return EventPictures.GUARD_WARNS_AS

## The world rect a roadblock's guard fills with his hand raised, standing at the post on `her` side
## of a band at `band_at` laid along `vertical` — what his warning draws
## (`RoadblockLook`), standing on his feet.
static func warning_guard_rect(vertical: bool, band_at: Vector2, her: Vector2) -> Rect2:
	return raised_hand_rect(band_at
			+ guard_post_offset(vertical, guard_side_toward(vertical, her - band_at)))

## The world rect a man on foot fills drawn standing on `feet` with his hand raised
## (`EventPictures.GUARD_WARNS_AS`): a roadblock's guard warning at his post, a checkpoint's at his
## (`CheckpointController`), and a man a vehicle lets out (`EventInstance._would_stand_in_her_view()`).
static func raised_hand_rect(feet: Vector2) -> Rect2:
	var size := EventPictures.GUARD_WARNS_AS
	return Rect2(feet - Vector2(size.x * 0.5, size.y), size)

## **Which way a checkpoint hut standing at `at` on `map` has its doorway**: facing the carriageway,
## read off `WorldMap.pavement_inward()` at the tile it stands on rather than stored, since the
## placement never turns. It is the geometry every other row that cares which way a pavement faces
## asks — `EventDef.Pavement.AGAINST_THE_BUILDING`'s own facing is `-pavement_inward`, and the
## doorway faces the carriageway for the same reason a lorry backing into a yard faces out of the
## wall behind it. `Vector2i.DOWN` (south) off a pavement or on no map, the harmless default open
## ground gets.
static func hut_doorway(map: WorldMap, at: Vector2) -> Vector2i:
	if map == null:
		return Vector2i.DOWN
	var inward := map.pavement_inward(map.world_to_tile(at))
	if inward != Vector2i.ZERO:
		return -inward
	return Vector2i.DOWN

## The sidewalk a hut with `doorway` stands on (`hut_doorway()`), which says which of the kit's booths it is
## (`BarrierKit.booth()`).
static func hut_place(doorway: Vector2i) -> SidewalkFilling.Place:
	match doorway:
		Vector2i.UP:
			return SidewalkFilling.Place.LOWER
		Vector2i.RIGHT:
			return SidewalkFilling.Place.LEFT
		Vector2i.LEFT:
			return SidewalkFilling.Place.RIGHT
	return SidewalkFilling.Place.UPPER

## **Where a checkpoint hut's guard stands, from the hut's own place**, for a hut whose doorway is `doorway`
## (`hut_doorway()`): on the boards laid for him, before its front on a street running up and beside it on one running
## across, where the boom's cabinet stands before the upper one's front. Where `CheckpointLook` draws him and where his
## raised hand stands (`EventInstance.its_guards_feet()`).
static func hut_guard_beside(doorway: Vector2i) -> Vector2:
	return Vector2(HUT_GUARD_BESIDE, 0.0) if doorway.x == 0 else Vector2(0.0, HUT_GUARD_BEFORE)

## How far from a checkpoint hut's own place its guard stands (`hut_guard_beside()`), in px: beside it, and before its front, near
## enough to it that whoever walks past on the sidewalk of the crossing street walks in front of him.
const HUT_GUARD_BESIDE := 22.0
const HUT_GUARD_BEFORE := 15.0
