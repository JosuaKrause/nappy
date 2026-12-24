class_name CarryingFigure
extends ParentFigure
## The run's parent with the baby in their arms, as the escape has them: the parent `PushingFigure` draws, with the same legs and the
## same walk. The baby lies in the bend of the left arm, the right hand under it. They are planted running too: the run
## has no stroller before the legs, and its cycle is the ground they cover.

## The pictures of the run, twice as many as pushing: with no stroller before them the legs are all there is to
## see, and at a run a tick covers a little more than one of these.
const RUN_PICTURES := 16
## The ground one cycle of the run covers, in px: what each model's own legs cover in it.
const MOTHERS_RUN_CYCLE := 72.84
const FATHERS_RUN_CYCLE := 75.05
const BELOW_THE_GROUND := 7.0

func _init(father: bool) -> void:
	super(father, "father-carrying" if father else "mother-carrying", BELOW_THE_GROUND,
			Stride.new(RUN_PICTURES, FATHERS_RUN_CYCLE if father else MOTHERS_RUN_CYCLE), true)
