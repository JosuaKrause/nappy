class_name LookSpec
extends RefCounted
## **How a row is drawn and what its drawing owes**, as one value: its picture, the warning picture
## it stands in while it warns, whether a shadow is put down under its body, how far behind it what
## it trails reaches, whether its own hold hides the whole of it, whether a rider of it may be the run's
## pelican, which sides of its band a guard stands on, and how many pictures of it there are. A row
## holds one (`EventDef.look()`); nothing changes it once it exists (a refinement returns a new
## value), so a row's copies share it by reference. `none()` is a row with no picture of its own.
##
## **One look per row, and every look is a thing rather than a category.** A picture names one
## look (`EventDef.Look`); the looks (`EventLooks.for_row()`) are handed this value and ask the live
## event the rest, since what a picture needs of its body, its field or its route is the event's to
## answer.

## The pictures a row standing in its warning is drawn in, whose largest decides whether its warning
## would stand in her view (`EventFootprints.warning_picture_size()`).
enum WarningPicture {
	## The guard's raised hand: every pursuer drawn standing in a warning that is not one of these.
	GUARD_ALERT,
	## The charging dog's alert.
	DOG_ALERT,
	## The alley robber's two alert frames.
	ROBBER_ALERT,
}

## The picture the row is drawn as, which is the silhouette its badge carries. Every visible row
## states its own; `tests/test_events_catalogue.gd` names the two that are legitimately invisible.
var _picture := EventDef.Look.NONE

## The picture a row standing in its warning is drawn in.
var _warning_picture := WarningPicture.GUARD_ALERT

## Whether a shadow is put down under its body. `true` for most rows; each that writes
## `casting_no_shadow()` says why beside it: `burst_water_main` is a crater sunk into the road,
## `burning_building` and `burnt_shell` are drawn on the building they stand against, the
## `squirrels` are a flock whose animals each put down a shadow of their own, the
## `schoolchildren` are a pack whose children each put down one, and the `repair_van`'s contact
## shadows are in its pictures. **The body and the collision are untouched**; this governs the
## shadow patch alone.
var _casts_a_shadow := true

## **How far behind its body, in px, it draws something it trails**, 0 for a look that trails
## nothing: the loose dog's slack lead (`EventCatalogue.LOOSE_LEAD_REACH`), the schoolchildren
## strung out behind their leader (`EventCatalogue.SCHOOLCHILDREN_TRAIL`) and the policeman running
## after the robber (`EventCatalogue.CHASE_TRAIL`). One value for all three,
## since what everything else asks of it is a distance: everything the row can put on the screen
## includes it (`EventFootprints.footprint_of()`), and the row is out of her sight only once its
## place is that much further than `Tuning.OUT_OF_SIGHT` from her (`EventDef.out_of_sight_beyond()`).
## Whether what trails is a lead or figures, and which way it lies, is the picture's
## (`EventPictures.trails_along_its_heading()`), drawn by the look the picture picks.
var _trails_behind := 0.0

## **Whether its own hold hides the whole of it**: `checkpoint_post`, one guard at an alley mouth
## and nothing else, who goes in with her (`EventFootprints.hidden_by_its_hold()`). A hut or a
## gate is a structure, drawn through its hold.
var _vanishes_into_its_hold := false

## **Whether a rider on it may be drawn as the pelican** (`EventSpawner.rolls_a_pelican()`): the
## cyclist, about one in 400 drawn as a pelican on the same bike. Only the picture changes.
var _may_be_a_pelican := false

## Which side or sides of a roadblock's band (`Look.ROADBLOCK`, `Look.CLOSING_ROADBLOCK`)
## `RoadblockLook._draw_roadblock()` posts a standing guard on: `-1`/`+1` in
## `guard_post_offset()`'s own reading of `side`, the same sign
## `_guard_side_toward()` and `EventBarrierPost.chaser_side()` use. `[-1, 1]` (both) is every row's
## default: the catalogue `roadblock` and every wall body inherit it unless something overrides it.
##
## **Two overrides, both the region wall's own.** A wall crossing stands three bodies (sidewalk,
## road, sidewalk), and a guard on both sides of all three would draw six
## (PLAYTEST-135 8): `SealPlanner.place_hard_on()` redrafts the middle one with the sides
## emptied, so the tarmac between the sidewalks draws none. A walled alley's two mouths would each
## draw two guards, one standing inside an alley she can never reach, so
## `RegionPlanner._alley_mouth_wall_body()` sets the one-element array naming the mouth's own
## street-facing side (`_alley_mouth_street_side()`).
##
## **Carried on the row, set on the placement**: nothing decides *which* side is which, so an
## override is a value written on a redraft at placement. What reads the sides is the
## roadblock's look when it draws the band and the barrier post when its guards leave (the side the
## far guard walks off from, which posts still have a man).
var _guard_sides: Array[int] = [-1, 1]

## **Whether the sky lights up as it goes off**: the escape city's explosion, a bright flash over the
## whole screen the moment its telegraph is over, wherever it is (`BlastLight`; minty-lemur #785).
## The light is all it changes: the field, the cost and the crater are the row's own either way.
var _flashes := false

## **Whether its picture is drawn only in its screen-edge badge, never in the world**: the escape
## city's explosion, whose mushroom of smoke the badge carries for a thing only ever heard on the
## street. The row states it, as it states its flash, so nothing asks which picture a row has to
## know whether that picture stands on the street.
var _only_in_its_badge := false

## **How many pictures of the same thing the look is drawn in**: 1 for every look but the repair
## van's, whose one row is drawn as a sewer, a cable or a power crew's van. Which of them a live
## event is drawn in is read off its tile (`variant_at()`) and held by the event
## (`EventInstance.picture_variant()`), so the same van is the same trade every time it streams in;
## the row keeps one look and one badge silhouette whatever it is drawn in.
var _variants := 1

## A row with no picture of its own: nothing is drawn for it.
static func none() -> LookSpec:
	return LookSpec.new()

## A row drawn as `picture`, casting a shadow, standing in the guard's raised hand while it warns,
## trailing nothing, drawn through its hold, ridden by no pelican, posting a guard on both sides.
static func of(picture: EventDef.Look) -> LookSpec:
	var spec := LookSpec.new()
	spec._picture = picture
	return spec

## The same look, standing in `picture` while it warns.
func warning_as(picture: WarningPicture) -> LookSpec:
	var spec := _copy()
	spec._warning_picture = picture
	return spec

## The same look with no shadow put down under its body.
func casting_no_shadow() -> LookSpec:
	var spec := _copy()
	spec._casts_a_shadow = false
	return spec

## The same look with a shadow put down under its body: a copy of a row that casts none, drawn where
## its shadow is wanted.
func casting_a_shadow() -> LookSpec:
	var spec := _copy()
	spec._casts_a_shadow = true
	return spec

## The same look drawing something it trails up to `reach` px behind its body.
func trailing(reach: float) -> LookSpec:
	var spec := _copy()
	spec._trails_behind = reach
	return spec

## The same look, its whole figure hidden while its hold has it.
func hiding_in_its_hold() -> LookSpec:
	var spec := _copy()
	spec._vanishes_into_its_hold = true
	return spec

## The same look, a rider of it drawn as the pelican about one time in 400.
func maybe_a_pelican() -> LookSpec:
	var spec := _copy()
	spec._may_be_a_pelican = true
	return spec

## The same look, the sky lighting up as it goes off.
func flashing_as_it_goes_off() -> LookSpec:
	var spec := _copy()
	spec._flashes = true
	return spec

## The same look, its picture drawn only in its screen-edge badge and nothing of it in the world.
func drawn_only_in_its_badge() -> LookSpec:
	var spec := _copy()
	spec._only_in_its_badge = true
	return spec

## The same look, drawn in one of `count` pictures of the same thing.
func in_variants(count: int) -> LookSpec:
	assert(count >= 1, "a look is drawn in at least one picture")
	var spec := _copy()
	spec._variants = count
	return spec

## The same look posting a guard on `sides` of its band (`-1`/`+1`), and on none for an empty list.
func guarded_on(sides: Array[int]) -> LookSpec:
	var spec := _copy()
	spec._guard_sides = sides.duplicate()
	return spec

## The picture it is drawn as, which is the silhouette its badge carries
## (`EventPictures.icon_for()`).
func picture() -> EventDef.Look:
	return _picture

## **Whether anything of it is drawn in the world**: not for a row with no picture
## (`EventDef.Look.NONE`), nor for one whose picture is drawn only in its screen-edge badge
## (`drawn_only_in_its_badge()`, the escape city's explosion). What a row puts on the street is
## measured only where this holds (`EventFootprints.box_of()`), so a badge's picture is never
## taken for a thing standing there, and only such a row owes a shape and, standing still, a body.
func is_drawn_in_the_world() -> bool:
	return _picture != EventDef.Look.NONE and not _only_in_its_badge

## The picture it stands in while it warns, whose largest decides whether its warning would stand
## in her view.
func warning_picture() -> WarningPicture:
	return _warning_picture

## Whether a shadow is put down under its body.
func casts_a_shadow() -> bool:
	return _casts_a_shadow

## How far behind its body, in px, it draws something it trails: 0 for a look that trails nothing.
func trails_behind() -> float:
	return _trails_behind

## Whether its own hold hides the whole of it: one guard at an alley mouth.
func vanishes_into_its_hold() -> bool:
	return _vanishes_into_its_hold

## Whether a rider of it may be the run's one pelican: the cyclist, which is the only row that
## draws from the run's pelican bag.
func may_be_drawn_as_a_pelican() -> bool:
	return _may_be_a_pelican

## Whether the sky lights up as it goes off: the escape city's explosion.
func flashes_as_it_goes_off() -> bool:
	return _flashes

## How many pictures of the same thing it is drawn in: 1 for every look but the repair van's.
func variants() -> int:
	return _variants

## **Which of its pictures a thing of this look standing on `tile` is drawn in**: a number from 0 to
## one under `variants()`, a hash of the tile spread so that neighbouring tiles differ, the same
## however often it is asked, so the same placement is the same picture every time it streams in and
## nothing is saved for it. 0 for a look with one picture, and no hash is worked out for it. The one
## place the reading is made: a live event holds its answer (`EventInstance.picture_variant()`).
func variant_at(tile: Vector2i) -> int:
	if _variants <= 1:
		return 0
	return _tile_hash(tile) % _variants

## The sides of its band a guard stands on, `-1`/`+1` (a copy: nothing changes the look's own).
func guard_sides() -> Array[int]:
	return _guard_sides.duplicate()

## **A deterministic whole number from a tile, spread so that neighbouring tiles differ**: the
## flock's spatial hash (`EventFlock._roll()`'s two multipliers), then a 32-bit finalizer. The
## multipliers alone change slowly down a north-south street (each tile south moves the flock's roll
## by a twenty-sixth), so neighbouring tiles there would draw the same picture. Kept to 32 bits at
## every step, so no product leaves a 64-bit int.
static func _tile_hash(tile: Vector2i) -> int:
	var mixed := (tile.x * 73856093 ^ tile.y * 19349663) & 0xFFFFFFFF
	for i in 2:
		mixed = ((mixed ^ (mixed >> 16)) * 0x45d9f3b) & 0xFFFFFFFF
	return mixed ^ (mixed >> 16)

func _copy() -> LookSpec:
	var spec := LookSpec.new()
	spec._picture = _picture
	spec._warning_picture = _warning_picture
	spec._casts_a_shadow = _casts_a_shadow
	spec._trails_behind = _trails_behind
	spec._vanishes_into_its_hold = _vanishes_into_its_hold
	spec._may_be_a_pelican = _may_be_a_pelican
	spec._guard_sides = _guard_sides.duplicate()
	spec._flashes = _flashes
	spec._only_in_its_badge = _only_in_its_badge
	spec._variants = _variants
	return spec
