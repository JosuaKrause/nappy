# Report the segfault to Godot

Proposed, not asked for: the engine crash is reported upstream with the reproduction. The plainer alternative is the record alone, and this item deleted. The player decides whether this is sent; the text below is drafted, not sent. The engine is 4.7.2.stable.official (ed1daf0bf), macOS arm64, headless.

**Title:** Calling a GDScript-defined method on a freed typed instance crashes (signal 11) instead of raising "previously freed instance"

**Body:**

Calling a method declared in a script class, through a variable typed as that class, after the object was freed, crashes the engine with signal 11. The same mistake with a native method (`Node.is_inside_tree()`) or a script property read raises the usual `SCRIPT ERROR: ... previously freed instance` and the script stops cleanly.

Reproduction, inside a script that is awaiting physics frames:

```gdscript
class Beat extends Node:
	var running := true
	func is_running() -> bool:
		return running

func run() -> void:
	var holder := Node.new()
	get_tree().root.add_child(holder)
	holder.add_child(Beat.new())
	for found: Node in holder.find_children("*", "Node", false, false):
		var hold := found as Beat
		var frames := 0
		while hold.is_running() and frames < 600:
			await get_tree().physics_frame
			frames += 1
			if frames == 5:
				hold.queue_free()
```

Expected: `Cannot call method 'is_running' on a previously freed instance.` Actual: `handle_crash: Program crashed with signal 11`; the GDScript backtrace names the loop's last body line rather than the `while` condition that makes the call. With `is_instance_valid(hold) and hold.is_running()` there is no crash. Not tried: other versions, other platforms.

To check before sending: the reproduction was run inside the project's test runner only; confirm it crashes as a bare scene script too.
