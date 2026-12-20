extends RefCounted
## The street's fixtures as pictures: `art/illustrated/street-fixtures/`, a direct PNG family
## rendered from models, has a line in the membership file for each of its files and a file for
## each of its lines, every one of them in `street_kit`, and every name the later steps draw by is
## among them and baked. The same holds for the 39 long shadows they cast, which stand beside the
## walkers' in `art/illustrated/long-shadows/` on the `shadows` page.
##
## This reads the folder, the membership file and the region table, and builds no game object.
## `tests/test_atlas_library.gd` holds that every line of the membership file has a region; what
## it cannot see is a file the family has no line for, which is baked nowhere and which the game
## then cannot draw, and a name the family lacks. The names are written out here as text, from
## the plan's patterns (`docs/todo/2026-12-19-spotted-moose/plan.md`, steps P1 and P2), since
## they are what the code that draws a fixture asks for by name and a test that read them from
## the folder would pass for a picture that was never installed.

const MEMBERSHIP_PATH := "res://assets/atlases/membership.json"
const FOLDER := "res://art/illustrated/street-fixtures"
const GROUP := "street_kit"
const SHADOW_FOLDER := "res://art/illustrated/long-shadows"
const SHADOW_GROUP := "shadows"
## The four ways a fixture faces, in the order the pictures name them.
const WAYS: Array[String] = ["south", "east", "north", "west"]

func run(t: TestRunner) -> void:
	var membership := _membership(t)
	var lines := _lines_of(membership, GROUP, FOLDER)
	var files := _files_of(FOLDER)
	_test_each_file_has_a_line_and_each_line_a_file(t, lines, files)
	_test_every_name_the_steps_draw_by_is_baked(t)
	_test_every_shadow_is_installed_and_baked(t, membership)

func _membership(t: TestRunner) -> Dictionary:
	var parser := JSON.new()
	var parsed := parser.parse(FileAccess.get_file_as_string(MEMBERSHIP_PATH))
	t.check(parsed == OK, "the membership file parses")
	return (parser.data as Dictionary).get("groups", {})

## The membership lines of `group` that name a file of `folder`, as the names of their files.
func _lines_of(groups: Dictionary, group: String, folder: String) -> Array[String]:
	var record: Dictionary = groups.get(group, {})
	var lines: Array[String] = []
	var prefix := folder.trim_prefix("res://") + "/"
	for member: String in record.get("members", []):
		if member.begins_with(prefix):
			lines.append(member.trim_prefix(prefix))
	return lines

func _files_of(folder: String) -> Array[String]:
	var files: Array[String] = []
	for file: String in DirAccess.get_files_at(folder):
		files.append(file)
	return files

func _test_each_file_has_a_line_and_each_line_a_file(t: TestRunner, lines: Array[String],
		files: Array[String]) -> void:
	t.check(not files.is_empty(), "the family has pictures (%d)" % files.size())
	var unlisted: Array[String] = []
	for file: String in files:
		if not lines.has(file):
			unlisted.append(file)
	t.check(unlisted.is_empty(), "every file of the family has a line in %s (%s)"
			% [GROUP, ", ".join(unlisted.slice(0, 5))])
	var absent: Array[String] = []
	for line: String in lines:
		if not files.has(line):
			absent.append(line)
	t.check(absent.is_empty(), "every line of the family has a file (%s)"
			% ", ".join(absent.slice(0, 5)))

func _test_every_name_the_steps_draw_by_is_baked(t: TestRunner) -> void:
	var names := _names_the_steps_draw_by()
	t.check(names.size() == 63, "the family names 63 pictures (%d)" % names.size())
	var missing: Array[String] = []
	var misfiled: Array[String] = []
	for name: String in names:
		var region := StringName("illustrated/street-fixtures/" + name)
		if not AtlasTable.baked().has_region(region):
			missing.append(name)
		elif AtlasTable.baked().group_of(region) != StringName(GROUP):
			misfiled.append(name)
	t.check(missing.is_empty(), "every name has a region (%s)" % ", ".join(missing.slice(0, 5)))
	t.check(misfiled.is_empty(), "every name is on the %s page (%s)"
			% [GROUP, ", ".join(misfiled.slice(0, 5))])

## Step P1's 31 names and step P2's 32.
func _names_the_steps_draw_by() -> Array[String]:
	var names: Array[String] = []
	for way: String in WAYS:
		names.append("street_lamp_%s" % way)
		names.append("street_lamp_%s_lit" % way)
	for way: String in ["south", "east", "west"]:
		for lamp: String in ["dark", "red", "amber", "green"]:
			names.append("signal_%s_%s" % [way, lamp])
		for walk: String in ["dark", "stop", "walk"]:
			names.append("walk_%s_%s" % [way, walk])
	names.append("signal_north_dark")
	names.append("walk_north_dark")
	for kind: String in ["hydrant", "mailbox", "relay_box", "news_boxes", "bicycle"]:
		for way: String in WAYS:
			names.append("%s_%s" % [kind, way])
	names.append_array(["post", "bike_stand_across", "bike_stand_up", "bin_empty", "bin_half",
			"bin_full"])
	for kind: String in ["bin_over", "bin_trash"]:
		for variant: String in ["a", "b", "c"]:
			names.append("%s_%s" % [kind, variant])
	return names

## The 39 shadows: a file and a line each and a region on the shadows' page.
func _test_every_shadow_is_installed_and_baked(t: TestRunner, groups: Dictionary) -> void:
	var names := _shadows_the_steps_draw_by()
	t.check(names.size() == 39, "the family casts 39 shadows (%d)" % names.size())
	var lines := _lines_of(groups, SHADOW_GROUP, SHADOW_FOLDER)
	var files := _files_of(SHADOW_FOLDER)
	var missing: Array[String] = []
	for name: String in names:
		var file := name + ".png"
		var region := StringName("illustrated/long-shadows/" + name)
		if not (lines.has(file) and files.has(file) and AtlasTable.baked().has_region(region)
				and AtlasTable.baked().group_of(region) == StringName(SHADOW_GROUP)):
			missing.append(name)
	t.check(missing.is_empty(), "every shadow has a file, a line and a region on the %s page (%s)"
			% [SHADOW_GROUP, ", ".join(missing.slice(0, 5))])

## One shadow for a shape, so none for a lamp's lit state, a light's colors, a bin's three fillings
## or the trash on the ground.
func _shadows_the_steps_draw_by() -> Array[String]:
	var names: Array[String] = []
	for kind: String in ["street_lamp", "signal", "walk", "hydrant", "mailbox", "relay_box", "news_boxes",
			"bicycle"]:
		for way: String in WAYS:
			names.append("%s_%s" % [kind, way])
	names.append_array(["post", "bike_stand_across", "bike_stand_up", "bin", "bin_over_a", "bin_over_b",
			"bin_over_c"])
	return names
