class_name LampLight
extends RefCounted
## **The two pictures a lamp is lit with**, whichever lamp it is: its glass over its own picture and the light it lays on the
## ground, each a `LampShine` the day's light does not dim. A street's lamp (`FixtureSprite`) and a park's (`ParkThing`) are each
## composed of one, so both light up by the same rule and in the same way; how strong the light is, is `StreetLamps`' to say.

var _glass: LampShine
var _pool: LampShine
var _lit := false

## Hangs both under `lamp`, dark: the region `glass` over `picture_rect`, and the region `pool` over `pool_rect` on the ground.
func _init(lamp: Node2D, atlas: AtlasLibrary, drawer: SceneryDrawer, glass: StringName, picture_rect: Rect2, pool: StringName,
		pool_rect: Rect2) -> void:
	_glass = LampShine.new(atlas, drawer, glass, picture_rect, false)
	_glass.name = "Glass"
	_pool = LampShine.new(atlas, drawer, pool, pool_rect, true)
	_pool.name = "GroundLight"
	DrawLayer.draw_on(_pool, DrawLayer.Layer.GROUND_LIGHT)
	lamp.add_child(_glass)
	lamp.add_child(_pool)

func is_lit() -> bool:
	return _lit

## Lights it or puts it out: `strength` is how strong the light on the ground is, 0 for out. Whether that changed the lamp's own
## picture.
func shine(strength: float) -> bool:
	_pool.modulate.a = strength
	var lit := strength > 0.0
	if _lit == lit:
		return false
	_lit = lit
	_glass.visible = lit
	_pool.visible = lit
	return true

## Draws both while the lamp is near the view, and lets their drawing go while it is not.
func draw_near(near: bool) -> void:
	_glass.draw_near(near)
	_pool.draw_near(near)
