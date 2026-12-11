class_name ThoughtSpec
extends RefCounted
## **Which thought a row may raise about a thing she has seen**, as one value: to avoid (and which of
## the answers to it are true of the row), harmless with room, harmless and quiet, or none. A row's
## draft holds one (`EventDraft.thought()` writes it), `EventDef.thought()` hands it on and nothing
## changes it once it exists (a refinement returns a new value, as `WarningSpec`'s do). `SeenThings`
## asks it before each case and names a case only where the row declares it, so a thought comes from
## what the row says and never from a rule that sorts every row alike: a rule over a field and a body
## cannot tell a night raid from a street musician, or a person from a skip (inbox #2066 in
## velvet-kestrel).
##
## - **To avoid** (`to_avoid()`): the row is noise to keep off. *Keep away* and *not that way* are
##   open to every such row (*not that way* is true wherever the street straight on is open to her,
##   or the thing is what shuts it, whatever the thing is). The two refinements say which further
##   answers are true of it: `crossed_for()` (the far sidewalk is an answer: it does not come at her
##   faster than she walks) and `fine_across()` (worth telling her it is fine from across the street).
## - **Harmless with room** (`harmless_with_room()`): a thing on her own sidewalk whose field is under
##   what walking recovers and which leaves her a lane, *fine, with room*.
## - **Harmless and quiet** (`harmless_quiet()`): a silent solid thing on her own sidewalk that leaves
##   her a lane, *fine, quiet*.
## - **None** (`none()`): the row is offered in no case, whatever its field and its place: a figure who
##   makes no noise and is no obstacle is neither to avoid nor to point at, a thing that has a thought
##   of its own (a chase, a boom, a hut) needs no other, and a thing that is no lesson raises none.
##
## **When the thing is first seen** is the row's too: by default the whole of its drawn box in view, or any of it for
## half a second; a row that `at_first_glimpse()` is seen the moment any of its box is in view ahead of her. The dog
## walker's is that, since his noise reaches her before the whole of him is in sight and the thought has to leave her
## the time to act on it (inbox #2066 in velvet-kestrel: a thought she cannot act on in the time it gives teaches nothing).
##
## **A row declares one** (`EventDef.validate()` refuses a row that does not), and `undeclared()` is
## only what a draft holds until its row says: it raises nothing.
##
## **A row that raises a thought also says what she calls the thing** (`called()`): one key, under which
## `Texts` holds her name for it and, for a thing that is loud, the sound it makes (`Texts.THING_NAMES`,
## `THING_SOUNDS`), which `HintWords` builds a line from. The row holds only the key, so the events layer
## holds no words.

enum Kind { UNDECLARED, NONE, TO_AVOID, HARMLESS_WITH_ROOM, HARMLESS_QUIET }

var _kind := Kind.UNDECLARED
## Whether crossing to the far sidewalk may be the answer to a thing to avoid.
var _crossed_for := false
## Whether a thing to avoid is worth telling her is fine from across the street.
var _fine_across := false
## The key of what she calls the thing (`Texts.THING_NAMES`), empty until the row says.
var _called := &""
## Whether the thing is seen at the first of its box that comes into view, not when the whole of it has.
var _at_first_glimpse := false

## A row that has not said which thought it raises; it raises none.
static func undeclared() -> ThoughtSpec:
	return ThoughtSpec.new()

## A row offered in no case.
static func none() -> ThoughtSpec:
	return _of(Kind.NONE)

## A thing to avoid, with none of the two further answers: *keep away* and *not that way* only.
static func to_avoid() -> ThoughtSpec:
	return _of(Kind.TO_AVOID)

## A thing on her own sidewalk that costs her less than walking recovers and leaves her a lane.
static func harmless_with_room() -> ThoughtSpec:
	return _of(Kind.HARMLESS_WITH_ROOM)

## A silent solid thing on her own sidewalk that leaves her a lane.
static func harmless_quiet() -> ThoughtSpec:
	return _of(Kind.HARMLESS_QUIET)

static func _of(kind: Kind) -> ThoughtSpec:
	var spec := ThoughtSpec.new()
	spec._kind = kind
	return spec

## The same thing to avoid, with crossing the street an answer to it.
func crossed_for() -> ThoughtSpec:
	var spec := _copy_of_a_thing_to_avoid()
	spec._crossed_for = true
	return spec

## The same thing to avoid, worth telling her it is fine from across the street.
func fine_across() -> ThoughtSpec:
	var spec := _copy_of_a_thing_to_avoid()
	spec._fine_across = true
	return spec

## The same thought, raised the moment any of the thing's drawn box is in her view ahead of her, not when the whole of it is.
func at_first_glimpse() -> ThoughtSpec:
	assert(raises(), "only a thought a row raises has a moment")
	var spec := _copy()
	spec._at_first_glimpse = true
	return spec

## The same thought, with her name for the thing under `key` (`Texts.THING_NAMES`; its sound, where the thing
## is loud, under the same key in `Texts.THING_SOUNDS`). A district door's row is called too (`&"hut"`,
## `&"post"`, the keys `WalkThroughHutWatcher` hands on), though it raises no thought of a thing.
func called(key: StringName) -> ThoughtSpec:
	assert(is_declared(), "a name goes on a thought the row has declared")
	var spec := _copy()
	spec._called = key
	return spec

func _copy_of_a_thing_to_avoid() -> ThoughtSpec:
	assert(_kind == Kind.TO_AVOID, "only a thing to avoid has answers to refine")
	return _copy()

func _copy() -> ThoughtSpec:
	var spec := ThoughtSpec.new()
	spec._kind = _kind
	spec._crossed_for = _crossed_for
	spec._fine_across = _fine_across
	spec._called = _called
	spec._at_first_glimpse = _at_first_glimpse
	return spec

## Whether the row said which thought it raises, none included.
func is_declared() -> bool:
	return _kind != Kind.UNDECLARED

## Whether the row may be the subject of a thought about a thing seen at all.
func raises() -> bool:
	return _kind != Kind.UNDECLARED and _kind != Kind.NONE

## The key of what she calls the thing, empty where the row has not said (`called()`).
func called_as() -> StringName:
	return _called

## Whether the thing is seen at the first of its box in view (`at_first_glimpse()`).
func is_raised_at_first_glimpse() -> bool:
	return _at_first_glimpse

## Whether it is a thing to avoid.
func is_to_avoid() -> bool:
	return _kind == Kind.TO_AVOID

## Whether it is harmless with room beside it.
func is_harmless_with_room() -> bool:
	return _kind == Kind.HARMLESS_WITH_ROOM

## Whether it is harmless and quiet.
func is_harmless_quiet() -> bool:
	return _kind == Kind.HARMLESS_QUIET

## Whether crossing the street may be the answer to it: a thing to avoid declared `crossed_for()`.
func may_be_crossed_for() -> bool:
	return _kind == Kind.TO_AVOID and _crossed_for

## Whether it is worth telling her it is fine from across the street: a thing to avoid declared
## `fine_across()`.
func may_be_called_fine_across() -> bool:
	return _kind == Kind.TO_AVOID and _fine_across
