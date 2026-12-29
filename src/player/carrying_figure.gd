class_name CarryingFigure
extends ParentFigure
## The run's parent with the baby in their arms, as the escape has them: the parent `PushingFigure` draws, with the same legs and the
## same walk. The baby lies in the bend of the left arm, the right hand under it. They are planted running too: the run
## has no stroller before the legs, and its cycle is the ground they cover.
##
## They are drawn in `EightDirection`'s eight ways, and pushing in sixteen.

## The pictures of the run, as many as the walk has. Planted, the parent goes on by one picture's ground at a time while the
## camera goes on evenly, so the whole figure hops beside the camera: half as far as it would with 16 pictures, and still a
## third to a half as far again as at a walk, whose pictures lie closer on the ground. More pictures would make it less.
const RUN_PICTURES := 32
## The ground one cycle of the run covers, in px: what each model's own legs cover in it.
const MOTHERS_RUN_CYCLE := 72.84
const FATHERS_RUN_CYCLE := 75.05
const BELOW_THE_GROUND := 7.0

func _init(father: bool) -> void:
	super(father, "father-carrying" if father else "mother-carrying", BELOW_THE_GROUND,
			Stride.new(RUN_PICTURES, FATHERS_RUN_CYCLE if father else MOTHERS_RUN_CYCLE), true)

## Overrides ParentFigure.way_facing.
func way_facing(heading: Vector2) -> int:
	return EightDirection.nearest(heading)

## Overrides ParentFigure.way_after.
func way_after(current: int, heading: Vector2) -> int:
	return EightDirection.update(current, heading)

## Overrides ParentFigure.way_name.
func way_name(way: int) -> String:
	return GroundShadow.WAYS[way]
