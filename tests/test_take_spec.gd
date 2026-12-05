extends RefCounted
## What the man a van lets out who takes a passer-by is owed (`TakeSpec`): only the relationships
## between its distances and times that make the errand fair, never the numbers themselves.

func run(t: TestRunner) -> void:
	var take := TakeSpec.a_passer_by()
	var walker := Tuning.WALK_SPEED
	var man := Shipped.rows().by_id("policeman_giving_chase").pursuit().speed()
	# He runs faster than anyone walks away, so he gains on a walker walking from him and tries long
	# enough to cover his whole reach at the gain.
	t.check(man > walker, "he runs faster than a walk, or he could never catch one")
	t.check(take.gives_up_after() * (man - walker) >= take.grabs_within() - take.contact(),
			"he tries long enough to cover his reach after a walker walking away")
	# Contact is inside the reach, and clear of the bodies of him and the walker, so the grab does
	# not wait on the crowd's own separation.
	t.check(take.contact() < take.grabs_within() and take.contact() >= 9.0 + 7.0,
			"contact is inside his reach and clears his body and a walker's")
