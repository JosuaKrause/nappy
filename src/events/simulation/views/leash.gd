class_name Leash
extends RefCounted
## The leash of a dog, as it is drawn: from the hand that holds it to the collar it is tied to, or from the collar
## of a dog nobody holds down past its legs to the ground, and along the ground behind it. A line in code, since it
## runs between two pictures and lies differently in every one of them.
##
## **The hand and the collar are where the pictures have them**, one place for each way (`HAND`, `COLLARS`), which
## the render writes beside them (`leash` in `pictures/things.json` in
## `docs/evidence/curly-walrus-the-dogs-and-the-dog-walker-2026-12-24/`): over a cycle of a walk they move by less
## than a pixel, and the collar of a dog that runs by what `RUNNING_BOB` says.

## The color of the leash a man holds, and of the one a dog drags.
const HELD := Color("6e2f2c")
const DRAGGED := Color("2d5c88")
const WIDTH := 1.0

## Where the dog walker's hand holds it while he walks, from the ground he stands on, for each of
## `EightDirection`'s sectors. He is rendered in all eight: it is his right hand in every one.
const HAND: Array[Vector2] = [Vector2(8.4, -12.6), Vector2(0.3, -9.6), Vector2(-5.1, -10.5), Vector2(-8.8, -13.1),
		Vector2(-8.4, -19.2), Vector2(-0.3, -22.2), Vector2(5.1, -21.3), Vector2(8.8, -18.7)]
## Where it is tied to the collar of the dog he walks, from the ground the dog stands on, and to that of the dog
## that runs loose. Their western pictures are the eastern ones mirrored, and so are these.
const WALKED_COLLAR: Array[Vector2] = [Vector2(6.9, -11.0), Vector2(3.7, -7.3), Vector2(0.0, -6.6), Vector2(-3.7, -7.3),
		Vector2(-6.9, -11.0), Vector2(-3.7, -14.8), Vector2(0.0, -15.5), Vector2(3.7, -14.8)]
const LOOSE_COLLAR: Array[Vector2] = [Vector2(9.2, -7.0), Vector2(3.8, -2.4), Vector2(-1.4, -2.0), Vector2(-3.8, -2.4),
		Vector2(-9.2, -7.0), Vector2(-6.1, -12.4), Vector2(1.4, -13.8), Vector2(6.1, -12.4)]
## How far the collar of the dog that runs goes up and down over a bound, in px.
const RUNNING_BOB := 0.9

## The two places the dragged one passes after the collar: past the chest, and on the ground beside the hind legs.
const PAST_THE_CHEST: Array[Vector2] = [Vector2(2.2, -0.3), Vector2(-1.8, -0.2), Vector2(-3.6, -1.2), Vector2(1.8, -0.2),
		Vector2(-2.2, -0.3), Vector2(-4.2, -2.5), Vector2(3.6, -4.0), Vector2(4.2, -2.5)]
const ON_THE_GROUND: Array[Vector2] = [Vector2(-3.4, 2.2), Vector2(-4.7, -0.7), Vector2(-3.4, -2.2), Vector2(4.7, -0.7),
		Vector2(3.4, 2.2), Vector2(-1.0, 3.0), Vector2(3.4, 2.2), Vector2(1.0, 3.0)]

## How far a held leash hangs through in its middle, in px, with the dog pulling.
const HANGS_THROUGH := 1.5
## Over how many px before it lies on the ground a dragged one already runs along it.
const COMES_DOWN_OVER := 5.0
## The loop for a hand at the end of a dragged one: how long and how wide it is, in px.
const LOOP := Vector2(4.8, 3.0)

## Draws the leash from the hand at `hand` to the collar at `collar`.
static func draw_held(canvas: CanvasItem, hand: Vector2, collar: Vector2) -> void:
	var line := PackedVector2Array()
	for k in 9:
		var t := k / 8.0
		line.append(hand.lerp(collar, t) + Vector2(0.0, HANGS_THROUGH * 4.0 * t * (1.0 - t)))
	canvas.draw_polyline(line, HELD, WIDTH)

## Draws the part that hangs from the collar at `collar` of a dog at the origin facing `sector`, to `ground`, where
## it comes down onto the way it lies from there, `lies_on`, without a corner.
static func draw_hanging(canvas: CanvasItem, sector: int, collar: Vector2, ground: Vector2, lies_on: Vector2) -> void:
	var past := 2.0 * PAST_THE_CHEST[sector] - 0.5 * (collar + ground)
	var before := ground - lies_on * minf(COMES_DOWN_OVER, collar.distance_to(ground) * 0.5)
	var line := PackedVector2Array()
	for k in 9:
		var t := k / 8.0
		line.append(collar.bezier_interpolate(collar.lerp(past, 2.0 / 3.0), before, ground, t))
	canvas.draw_polyline(line, DRAGGED, WIDTH)

## Draws the part that lies on the ground along `lies`, from where it comes down to its end, and the loop there.
static func draw_lying(canvas: CanvasItem, lies: PackedVector2Array) -> void:
	var line := _rounded(lies)
	var end := lies[lies.size() - 1]
	var along := lies[lies.size() - 2].direction_to(end)
	var beside := along.orthogonal()
	for k in 11:
		var a := k * TAU / 10.0
		line.append(end + along * LOOP.x * 0.5 * (1.0 - cos(a)) + beside * LOOP.y * 0.5 * sin(a))
	canvas.draw_polyline(line, DRAGGED, WIDTH)

## The same line with its corners cut off, twice over.
static func _rounded(line: PackedVector2Array) -> PackedVector2Array:
	var made := line
	for _n in 2:
		var cut := PackedVector2Array([made[0]])
		for i in range(1, made.size()):
			cut.append(made[i - 1].lerp(made[i], 0.25))
			cut.append(made[i - 1].lerp(made[i], 0.75))
		cut.append(made[made.size() - 1])
		made = cut
	return made
