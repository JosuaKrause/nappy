extends Node
## What the rule of the doors (`VehicleDoor`) answers for each picture of a clip, for `arrival.py`, which draws what it is
## told here and decides nothing about a door itself.
##
##     godot --headless --path . res://<this folder>/ask_doors.tscn -- LOOK FPS PICTURES ZERO OPENS...
##
## A scene, since the rule's rows name an autoload, which a `--script` run does not have.
## LOOK is a vehicle by its name in `EventDef.Look`, taken heading west. The clip has PICTURES pictures, FPS a second, and
## picture `n` is drawn at `n / FPS - ZERO` seconds of the clock the door goes by; a door begins to open at each of OPENS on
## that clock and is followed from there by a passage of its own. One line a picture comes out,
## `door <n> <the door's picture> <whether somebody is through it>`.

## What a time summed from decimals may fall short of the one it names, in seconds.
const DUST := 1e-6

func _ready() -> void:
	var words := OS.get_cmdline_user_args()
	var look: EventDef.Look = EventDef.Look[words[0]] as EventDef.Look
	var door := VehicleDoor.of(look, Vector2.LEFT)
	var fps := words[1].to_float()
	var zero := words[3].to_float()
	var passage: VehicleDoor.Passage = null
	var opens := 0.0
	var next := 4
	for n in words[2].to_int():
		var at := float(n) / fps - zero + DUST
		while next < words.size() and at >= words[next].to_float():
			opens = words[next].to_float()
			passage = door.passage()
			next += 1
		var picture := 0
		var through := false
		if passage != null:
			picture = passage.picture(at - opens)
			through = door.is_outside(VehicleDoor.Goes.OUT, at - opens)
		print("door %d %d %s" % [n, picture, through])
	get_tree().quit()
