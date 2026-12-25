extends RefCounted
## The baked atlases' own contract: that the pages on disk were baked from the tree the suite is
## running against, that every picture the membership file names for *this bake's mode* has a
## region and nothing else does, that no two regions overlap on a page, that a group's page
## arrives on the first `acquire()` and is gone after the last `release()`, and that geometry can
## be asked for with nothing acquired at all.
##
## **Nothing here compares a region against a separately loaded picture, because there is no
## second copy left to compare it with.** The authoring sources live under `art/`, which the engine
## ignores; the bake reads them itself and the page is the only raster in the build. What guards
## the bake against changing a picture is the bake's own refusal to proceed — an unreadable member,
## an illustrated PNG whose size disagrees with its SVG, two members claiming one region name — and
## `tools/bake-atlases.sh`'s hash manifest, which `_test_the_bake_is_not_stale()` re-checks here.

const BakedRegions := preload("res://tests/baked_regions.gd")
const PageLog := preload("res://tests/atlas_page_log.gd")
const MEMBERSHIP_PATH := "res://assets/atlases/membership.json"
const MANIFEST_PATH := "res://assets/atlases/baked/bake_manifest.json"

## A page is a few hundred pictures. Well under what the tree actually holds, and far enough
## above nought that a table that failed to load cannot pass this suite by sweeping nothing.
const FEWEST_CREDIBLE_REGIONS := 400
## The same guard for the pictures drawn by hand that have a file of their own to be compared with: a diagonal's vector or
## a transfer. Their number falls with every drawing a model
## replaces, since a model's pictures are none of them.
const FEWEST_DRAWN_BY_HAND := 40

func run(t: TestRunner) -> void:
	var membership := _read_json(MEMBERSHIP_PATH)
	t.check(not membership.is_empty(), "the membership file parses")
	_test_the_bake_is_not_stale(t)
	_test_every_member_has_a_region(t, membership)
	_test_a_transfer_only_ever_stands_in_for_its_own_source(t, membership)
	_test_every_view_has_a_transfer_path_of_its_own(t)
	_test_regions_do_not_overlap(t)
	_test_geometry_needs_nothing_acquired(t)
	_test_a_page_arrives_and_leaves_with_its_references(t)
	_test_a_page_by_number_is_gray_and_answers_the_colors_of_its_pictures(t, membership)
	_test_pages_meet_a_fill_floor(t)
	_test_pages_meet_an_aspect_ceiling(t)

# ------------------------------------------------------------------ the bake ---

## The pages were baked from these sources, at these bytes. Every tool that runs the suite bakes
## first, so a failure here means either that something wrote into the tree mid-run or that the
## suite was started by hand around the wrapper — and in both cases every other check below is
## asking about a page that no longer stands for the tree it is being compared with.
func _test_the_bake_is_not_stale(t: TestRunner) -> void:
	var manifest := _read_json(MANIFEST_PATH)
	t.check(not manifest.is_empty(), "the bake manifest parses")
	if manifest.is_empty():
		return
	var inputs: Dictionary = manifest.get("inputs", {})
	t.check(inputs.size() >= FEWEST_CREDIBLE_REGIONS,
			"the bake manifest records every input it read (%d)" % inputs.size())
	var changed: Array[String] = []
	for path: String in inputs.keys():
		if FileAccess.get_sha256("res://" + path) != str(inputs[path]):
			changed.append(path)
	t.check(changed.is_empty(), "no baked source has changed since the bake: %s"
			% ", ".join(changed.slice(0, 5)))
	t.check(str(manifest.get("mode", "")) == AtlasTable.baked().bake_mode(),
			"the region table and the bake manifest agree on the mode")

## Every picture this bake's mode draws from the group is in its page, and nothing else is.
##
## **A member belongs to a mode, not only to a group.** `members` is what both bakes carry;
## `members_png` and `members_svg` are what only that one draws, and the other mode's list is not
## on the page at all — the `ground` group is why, since a default bake composes 46 of its tiles
## out of layers and carries the whole pictures of none of them. So the expected count is this
## mode's two lists, and a member of the other mode's list appearing here would fail the exact
## count below.
##
## **A group that is `drawn` carries one region more than its members** (the shadow page): the shadow
## oval (`GroundShape.SHADOW_OVAL_PICTURE`), the size the shape class draws it, in both modes.
func _test_every_member_has_a_region(t: TestRunner, membership: Dictionary) -> void:
	var groups: Dictionary = membership.get("groups", {})
	t.check(not groups.is_empty(), "the membership file lists groups")
	var mode_key := "members_svg" if AtlasTable.baked().bake_mode() == "svg" else "members_png"
	var expected := 0
	for group: String in groups.keys():
		var record: Dictionary = groups[group]
		if record.has("drawn"):
			expected += _check_the_drawn_pictures(t, group)
		var members: Array = (record.get("members", []) as Array).duplicate()
		members.append_array(record.get(mode_key, []))
		expected += members.size()
		var missing: Array[String] = []
		var misfiled: Array[String] = []
		for member: String in members:
			var name := AtlasLibrary.region_name_for(member)
			if not AtlasTable.baked().has_region(name):
				missing.append(member)
			elif AtlasTable.baked().group_of(name) != StringName(group):
				misfiled.append(member)
		t.check(missing.is_empty(), "%s: every member is baked (missing %s)"
				% [group, ", ".join(missing.slice(0, 5))])
		t.check(misfiled.is_empty(), "%s: every member is on its own group's page (%s)"
				% [group, ", ".join(misfiled.slice(0, 5))])
	var baked := BakedRegions.names().size()
	t.check(baked == expected,
			"the region table holds exactly the membership (%d regions, %d members)"
			% [baked, expected])
	t.check(expected >= FEWEST_CREDIBLE_REGIONS,
			"there were regions to ask about (%d)" % expected)

## The shadow page's picture, checked as `_test_every_member_has_a_region()` says. Answers how many
## there are.
func _check_the_drawn_pictures(t: TestRunner, group: String) -> int:
	var name := GroundShape.SHADOW_OVAL_PICTURE
	var side := 2 * GroundShape.SHADOW_PICTURE_RADIUS
	t.check(AtlasTable.baked().group_of(name) == StringName(group)
			and AtlasTable.baked().native_size(name) == Vector2i(side, side),
			"%s: the shadow picture is baked on its page at the size its shape draws it" % group)
	return 1

## **A transfer PNG stands in for its own SVG and for nothing else, so a view that has no transfer
## of its own draws its own vector rather than a neighbour's picture.** An eight-view family can
## gain diagonals and frames at different times from their transfers, one view having a PNG while
## its neighbour has none, and the one way a cardinal transfer could take a diagonal's place, or a
## frame-a transfer a frame b's, is a lookup that maps two sources to one PNG. So two things are
## asked. `AtlasLibrary.illustrated_path_for()` is one-to-one over the whole membership and keeps
## each source's own file name, state suffix included. And every region a diagonal or a transfer
## could be confused over — every `_diagonal` member, and every member that has a transfer — is,
## pixel for pixel, the raster of its own source: its own PNG where the default bake finds one, its
## own SVG where it does not or where the bake is `--svg`. Pixels rather
## than a size, because a swapped picture of the same canvas would keep the size and lose the view.
func _test_a_transfer_only_ever_stands_in_for_its_own_source(t: TestRunner, membership: Dictionary) -> void:
	var groups: Dictionary = membership.get("groups", {})
	var mode_key := "members_svg" if AtlasTable.baked().bake_mode() == "svg" else "members_png"
	var png_bake := AtlasTable.baked().bake_mode() == "png"
	var atlas := AtlasLibrary.new()
	var claimed := {}
	var shared: Array[String] = []
	var renamed: Array[String] = []
	var differing: Array[String] = []
	var asked := 0
	var diagonals_from_their_own_svg := 0
	for group: String in groups.keys():
		var record: Dictionary = groups[group]
		var members: Array = (record.get("members", []) as Array).duplicate()
		members.append_array(record.get(mode_key, []))
		var page: Image = null
		for member: String in members:
			var transfer := AtlasLibrary.illustrated_path_for(member)
			if transfer.is_empty():
				continue
			if claimed.has(transfer):
				shared.append("%s and %s" % [claimed[transfer], member])
			claimed[transfer] = member
			if transfer.get_file().get_basename() != member.get_file().get_basename():
				renamed.append(member)
			var has_transfer := FileAccess.file_exists(transfer)
			var diagonal := member.get_file().contains("_diagonal")
			if not diagonal and not has_transfer:
				continue
			var from_png := png_bake and has_transfer
			var expected := _raster_like_the_bake(transfer if from_png else "res://" + member)
			if page == null:
				page = atlas.page_image(StringName(group))
			var name := AtlasLibrary.region_name_for(member)
			asked += 1
			if diagonal and not from_png:
				diagonals_from_their_own_svg += 1
			if expected == null or not _is_the_picture(page, name, expected):
				differing.append("%s (from its own %s)" % [member, "png" if from_png else "svg"])
	t.check(shared.is_empty(), "no two sources share one transfer path (%s)"
			% ", ".join(shared.slice(0, 5)))
	t.check(renamed.is_empty(), "every transfer path keeps its source's own name (%s)"
			% ", ".join(renamed.slice(0, 5)))
	t.check(differing.is_empty(), "every region asked about is its own source's raster (%s)"
			% ", ".join(differing.slice(0, 5)))
	# The guard that the sweep asked about diagonals drawn from their own vector.
	t.check(diagonals_from_their_own_svg > 0,
			"there were diagonals drawn from their own SVG to ask about (%d)"
			% diagonals_from_their_own_svg)
	t.check(asked >= FEWEST_DRAWN_BY_HAND,
			"there were regions to compare (%d)" % asked)

## **A diagonal or a second frame has a transfer path of its own, never its cardinal's or its first
## frame's.** Asked of made-up names, so it holds whether or not the tree has such a picture with a
## transfer: the bake takes whatever PNG stands at the path this answers, for every name alike.
func _test_every_view_has_a_transfer_path_of_its_own(t: TestRunner) -> void:
	for view: String in ["thing_side", "thing_side_b", "thing_front_diagonal",
			"thing_front_diagonal_b"]:
		var transfer := AtlasLibrary.illustrated_path_for("art/made_up/%s.svg" % view)
		t.check(transfer == "res://art/illustrated/svg-transfer/made_up/%s.png" % view,
				"%s stands in from its own transfer path (%s)" % [view, transfer])

## Whether region `name` of `page`, laid on its canvas, is `expected`: the canvas is as large, the part
## the page holds is the same bytes as the same part of `expected`, and what the page leaves out is
## empty with an empty pixel to spare, so that no filtered sample of the picture misses any of it.
static func _is_the_picture(page: Image, name: StringName, expected: Image) -> bool:
	var table := AtlasTable.baked()
	var rect := table.region_rect(name)
	var part := Rect2i(table.part_at(name), rect.size)
	var canvas := Rect2i(Vector2i.ZERO, expected.get_size())
	var drawn := expected.get_used_rect()
	return table.native_size(name) == expected.get_size() and canvas.encloses(part) \
			and page.get_region(rect).get_data() == expected.get_region(part).get_data() \
			and (not drawn.has_area() or part.encloses(drawn.grow(1).intersection(canvas)))

## One source rasterised the way `tools/bake_atlases.gd`'s own `_rasterize()` does it — an SVG at
## scale 1, a PNG as it is, RGBA8, `fix_alpha_edges()` — so a region and its source compare as
## the same bytes when the page was baked from that source and as different bytes otherwise.
static func _raster_like_the_bake(path: String) -> Image:
	var bytes := FileAccess.get_file_as_bytes(path)
	if bytes.is_empty():
		return null
	var image := Image.new()
	var status := image.load_svg_from_buffer(bytes, 1.0) if path.ends_with(".svg") \
			else image.load_png_from_buffer(bytes)
	if status != OK:
		return null
	if image.get_format() != Image.FORMAT_RGBA8:
		image.convert(Image.FORMAT_RGBA8)
	image.fix_alpha_edges()
	return image

## A region lies inside its page, and the one-pixel border every region owns is its own: two
## regions grown by `PADDING` never touch. That is what makes an extruded border true for both
## of a pair of neighbours rather than for whichever was written last.
func _test_regions_do_not_overlap(t: TestRunner) -> void:
	var by_group: Dictionary = {}
	for name: StringName in BakedRegions.names():
		var group := AtlasTable.baked().group_of(name)
		if not by_group.has(group):
			by_group[group] = []
		(by_group[group] as Array).append(name)
	for group: StringName in by_group.keys():
		var page := Rect2i(Vector2i.ZERO, AtlasTable.baked().page_size(group))
		var padded: Array[Rect2i] = []
		var outside: Array[String] = []
		var names: Array = by_group[group]
		for name: StringName in names:
			var rect := AtlasTable.baked().region_rect(name)
			if not page.encloses(rect.grow(AtlasLibrary.PADDING)):
				outside.append(String(name))
			if not Rect2i(Vector2i.ZERO, AtlasTable.baked().native_size(name)).encloses(
					Rect2i(AtlasTable.baked().part_at(name), rect.size)):
				outside.append(String(name) + " (its part is not on its own canvas)")
			padded.append(rect.grow(AtlasLibrary.PADDING))
		t.check(outside.is_empty(), "%s: every region and its padding is on the page (%s)"
				% [group, ", ".join(outside.slice(0, 5))])
		var overlaps := 0
		for i in padded.size():
			for j in range(i + 1, padded.size()):
				if padded[i].intersects(padded[j]):
					overlaps += 1
		t.check(overlaps == 0, "%s: no two padded regions overlap (%d pairs do)"
				% [group, overlaps])

## **A page by number reaches the card as it was baked**: gray, one byte a pixel, with no smaller copies of itself, since
## an import that made it anything else would mix two numbers or take the memory back that it saves. And each number stands
## for the color its source has there, which is asked of one picture a page, as every picture of a page shares its colors.
func _test_a_page_by_number_is_gray_and_answers_the_colors_of_its_pictures(t: TestRunner, membership: Dictionary) -> void:
	var table := AtlasTable.baked()
	var groups: Dictionary = membership.get("groups", {})
	var asked := 0
	var atlas := AtlasLibrary.new()
	var canvas := Node2D.new()
	for group: String in groups.keys():
		var record: Dictionary = groups[group]
		t.check((record.members as Array).all(func(one: String) -> bool:
			return atlas.is_by_number(AtlasLibrary.region_name_for(one)) == bool(record.get("by_number", false))),
				"%s: the library knows which of its pictures are by number" % group)
		if not record.get("by_number", false):
			continue
		asked += 1
		var texture: Texture2D = load(AtlasLibrary.BAKED_ROOT + group + ".png")
		var page := texture.get_image()
		t.check(page.get_format() == Image.FORMAT_L8 and not page.has_mipmaps(),
				"%s: one byte a pixel and no smaller copies" % group)
		var numbers := page.get_data()
		var wide := page.get_width()
		var colors := table.region_rect(StringName(AtlasLibrary.COLORS_OF % group)).position
		var member: String = (record.members as Array)[0]
		var name := AtlasLibrary.region_name_for(member)
		var source := Image.new()
		t.check(source.load_png_from_buffer(FileAccess.get_file_as_bytes("res://" + member)) == OK, "%s is readable" % member)
		source.convert(Image.FORMAT_RGBA8)
		var part := Rect2i(table.part_at(name), table.region_rect(name).size)
		var pixels := source.get_region(part).get_data()
		var at := table.region_rect(name).position
		var others := 0
		for pixel in part.size.x * part.size.y:
			var number := numbers[(at.y + pixel / part.size.x) * wide + at.x + pixel % part.size.x]
			if pixels[pixel * 4 + 3] == 0:
				others += int(number != 0)
				continue
			for channel in 4:
				if numbers[(colors.y + channel) * wide + number] != pixels[pixel * 4 + channel]:
					others += 1
					break
		t.check(others == 0, "%s: every pixel of %s has its own color (%d have another)" % [group, member, others])
		atlas.acquire(StringName(group))
		canvas.material = atlas.material_of(name)
		var cut := atlas.region_by_number(name, canvas)
		t.check(cut != null and cut.region == Rect2(table.region_rect(name)) and atlas.region_by_number(name, canvas) == cut,
				"%s: a canvas that wears its colors draws %s" % [group, member])
		canvas.material = null
		atlas.release(StringName(group))
	canvas.free()
	t.check(asked > 0, "there were pages by number to ask about (%d)" % asked)

# -------------------------------------------------------------- the lifetime ---

## The questions a layout pass asks — how big is this picture, do we have one — are answered
## from the table, with no page loaded. A consumer that had to acquire a group to measure a
## shadow would hold a megabyte of texture to read two integers. And a library is built over that
## table alone: the `Sitting` builds one before any boot opens a loading window, so building it
## must read no page from disk, which the run log's silence about every group shows.
func _test_geometry_needs_nothing_acquired(t: TestRunner) -> void:
	var _built := AtlasLibrary.new()
	var pages := PageLog.new(_built)
	var name := &"ui/pause"
	t.check(AtlasTable.baked().has_region(name), "the table knows a region with nothing acquired")
	t.check(AtlasTable.baked().native_size(name) != Vector2i.ZERO,
			"a native size is answered with nothing acquired")
	var loaded: Array[String] = []
	for group: StringName in AtlasTable.baked().groups():
		if pages.loads(group) > 0:
			loaded.append(String(group))
	pages.stop()
	t.check(not AtlasTable.baked().groups().is_empty() and loaded.is_empty(),
			"building a library read no page from disk (%s)" % ", ".join(loaded))
	t.check(AtlasTable.baked().native_size(&"no/such/picture") == Vector2i.ZERO,
			"an unknown region has no size")
	t.check(not AtlasTable.baked().has_region(&"no/such/picture"), "an unknown region is not known")

## The page arrives on the first reference and is *gone* on the last — checked through a
## `WeakRef` to the texture itself, since a page dropped from the library's hands while the texture
## stays resident is exactly the bug this file exists to prevent, and through the run log's one load
## line and one release line, the page's life as the game writes it (`tests/atlas_page_log.gd`).
func _test_a_page_arrives_and_leaves_with_its_references(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	var pages := PageLog.new(atlas)
	var name := &"ui/pause"
	atlas.acquire(&"ui")
	t.check(pages.loads(&"ui") == 1, "the first acquire reads the page from disk")
	var region := atlas.region(name)
	t.check(region != null, "an acquired group answers its region")
	if region == null:
		pages.stop()
		return
	t.check(region.filter_clip, "a region clips its own filtering")
	var table := AtlasTable.baked()
	var cut := 0
	var misreported: Array[String] = []
	for other in BakedRegions.on(&"ui"):
		var picture := atlas.region(other)
		if picture.region.size != picture.get_size():
			cut += 1
		if picture.get_size() != Vector2(table.native_size(other)) \
				or picture.margin.position != Vector2(table.part_at(other)):
			misreported.append(String(other))
	t.check(misreported.is_empty(),
			"a region reports the picture's own size and lies at its place on it, not the page's (%s)"
			% ", ".join(misreported.slice(0, 5)))
	t.check(cut > 0, "there were pictures cut to their outline to ask about (%d)" % cut)
	t.check(atlas.region(name) == region, "a region is handed out once and cached")
	atlas.acquire(&"ui")
	t.check(pages.loads(&"ui") == 1, "a second acquire reads nothing more")
	var page: WeakRef = weakref(region.atlas)
	atlas.release(&"ui")
	t.check(page.get_ref() != null and pages.releases(&"ui") == 0,
			"the page survives while a reference is left")
	t.check(atlas.region(name) != null, "and its regions still answer")
	region = null
	atlas.release(&"ui")
	t.check(pages.releases(&"ui") == 1, "the last release drops the page")
	t.check(page.get_ref() == null, "the page texture is gone once nothing holds it")
	pages.stop()
	# What a released group answers `region()` — null, with a `push_error` naming the region —
	# is deliberately not exercised here. The error would be a real engine error in the run's
	# output, and an engine error in a suite makes the gate red whether or not a test expected
	# it; the state above is the same claim without the noise.
	t.check(AtlasTable.baked().native_size(name) != Vector2i.ZERO,
			"and its geometry is still answerable afterwards")

func _read_json(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var parser := JSON.new()
	if parser.parse(FileAccess.get_file_as_string(path)) != OK:
		return {}
	var data: Variant = parser.data
	return data if data is Dictionary else {}

# ------------------------------------------------------------------ the fit ---

## One group's own geometry, read from the region table rather than from the membership file, so
## a group that gains or loses members — or a group that does not exist yet, the way `stroller`
## is about to split into three and `head_indicators` is about to fold into `ui` — is measured as
## it actually is rather than by a name this suite happens to know today.
class _GroupShape:
	var count := 0
	## Every member's own area plus the one-pixel border `AtlasLibrary.PADDING` gives it on every
	## side — what a member actually costs the page, since its border is never shared with a
	## neighbour (`AtlasLibrary.SEPARATION`, twice `PADDING`, is what keeps it that way).
	var bordered_area := 0
	## The group's own native sizes, kept so the aspect check can work out the ceiling its page
	## is held to (`_aspect_ceiling()`).
	var sizes: Array[Vector2i] = []

static func _group_shapes() -> Dictionary:
	var shapes: Dictionary = {}
	for name: StringName in BakedRegions.names():
		var group := AtlasTable.baked().group_of(name)
		if not shapes.has(group):
			shapes[group] = _GroupShape.new()
		var shape: _GroupShape = shapes[group]
		var size := AtlasTable.baked().region_rect(name).size
		shape.count += 1
		var bordered := size + Vector2i.ONE * (2 * AtlasLibrary.PADDING)
		shape.bordered_area += bordered.x * bordered.y
		shape.sizes.append(size)
	return shapes

## The fill floor a page's member area (each member's own picture plus its one-pixel border, see
## `_GroupShape`) must clear over the page's own area. **Loosens for a small group** —
## `52 + 5·ln(member count)`, clamped to `[35, 90]` — because a greedy packer only ever plugs a
## gap with a member it has not placed yet: a page of a few hundred pictures has hundreds of
## chances to fill the room beside and under a tall one, and a page of five or six has only that
## many. The curve rises fastest where the difference between "a handful" and "a dozen" is
## largest and flattens once a group is big enough that the packer's own choices, not its member
## count, decide how tight the page is. Calibrated against `plan()`'s own width search — every
## page the bake currently writes clears it with room to spare — and so the same rule, run
## against a page this test's own suite temporarily rebuilt with the shelf packer this milestone
## replaced, did not.
static func _fill_floor_percent(member_count: int) -> float:
	return clampf(52.0 + 5.0 * log(float(member_count)), 35.0, 90.0)

## Every page's fill clears `_fill_floor_percent()`. Run once against the shelf packer this
## milestone replaced (`tools/bake_atlases.gd` reverted, one forced bake, this suite alone): it
## failed on `street_kit`, `interior`, `events`, `buildings` and `ground` — the four PLAYTEST-109
## measured as worst, and a fifth the raised floor below now also catches — and failed the aspect
## ceiling on all ten, which is why the floor is not simply raised until everything passes: a
## floor a shelf-packed page can still clear is not a floor.
func _test_pages_meet_a_fill_floor(t: TestRunner) -> void:
	var shapes := _group_shapes()
	for group: StringName in shapes.keys():
		var shape: _GroupShape = shapes[group]
		var page := AtlasTable.baked().page_size(group)
		var fill := 100.0 * float(shape.bordered_area) / float(page.x * page.y)
		var floor_percent := _fill_floor_percent(shape.count)
		t.check(fill >= floor_percent,
				"%s: fill %.1f%% clears its floor %.1f%% for %d members (page %dx%d)"
				% [group, fill, floor_percent, shape.count, page.x, page.y])

## The aspect ratio (longer side over shorter) a well-packed page should not exceed, restated
## here from its rule so that a change in what `plan()` takes for square enough is noticed rather
## than followed: `1.8` when no single member dominates, loosened to `1.0 + dominance` — the
## largest of a member's own width or height over the square root of the group's total bordered
## area — when one member already needs most of one side of an ideally square page.
static func _aspect_ceiling(sizes: Array[Vector2i]) -> float:
	var bordered_area := 0
	var longest := 0
	for size in sizes:
		var bordered := size + Vector2i.ONE * (2 * AtlasLibrary.PADDING)
		bordered_area += bordered.x * bordered.y
		longest = maxi(longest, maxi(size.x, size.y))
	return maxf(1.8, 1.0 + float(longest) / sqrt(float(bordered_area)))

## Every baked page's aspect ratio stays under `_aspect_ceiling()`, so the width search `plan()`
## ran when the page was baked delivered a page as square as the group's shapes allow. The
## same reverted-packer run that proves the fill floor also proves this one: every shelf-packed
## page is a single strip, tens of times wider than it is tall, which is exactly the shape this
## check exists to catch.
func _test_pages_meet_an_aspect_ceiling(t: TestRunner) -> void:
	var shapes := _group_shapes()
	for group: StringName in shapes.keys():
		var shape: _GroupShape = shapes[group]
		var page := AtlasTable.baked().page_size(group)
		var aspect := float(maxi(page.x, page.y)) / float(mini(page.x, page.y))
		var ceiling := _aspect_ceiling(shape.sizes)
		t.check(aspect <= ceiling,
				"%s: aspect %.3f stays under its ceiling %.3f (page %dx%d)"
				% [group, aspect, ceiling, page.x, page.y])
