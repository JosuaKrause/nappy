extends RefCounted
## `RoadblockFarGuard`, the guard at a roadblock's far post once his partner walks away: the frame
## he is sent off, where he stands and which way he faces. His walk and its end, driven a frame at a
## time over the roadblock's real parts, are `tests/test_event_barrier_post.gd`'s.
##
## The event whose band he guards is a stand-in `Figure` that says which way its band runs, and she is
## told to a `WhereSheIs` by hand, as the manager tells it; sending him off asks nothing of the
## ground, the navigator or the mover, so none is handed.

const BAND := Vector2(400.0, 0.0)

## The roadblock's event: only which way its band runs is asked of it.
class _Band extends EventInstance.Figure:
	var vertical := false

	func _init() -> void:
		super(null)

	## Overrides EventInstance.Figure.runs_vertically.
	func runs_vertically() -> bool:
		return vertical

func run(t: TestRunner) -> void:
	_test_he_stands_at_the_far_post_until_sent_off(t)
	_test_he_sets_off_facing_away_from_her(t)
	_test_he_faces_outward_from_his_post_with_nobody_to_face_away_from(t)
	_test_a_band_with_no_far_post_has_no_guard_to_walk(t)

func _guard(where: WhereSheIs, vertical := false) -> RoadblockFarGuard:
	var band := _Band.new()
	band.vertical = vertical
	return RoadblockFarGuard.new(band, where, Shipped.rows().by_id("roadblock"), null, null, null)

func _test_he_stands_at_the_far_post_until_sent_off(t: TestRunner) -> void:
	var guard := _guard(WhereSheIs.nowhere())
	t.check(not guard.has_left() and guard.where_he_walks() == Vector2.INF,
			"a guard not yet sent off stands at his post and walks nowhere")
	guard.send_off(-1, BAND)
	t.check(guard.has_left()
			and is_equal_approx(guard.where_he_walks().x, BAND.x) and guard.where_he_walks().y < BAND.y,
			"sent off on side -1 of a horizontal band, he starts from the post straight north of it")

## The frame he is sent off he already faces the way he is about to walk: away from her, never at
## her, so the picture does not turn him towards her for a frame before he walks off.
func _test_he_sets_off_facing_away_from_her(t: TestRunner) -> void:
	var where := WhereSheIs.nowhere()
	var guard := _guard(where)
	var her := BAND + Vector2(300.0, 150.0)
	where.tell(her)
	guard.send_off(-1, BAND)
	var away := guard.where_he_walks() - her
	t.check(guard.which_way_he_walks().is_equal_approx(away.normalized()),
			"he faces straight away from where she stands (%s)" % guard.which_way_he_walks())
	t.check(guard.which_way_he_walks().dot(her - guard.where_he_walks()) < 0.0,
			"and not towards her")

## With nobody to be away from he faces straight out from the barrier on his own side, the way a
## posted guard faces.
func _test_he_faces_outward_from_his_post_with_nobody_to_face_away_from(t: TestRunner) -> void:
	for vertical: bool in [false, true]:
		var guard := _guard(WhereSheIs.nowhere(), vertical)
		guard.send_off(1, BAND)
		var outward := Vector2.RIGHT if vertical else Vector2.DOWN
		t.check(guard.which_way_he_walks() == outward,
				"with nobody told where she is, a guard on side 1 of a %s band faces outward from it"
				% ("vertical" if vertical else "horizontal"))

## A roadblock with no far post (side 0) has no guard to send: he is gone and never walks.
func _test_a_band_with_no_far_post_has_no_guard_to_walk(t: TestRunner) -> void:
	var guard := _guard(WhereSheIs.nowhere())
	guard.send_off(0, BAND)
	t.check(guard.has_left() and guard.where_he_walks() == Vector2.INF,
			"a guard of a band with no far post is gone and walks nowhere")
