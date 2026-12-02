"""Throwaway lap patch for the touch's physics_tail (never committed to src/).

Usage: python3 patch_tail.py CHECKOUT

Arms a trace at every mark's touch (ResistanceDirector._complete_the_contact()) and at a control tick
120 physics ticks later, then prints one [TAIL] block per armed tick: every node added or removed and
every canvas item's draw signal, each timestamped against the end of the last physics callback
(FrameRecorder.PhysicsEnd, where the frame record's physics_tail starts), four deferred probes queued
in a chain at that moment (each runs after everything the callbacks queued, and after what the earlier
probes' own flush queued, so the probe times say how deep the flush is when), and the first callback of the
next step or frame (where physics_tail ends).
"""
import sys
from pathlib import Path

root = Path(sys.argv[1])


def sub(path, old, new, count=1):
    p = root / path
    s = p.read_text()
    assert s.count(old) == count, (path, old[:60], s.count(old))
    p.write_text(s.replace(old, new))


(root / "src/spike_lap.gd").write_text('''class_name SpikeLap
extends RefCounted

const CONTROL_AFTER_TICKS := 120
const PROBE_DEPTH := 5

static var armed := false
static var tail_begun := false
static var control := false
static var control_tick := -1
static var touch_no := 0
static var tick := 0
static var events: Array = []
static var _tree: SceneTree

static func now() -> int:
	return Time.get_ticks_usec()

static func note(label: String) -> void:
	if armed:
		events.append([now(), label])

static func describe(node: Object) -> String:
	if node == null or not is_instance_valid(node):
		return "<freed>"
	var text := node.get_class()
	var script: Variant = node.get_script()
	if script is Script and (script as Script).get_global_name() != &"":
		text = String((script as Script).get_global_name())
	if node is Node:
		text += " " + String((node as Node).name)
		var parent := (node as Node).get_parent()
		if parent != null:
			text += " in " + String(parent.name)
	return text

static func touch_begins(tree: SceneTree, what: String) -> void:
	_arm(tree, "TOUCH " + what)
	if control_tick < 0:
		control_tick = Engine.get_physics_frames() + CONTROL_AFTER_TICKS

static func maybe_control(tree: SceneTree) -> void:
	if control_tick >= 0 and Engine.get_physics_frames() >= control_tick and not armed:
		control_tick = -1
		_arm(tree, "CONTROL (an ordinary tick)")
		control = true

static func _arm(tree: SceneTree, what: String) -> void:
	if armed:
		return
	armed = true
	tail_begun = false
	control = false
	touch_no += 1
	tick = Engine.get_physics_frames()
	events = []
	_tree = tree
	events.append([now(), "%s no %d, physics tick %d" % [what, touch_no, tick]])
	if not tree.node_added.is_connected(_on_added):
		tree.node_added.connect(_on_added)
		tree.node_removed.connect(_on_removed)
	var pending: Array[Node] = [tree.root]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		if node is CanvasItem:
			_listen(node)
		pending.append_array(node.get_children())

static func _listen(node: Node) -> void:
	var call := _on_draw.bind(node)
	if not (node as CanvasItem).draw.is_connected(call):
		(node as CanvasItem).draw.connect(call, CONNECT_ONE_SHOT)

static func _on_added(node: Node) -> void:
	if armed:
		note("add " + describe(node))
		if node is CanvasItem:
			_listen(node)

static func _on_removed(node: Node) -> void:
	note("remove " + describe(node))

static func _on_draw(node: Object) -> void:
	note("draw " + describe(node))

static func tail_begins() -> void:
	if not armed or tail_begun:
		return
	tail_begun = true
	note("PHYSICS END")
	_probe(1)

static func _probe(level: int) -> void:
	if not armed:
		return
	note("deferred probe %d" % level)
	if level < PROBE_DEPTH:
		_probe.bind(level + 1).call_deferred()

static func tail_ends() -> void:
	if not armed or not tail_begun:
		return
	note("NEXT CALLBACK")
	armed = false
	var end_at := 0
	var begin_at: int = events[0][0]
	for event: Array in events:
		if event[1] == "PHYSICS END":
			end_at = event[0] as int
	var lines: Array[String] = []
	var shown := 0
	for event: Array in events:
		var stamp: int = event[0]
		var after: bool = stamp >= end_at
		var rel: float = (stamp - end_at) / 1000.0
		if after or shown < 12 or String(event[1]).begins_with("TOUCH") or String(event[1]).begins_with("touch"):
			lines.append("[TAIL]   %+9.3f ms  %s" % [rel, event[1]])
			if not after:
				shown += 1
	var last_stamp: int = events[events.size() - 1][0]
	var tail_ms: float = (last_stamp - end_at) / 1000.0
	print("[TAIL] ---- %s : tail %.3f ms, %d events, callbacks before it ran %.3f ms" % [
			events[0][1], tail_ms, events.size(), (end_at - begin_at) / 1000.0])
	for line in lines:
		print(line)
	events = []
''')

sub("src/telemetry/frame_recorder.gd", """func at_physics_end() -> void:
""", """func at_physics_end() -> void:
	SpikeLap.tail_begins()
""")
sub("src/telemetry/frame_recorder.gd", """func _physics_process(_delta: float) -> void:
	ledger.physics_step(Time.get_ticks_usec())""", """func _physics_process(_delta: float) -> void:
	SpikeLap.tail_ends()
	SpikeLap.maybe_control(get_tree())
	ledger.physics_step(Time.get_ticks_usec())""")
sub("src/telemetry/frame_recorder.gd", """func _process(_delta: float) -> void:
	ledger.process_start(Time.get_ticks_usec())""", """func _process(_delta: float) -> void:
	SpikeLap.tail_ends()
	ledger.process_start(Time.get_ticks_usec())""")
sub("src/resistance/resistance_director.gd", """func _complete_the_contact(step_index: int) -> void:
	_trace.note(""", """func _complete_the_contact(step_index: int) -> void:
	SpikeLap.touch_begins(get_tree(), "step %d" % step_index)
	_complete_the_contact_inner(step_index)
	SpikeLap.note("touch call returned")

func _complete_the_contact_inner(step_index: int) -> void:
	_trace.note(""")
print("patched")
