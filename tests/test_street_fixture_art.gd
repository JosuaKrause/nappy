extends RefCounted
## The street's fixtures as pictures: `art/illustrated/street-fixtures/`, a direct PNG family
## rendered from models, has a line in the membership file for each of its files, every one of them
## in `street_kit`, and every name the later steps draw by is among them and baked. The same holds for the 39 long shadows they cast, which stand beside the
## walkers' in `art/illustrated/long-shadows/` on the `shadows` page.
##
## This reads the folder, the membership file and the region table, and builds no game object.
## `tests/test_atlas_library.gd` holds that every line of the membership file has a region, and the
## bake itself stops on a line whose file is gone; what neither sees is a file the family has no line
## for, which is baked nowhere and which the game then cannot draw, and a name the family lacks. The names are written out here as text, since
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
	_test_each_file_has_a_line(t, lines, files)
	_test_every_name_the_steps_draw_by_is_baked(t)
	_test_every_shadow_is_installed_and_baked(t, membership)
	for way: String in WAYS:
		_test_the_glass_is_the_lit_pixels_that_differ(t, way)

## The glass picture of a lamp is the pixels of its lit picture that differ from its dark one, by more than 30
## levels summed, and nothing else: laid over the lamp it changes the glass alone, and a lamp rendered anew
## without its glass cut anew fails here.
func _test_the_glass_is_the_lit_pixels_that_differ(t: TestRunner, way: String) -> void:
	var pictures: Array[Image] = []
	for state: String in ["", "_lit", "_glass"]:
		pictures.append(Image.load_from_file(ProjectSettings.globalize_path(
				"%s/street_lamp_%s%s.png" % [FOLDER, way, state])))
	var dark := pictures[0]
	var lit := pictures[1]
	var glass := pictures[2]
	t.check(glass.get_size() == lit.get_size(), "the %s glass lies on the lamp's own canvas" % way)
	var kept := 0
	var wrong := 0
	for y in lit.get_height():
		for x in lit.get_width():
			var before := dark.get_pixel(x, y)
			var after := lit.get_pixel(x, y)
			var moved := 255.0 * (absf(after.r - before.r) + absf(after.g - before.g)
					+ absf(after.b - before.b) + absf(after.a - before.a))
			var of_the_glass := after.a > 0.0 and roundf(moved) > 30.0
			var shown := glass.get_pixel(x, y)
			kept += 1 if of_the_glass else 0
			if (of_the_glass and not shown.is_equal_approx(after)) or (not of_the_glass and shown.a > 0.0):
				wrong += 1
	t.check(kept > 20 and wrong == 0, "and is the %d lit pixels that differ (%d wrong)" % [kept, wrong])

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

func _test_each_file_has_a_line(t: TestRunner, lines: Array[String],
		files: Array[String]) -> void:
	t.check(not files.is_empty(), "the family has pictures (%d)" % files.size())
	var unlisted: Array[String] = []
	for file: String in files:
		if not lines.has(file):
			unlisted.append(file)
	t.check(unlisted.is_empty(), "every file of the family has a line in %s (%s)"
			% [GROUP, ", ".join(unlisted.slice(0, 5))])

func _test_every_name_the_steps_draw_by_is_baked(t: TestRunner) -> void:
	var names := _names_the_steps_draw_by()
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

## The 67 names the code asks for a fixture by.
func _names_the_steps_draw_by() -> Array[String]:
	var names: Array[String] = []
	for way: String in WAYS:
		names.append("street_lamp_%s" % way)
		names.append("street_lamp_%s_lit" % way)
		names.append("street_lamp_%s_glass" % way)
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
