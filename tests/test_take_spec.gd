extends RefCounted
## What the man a van lets out who takes a passer-by is owed (`TakeSpec`): only the relationships
## between its distances and times that make the errand fair, never the numbers themselves, with the
## bodies' radii read from where they live.

## The room the grab keeps over the crowd's own clearance round an event figure: the crowd holds a
## walker out to the sum of the two bodies' radii and no further (`SeparationPass.clear_of_the_keepers()`),
## and the grab asks this much more than that sum so it never waits on the crowd's separation.
const CLEARANCE_MARGIN := 4.0

func run(t: TestRunner) -> void:
	var take := TakeSpec.a_passer_by()
	var walker := Tuning.WALK_SPEED
	var man := Shipped.rows().by_id("policeman_giving_chase").pursuit().speed()
	# He runs faster than anyone walks away, so he gains on a walker walking from him and tries long
	# enough to cover his whole reach at the gain.
	t.check(man > walker, "he runs faster than a walk, or he could never catch one")
	# He closes on a walker making way for him, who hurries (`WalkerStrategy.YIELD_HURRY` times its pace) while he is
	# within the crowd's yield distance, and he runs inside the band every pursuer on foot is held to.
	var hurry := Tuning.PEDESTRIAN_SPEED.y * WalkerStrategy.YIELD_HURRY
	t.check(take.runs_at() > hurry, "he runs faster than a walker hurries out of his way")
	t.check(take.runs_at() >= Tuning.pursuit_speed_floor() and take.runs_at() <= Tuning.pursuit_speed_ceiling(),
			"he runs inside the band every pursuer on foot is held to")
	# He tries long enough to cover his reach after a walker at the edge of it walking away, then the crowd's
	# yield distance after one making way for him.
	var gain := take.runs_at() - Tuning.PEDESTRIAN_SPEED.y
	var gain_on_one_making_way := take.runs_at() - hurry
	t.check(take.gives_up_after() >= (take.grabs_within() - Tuning.CROWD_YIELD_DISTANCE) / gain
			+ (Tuning.CROWD_YIELD_DISTANCE - take.contact()) / gain_on_one_making_way,
			"he tries long enough to cover his reach after a walker walking away and then making way")
	# A passer-by in reach when the van stops, whom he chooses as he gets out, is still in reach when his second
	# ends and he runs, though a walker
	# walks on at the crowd's fastest in that second.
	t.check(take.grabs_within() >= take.stops_within() + Tuning.PEDESTRIAN_SPEED.y * Tuning.WARNING_ALONE_MAX,
			"a passer-by in reach at the stop is still in reach when his raised-hand second ends")
	# Contact is inside the reach, and clear of the bodies of him and the walker by the margin, so the
	# grab does not wait on the crowd's own separation.
	var his_body := EventInstance.FIGURE_RADIUS
	var a_mover := LaneMover.new()
	var a_walkers_body := WalkerStrategy.new(a_mover).ground_shape().reach()
	a_mover.free()
	t.check(take.contact() < take.grabs_within(), "contact is inside his reach")
	t.check(take.contact() >= his_body + a_walkers_body + CLEARANCE_MARGIN,
			"and clears his body (%.0fpx) and a walker's (%.0fpx) by %.0fpx more"
			% [his_body, a_walkers_body, CLEARANCE_MARGIN])
