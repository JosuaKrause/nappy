class_name BuildingRooms
extends RefCounted
## The modelled rooms of the escape's building, each a whole picture laid under her with what hangs or stands
## toward the eye laid over her, and no tiles. `InteriorScene` makes it, says which part is which room, and
## tells it the light it lays over the building; where she may walk is the map's and nothing here changes it.
##
## **What is under her** is on the buildings layer: the room, the fire's light on it and the smoke. **What is
## over her** is on the overhangs, under every mark: the rails toward the eye. That layer is y-sorted here,
## so the flames, which the fire's own look draws (`FireLook`), stand by their feet before the upper flight's
## rail and behind the lower one's.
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
## The rows the two rails stand on, from the stairwell's first tile: the landing the fire burns on lies between.
const _UPPER_RAIL_FOOT := 9.0 * Tuning.TILE_SIZE
const _LOWER_RAIL_FOOT := 18.0 * Tuning.TILE_SIZE

const _PICTURES_A_SECOND := 10.0
const _SMOKE_PICTURES := 16
const _SPARKS_PICTURES := 16

## The fire's color, as it falls on her.
const _FIRELIGHT := Color(1.0, 0.56, 0.20)
## How much of it falls on her at the fire's middle, and how far off it is down to a third, in px.
const _FIRELIGHT_ON_HER := 0.75
const _FIRELIGHT_REACH := 105.0
## The middle of the fire, from the stairwell's first tile, and how high on her its light is measured.
const _FIRE_MIDDLE := Vector2(246.0, 312.0)
const _HER_MIDDLE := Vector2(0.0, -20.0)

var _world: WorldContext
var _atlas: AtlasLibrary
var _sprites: Array[Sprite2D] = []
## What the fire lights, its strength going up and down with it, and what adds that light to what it lies on.
var _lit_by_the_fire: Array[Sprite2D] = []
var _added := CanvasItemMaterial.new()
var _smoke: Sprite2D = null
var _sparks: Sprite2D = null
var _fire_at := Vector2.INF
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
	_stand("stairwell_burning_rail_upper", at + _RAIL_UPPER_CORNER, upper)
	_light(_stand("stairwell_burning_rail_upper_firelight", at + _RAIL_UPPER_CORNER, upper))
	_stand("stairwell_burning_rail_lower", at + _RAIL_LOWER_CORNER, lower)
	_light(_stand("stairwell_burning_rail_lower_firelight", at + _RAIL_LOWER_CORNER, lower))
	_sparks = _stand("sparks_0", at + _SPARKS_CORNER, lower)
	_fire_at = corner + _FIRE_MIDDLE

## The color something wears to show its own under `light`, the color the building lays over everything.
static func own_light(light: Color) -> Color:
	return Color(1.0 / light.r, 1.0 / light.g, 1.0 / light.b)

## Moves the fire on by `delta` seconds, under the building's `light`.
func burn(delta: float, light: Color) -> void:
	if not _fire_at.is_finite():
		return
	_burning_for += maxf(delta, 0.0)
	var step := int(_burning_for * _PICTURES_A_SECOND)
	_smoke.texture = _picture("smoke_%d" % (step % _SMOKE_PICTURES))
	_sparks.texture = _picture("sparks_%d" % (step % _SPARKS_PICTURES))
	var own := own_light(light)
	_smoke.self_modulate = own
	_sparks.self_modulate = own
	var strength := _flicker(_burning_for)
	for lit in _lit_by_the_fire:
		lit.self_modulate = Color(own.r * strength, own.g * strength, own.b * strength)

## The color the fire's light gives somebody standing at `at`, over the building's `light`: white far from it.
func firelight_on(at: Vector2, light: Color) -> Color:
	if not _fire_at.is_finite():
		return Color.WHITE
	var off := (at + _HER_MIDDLE).distance_to(_fire_at) / _FIRELIGHT_REACH
	var share := _FIRELIGHT_ON_HER * _flicker(_burning_for) * exp(-off * off)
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
	_fire_at = Vector2.INF

## How bright the fire's light is at `seconds`: it breathes slowly and never jumps.
static func _flicker(seconds: float) -> float:
	return 1.0 + 0.10 * sin(TAU * 0.9 * seconds) + 0.06 * sin(TAU * 1.7 * seconds + 1.0) \
			+ 0.04 * sin(TAU * 3.1 * seconds + 2.0)

func _picture(name: String) -> AtlasTexture:
	return _atlas.region(StringName(_FOLDER + name))

## Lays picture `name` under her with its upper left corner at `at`.
func _lay(name: String, at: Vector2) -> Sprite2D:
	return _hang(name, at, Vector2.ZERO, DrawLayer.Layer.BUILDINGS)

## Stands picture `name` over her, its foot on the row `foot`, by which it sorts among what is over her.
func _stand(name: String, at: Vector2, foot: float) -> Sprite2D:
	return _hang(name, Vector2(at.x, foot), Vector2(0.0, at.y - foot), DrawLayer.Layer.OVERHANGS)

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
