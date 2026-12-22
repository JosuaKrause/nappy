class_name TrafficLight
extends ScenerySprite
## One signal head, standing on the corner of a junction and facing the arm it controls.
##
## It is the only thing in the game that tells the player when a main road is safe to cross, so
## it is held to the vocabulary's first rule — *the entity itself carries it* — rather than being
## a coloured dot: the head is drawn with its live lamp lit in the picture, and
## which lamp is lit is the whole message. There is no caret and no badge, because a signal is
## not a danger that changes over time; it is an instruction that is either given or not.
##
## Feet-anchored like everything else and added to the y-sorted layer, so she walks in front of a
## head on the near kerb and behind one on the far side of the junction.

## The modelled head, as a region of the `street_kit` page, for each of the four ways a head faces and
## each of its states (`_picture()`): `signal_<way>_<state>` of `art/illustrated/street-fixtures/`, 72 px
## high, with its lamp lit in the picture itself. `_enter_tree()`/`_exit_tree()` take and give back the
## page, matching `ClosureMarker`'s own pairing since both belong to the same group.
const PICTURES := "illustrated/street-fixtures/signal_%s_%s"
## The long shadow of the head facing `way`, `signal_<way>` of `art/illustrated/long-shadows/`: one for
## every state of a head, since a lamp's color moves it by at most 7 levels of 255 in two pixels.
const SHADOWS := "illustrated/long-shadows/signal_%s"
## Where the foot of each picture lies on it, in px from its top left corner: the middle of the post's
## base, which is the head's own position. The post stands left of centre in the picture of a head seen
## from the east and right of it in one seen from the west, where the visor reaches out on the other
## side. The north head has the one picture, its back, in every state.
const FEET: Dictionary[String, Vector2] = {
	"south": Vector2(10.0, 74.0),
	"east": Vector2(7.0, 80.0),
	"north": Vector2(10.0, 79.0),
	"west": Vector2(12.0, 80.0),
}
## Where the foot lies on a shadow picture, which is the same for all four.
const SHADOW_FOOT := Vector2(56.0, 4.0)
## The word of each lamp in a picture's name, by `_lamp()`'s answer; the power out is `DARK`.
const LAMP_WORDS: Array[String] = ["red", "amber", "green"]

## **The four pictures are the cue.** Four identical heads on one junction say nothing about which road
## each is stopping, so the head facing down the screen, at the driver of the traffic going up it, is
## drawn face-on; the two facing across it are drawn edge-on, the lamps at the side the head turns to;
## and the head facing up the screen, to the traffic coming down the spine, shows its back and no lamp at
## all. What a player sees of a head is *which street it means*, and the face-on head across the
## junction already carries the whole of that arm's message.

## The junction this head belongs to and which of its two arms it is showing. A head faces the
## traffic it stops, so one junction has up to four of them and each says something different.
var junction := Vector2i.ZERO
var arm_is_vertical := false
## Which way an edge-on head faces, so its visors point at the traffic they are stopping rather
## than away from it. Meaningless for a face-on one.
var _mirrored := false
## Whether this head faces up the screen, away from the camera, so only its back is drawn and no
## lamp is painted. Meaningless for an edge-on one.
var _faces_away := false

var signals: TrafficSignals
## The baked atlas pages this head draws from (`AtlasLibrary`), handed by the city before it is
## added; a head nobody handed one (a suite's) makes its own when it first enters the tree.
var _atlas: AtlasLibrary = null
## What the head and its lit lamp are drawn through (`TrafficLightDrawer`), handed by the city
## before the head is added, the same one to every head it stands; a head nobody handed one makes
## its own over its `_atlas` when it first enters the tree.
var drawer: TrafficLightDrawer = null

## Mounts the head at `at_junction`, drawing from `library` through `heads` and showing what `lights`
## says, before the city adds it. See `_atlas`, `drawer`, `junction` and `signals`.
func mount(library: AtlasLibrary, heads: TrafficLightDrawer, at_junction: Vector2i,
		lights: TrafficSignals) -> void:
	_atlas = library
	drawer = heads
	junction = at_junction
	signals = lights

func _ready() -> void:
	_shadow = GroundShadow.under(self, _atlas)
	if _shadow != null:
		_shadow.cast_picture(StringName(SHADOWS % _way()), -SHADOW_FOOT)

## The head's shadow, drawn from the shadow page (`GroundShadow`) as a child, or null while the
## library draws shadows as polygons (`--polygon-shadows`) and the head fills its own.
var _shadow: GroundShadow = null

## The oval a head fills under `--polygon-shadows`, where no shadow picture is drawn: a point of this
## radius, small enough to be one oval.
const SHADOW_RADIUS := 5.0

func _shadow_ovals() -> Array[Rect2]:
	return GroundShape.point(SHADOW_RADIUS).shadow_ovals(Vector2.ZERO)

func _enter_tree() -> void:
	if _atlas == null:
		_atlas = AtlasLibrary.new()
	if drawer == null:
		drawer = TrafficLightDrawer.new(_atlas)
	_atlas.acquire(&"street_kit")

func _exit_tree() -> void:
	_atlas.release(&"street_kit")

## Overrides ScenerySprite._apply_residence.
func _apply_residence(resident: bool) -> void:
	super._apply_residence(resident)
	set_process(resident and not _faces_away)

## Overrides ScenerySprite._scenery_bounds.
##
## The ground the head and its long shadow cover: the tallest picture reaches 80 px above the foot, the
## widest 12 px to its sides, and the shadow 56 px to the west and 53 to the south of it.
func _scenery_bounds() -> Rect2:
	return Rect2(global_position - Vector2(60, 86), Vector2(84, 142))

## `_lamp()`'s answer while the power is out: no lamp at all, which is what a dead light looks like
## and the whole of how the blackout reaches a signal head.
const DARK := -2

## What was drawn last, so a head redraws on the two or three frames a minute its lamp changes
## rather than on every frame of the day. The lights are the one piece of scenery in this city
## that animates, and there are four at every junction on the spine.
var _lit := -1

## **Where the head stands that faces `heading`** at `at_junction` of `lattice`, in px: the middle of the
## sidewalk tile against the curb at the driver's right, the first tile out of the junction box along
## `heading`, so the post stands on the sidewalk by the curb and not against the frontage. The box's edge
## along `heading` is the width of the street that crosses it; the road across is the one `heading` runs
## along. Tiles are not all one size, so the tile is found and its middle taken. `heading` is one of the
## four axis directions.
static func place_of(lattice: StreetLattice, at_junction: Vector2i, heading: Vector2) -> Vector2:
	var vertical := heading.x == 0.0
	var right := Vector2(-heading.y, heading.x)
	var half := lattice.cross_streets(vertical).width_px() * 0.5
	var curb := lattice.streets(vertical).road_px() * 0.5
	var grid := lattice.grid()
	var middle := grid.rect_of(lattice.box_rect(at_junction)).get_center()
	# Half a px past the box's edge and past the curb: inside the tile the head stands on.
	return grid.middle_of(grid.tile_at(middle - heading * (half + 0.5) + right * (curb + 0.5)))

## Points an edge-on head at the traffic it stops. `heading` is the way that traffic travels, so
## the visors have to face back down it.
func faces(heading: Vector2) -> void:
	arm_is_vertical = absf(heading.y) > 0.0
	_mirrored = heading.x > 0.0
	# Traffic heading down the screen is stopped by a head that looks back up it.
	_faces_away = heading.y > 0.0

func _process(_delta: float) -> void:
	# Nothing on the back of a head changes with the phase, so it never needs redrawing.
	if _faces_away:
		return
	var lit := _lamp()
	if lit != _lit:
		_lit = lit
		queue_redraw()

## 0 red, 1 amber, 2 green, or `DARK` with the power out. Amber belongs to the arm losing its
## green, so an arm that is neither green nor ambering is simply red — there is no separate
## red-amber.
func _lamp() -> int:
	if not signals:
		return 0
	if not signals.is_powered():
		return DARK
	if signals.green_for(junction, arm_is_vertical):
		return 2
	if signals.amber_for(junction, arm_is_vertical):
		return 1
	return 0

## The way the head faces, as the word its pictures carry: down the screen is south, up it is north, and
## an edge-on head faces the side it is mirrored to.
func _way() -> String:
	if arm_is_vertical:
		return "north" if _faces_away else "south"
	return "west" if _mirrored else "east"

## The region the head is drawn with now: its way and the lamp it shows. From the north it is the back,
## the same picture in every state.
func _picture() -> StringName:
	var way := _way()
	if _faces_away:
		return StringName(PICTURES % [way, "dark"])
	var lamp := _lamp()
	return StringName(PICTURES % [way, "dark" if lamp == DARK else LAMP_WORDS[lamp]])

func _draw() -> void:
	if not residence().is_resident():
		return
	if _shadow == null:
		for oval in _shadow_ovals():
			draw_colored_polygon(GroundShape.oval_outline(oval), Palette.SHADOW)
	drawer.draw_head(self, _picture(), FEET[_way()])
