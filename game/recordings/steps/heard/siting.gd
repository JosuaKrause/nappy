extends SpawnSiting
## **What says where somebody may be put, with what is asked of it noted.**

const Notes := preload("res://game/recordings/steps/heard/notes.gd")


## The thing it is put on is made already.
func _init() -> void:
	pass


## What the rules of `rules` read of `asked`, as the README has it, and 0 for the rest.
static func _of_the_ask(rules: Array, asked: Ask) -> Array:
	var reads := func(which: Array) -> bool: return rules.any(func(rule: int) -> bool: return rule in which)
	var said := [asked.her.x, asked.her.y] if reads.call([3, 6, 7, 8]) else [0, 0]
	said += Notes.rect(asked.box) if reads.call([3, 5, 6, 8]) else [0, 0, 0, 0]
	said += [1] + Notes.mover(asked.mover) if reads.call([2, 7, 8]) and asked.mover else [0]
	return said + [0]


## The whole of `asked`, `in_sight` as 0.
static func _whole(asked: Ask) -> Array:
	return [asked.her.x, asked.her.y] + Notes.rect(asked.box) + ([1] + Notes.mover(asked.mover) if asked.mover else [0]) + [0]


## Overrides SpawnSiting.allows.
func allows(rule: Rule, asked: Ask, at: Vector2) -> bool:
	var rules_asked: Array = [rule]
	var key := Notes.ask(1, "allows", [rules_asked.size()] + rules_asked + _of_the_ask(rules_asked, asked) + [at.x, at.y])
	var its := super(rule, asked, at)
	Notes.answer(1, key, [int(its)])
	return its


## Overrides SpawnSiting.allows_every.
func allows_every(rules: Array[Rule], asked: Ask, at: Vector2) -> bool:
	var rules_asked: Array = Array(rules)
	var key := Notes.ask(1, "allows", [rules_asked.size()] + rules_asked + _of_the_ask(rules_asked, asked) + [at.x, at.y])
	var its := super(rules, asked, at)
	Notes.answer(1, key, [int(its)])
	return its


## Overrides SpawnSiting.still_stands.
func still_stands(asked: Ask, at: Vector2) -> bool:
	var rules_asked: Array = [3, 0, 4, 6]
	var key := Notes.ask(1, "allows", [rules_asked.size()] + rules_asked + _of_the_ask(rules_asked, asked) + [at.x, at.y])
	var its := super(asked, at)
	Notes.answer(1, key, [int(its)])
	return its


## Overrides SpawnSiting.is_open_where_legal.
func is_open_where_legal(asked: Ask, tile: Vector2i) -> bool:
	var key := Notes.ask(1, "is_open_where_legal", [0, 0, 0, 0, 0, 0] + ([1] + Notes.mover(asked.mover) if asked.mover else [0])
			+ [0, tile.x, tile.y])
	var its := super(asked, tile)
	Notes.answer(1, key, [int(its)])
	return its


## Overrides SpawnSiting.comes_to_her.
func comes_to_her(asked: Ask, at: Vector2, way: Vector2) -> bool:
	var key := Notes.ask(1, "comes_to_her", _whole(asked) + [at.x, at.y, way.x, way.y])
	var its := super(asked, at, way)
	Notes.answer(1, key, [int(its)])
	return its


## Overrides SpawnSiting.start_out_of_sight.
func start_out_of_sight(asked: Ask, bearings: Array[Vector2], may_walk_round := false) -> Start:
	var key := Notes.ask(1, "start_out_of_sight", _whole(asked) + Notes.places(bearings) + [int(may_walk_round)])
	var its := super(asked, bearings, may_walk_round)
	Notes.answer(1, key, [0] if its.at == Vector2.INF
			else [1, its.at.x, its.at.y, int(its.clear), int(its.beside), int(its.across)])
	return its


## Overrides SpawnSiting.across_the_street.
func across_the_street(asked: Ask) -> Vector2:
	var key := Notes.ask(1, "across_the_street", _whole(asked))
	var its := super(asked)
	Notes.answer(1, key, [its.x, its.y])
	return its
