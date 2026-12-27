extends VisibleView
## **What is in view, with what is asked of it noted.**

const Notes := preload("res://game/recordings/steps/heard/notes.gd")


## Overrides VisibleView.camera_view.
func camera_view() -> Rect2:
	var key := Notes.ask(3, "picture", [])
	var its := super()
	Notes.answer(3, key, Notes.rect(its))
	return its


## Overrides VisibleView.placement_view.
func placement_view() -> Rect2:
	var key := Notes.ask(3, "picture_to_place_out_of", [])
	var its := super()
	Notes.answer(3, key, Notes.rect(its))
	return its


## Overrides VisibleView.sees.
func sees(point: Vector2) -> bool:
	var key := Notes.ask(3, "sees", [point.x, point.y])
	var its := super(point)
	Notes.answer(3, key, [int(its)])
	return its


## Overrides VisibleView.share_of.
func share_of(rect: Rect2) -> float:
	var key := Notes.ask(3, "share_seen", Notes.rect(rect))
	var its := super(rect)
	Notes.answer(3, key, [its])
	return its


## Overrides VisibleView.sees_any.
func sees_any(rect: Rect2) -> bool:
	var key := Notes.ask(3, "sees_any", Notes.rect(rect))
	var its := super(rect)
	Notes.answer(3, key, [int(its)])
	return its


## Overrides VisibleView.sees_all.
func sees_all(rect: Rect2) -> bool:
	var key := Notes.ask(3, "sees_all", Notes.rect(rect))
	var its := super(rect)
	Notes.answer(3, key, [int(its)])
	return its
