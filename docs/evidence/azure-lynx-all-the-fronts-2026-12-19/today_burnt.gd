extends RefCounted
## Writes down what the game paints today for two burnt houses of the sand color, four columns wide
## and three floors high: one on a street of shops and one that people live in. It records each
## picture, its place and its color as `Building` hands them to its drawer; `sheets.py` lays them.
## It is no test of the game: copied to `tests/test_zz_today_burnt.gd` it runs by name, with
## `TODAY_BURNT` naming the file it writes.

const UI := preload("res://tests/ui_screens.gd")
const RecordingFrontDrawer := preload("res://tests/recording_front_drawer.gd")

const PURPOSES := {
	"shops": GameEnums.BlockPurpose.COMMERCIAL,
	"door": GameEnums.BlockPurpose.RESIDENTIAL,
}

func run(t: TestRunner) -> void:
	var fronts: Dictionary[String, RecordingFrontDrawer] = {}
	var buildings: Array[Building] = []
	for name: String in PURPOSES:
		var purpose: GameEnums.BlockPurpose = PURPOSES[name]
		var building := Building.new()
		var atlas := AtlasLibrary.new()
		var front := RecordingFrontDrawer.new()
		building.equip(atlas, RoofDrawer.new(atlas), front)
		building.stand_on(Rect2i(), Vector2(128.0, 128.0), 0, purpose, 96.0)
		building.position = Vector2(9000.0 + fronts.size() * 346.0, 9100.0)
		t.add_child(building)
		building.residence().set_resident(true)
		building.show_condition(Building.Condition.BURNT)
		fronts[name] = front
		buildings.append(building)
	await UI.frames(t, 2)
	var told := {}
	for name in fronts:
		var lines: Array[Dictionary] = []
		for entry in fronts[name].shown():
			var at: Vector2 = entry.at
			var colour: Color = entry.colour
			var picture: StringName = entry.picture
			var standing: bool = entry.standing
			lines.append({"picture": String(picture), "x": at.x, "y": at.y,
				"color": colour.to_html(false), "standing": standing})
		told[name] = lines
		t.check(not lines.is_empty(), "the %s front is painted (%d)" % [name, lines.size()])
	var file := FileAccess.open(OS.get_environment("TODAY_BURNT"), FileAccess.WRITE)
	file.store_string(JSON.stringify(told, " ") + "\n")
	file.close()
	for building in buildings:
		building.free()
