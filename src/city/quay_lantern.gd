class_name QuayLantern
extends ScenerySprite
## A lantern on the southern bulkhead, standing in the line of the guard rail (`QuayRail`): the modelled lamp
## `art/illustrated/city-edge/quay_lantern.png`, drawn with its foot on the node's origin.
##
## **It changes nothing about the route decision.** It stands in the bulkhead row, outside the map,
## where no tile, route or event reaches: it has no body and no `GameEnums.TileType`, and `CityMap`
## is untouched.
##
## **In the y-sorted entities, anchored on its foot**, because a lantern rises well above the
## bulkhead, over the promenade behind it in the picture. Its foot is south of every pixel anybody
## can stand on, so it sorts in front of every walker whose picture it overlaps, as something nearer
## the viewer does.
##
## **It burns when the street lamps do** (`StreetLamps`), and lays their light on the promenade round its foot.

const LANTERN := &"illustrated/city-edge/quay_lantern"
## Its burning glass alone, laid over it.
const GLASS := &"illustrated/city-edge/quay_lantern_glass"
## The atlas groups the lantern and its light are on, acquired on entering the tree and released on leaving it.
const ATLAS_GROUP := CityEdge.GROUP
const _LIGHT_GROUP := &"street_kit"
## The light it lays on the ground, a street lamp's own.
const _LIGHT := &"props/street_lamp_light"
## How far south of the map's edge its foot stands, in px: on the sea wall's coping, half a px in front of the rail's
## posts (`QuayRail.FOOT_BELOW_EDGE`), so a lantern sorts in front of the rail it stands in.
const ANCHOR_BELOW_EDGE := QuayRail.FOOT_BELOW_EDGE + 0.5
## Where its foot is on the picture, in px.
const _FOOT := Vector2(16.0, 82.0)

## The baked atlas pages the lantern is drawn from (`AtlasLibrary`), handed by the city.
var _atlas: AtlasLibrary = null
var _drawer: SceneryDrawer = null
var _light: LampLight = null

## Dresses the lantern before it is added: drawn from `library` through `drawer`.
func dress(library: AtlasLibrary, drawer: SceneryDrawer) -> void:
	_atlas = library
	_drawer = drawer
	var size := AtlasTable.baked().native_size(_LIGHT)
	_light = LampLight.new(self, _atlas, _drawer, GLASS, _picture_rect(), _LIGHT, Rect2(size * -0.5, size))

## Lights it or puts it out: `strength` is how strong its light on the ground is, 0 for out.
func shine(strength: float) -> void:
	_light.shine(strength)

func _ready() -> void:
	_light.draw_near(residence().is_resident())

func _enter_tree() -> void:
	_atlas.acquire(ATLAS_GROUP)
	_atlas.acquire(_LIGHT_GROUP)

func _exit_tree() -> void:
	_atlas.release(ATLAS_GROUP)
	_atlas.release(_LIGHT_GROUP)

## Overrides ScenerySprite._apply_residence.
func _apply_residence(resident: bool) -> void:
	super(resident)
	_light.draw_near(resident)

## What the lantern stands over, in its own px: its picture, which rises over the walkers behind it (`Overhangs`).
func covered_area() -> Rect2:
	return _picture_rect()

func _picture_rect() -> Rect2:
	return Rect2(-_FOOT, AtlasTable.baked().native_size(LANTERN))

func _draw() -> void:
	if residence().is_resident():
		_drawer.draw(self, _atlas.region(LANTERN), _picture_rect(), Rect2())
