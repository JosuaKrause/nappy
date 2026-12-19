extends RefCounted
## Scratch probe of the design azure-elk, round 4 (the Opus planner): nothing asserts. Which rows answer
## `pursues()`, with their noise, and which of them are after a passer-by.

func run(t: TestRunner) -> void:
	for def: EventDef in CatalogueRows.every():
		if def.pursues() or def.comes_all_at_once():
			print("ROW %s pursues %s passer_by %s all_at_once %s field %s heard %.0f reach %.0f speed %.0f" % [def.id(), def.pursues(),
					def.is_after_a_passer_by(), def.comes_all_at_once(), def.has_a_field(), def.heard_within(),
					def.field_reach(), def.approach_speed()])
	t.check(true, "probe ran")
