class_name BuildingRooms
extends RefCounted
## The modelled rooms of the escape's building, each a whole picture laid under her with what hangs or stands
## toward the eye laid over her, and no tiles: the two hallways and the two stairwells. `InteriorScene` makes it, says which part is which room, and
## tells it the light it lays over the building; where she may walk is the map's and nothing here changes it.
##
## **What is under her** is on the buildings layer: the room, the fire's light on it and the smoke. The hallway's
## hanging lamp is over everything, as what hangs from a ceiling is (`DrawLayer.Layer.OVERHEAD`). **The rails toward
## the eye stand on the floor and sort by their feet with her**, among the entities: each has its foot below the
## flight it stands before, so it is over whoever walks there. The flames, which the fire's own look draws
## (`FireLook`), sort by the fire's foot: before the upper flight's rail, behind the lower one's, over her where she
## comes down to them and behind her where she comes up from below.
##
## **The fire keeps its own colors.** The building's light is multiplied over everything in it, and in the
## stairwells it is red, so what shines by itself wears the inverse of that light (`own_light()`).

## The atlas group of every picture here, held while the building stands (`InteriorScene`).
const GROUP := &"escape_rooms"
const _FOLDER := "illustrated/escape-rooms/"

## Where a stairwell's picture begins, from its first tile's corner, in px.
const _STAIRWELL_CORNER := Vector2(23.0, -48.0)
## Where on the burning stairwell's picture its parts begin.
const _RAIL_UPPER_CORNER := Vector2(9.0, 132.0)
const _RAIL_LOWER_CORNER := Vector2(42.0, 388.0)
const _SMOKE_CORNER := Vector2(7.0, 10.0)
const _SPARKS_CORNER := Vector2(155.0, 219.0)
## Where a hallway's picture begins, from its first tile's corner, and where on it the haze under its ceiling does.
const _HALLWAY_CORNER := Vector2(-9.0, -82.0)
const _HAZE_CORNER := Vector2(9.0, 6.0)
## The rows the two rails stand on, from the stairwell's first tile: the end of the upper flight and of the lower one,
## with the fire's foot between them.
const _UPPER_RAIL_FOOT := 9.0 * Tuning.TILE_SIZE
const _LOWER_RAIL_FOOT := 18.0 * Tuning.TILE_SIZE

const _PICTURES_A_SECOND := 10.0
const _SMOKE_PICTURES := 16
## How much larger than its pictures the smoke is drawn: its forms are soft, and its page a quarter of what it would be.
const _SMOKE_SCALE := 2.0
const _SPARKS_PICTURES := 16
const _HAZE_PICTURES := 16
## The haze drifts: each of its pictures stands as long as three of the fire's.
const _STEPS_A_HAZE := 3

## The fire's color, as it falls on her.
const _FIRELIGHT := Color(1.0, 0.56, 0.20)
## How much of it falls on her where it is brightest. Where that is, from the first tile of the stairwell and of the
## hallway beside it, whose light comes through the stairs' opening, and how far off it is down to a third, in px.
const _FIRELIGHT_ON_HER := 0.75
const _FIRE_MIDDLE := Vector2(246.0, 332.0)
const _FIRE_REACH := 105.0
const _OPENING := Vector2(16.0, 84.0)
const _OPENING_REACH := 90.0

var _world: WorldContext
var _atlas: AtlasLibrary
var _sprites: Array[Sprite2D] = []
## What the fire lights, its strength going up and down with it, and what adds that light to what it lies on.
var _lit_by_the_fire: Array[Sprite2D] = []
var _added := CanvasItemMaterial.new()
var _smoke: Sprite2D = null
var _sparks: Sprite2D = null
var _haze: Sprite2D = null
## Where the fire's light falls from, each a place and how far it reaches.
var _shines_from: Dictionary[Vector2, float] = {}
## What a window's flash changes, each by the name of its dark picture.
var _flashing: Dictionary[Sprite2D, String] = {}
var _burning_for := 0.0

func _init(world: WorldContext, atlas: AtlasLibrary) -> void:
	_world = world
	_atlas = atlas
	_added.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

## Lays the stairwell whose first tile's corner is at `corner`, burning or not.
func lay_stairwell(corner: Vector2, burning: bool) -> void:
	var at := corner + _STAIRWELL_CORNER
	var upper := corner.y + _UPPER_RAIL_FOOT
	var lower := corner.y + _LOWER_RAIL_FOOT
	if not burning:
		_lay("stairwell", at)
		_stand("stairwell_rails", at, lower)
		return
	_lay("stairwell_burning", at)
	_light(_lay("stairwell_burning_firelight", at))
	_smoke = _lay("smoke_0", at + _SMOKE_CORNER)
	_smoke.scale = Vector2.ONE * _SMOKE_SCALE
	_smoke.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_stand("stairwell_burning_rail_upper", at + _RAIL_UPPER_CORNER, upper)
	_light(_stand("stairwell_burning_rail_upper_firelight", at + _RAIL_UPPER_CORNER, upper))
	_stand("stairwell_burning_rail_lower", at + _RAIL_LOWER_CORNER, lower)
	_light(_stand("stairwell_burning_rail_lower_firelight", at + _RAIL_LOWER_CORNER, lower))
	_sparks = _stand("sparks_0", at + _SPARKS_CORNER, lower)
	_shines_from[corner + _FIRE_MIDDLE] = _FIRE_REACH

## Lays the hallway whose first tile's corner is at `corner`: the top one, the ceiling down across it, or the lower
## one, whose west end the fire behind the stairs' opening lights.
func lay_hallway(corner: Vector2, top: bool) -> void:
	var at := corner + _HALLWAY_CORNER
	var name := "hallway_top" if top else "hallway_lower"
	_flashing[_lay(name, at)] = name
	_flashing[_hang("chandelier", at, Vector2.ZERO, DrawLayer.Layer.OVERHEAD)] = "chandelier"
	if top:
		return
	_light(_lay("hallway_lower_firelight", at))
	_haze = _lay("haze_0", at + _HAZE_CORNER)
	_shines_from[corner + _OPENING] = _OPENING_REACH

## Shows the hallways in the light of a flash behind their windows, all of them at once, or dark again.
func flash(is_lit: bool) -> void:
	for sprite: Sprite2D in _flashing:
		sprite.texture = _picture(_flashing[sprite] + ("_flash" if is_lit else ""))

## The color something wears to show its own under `light`, the color the building lays over everything.
static func own_light(light: Color) -> Color:
	return Color(1.0 / light.r, 1.0 / light.g, 1.0 / light.b)

## Moves the fire on by `delta` seconds, under the building's `light`.
func burn(delta: float, light: Color) -> void:
	if _shines_from.is_empty():
		return
	_burning_for += maxf(delta, 0.0)
	var step := int(_burning_for * _PICTURES_A_SECOND)
	var own := own_light(light)
	if _haze != null:
		_haze.texture = _picture("haze_%d" % (step / _STEPS_A_HAZE % _HAZE_PICTURES))
		_haze.self_modulate = own
	_smoke.texture = _picture("smoke_%d" % (step % _SMOKE_PICTURES))
	_sparks.texture = _picture("sparks_%d" % (step % _SPARKS_PICTURES))
	_smoke.self_modulate = own
	_sparks.self_modulate = own
	var strength := _flicker(_burning_for)
	for lit in _lit_by_the_fire:
		lit.self_modulate = Color(own.r * strength, own.g * strength, own.b * strength)

## The color the fire's light gives somebody standing at `at`, over the building's `light`: white far from it.
func firelight_on(at: Vector2, light: Color) -> Color:
	var share := 0.0
	for from: Vector2 in _shines_from:
		var off := at.distance_to(from) / _shines_from[from]
		share = maxf(share, _FIRELIGHT_ON_HER * _flicker(_burning_for) * exp(-off * off))
	if share < 0.01:
		return Color.WHITE
	return Color(1.0 + share * _FIRELIGHT.r / light.r, 1.0 + share * _FIRELIGHT.g / light.g,
			1.0 + share * _FIRELIGHT.b / light.b)

## Takes every picture out of the world, once nobody comes back into the building.
func take_down() -> void:
	for sprite in _sprites:
		sprite.queue_free()
	_sprites.clear()
	_lit_by_the_fire.clear()
	_smoke = null
	_sparks = null
	_haze = null
	_shines_from.clear()
	_flashing.clear()

## How bright the fire's light is at `seconds`: it breathes slowly and never jumps.
static func _flicker(seconds: float) -> float:
	return 1.0 + 0.10 * sin(TAU * 0.9 * seconds) + 0.06 * sin(TAU * 1.7 * seconds + 1.0) \
			+ 0.04 * sin(TAU * 3.1 * seconds + 2.0)

func _picture(name: String) -> AtlasTexture:
	return _atlas.region(StringName(_FOLDER + name))

## Lays picture `name` under her with its upper left corner at `at`.
func _lay(name: String, at: Vector2) -> Sprite2D:
	return _hang(name, at, Vector2.ZERO, DrawLayer.Layer.BUILDINGS)

## Stands picture `name` on the row `foot`, by which it sorts with her and with everything else on the floor.
func _stand(name: String, at: Vector2, foot: float) -> Sprite2D:
	return _hang(name, Vector2(at.x, foot), Vector2(0.0, at.y - foot), DrawLayer.Layer.ENTITIES)

func _hang(name: String, at: Vector2, offset: Vector2, layer: int) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.name = name.to_pascal_case()
	sprite.texture = _picture(name)
	sprite.centered = false
	sprite.position = at
	sprite.offset = offset
	_world.add_entity(sprite, layer)
	_sprites.append(sprite)
	return sprite

## Has `sprite` add its light to what it lies on, as strong as the fire is.
func _light(sprite: Sprite2D) -> void:
	sprite.material = _added
	_lit_by_the_fire.append(sprite)
