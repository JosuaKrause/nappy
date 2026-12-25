class_name TrafficLight
extends CrossingLight
## One signal head, standing on the corner of a junction and facing the arm it controls.
##
## It is the light the cars of that arm stop at, and she can read it too; the one that speaks to her
## at a crossing of the main road is `WalkLight`. It is held to the vocabulary's first rule — *the
## entity itself carries it* — rather than being a coloured dot: the head is drawn with its live lamp
## lit in the picture, and which lamp is lit is the whole message. There is no caret and no badge,
## because a signal is not a danger that changes over time; it is an instruction that is either given
## or not.
##
## Feet-anchored like everything else and added to the y-sorted layer, so she walks in front of a
## head on the near kerb and behind one on the far side of the junction.

## The modelled head, as a region of the `street_kit` page, for each of the four ways a head faces and
## each of its states (`_picture()`): `signal_<way>_<state>` of `art/illustrated/street-fixtures/`, 72 px
## high, with its lamp lit in the picture itself.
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

## Which of its junction's two arms this head is showing. A head faces the
## traffic it stops, so one junction has up to four of them and each says something different.
var arm_is_vertical := false
## Which way an edge-on head faces, so its visors point at the traffic they are stopping rather
## than away from it. Meaningless for a face-on one.
var _mirrored := false
## Whether this head faces up the screen, away from the camera, so only its back is drawn and no
## lamp is painted. Meaningless for an edge-on one.
var _faces_away := false

## Overrides ScenerySprite._scenery_bounds.
##
## The ground the head and its long shadow cover: the tallest picture reaches 80 px above the foot, the
## widest 12 px to its sides, and the shadow 56 px to the west and 53 to the south of it.
func _scenery_bounds() -> Rect2:
	return Rect2(global_position - Vector2(60, 86), Vector2(84, 142))

## Points an edge-on head at the traffic it stops. `heading` is the way that traffic travels, so
## the visors have to face back down it.
func faces(heading: Vector2) -> void:
	arm_is_vertical = absf(heading.y) > 0.0
	_mirrored = heading.x > 0.0
	# Traffic heading down the screen is stopped by a head that looks back up it.
	_faces_away = heading.y > 0.0

## Nothing on the back of a head changes with the phase, so it never needs redrawing.
##
## Overrides CrossingLight._shows_its_lamp.
func _shows_its_lamp() -> bool:
	return not _faces_away

## 0 red, 1 amber, 2 green, or `DARK` with the power out. Amber belongs to the arm losing its
## green, so an arm that is neither green nor ambering is simply red — there is no separate
## red-amber.
##
## Overrides CrossingLight._lamp.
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
##
## Overrides CrossingLight._picture.
func _picture() -> StringName:
	var way := _way()
	if _faces_away:
		return StringName(PICTURES % [way, "dark"])
	var lamp := _lamp()
	return StringName(PICTURES % [way, "dark" if lamp == DARK else LAMP_WORDS[lamp]])

## Overrides CrossingLight._foot.
func _foot() -> Vector2:
	return FEET[_way()]

## Overrides CrossingLight._shadow_picture.
func _shadow_picture() -> StringName:
	return StringName(SHADOWS % _way())

## Overrides CrossingLight._foot_on_shadow.
func _foot_on_shadow() -> Vector2:
	return SHADOW_FOOT
