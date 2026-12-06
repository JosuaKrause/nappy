extends RefCounted
## A real man a van let out, who has taken a passer-by and holds them: what a suite about how a man
## holding someone is drawn reads off, as the first step of making a mock for a suite that must not build
## him (`FakeEvent.answering_as()`), and the man itself for the suites that draw him over real frames.
## A helper, not a suite: the runner loads only `test_*.gd`.
##
## He is the man of `Shipped.rows().man_out_of()` the unmarked van's row, stood on open ground with a crowd
## whose one walker stands within his reach and is given up when asked for (`PassersBy`, as the composition
## root hands the crowd's own in), stepped by hand through his raised-hand second and his run until he holds
## the walker. Where she stands is nowhere, so nothing but the take decides what he does.

const DrawnEvent := preload("res://tests/drawn_event.gd")
const RecordingEventDrawer := preload("res://tests/recording_event_drawer.gd")

const STEP := 1.0 / 60.0

## The man the cold unmarked van lets out on `day`: a policeman through day 8, a guardsman from day 9.
static func row_on(day: int) -> EventDef:
	var rows := Shipped.rows()
	return rows.man_out_of(rows.by_id("abduction"), DaySpec.for_day(day))

## Where the walker he takes stands, from the origin he starts at: half his reach from him along the ground, which
## he runs at until he is within contact of it (`TakeSpec.contact()`).
static func walker_at(row: EventDef) -> Vector2:
	return Vector2(row.pursuit().take().grabs_within() * 0.5, 0.0)

## A man of `row`, standing at the origin, who has taken a walker in `coat` and holds them, drawn
## through `drawer` (`DrawnEvent.recording()`), not in the tree. Freed by the caller.
static func holding(row: EventDef, coat: Color, drawer: RecordingEventDrawer) -> EventInstance:
	var take := row.pursuit().take()
	var surroundings := EventSurroundings.new().reading(Shipped.rows()) \
			.hearing(WhereSheIs.nowhere())
	surroundings.passers_by().use(
			func(_to: Vector2, _within: float, _inside: Rect2) -> Vector2:
				return walker_at(row),
			func(_at: Vector2, _within: float) -> Vector2:
				return walker_at(row),
			func(at: Vector2, _within: float) -> PasserBy:
				return PasserBy.standing_at(at, coat))
	var man := EventInstance.new()
	surroundings.drawing_through(DrawnEvent.recording(man, drawer))
	man.setup(row, Vector2.ZERO, PackedVector2Array(), Vector2.RIGHT, surroundings)
	var seconds := row.telegraphs_for() + take.gives_up_after()
	for i in int(round(seconds / STEP)):
		if man.is_holding_someone():
			break
		man.step(STEP)
	return man
