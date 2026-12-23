extends RefCounted
## **The walk rig's camera leads her as far as the windowed game's does**, at a steady walk along each way
## she can face: the view the rig's director judges sight against (`Stroller.view_centre_of()`, the place of
## the camera) stands where the view the player has stands, so a sight time a probe or a suite reads off the
## rig is the player's, and not early by the few pixels a camera that leads her too far shows a thing sooner.
##
## The numbers are read off the windowed game, not derived: the camera's place the events read (the tick
## place, `CameraTickPlace`) at a steady walk of `Tuning.WALK_SPEED` on a straight street, west and south, in
## day 1 of seed 5152 (the first legs of its walk, `--walk 1.7w1.6s4.9w3.5s1.4w9.8s --player-view`), each
## tick's place minus hers, settled after a turn: 27.96 px along her facing walking west, and 14.1 px walking
## south, where the look-ahead is squashed by `Stroller.OBLIQUE_Y` (the lead is 46 px at rest on the full
## look-ahead, 32.2 px on the squashed one, less the 18 px the camera trails her by at that speed). A stroller
## walked on a headless run's frames leads her 39 px, the drawn camera's smoothing running on the frames' own
## deltas, so the headless game is no measure of it (that 39 px was read once, by a suite not kept).
##
## **Steady walk only: the start from rest, the run and the turn are not measured** against the drawn camera
## (the evidence folder of feathery-sparrow's probe-camera item says how a reading is made again). The east and
## west, up and down and squashed-axis checks hold by construction, since the rig takes her lead from
## `Stroller.lead_for()` and `Stroller.OBLIQUE_Y` is below 1: they catch a sign error in the rig and a rig that
## leaves out the further reach up the screen, and they do not say what the game's camera does, which no
## windowed number here measures.
##
## Not combined: the camera is the rig's own `FollowCamera`, handed a plain body and a camera that is not
## the viewport's, and no city is built.

const Rig := preload("res://tests/tutorial_walk_rig.gd")
## Seconds a rig step takes, as the walk rig steps (`Rig.STEP`).
const STEP := Rig.STEP
## The steady lead measured on the windowed game, west and south, and how far a reading may stand off it: the
## first windowed reading was 27.96 and 14.1 px, a second 27.80 and 13.99 (the drawn frames' own deltas differ a
## little between windowed runs), and the half pixel holds both.
const WINDOWED_LEAD_WEST := 27.96
const WINDOWED_LEAD_SOUTH := 14.1
const TOLERANCE := 0.5
## Steps walked before the lead is read: the offset's ease and the smoothing's settle take about 2 s.
const SETTLE_STEPS := 60

func run(t: TestRunner) -> void:
	_test_a_steady_walk_leads_her_as_the_windowed_game_does(t)
	_test_the_lead_follows_her_facing_in_every_way(t)

func _test_a_steady_walk_leads_her_as_the_windowed_game_does(t: TestRunner) -> void:
	t.close_to(-_steady_lead(t, Vector2.LEFT).x, WINDOWED_LEAD_WEST,
			"walking west, her camera stands as far ahead of her as the windowed game's", TOLERANCE)
	t.close_to(_steady_lead(t, Vector2.DOWN).y, WINDOWED_LEAD_SOUTH,
			"walking south, her camera stands as far ahead of her as the windowed game's", TOLERANCE)

func _test_the_lead_follows_her_facing_in_every_way(t: TestRunner) -> void:
	var east := _steady_lead(t, Vector2.RIGHT)
	var west := _steady_lead(t, Vector2.LEFT)
	var north := _steady_lead(t, Vector2.UP)
	var south := _steady_lead(t, Vector2.DOWN)
	t.close_to(east.x, -west.x, "east and west lead her alike", 0.01)
	t.close_to(-north.y - south.y, Stroller.CAMERA_LOOK_AHEAD_UP,
			"up the screen leads her further than down it, by the further reach up", TOLERANCE)
	t.check(absf(east.x) > absf(south.y),
			"the look-ahead is squashed on the screen's up-down axis: a walk along it leads less")

## Where her camera stands from her after a steady walk along `facing`, as the walk rig places it.
func _steady_lead(t: TestRunner, facing: Vector2) -> Vector2:
	var player := Node2D.new()
	player.name = "Body"
	var camera := Camera2D.new()
	camera.name = "Camera2D"
	camera.process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	camera.enabled = false
	player.add_child(camera)
	t.add_child(player)
	var follow := Rig.following(camera)
	for step in SETTLE_STEPS:
		follow.carry(player, facing, Tuning.WALK_SPEED * STEP, STEP)
	var lead := camera.global_position - player.global_position
	player.free()
	return lead
