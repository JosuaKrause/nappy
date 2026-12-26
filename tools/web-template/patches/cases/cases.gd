extends Node
## The known ways a method's name can come to mean another function than the last time it was called, or be called by somebody
## other than a script. Each line it prints is one answer beside the right one, so an engine that keeps what a name means
## (../godot-*-kept-method-lookup.patch) is held to the answers of one that does not. tools/check-web-engine.sh runs it.
##
## A call stands in a loop wherever it can: the first pass has the engine look the name up, a later one uses what it kept.

signal went_on

## How many answers a run owes: a case that ends early would drop out unseen, since a release says nothing of a script's error.
const OWED := 25
const OWED_BY_A_RELEASE := 4
const OWED_BY_A_PAGE := 1

var _wrong := 0
var _asked := 0


class Grand:
	extends RefCounted
	var heard: Array[String] = []
	var stored := 1
	var through_methods: int:
		get = _read,
		set = _write

	func name_of() -> String:
		return "grand"

	func only_grand() -> String:
		return "only grand, " + name_of()

	func with_default(a: int, b := 10) -> int:
		return a + b

	func rest(first: int, ...others: Array) -> int:
		return first * 100 + others.size()

	func _read() -> int:
		return stored

	func _write(value: int) -> void:
		stored = value * 2

	func _notification(what: int) -> void:
		if what == 4000:
			heard.append("grand")

	static func of_the_class() -> String:
		return "static grand"


class Parent:
	extends Grand

	func name_of() -> String:
		return "parent"

	func _read() -> int:
		return stored + 1000


class Child:
	extends Parent

	func name_of() -> String:
		return "child of " + super.name_of()

	func _notification(what: int) -> void:
		if what == 4000:
			heard.append("child")

	static func of_the_class() -> String:
		return "static child"


class Sibling:
	extends Parent


class Counts:
	extends RefCounted

	var _to := 0
	var _at := 0

	func _init(to: int) -> void:
		_to = to

	func _iter_init(_state: Array) -> bool:
		_at = 0
		return _at < _to

	func _iter_next(_state: Array) -> bool:
		_at += 1
		return _at < _to

	func _iter_get(_state: Variant) -> int:
		return _at

	func _to_string() -> String:
		return "counts to %d" % _to


class Dynamic:
	extends RefCounted

	func _get(property: StringName) -> Variant:
		return "made up " + property if property == &"nowhere" else null

	func _set(property: StringName, value: Variant) -> bool:
		if property == &"nowhere":
			set_meta(&"was_set", value)
			return true
		return false


class LetsGo:
	extends RefCounted

	var holder: Array

	func lets_go_of_itself() -> String:
		holder.clear()
		return after()

	func after() -> String:
		return "still answers"


class HasLastWords:
	extends Object

	var last_words: Array[String]

	func says() -> String:
		return "last words"

	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE:
			last_words.append(says())


class FreesItself:
	extends Object

	func ends() -> int:
		var kept := 7
		var itself: Variant = self  # A release does not know a bare free() while it compiles.
		itself.free()
		return kept


class Waits:
	extends RefCounted

	var steps: Array[String] = []

	func goes(on: Node) -> String:
		steps.append(step())
		await on.went_on
		steps.append(step())
		return "went"

	func step() -> String:
		return "waits"


class WaitsToo:
	extends Waits

	func step() -> String:
		return "waits too"


class Based:
	extends Node

	var log: Array[String] = []
	var ticks := 0
	@onready var set_at_ready := _is_set("based")

	func _is_set(by: String) -> String:
		log.append("onready " + by)
		return by

	func _ready() -> void:
		log.append("ready based")

	func _process(_delta: float) -> void:
		ticks += 1


class OnTop:
	extends Based

	@onready var set_too := _is_set("on top")

	func _ready() -> void:
		log.append("ready on top")

	func _process(_delta: float) -> void:
		ticks += 100


class AnswersToo:
	extends GDScript

	func who() -> String:
		return "the script on it"


class OnAnything:
	extends RefCounted

	func who() -> String:
		return "the script on it"

	func parse(_text: String) -> String:
		return "the script on it"


func _ready() -> void:
	_whose_method()
	_static_methods()
	_callables()
	_not_there()
	_another_script()
	_asked_by_the_engine()
	_a_class_that_answers_itself()
	_gone_in_its_own_call()
	_a_script_compiled_again()
	_scripts_in_the_same_memory()
	_more_than_the_table_holds()
	await _after_an_await()
	await _in_the_tree()
	var owed := OWED + (OWED_BY_A_RELEASE if OS.has_feature("template_release") else 0) + (OWED_BY_A_PAGE if OS.has_feature("web") else 0)
	if _asked != owed:
		_wrong += 1
		print("[cases] WRONG number of answers: %d, not %d" % [_asked, owed])
	print("[cases] %d asked, %d wrong" % [_asked, _wrong])
	print("[cases] done")
	if not OS.has_feature("web"):
		get_tree().quit(1 if _wrong else 0)


func _is(what: String, got: Variant, right: Variant) -> void:
	_asked += 1
	var same: bool = typeof(got) == typeof(right) and got == right
	if not same:
		_wrong += 1
	print("[cases] %s %s: %s%s" % ["right" if same else "WRONG", what, str(got), "" if same else ", not " + str(right)])


func _whose_method() -> void:
	var said: Array[String] = []
	for _pass in 3:
		for one: Grand in [Grand.new(), Parent.new(), Child.new(), Sibling.new()]:
			said.append(one.name_of())
			said.append(one.only_grand())
	var once: Array[String] = ["grand", "only grand, grand", "parent", "only grand, parent", "child of parent",
			"only grand, child of parent", "parent", "only grand, parent"]
	_is("a method of its own, of a base, of a subclass", said, once + once + once)
	var child: Variant = Child.new()
	var sums: Array[int] = []
	for _pass in 2:
		sums.append_array([child.with_default(1), child.with_default(1, 2), child.rest(1), child.rest(1, 2, 3)])
	_is("defaults and the rest of the arguments", sums, [11, 3, 100, 102, 11, 3, 100, 102] as Array[int])


func _static_methods() -> void:
	var said: Array[String] = []
	for _pass in 2:
		for one: Variant in [Grand.new(), Child.new(), Sibling.new()]:
			said.append(one.of_the_class())
		said.append(Grand.of_the_class())
		said.append(Child.of_the_class())
	var once: Array[String] = ["static grand", "static child", "static grand", "static grand", "static child"]
	_is("static methods", said, once + once)


func name_of() -> String:
	return "the scene"


func _callables() -> void:
	var said: Array[String] = []
	var child := Child.new()
	var by_name := Callable(child, &"name_of")
	var bound := Callable(child, &"with_default").bind(5)
	var name_of_a_lambda := func name_of() -> String: return "a lambda"
	for _pass in 2:
		said.append(by_name.call() as String)
		said.append(str(bound.call(1)))
		said.append(name_of_a_lambda.call() as String)
		said.append(name_of())
		said.append(str(child.call(&"name_of")))
		said.append(str(child.callv(&"with_default", [1, 1])))
	var once: Array[String] = ["child of parent", "6", "a lambda", "the scene", "child of parent", "2"]
	_is("callables, lambdas and calls by name", said, once + once)
	var order: Array[Grand] = [Child.new(), Grand.new(), Parent.new()]
	order.sort_custom(func(a: Grand, b: Grand) -> bool: return a.name_of() < b.name_of())
	_is("sorted by a lambda that calls", order.map(func(one: Grand) -> String: return one.name_of()),
			["child of parent", "grand", "parent"])


func _not_there() -> void:
	var node: Variant = Based.new()
	var plain: Variant = Node.new()
	var counts: Array[int] = []
	for _pass in 2:
		counts.append(node.get_child_count())
		counts.append(plain.get_child_count())
		node.add_child(Node.new())
	_is("a method only the native class has", counts, [0, 0, 1, 0] as Array[int])
	if OS.has_feature("template_release"):
		var child: Variant = Child.new()
		var said: Array = []
		for _pass in 2:
			said.append(child.nobody_has_this())
			said.append(child.with_default())
			said.append(child.with_default("a word"))
			said.append(child.name_of())
		var once := [null, 0, 0, "child of parent"]
		_is("no such method, too few arguments, a wrong one", said, once + once)
	node.free()
	plain.free()


func _another_script() -> void:
	var one: Variant = RefCounted.new()
	var said: Array = []
	for _pass in 2:
		for script: Script in [Grand, Child, Parent]:
			one.set_script(script)
			said.append(one.name_of())
		one.set_script(null)
		said.append(one.has_method(&"name_of"))
		said.append(one.get_reference_count() > 0)
	var once := ["grand", "child of parent", "parent", false, true]
	_is("another script set, and none", said, once + once)


func _asked_by_the_engine() -> void:
	var said: Array = []
	for one: Grand in [Grand.new(), Child.new(), Sibling.new()]:
		for _pass in 2:
			one.through_methods = 4
			one.set(&"through_methods", 5)
			said.append(one.through_methods)
			said.append(one.get(&"through_methods"))
			one.notification(4000)
		said.append(",".join(one.heard))
	_is("setters, getters and notifications", said, [10, 10, 10, 10, "grand,grand", 1010, 1010, 1010, 1010,
			"grand,child,grand,child", 1010, 1010, 1010, 1010, "grand,grand"])
	var dynamic := Dynamic.new()
	said = []
	for step in 2:
		dynamic.set(&"nowhere", step)
		said.append(dynamic.get(&"nowhere"))
		said.append(dynamic.get_meta(&"was_set"))
	_is("_get and _set", said, ["made up nowhere", 0, "made up nowhere", 1])
	said = []
	for to: int in [2, 3]:
		var counts := Counts.new(to)
		for at: int in counts:
			said.append(at)
		said.append(str(counts))
	_is("an iterator and _to_string", said, [0, 1, "counts to 2", 0, 1, 2, "counts to 3"])


## Godot's own classes that have a callp() of their own: they answer before the script on them does, or without it.
func _a_class_that_answers_itself() -> void:
	var said: Array = []
	var of_a_script: Variant = AnswersToo.new()
	of_a_script.source_code = "extends RefCounted\nstatic func who(): return 'its own static'"
	of_a_script.reload()
	var empty: Variant = AnswersToo.new()
	for _pass in 2:
		said.append(empty.who())
		said.append(of_a_script.who())
	_is("a script with a script on it", said,
			["the script on it", "its own static", "the script on it", "its own static"])
	said = []
	var plain: Variant = OnAnything.new()
	of_a_script = _made("extends RefCounted\nstatic func who(): return 'its own static'")
	of_a_script.set_script(OnAnything)
	for _pass in 2:
		said.append(plain.who())
		said.append(of_a_script.who())
	_is("a script put on a script", said, ["the script on it", "its own static", "the script on it", "its own static"])
	if OS.has_feature("template_release"):
		said = []
		var native: Variant = RefCounted
		native.script = OnAnything
		for _pass in 2:
			said.append(plain.who())
			said.append(native.who())
		_is("a script put on a native class", said, ["the script on it", null, "the script on it", null])
		native.script = null
	if OS.has_feature("web"):
		said = []
		var page: Variant = Engine.get_singleton(&"JavaScriptBridge").call(&"get_interface", "JSON")
		page.script = OnAnything
		for _pass in 2:
			said.append(plain.parse("7"))
			said.append(page.parse("7"))
		_is("a script put on an object of the page", said, ["the script on it", 7, "the script on it", 7])


func _gone_in_its_own_call() -> void:
	var said: Array[String] = []
	for _pass in 3:
		var holder: Array = [LetsGo.new()]
		(holder[0] as LetsGo).holder = holder
		said.append(holder[0].lets_go_of_itself())
	_is("its last reference dropped in its own call", said,
			["still answers", "still answers", "still answers"] as Array[String])
	var last_words: Array[String] = []
	for _pass in 2:
		var speaks := HasLastWords.new()
		speaks.last_words = last_words
		speaks.free()
	_is("a method called while it is freed", last_words, ["last words", "last words"] as Array[String])
	if OS.has_feature("template_release"):
		var ends: Array[int] = []
		for _pass in 3:
			var one := FreesItself.new()
			ends.append(one.ends())
		_is("freed in its own call", ends, [7, 7, 7] as Array[int])
	var node := Based.new()
	var id := node.get_instance_id()
	for _pass in 2:
		node._is_set("x")
	node.free()
	_is("free() of a script's object", is_instance_id_valid(id), false)


func _made(source: String) -> GDScript:
	var script := GDScript.new()
	script.source_code = source
	script.reload()
	return script


func _a_script_compiled_again() -> void:
	var based := "extends RefCounted\nclass Below:\n\textends RefCounted\n\tfunc who(): return 'below %s'\n\tfunc other(): return 'other'\nclass Above:\n\textends Below\n%s"
	var script := _made(based % ["1", "\tfunc more(): return 1\n"])
	var above: Variant = script.get(&"Above").new()
	var said: Array = [above.who(), above.who(), above.more()]
	script.source_code = based % ["2", "\tfunc who(): return 'above'\n"]
	script.reload(true)
	said.append_array([above.who(), above.who(), above.other()])
	script.source_code = based % ["3", "\tfunc more(): return 2\n"]
	script.reload(true)
	said.append_array([above.who(), above.who(), above.more()])
	_is("a method written, changed and taken out below and above", said,
			["below 1", "below 1", 1, "above", "above", "other", "below 3", "below 3", 2])

	script = _made("extends RefCounted\nfunc who(): return 'first'")
	var one: Variant = script.new()
	said = [one.who(), one.who()]
	script.source_code = "extends RefCounted\nfunc who(): return 'second'"
	script.reload(true)
	said.append_array([one.who(), one.who()])
	_is("a script compiled again under its instance", said, ["first", "first", "second", "second"])
	if OS.has_feature("template_release"):
		script.source_code = "extends RefCounted\nfunc who(: return 'broken'"
		var code := script.reload(true)
		said = [code, one.who(), one.who()]
		script.source_code = "extends RefCounted\nfunc who(): return 'mended'"
		script.reload(true)
		said.append_array([one.who(), one.who()])
		_is("a script that no longer compiles answers nothing until it does", said,
				[ERR_PARSE_ERROR, null, null, "mended", "mended"])

	script = _made("extends Object\nvar freed_by: int:\n\tset = free\nfunc free(_value := 0): set_meta(&'called', true)")
	if script.can_instantiate():
		var odd: Object = script.new()
		var id := odd.get_instance_id()
		odd.set(&"freed_by", 1)
		odd.set(&"freed_by", 1)
		_is("its own free() asked as a setter", odd.has_meta(&"called"), true)
		odd.free()
		_is("free() frees it all the same", is_instance_id_valid(id), false)
	else:
		_is("the script with a free() of its own", "does not compile, so nothing was asked", "asked twice")


func _scripts_in_the_same_memory() -> void:
	var wrong := 0
	for at in 400:
		var script := _made("extends RefCounted\nfunc which(): return %d" % at)
		var one: Variant = script.new()
		for _pass in 2:
			if one.which() != at:
				wrong += 1
	_is("400 scripts made and freed one after the other", wrong, 0)


func _more_than_the_table_holds() -> void:
	var instances: Array[RefCounted] = []
	for at in 100:
		var source := "extends RefCounted\n"
		for method in 60:
			source += "func m%d(): return %d\n" % [method, at * 60 + method]
		instances.append(_made(source).new() as RefCounted)
	var wrong := 0
	for _pass in 2:
		for at in instances.size():
			for method in 60:
				if instances[at].call(&"m%d" % method) != at * 60 + method:
					wrong += 1
			var one: Variant = instances[at]
			for _again in 2:
				if one.m0() != at * 60 or one.m31() != at * 60 + 31 or one.m59() != at * 60 + 59:
					wrong += 1
	_is("6000 methods of 100 scripts", wrong, 0)


func _after_an_await() -> void:
	var all: Array[Waits] = [Waits.new(), WaitsToo.new(), Waits.new()]
	var ended: Array[String] = []
	for one in all:
		_runs(one, ended)
	await get_tree().process_frame
	went_on.emit()
	await get_tree().process_frame
	_is("what a coroutine calls after its await", all.map(func(one: Waits) -> String: return ",".join(one.steps)),
			["waits,waits", "waits too,waits too", "waits,waits"])
	_is("what it gives back", ended, ["went", "went", "went"] as Array[String])


func _runs(one: Waits, ended: Array[String]) -> void:
	ended.append(await one.goes(self))


func _in_the_tree() -> void:
	var said: Array = []
	for one: Based in [Based.new(), OnTop.new(), Based.new()]:
		add_child(one)
		one._ready()
		one.request_ready()
		remove_child(one)
		add_child(one)
		said.append(",".join(one.log))
		one.ticks = 0
		await get_tree().process_frame
		await get_tree().process_frame
		said.append(one.ticks % 100 == 0 and one.ticks > 0)
		one.set_process(false)
		one.queue_free()
	var based := "onready based,ready based"
	var on_top := "onready based,onready on top,ready on top"
	_is("_ready with what is set at it, and _process", said,
			[",".join([based, based, based]), false, ",".join([on_top, on_top, on_top]), true, ",".join([based, based, based]), false])
	var deferred := Child.new()
	went_on.connect(deferred._write.bind(3), CONNECT_ONE_SHOT)
	went_on.emit()
	var after_the_signal := deferred.stored
	deferred.call_deferred(&"_write", 9)
	await get_tree().process_frame
	_is("connected to a signal, and deferred", [after_the_signal, deferred.stored], [6, 18])
