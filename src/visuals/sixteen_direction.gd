class_name SixteenDirection
extends RefCounted
## The sixteen-sector heading selector, for the run's parent and their stroller alone: `EightDirection`'s eight ways
## and one between each two. The crowd, the cars and every other family keep the eight *(2026-12-20: "should we add
## more directions for the player only (not everything needs this treatment)?")*.
##
## Indexed clockwise from east as the eight are, so that the way `n` of the eight is `2 * n` here: 0 E, 2 SE, 4 S, 6 SW,
## 8 W, 10 NW, 12 N, 14 NE. None is mirrored: whoever is drawn in sixteen ways has a picture of each.
##
## **The hold is as many degrees as the eight's, and so a larger share of a narrower sector.** What it holds against,
## a thumb that trembles on a stick and the rounding of a heading, is an angle and does not shrink with the sector
## *(2026-09-02: "when going diagonally the graphic flickers -- only change the graphic once it goes over 50 degrees
## or below 40 degrees and stick with the previous graphic otherwise")*. It costs nothing the player sees: the way drawn is at
## most 16.25 degrees off the way faced, where the eight are up to 27.5 off, and each of the eight ways the keys give is
## the middle of a sector, which no hold keeps her from.
##
## Kept stateless and static, as `EightDirection` is: the sector shown is the caller's own state.

const COUNT := 16
const SECTOR_DEGREES := 360.0 / COUNT
const HYSTERESIS_DEGREES := EightDirection.HYSTERESIS_DEGREES

## The name each way's pictures carry, in the sectors' order; the eight's own names among them (`GroundShadow.WAYS`).
const WAYS: Array[String] = [
	"east", "east-south-east", "south-east", "south-south-east",
	"south", "south-south-west", "south-west", "west-south-west",
	"west", "west-north-west", "north-west", "north-north-west",
	"north", "north-north-east", "north-east", "east-north-east",
]

## The nearest of the sixteen sectors for `heading`, with no hold: for whoever is put down facing it.
static func nearest(heading: Vector2) -> int:
	return posmod(roundi(rad_to_deg(heading.angle()) / SECTOR_DEGREES), COUNT)

## The sector to show for `heading` after `current`: `current` until the heading is further from its middle than half a
## sector and the hold, and then the nearest.
static func update(current: int, heading: Vector2) -> int:
	var off := absf(rad_to_deg(angle_difference(deg_to_rad(current * SECTOR_DEGREES), heading.angle())))
	return nearest(heading) if off > SECTOR_DEGREES * 0.5 + HYSTERESIS_DEGREES else current
