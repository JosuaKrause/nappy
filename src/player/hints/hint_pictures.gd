class_name HintPictures
extends RefCounted
## **The one place that says which in-game picture each hint shows**, taken from where the street
## takes it so that the bubble over her shows the thing as she sees it in the street, not an icon in
## its likeness (speckled-elk #1811: "the graphics don't look like the in-game counterparts so that's
## very confusing"). A baked region of the atlas pages (a tree, a closed street's barriers and sign, the
## chalk mark, an event's silhouette); for the crosswalk alone, its stripes are a glyph of their own on
## the `ui` page in the crosswalk tile's colours, since the street's own tiles did not read at the
## bubble's size (inbox #1952 in woolly-plover: "the zebra crossing does not make a good glyph. is
## there a better way?"), and the pram standing on them is the pram's own region, as the bake draws
## it, so nothing in the picture is a copy of a thing in the street. The walk home's picture is that pram
## with the sleeping mark beside it, both the regions the street draws while the baby sleeps.
##
## **A subject wins**: the very thing a hint is about, handed as a `ThoughtPicture` (regions, back to
## front, each laid where it says), when the watcher has one: the barrier she is against and the door in
## sight, each over one canvas the way the badge lays a body and its wheels, and the thing she has seen
## ahead, which is shown as its thought picture, the part of it that is the lesson laid as the street
## lays it (the dog walker's dog, not the walker who makes no noise; three schoolchildren side by side;
## a cafe table with its sitter). With no subject, a hint has its fixed picture; a hint with neither has
## none (null) and no bubble goes up.
##
## *Proposed, not asked for*, open to the player's overturn: the park tree for the way back to the
## route, which has no single thing to show; the pram standing on a short band of bold stripes for
## using the crosswalk, and the crosswalk's stripes between their curbs with no pram for crossing the
## street, whose slim arrow lies on them in the pram's place (the pram under the arrow blurs into one
## shape at the bubble's size); and one glyph on every street, a signalled crossing on the main road
## included, since the glyph says *cross here* and not which crossing the street paints.

## The part of a closed street's barriers the bubble shows, on the picture of the ones at the lower end of a street running up the
## screen (`StreetFilling.barrier()`): the two across the road, lamp to lamp, and the sign behind them. The whole row, wall to wall,
## is too wide to read at the bubble's size.
const CLOSED_ROAD := Rect2(82.0, 1.0, 126.0, 78.0)
## How many panels of its fence a shut park's picture stands side by side.
const FENCE_PANELS := 3
## The part of the chalk mark's region the bubble shows: the paper boat and a pixel of margin round it.
## The region is larger, since the boat stands high in it, over the room her line takes once she has
## touched the mark.
const CHALK_DRAWING := Rect2(3.0, 3.0, 26.0, 21.0)
## How many times the chalk mark is laid, one over the other.
const CHALK_PASSES := 2
## The crosswalk glyphs, regions of the `ui` page, each drawn for the way its street runs on the
## screen: `UPRIGHT` where the street runs up the screen (she crosses it left or right), `STACKED`
## where it runs across it (she crosses it up or down). The stripes between their curbs, crossing the
## street's picture, and the short band the pram stands on, using the crosswalk's.
const CROSSWALK_UPRIGHT := &"ui/hint_crosswalk_upright"
const CROSSWALK_STACKED := &"ui/hint_crosswalk_stacked"
const CROSSWALK_BAND_UPRIGHT := &"ui/hint_crosswalk_band_upright"
const CROSSWALK_BAND_STACKED := &"ui/hint_crosswalk_band_stacked"
## Where the pram's own region stands on its band, centred across it: the line its lower edge is on, in
## the band's canvas, so its wheels lie on the stripes. The region has a few empty rows under the
## wheels and over the hood, and only empty ones lie over the top of the canvas. In profile on the
## upright band, from the front on the stacked one, as she pushes it across each.
const PRAM_FOOT_UPRIGHT := 39.0
const PRAM_FOOT_STACKED := 40.0
## The ways the pram faces on the two bands, `SixteenDirection`'s sectors east and south.
const PRAM_FACES_UPRIGHT := 0
const PRAM_FACES_STACKED := 4
## Where the sleeping mark stands beside the pram in the picture of the walk home: its canvas's corner from
## the pram's, over the pram's front and climbing away from it, the two z's a little into the pram's canvas.
const SLEEPING_MARK_AT := Vector2(30.0, -4.0)

var _atlas: AtlasLibrary

## `atlas` holds the pages the pictures are regions of (acquired by the bubble that lays them).
func _init(atlas: AtlasLibrary) -> void:
	_atlas = atlas

## The picture hint `kind` shows, over `subject` where the watcher has one, each layer as the atlas draws it;
## null where neither answers. `across` is the step across the street (`HintWatcher.across_the_street()`)
## for the two crosswalk hints, which lay the crosswalk glyph the way its street runs on the screen: up or
## down (the street runs across the screen) or left or right (it runs up the screen); zero, where none is
## known, lays it upright.
func of(kind: HintKind.Kind, subject: ThoughtPicture, across := Vector2i.ZERO) -> HintPicture:
	if not subject.is_empty():
		return _laid(subject)
	match kind:
		HintKind.Kind.WAY_TO_PARK, HintKind.Kind.BACK_TO_ROUTE:
			return _alone(TreePictures.region(0))
		HintKind.Kind.USE_ZEBRA:
			if across.y != 0:
				return _pram_on(CROSSWALK_BAND_STACKED, PRAM_FACES_STACKED, PRAM_FOOT_STACKED)
			return _pram_on(CROSSWALK_BAND_UPRIGHT, PRAM_FACES_UPRIGHT, PRAM_FOOT_UPRIGHT)
		HintKind.Kind.CROSS_STREET:
			return _alone(CROSSWALK_STACKED if across.y != 0 else CROSSWALK_UPRIGHT)
		HintKind.Kind.TURN_BACK:
			return _closure()
		HintKind.Kind.CHALK_MARK:
			return _chalk_mark()
		HintKind.Kind.HEAD_HOME:
			return _sleeping_pram()
	return null

## The parts of `subject`, back to front, each the region the atlas draws laid where the subject says;
## null where a region is not on the pages.
func _laid(subject: ThoughtPicture) -> HintPicture:
	var picture := HintPicture.new(subject.size())
	var names := subject.names()
	for i in names.size():
		var layer := _atlas.region(names[i])
		if layer == null:
			return null
		picture.with_layer(layer, subject.rect(i))
	return picture

## The region `name` alone at its own size; null where it is not on the pages.
func _alone(name: StringName) -> HintPicture:
	var layer := _atlas.region(name)
	if layer == null:
		return null
	return HintPicture.new(layer.get_size()).with_layer(layer, Rect2(Vector2.ZERO, layer.get_size()))

## The crosswalk's `band` with the pram's own region facing `sector` standing on it at its own size,
## centred across the band and its lower edge on the line `foot`, so the bubble's pram is the one she
## pushes.
func _pram_on(band: StringName, sector: int, foot: float) -> HintPicture:
	var ground := _atlas.region(band)
	var body := _atlas.region(StringName(PushingFigure.stroller_region(sector)))
	if ground == null or body == null:
		return null
	var at := Vector2((ground.get_size().x - body.get_size().x) * 0.5, foot - body.get_size().y)
	return HintPicture.new(ground.get_size()) \
			.with_layer(ground, Rect2(Vector2.ZERO, ground.get_size())) \
			.with_layer(body, Rect2(at, body.get_size()))

## The pram in profile with the sleeping mark beside it, as the street shows the baby asleep: the pram's own
## region and the mark that floats over it (`Stroller.BABY_ZZZ`), each at its own size.
func _sleeping_pram() -> HintPicture:
	var body := _atlas.region(StringName(PushingFigure.stroller_region(PRAM_FACES_UPRIGHT)))
	var mark := _atlas.region(StringName(Stroller.BABY_ZZZ))
	if body == null or mark == null:
		return null
	var pram := Rect2(Vector2(0.0, -minf(SLEEPING_MARK_AT.y, 0.0)), body.get_size())
	var zzz := Rect2(pram.position + SLEEPING_MARK_AT, mark.get_size())
	var whole := pram.merge(zzz)
	return HintPicture.new(whole.size) \
			.with_layer(body, pram) \
			.with_layer(mark, zzz)

## A closed street's barriers across the road with the sign behind them (`CLOSED_ROAD`).
func _closure() -> HintPicture:
	var barriers := _atlas.region(StreetFilling.barrier(true, false).picture())
	if barriers == null:
		return null
	return HintPicture.new(CLOSED_ROAD.size).with_layer(barriers, Rect2(-CLOSED_ROAD.position, barriers.get_size()))

## A shut park's fence, `FENCE_PANELS` panels edge to edge with the park's sign on the middle one, as `ParkFenceMarker` stands it:
## what a watcher whose barrier is that fence hands as its subject.
static func the_parks_fence() -> ThoughtPicture:
	var fence := ThoughtPicture.new()
	for i in FENCE_PANELS:
		fence.beside(ClosureMarker.FENCE_ACROSS, EventPictures.native_size(String(ClosureMarker.FENCE_ACROSS)))
	return fence.before_the_middle(ParkFenceMarker.MOUNTED_SIGN,
			EventPictures.native_size(String(ParkFenceMarker.MOUNTED_SIGN)))

## The chalk mark alone, the picture the game lays on the alley's floor, in the outline's near-black:
## chalk is off-white and cannot be seen on the bubble's paper, so the layer tint (a multiply) turns
## it to ink, laid twice because one pass at the chalk's own opacity is faint at the bubble's size.
## The picture is the mark's drawing and a pixel of margin (`CHALK_DRAWING`), so it is fitted and
## centred by the drawing and not by its empty border.
func _chalk_mark() -> HintPicture:
	var mark := _atlas.region(ContactPoint.MARK)
	if mark == null:
		return null
	var picture := HintPicture.new(CHALK_DRAWING.size)
	for i in CHALK_PASSES:
		picture.with_layer(mark, Rect2(-CHALK_DRAWING.position, mark.get_size()), Palette.OUTLINE)
	return picture
