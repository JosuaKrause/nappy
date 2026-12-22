extends "res://tests/test_event_carets.gd"
## **Which rows still earn an amber caret, walked past at her pace**: for every row of the catalogue that
## does not end the day, the most points its source projects for her (`ExcitementSource.expected_impact_at()`)
## anywhere on the way past it at `Tuning.WALK_SPEED`, through its middle and 36px beside it, on a calm bar and
## on a bar at half, against the caret's line (`Tuning.EXPECTED_IMPACT_POINTS`). Run on two builds, the two
## tables say what a change of her walk does to the carets. `tools/test.sh probes/coral_rabbit_carets.gd`

## Overrides test_event_carets.run.
func run(t: TestRunner) -> void:
	_atlas.acquire(&"events")
	print("CARET her walk %.1f, the line %.0f" % [Tuning.WALK_SPEED, Tuning.EXPECTED_IMPACT_POINTS])
	for def in CatalogueRows.every():
		if def.ends_the_day() or def.field() == null or not def.field().has_a_field():
			continue
		var answers: Array[String] = []
		for beside: float in [0.0, 36.0]:
			for bar: float in [0.0, 50.0]:
				answers.append("%.0f" % _most_on_the_way_past(def, beside, bar))
		print("CARET %s | %s" % [def.id(), " | ".join(answers)])
	_atlas.release(&"events")
	t.check(true, "measured")

func _most_on_the_way_past(def: EventDef, beside: float, bar: float) -> float:
	var instance := _instance(def)
	_advance(instance, def.telegraphs_for() + 0.1)
	var most := 0.0
	var at := Vector2(-Tuning.WALK_SPEED * 6.0, beside)
	instance.source().set_her_motion(Vector2(Tuning.WALK_SPEED, 0.0), Tuning.EXCITEMENT_DECAY_WALKING, 1.0)
	while at.x < 0.0 and not instance.is_gone():
		instance.step(STEP * 6.0)
		at.x += Tuning.WALK_SPEED * STEP * 6.0
		_tell_the_horizon([instance.source()], at, bar, Tuning.EXCITEMENT_DECAY_WALKING)
		most = maxf(most, instance.source().expected_impact_at(at))
	instance.free()
	return most
