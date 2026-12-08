class_name ThoughtSpec
extends RefCounted
## **Whether a row may be the subject of a thought about a thing she has seen**, as one value. A
## row's draft holds one (`EventDraft.thought()` writes it) and `EventDef.raises_a_thought()` asks it; nothing
## changes it once it exists. `by_its_case()` is a
## row the sorting of `SeenThings` may name: it is sorted into its case as it stands to her way.
## `none()` is a row that is offered in no case, whatever its field and its place: a figure who
## makes no noise and is no obstacle is neither to avoid nor to point at, and a thought that drew
## one would teach that a passer-by is a thing to avoid (inbox #2066 in velvet-kestrel).
##
## **A thought comes from a declaration on the row**, not from a rule over every row alike: a rule
## over solidity and looks cannot tell a person from a skip (`EventLooks.for_row()` draws a figure
## for both), so the row says it.

## Whether the row is offered as the subject of a thought about a thing seen.
var _raises := true

## A row sorted into its case as it stands to her way, which is every row until one says otherwise.
static func by_its_case() -> ThoughtSpec:
	return ThoughtSpec.new()

## A row that raises no thought about a thing seen.
static func none() -> ThoughtSpec:
	var spec := ThoughtSpec.new()
	spec._raises = false
	return spec

## Whether the row may be the subject of a thought about a thing seen.
func raises() -> bool:
	return _raises
