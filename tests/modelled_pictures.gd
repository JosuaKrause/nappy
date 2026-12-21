extends RefCounted
## The pictures of a figure drawn from a model (`ModelledFigure`), one pose at a time, for the suites that
## read what an event drew: which pose a picture on the canvas is. Asked of the figure the way a look asks
## it, over more ground than any cycle covers. A helper, not a suite: the runner loads only `test_*.gd`.

## More ground than one cycle of any gait, in px.
const _GROUND := 200

## Every picture of `figure`, in every pose he has and every way. A pose he has is one the page holds a
## picture of; which those are is `tests/test_modelled_figure.gd`'s.
static func all(figure: ModelledFigure) -> Dictionary:
	var found := {}
	for pose: ModelledFigure.Pose in ModelledFigure.WORDS:
		if AtlasTable.baked().has_region(StringName(figure.picture(pose, 0, 0.0))):
			found.merge(of(figure, pose))
	return found

## Every picture of `figure` in `pose`, or only those facing `sector` when one is named, each under its own
## name, so the table is asked as a family's table by view is (`values()`).
static func of(figure: ModelledFigure, pose: ModelledFigure.Pose, sector := -1) -> Dictionary:
	var found := {}
	for facing in 8:
		if sector >= 0 and facing != sector:
			continue
		for ground in _GROUND:
			var picture := figure.picture(pose, facing, float(ground))
			found[picture] = picture
	return found
