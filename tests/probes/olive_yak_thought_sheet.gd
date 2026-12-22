extends RefCounted
## **The sheet of every cloud the game can raise**, for the player to judge (inbox #2066 in velvet-kestrel, second
## statement: "for every possible thought bubble"): each cloud laid through the real `ThoughtBubble` over the pages
## it holds (`ThoughtBubble.GROUPS`, so a picture on any other page is no cloud: nothing pops in), its picture and
## sign the ones `HintPictures` and `HintSigns` give, at its real size (a pixel of the sheet is a pixel of the
## screen at the camera's play zoom, `ZOOM`), with the words her thought says under it (`HintWords`) and the lesson
## in a line, and every row that declares no thought with the reason its catalogue row gives. It draws no art: every
## picture is a region of an existing page.
##
## **What is on it.** First every hint that is not about a thing seen (the way to the park, the wrong way, the
## crosswalk, crossing the street, turning back, the chalk mark, the hut). Then each row that declares a thought
## (`EventDef.thought()`), one cloud for each case its declaration may raise (the cases `SeenThings` names it by:
## *keep away* and *not that way* for a thing to avoid, with *cross* and *fine, far* where it declares
## that answer; *fine, with room* or *fine, quiet* for a harmless one), the row's thought picture
## (`EventPictures.thought_picture_of()`) beside three sound lines for a thing to avoid, beside the arrow across its
## street for a thing to cross for (in each of the four ways, as a way walked and as a way back) and alone for a harmless one.
## Then the pictures the entry olive-yak altered beside their alternatives (its plan, step 5), each case's real words
## under them: the schoolchildren as one child (the badge's silhouette), two side by side and three (the pick); the
## cafe tables as the bare table and as the table with its sitter (the pick). Last the rows that declare none, each
## with the reason written above its declaration in `event_catalogue.gd` (`# **Thought**:`).
##
## Not a suite: it saves a PNG and a text and prints where, so it lives under `tests/probes/`, where the runner never
## discovers it, and runs only by name, headless (a headless run makes no pixels, so the sheet is composed on the CPU
## from the recorded draw calls of the real bubble and the pages' own images, the words by the text server):
##
##     tools/test.sh probes/olive_yak_thought_sheet.gd
##
## Output goes to `OUT_DIR`, a scratch folder git ignores, so a run never writes over a sheet already kept as evidence:
## `sheet.png` and `sheet.txt` (every cloud with its picture's regions, its sign, its words and its lesson, then every row
## that declares none). A sheet kept is copied from there into its own evidence folder.

const OUT_DIR := "res://build/olive-yak-thought-sheet"
const CATALOGUE_SOURCE := "res://src/events/data/event_catalogue.gd"
## The camera's play zoom (`scenes/player/stroller.tscn`): screen pixels per world pixel.
const ZOOM := 2
const FONT_SIZE := 14
const SMALL_FONT := 12
const CELL_WIDTH := 330
const MARGIN := 16
const COLUMNS := 4
const BACKGROUND := Color("c9c3b3")
const INK := Color("1c1a22")
const FAINT := Color("4a4654")
const BAND := Color("b2ab99")

## Every lesson a case teaches, in a line (`docs/EVENTS.md`, "What each thought teaches").
const CASE_LESSONS := {
	&"cross": "cross the street at the crosswalk, away from the noise",
	&"keep_away": "keep clear of it",
	&"not_that_way": "her way leaves that street before its noise, so she is not going that way anyway",
	&"fine_far": "a noise across the street does not cost her",
	&"fine_room": "pass it on its own sidewalk",
	&"fine_quiet": "pass it on its own sidewalk",
}

## Records what the bubble lays.
class _Recorder extends SceneryDrawer:
	var laid: Array[Dictionary] = []

	## Overrides SceneryDrawer.draw.
	func draw(_canvas: CanvasItem, texture: Texture2D, rect: Rect2, source: Rect2,
			tint := Color.WHITE, quarter_turns := 0) -> void:
		laid.append({"texture": texture, "rect": rect, "source": source, "tint": tint, "turns": quarter_turns})

## One cloud of the sheet.
class _Cloud:
	var title := ""
	var picture: HintPicture = null
	var sign := HintSign.new()
	var regions := ""
	var sign_name := ""
	var words := ""
	var lesson := ""

var _pages := {}
var _problems: Array[String] = []

func run(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	var recorder := _Recorder.new()
	var bubble := ThoughtBubble.new()
	bubble.use_atlas(atlas)
	bubble.draw_through(recorder)
	t.add_child(bubble)
	var sections := _sections(HintPictures.new(atlas), HintSigns.new(), HintWords.new())
	var only := OS.get_environment("SHEET_ONLY_TITLE")
	var none_rows := _rows_that_declare_none()
	if only != "":
		# SHEET_ONLY_TITLE keeps the clouds whose title starts with it, and no row that declares none.
		none_rows.clear()
		var kept: Array[Dictionary] = []
		for section: Dictionary in sections:
			var matching: Array[_Cloud] = []
			for cloud: _Cloud in section["clouds"]:
				if cloud.title.begins_with(only):
					matching.append(cloud)
			if not matching.is_empty():
				kept.append({"title": section["title"], "clouds": matching})
		sections = kept
	var height := MARGIN
	var plan: Array[Dictionary] = []
	for section: Dictionary in sections:
		var clouds: Array[_Cloud] = []
		clouds.assign(section["clouds"])
		var rows := ceili(float(clouds.size()) / float(COLUMNS))
		plan.append({"title": section["title"], "clouds": clouds, "top": height})
		height += 30 + rows * _cell_height()
	var none_top := height
	height += 30 + none_rows.size() * 38 + MARGIN
	var width := MARGIN * 2 + COLUMNS * CELL_WIDTH
	var sheet := Image.create(width, height, false, Image.FORMAT_RGBA8)
	sheet.fill(BACKGROUND)
	var text := PackedStringArray()
	var laid_clouds := 0
	var cloud_count := 0
	for part: Dictionary in plan:
		_heading(sheet, String(part["title"]), Vector2i(MARGIN, int(part["top"])), width)
		text.append("== %s" % part["title"])
		var clouds: Array[_Cloud] = []
		clouds.assign(part["clouds"])
		cloud_count += clouds.size()
		for i in clouds.size():
			var cloud := clouds[i]
			var at := Vector2i(MARGIN + (i % COLUMNS) * CELL_WIDTH, int(part["top"]) + 30 + (i / COLUMNS) * _cell_height())
			if await _lay(t, bubble, recorder, sheet, cloud, at):
				laid_clouds += 1
			text.append("%s | %s | sign: %s | \"%s\" | lesson: %s" % [cloud.title, cloud.regions,
					cloud.sign_name, cloud.words, cloud.lesson])
	_heading(sheet, "Rows that declare no thought, and why (event_catalogue.gd)", Vector2i(MARGIN, none_top), width)
	text.append("== Rows that declare no thought")
	for i in none_rows.size():
		var row: Dictionary = none_rows[i]
		var y := none_top + 30 + i * 38
		_write(sheet, String(row["id"]), Vector2i(MARGIN, y), INK, FONT_SIZE, 200)
		_write(sheet, String(row["why"]), Vector2i(MARGIN + 210, y), FAINT, SMALL_FONT, width - MARGIN * 2 - 210)
		text.append("%s | %s" % [row["id"], row["why"]])
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT_DIR))
	sheet.save_png(ProjectSettings.globalize_path(OUT_DIR + "/sheet.png"))
	var file := FileAccess.open(OUT_DIR + "/sheet.txt", FileAccess.WRITE)
	file.store_string("\n".join(text) + "\n")
	file.close()
	print("SHEET %d clouds laid, %d rows declare none, %d problems: %s" % [laid_clouds, none_rows.size(),
			_problems.size(), "; ".join(_problems)])
	print("SHEET saved %s (%d x %d)" % [OUT_DIR + "/sheet.png", width, height])
	t.check(_problems.is_empty(), "every cloud's picture is on a page the bubble holds (%s)" % "; ".join(_problems))
	t.check(laid_clouds == cloud_count, "the sheet lays every cloud (%d of %d)" % [laid_clouds, cloud_count])
	bubble.queue_free()

func _cell_height() -> int:
	return 46 * ZOOM + 104

# ---------------------------------------------------------------- the clouds ---

func _sections(pictures: HintPictures, signs: HintSigns, words: HintWords) -> Array[Dictionary]:
	var sections: Array[Dictionary] = []
	var fixed: Array[_Cloud] = []
	var none := ThoughtPicture.new()
	for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
		fixed.append(_fixed(pictures, signs, words, HintKind.Kind.WAY_TO_PARK, none, step,
				"the park, day 1: next step %s" % _named(step),
				"the goal is a park, and that one is it; day 1 shows the way, day 2 no longer does"))
	fixed.append(_fixed(pictures, signs, words, HintKind.Kind.WAY_TO_PARK, none, Vector2i.ZERO,
			"the park, day 2: the tree alone", "the goal is a park, and that one is it"))
	fixed.append(_fixed(pictures, signs, words, HintKind.Kind.BACK_TO_ROUTE, none, Vector2i.LEFT,
			"the wrong way, arrow left", "this is not the way, so she turns back"))
	fixed.append(_fixed(pictures, signs, words, HintKind.Kind.USE_ZEBRA, none, Vector2i.ZERO,
			"use the crosswalk, a street running up the screen", "the road is for cars, cross on the stripes"))
	fixed.append(_fixed(pictures, signs, words, HintKind.Kind.USE_ZEBRA, none, Vector2i.DOWN,
			"use the crosswalk, a street running across the screen", "the road is for cars, cross on the stripes"))
	fixed.append(_fixed(pictures, signs, words, HintKind.Kind.CROSS_STREET, none, Vector2i.RIGHT,
			"cross the street, to the right", "a blocked sidewalk is answered on the other one"))
	fixed.append(_fixed(pictures, signs, words, HintKind.Kind.CROSS_STREET, none, Vector2i.DOWN,
			"cross the street, down", "a blocked sidewalk is answered on the other one"))
	fixed.append(_fixed(pictures, signs, words, HintKind.Kind.TURN_BACK, none, Vector2i.LEFT,
			"turn back, a way back is true", "this street is shut, go back"))
	fixed.append(_fixed(pictures, signs, words, HintKind.Kind.TURN_BACK, none, Vector2i.ZERO,
			"turn back, no way back is true", "this street is shut"))
	fixed.append(_fixed(pictures, signs, words, HintKind.Kind.CHALK_MARK, none, Vector2i.ZERO,
			"the chalk mark", "go and look"))
	fixed.append(_fixed(pictures, signs, words, HintKind.Kind.WALK_THROUGH_HUT,
			EventPictures.overlaid(EventPictures.silhouette_of(EventDef.Look.CHECKPOINT_HUT)), Vector2i.ZERO,
			"the checkpoint hut (also with a post in sight)", "you may pass this door", WalkThroughHutWatcher.HUT))
	fixed.append(_fixed(pictures, signs, words, HintKind.Kind.WALK_THROUGH_HUT,
			EventPictures.overlaid(EventPictures.silhouette_of(EventDef.Look.CHECKPOINT_POST)), Vector2i.ZERO,
			"the guard at an alley's post, no hut in sight", "you may pass this door", WalkThroughHutWatcher.POST))
	sections.append({"title": "Hints that are not about a thing seen", "clouds": fixed})
	var avoid: Array[_Cloud] = []
	var harmless: Array[_Cloud] = []
	for def in CatalogueRows.every():
		var spec := def.thought()
		if not spec.raises():
			continue
		for kind in _cases_of(spec):
			if kind == SeenCase.Kind.CROSS:
				avoid.append_array(_crossed_for_in_every_way(pictures, signs, words, def))
				continue
			var cloud := _thing_seen(pictures, signs, words, def, kind)
			if spec.is_to_avoid():
				avoid.append(cloud)
			else:
				harmless.append(cloud)
	sections.append({"title": "Things to avoid: the picture beside three sound lines, or for a thing to cross for the arrow across its street (a way walked, the slim arrow; a way back, the U-turn arrow)", "clouds": avoid})
	sections.append({"title": "Harmless things: the picture alone", "clouds": harmless})
	sections.append({"title": "The altered pictures beside their alternatives (the pick is marked PICK)",
			"clouds": _alternatives(pictures, signs, words)})
	return sections

## A thing to cross for in each of the four ways across its street, as a way she walks (the slim arrow) and as a way
## back (the U-turn arrow, where the far sidewalk lies behind the way she walks).
func _crossed_for_in_every_way(pictures: HintPictures, signs: HintSigns, words: HintWords, def: EventDef) -> Array[_Cloud]:
	var clouds: Array[_Cloud] = []
	for back: bool in [false, true]:
		for step: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var way := ThoughtWay.back(step) if back else ThoughtWay.walk(step)
			var cloud := _thing_seen(pictures, signs, words, def, SeenCase.Kind.CROSS, null,
					"%s, cross, %s %s" % [def.id(), "way back" if back else "way across", _named(step)], way)
			clouds.append(cloud)
	return clouds

func _named(step: Vector2i) -> String:
	match step:
		Vector2i.UP:
			return "up"
		Vector2i.DOWN:
			return "down"
		Vector2i.LEFT:
			return "left"
	return "right"

## The schoolchildren and the cafe tables, each in the case a walk meets it in most, as its pick and as each
## alternative the plan put beside it.
func _alternatives(pictures: HintPictures, signs: HintSigns, words: HintWords) -> Array[_Cloud]:
	var school := Shipped.rows().by_id("schoolchildren")
	var cafe := Shipped.rows().by_id("cafe_tables")
	var a := StringName(EventPictures.SCHOOLCHILD_A)
	var b := StringName(str(EventPictures.SCHOOLCHILD_B_BY_VIEW["side"]))
	var clouds: Array[_Cloud] = []
	clouds.append(_thing_seen(pictures, signs, words, school, SeenCase.Kind.KEEP_AWAY,
			EventPictures.overlaid([a] as Array[StringName]), "A. schoolchildren: one child (before; the badge)"))
	clouds.append(_thing_seen(pictures, signs, words, school, SeenCase.Kind.KEEP_AWAY,
			ThoughtPicture.new().beside(a, EventPictures.native_size(String(a)))
					.beside(b, EventPictures.native_size(String(b))), "B. schoolchildren: two children (alternative)"))
	clouds.append(_thing_seen(pictures, signs, words, school, SeenCase.Kind.KEEP_AWAY, null,
			"C. schoolchildren: three children (PICK)"))
	clouds.append(_thing_seen(pictures, signs, words, cafe, SeenCase.Kind.CROSS,
			EventPictures.overlaid([StringName(EventPictures.CAFE_TABLE)] as Array[StringName]),
			"D. cafe tables: the bare table (before; alternative)", ThoughtWay.walk(Vector2i.RIGHT)))
	clouds.append(_thing_seen(pictures, signs, words, cafe, SeenCase.Kind.CROSS, null,
			"E. cafe tables: the table with its sitter (PICK)", ThoughtWay.walk(Vector2i.RIGHT)))
	return clouds

## The cases `SeenThings` may name a row by, from what the row declares.
func _cases_of(spec: ThoughtSpec) -> Array[SeenCase.Kind]:
	var found: Array[SeenCase.Kind] = []
	if spec.is_to_avoid():
		if spec.may_be_crossed_for():
			found.append(SeenCase.Kind.CROSS)
		found.append(SeenCase.Kind.KEEP_AWAY)
		found.append(SeenCase.Kind.NOT_THAT_WAY)
		if spec.may_be_called_fine_across():
			found.append(SeenCase.Kind.FINE_FAR)
	elif spec.is_harmless_with_room():
		found.append(SeenCase.Kind.FINE_ROOM)
	elif spec.is_harmless_quiet():
		found.append(SeenCase.Kind.FINE_QUIET)
	return found

func _fixed(pictures: HintPictures, signs: HintSigns, words: HintWords, kind: HintKind.Kind,
		subject: ThoughtPicture, direction: Vector2i, title: String, lesson: String, called := &"") -> _Cloud:
	var cloud := _Cloud.new()
	cloud.title = title
	cloud.picture = pictures.of(kind, subject, direction if _lays_a_crosswalk(kind) else Vector2i.ZERO)
	cloud.sign = signs.of(kind, _way_of(kind, direction))
	cloud.sign_name = String(cloud.sign.region()) if not cloud.sign.is_none() else "none"
	cloud.regions = ", ".join(subject.names()) if not subject.is_empty() else "the hint's own picture"
	cloud.words = words.line_for(HintKind.id_of(kind), direction, &"", called)
	cloud.lesson = lesson
	return cloud

## Whether the hint shows a crosswalk, which `direction` lays the way its street runs.
func _lays_a_crosswalk(kind: HintKind.Kind) -> bool:
	return kind == HintKind.Kind.CROSS_STREET or kind == HintKind.Kind.USE_ZEBRA

## The way the hint names when its arrow points `direction`: one she walks on across the street, one back for
## a barrier and the wrong way, none for any other.
func _way_of(kind: HintKind.Kind, direction: Vector2i) -> ThoughtWay:
	match kind:
		HintKind.Kind.CROSS_STREET, HintKind.Kind.WAY_TO_PARK:
			return ThoughtWay.walk(direction)
		HintKind.Kind.TURN_BACK, HintKind.Kind.BACK_TO_ROUTE:
			return ThoughtWay.back(direction)
	return ThoughtWay.none()

## A thought about `def`'s thing in case `kind`, its picture `laid` where given (an alternative) and the row's own
## thought picture otherwise, titled `title` where given.
func _thing_seen(pictures: HintPictures, signs: HintSigns, words: HintWords, def: EventDef,
		kind: SeenCase.Kind, laid: ThoughtPicture = null, title := "", way := ThoughtWay.none()) -> _Cloud:
	var hint := HintKind.Kind.WALK_WIDE if def.thought().is_to_avoid() else HintKind.Kind.WALK_PAST
	var subject := laid if laid != null else EventPictures.thought_picture_of(def.picture())
	var cloud := _Cloud.new()
	cloud.title = title if title != "" else "%s, %s" % [def.id(), String(SeenCase.id_of(kind))]
	cloud.picture = pictures.of(hint, subject, Vector2i.ZERO)
	cloud.sign = signs.of(hint, way)
	cloud.sign_name = String(cloud.sign.region()) if not cloud.sign.is_none() else "none"
	cloud.regions = ", ".join(subject.names())
	cloud.words = words.line_for(HintKind.id_of(hint), Vector2i.ZERO, SeenCase.id_of(kind), def.thought().called_as())
	cloud.lesson = String(CASE_LESSONS[SeenCase.id_of(kind)])
	return cloud

## The rows that declare none and the reason each gives, read from the comment above its declaration in the catalogue's
## source (`# **Thought**: ...` over `row.thought(ThoughtSpec.none())`).
func _rows_that_declare_none() -> Array[Dictionary]:
	var reasons := _reasons_in_the_catalogue()
	var found: Array[Dictionary] = []
	for def in CatalogueRows.every():
		if def.thought().is_declared() and not def.thought().raises():
			found.append({"id": def.id(), "why": String(reasons.get(def.id(), "a redraft of another row (known_as): it inherits that row's declaration and its reason"))})
	return found

## Every row's reason, by id, from the catalogue's source.
func _reasons_in_the_catalogue() -> Dictionary:
	var reasons := {}
	var source := FileAccess.get_file_as_string(CATALOGUE_SOURCE).split("\n")
	var id := ""
	for i in source.size():
		var line := source[i].strip_edges()
		var open := line.find("_draft(")
		if open >= 0:
			var rest := line.substr(open + "_draft(".length())
			id = rest.substr(0, rest.find(")")).trim_prefix("\"").trim_suffix("\"")
			if id == "BURNT_SHELL_ID":
				id = EventCatalogue.BURNT_SHELL_ID
		if line.begins_with("row.thought("):
			var block: Array[String] = []
			var j := i - 1
			while j >= 0 and source[j].strip_edges().begins_with("#"):
				block.push_front(source[j].strip_edges().trim_prefix("#").strip_edges())
				j -= 1
			var why := " ".join(block).replace("**Thought**: ", "")
			if id == "id":
				reasons["roadblock"] = why
				reasons["closing_roadblock"] = why
			else:
				reasons[id] = why
	return reasons

# ------------------------------------------------------------------ laying ---

## Lays one cloud at `at` (the top-left of its cell): the real bubble's draw calls, its title, its words and its lesson.
func _lay(t: TestRunner, bubble: ThoughtBubble, recorder: _Recorder, sheet: Image, cloud: _Cloud,
		at: Vector2i) -> bool:
	_write(sheet, cloud.title, at, FAINT, SMALL_FONT, CELL_WIDTH - 8)
	if cloud.picture == null:
		_problems.append("%s has no picture on the pages the bubble holds" % cloud.title)
		_write(sheet, "NO PICTURE", at + Vector2i(0, 20), Color.RED, FONT_SIZE, CELL_WIDTH)
		return false
	recorder.laid.clear()
	bubble.put_up(cloud.picture, cloud.sign)
	await t.get_tree().process_frame
	var origin := Vector2(float(at.x) + 8.0 + 33.0 * ZOOM, float(at.y + 18) + 96.0 * ZOOM)
	for call in recorder.laid:
		_composite(sheet, call, origin)
	_write(sheet, "\"%s\"" % cloud.words, at + Vector2i(0, 18 + 46 * ZOOM + 4), INK, FONT_SIZE, CELL_WIDTH - 12)
	_write(sheet, cloud.lesson, at + Vector2i(0, 18 + 46 * ZOOM + 4 + 40), FAINT, SMALL_FONT, CELL_WIDTH - 12)
	bubble.take_down()
	return true

## One draw call of the bubble, laid on the sheet at the zoom: the page's own pixels, cut, turned, scaled and tinted.
func _composite(sheet: Image, call: Dictionary, origin: Vector2) -> void:
	var texture := call["texture"] as AtlasTexture
	if texture == null:
		return
	var page := _page_of(texture)
	if page == null:
		return
	var rect: Rect2 = call["rect"]
	var source: Rect2 = call["source"]
	# The page holds only the part of the picture that is not empty, so the source is cut out of the
	# whole canvas: the part laid at the texture's margin on an empty picture of the texture's size.
	var size := Vector2i(texture.get_size())
	var whole := Image.create(size.x, size.y, false, page.get_format())
	whole.blit_rect(page, Rect2i(texture.region), Vector2i(texture.margin.position))
	var cut := Rect2i(Vector2i.ZERO, size) if not source.has_area() else Rect2i(source)
	var piece := whole.get_region(cut)
	var turns := posmod(int(call["turns"]), 4)
	for i in turns:
		piece.rotate_90(CLOCKWISE)
	var tint: Color = call["tint"]
	if tint != Color.WHITE:
		for x in piece.get_width():
			for y in piece.get_height():
				piece.set_pixel(x, y, piece.get_pixel(x, y) * tint)
	piece.resize(maxi(1, roundi(rect.size.x * ZOOM)), maxi(1, roundi(rect.size.y * ZOOM)), Image.INTERPOLATE_BILINEAR)
	var to := Vector2i((origin + rect.position * float(ZOOM)).round())
	sheet.blend_rect(piece, Rect2i(Vector2i.ZERO, piece.get_size()), to)

## The page image the texture is a region of, once.
func _page_of(texture: AtlasTexture) -> Image:
	var key := texture.atlas.get_instance_id()
	if not _pages.has(key):
		var image := texture.atlas.get_image()
		if image != null and image.is_compressed():
			image.decompress()
		if image != null and image.get_format() != Image.FORMAT_RGBA8:
			image.convert(Image.FORMAT_RGBA8)
		_pages[key] = image
	return _pages[key]

# -------------------------------------------------------------------- text ---

func _heading(sheet: Image, text: String, at: Vector2i, width: int) -> void:
	sheet.fill_rect(Rect2i(0, at.y - 4, width, 26), BAND)
	_write(sheet, text, at, INK, FONT_SIZE + 2, width - MARGIN * 2)

## Writes `text` at `at` in `size`, wrapped to `wrap` pixels, glyph by glyph as the text server rasterises them.
func _write(sheet: Image, text: String, at: Vector2i, colour: Color, size: int, wrap: int) -> void:
	var server := TextServerManager.get_primary_interface()
	var font := ThemeDB.fallback_font
	var line := ""
	var y := at.y
	for word in text.split(" "):
		var trial: String = word if line == "" else line + " " + word
		if line != "" and font.get_string_size(trial, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > float(wrap):
			_glyphs(sheet, server, font, line, Vector2i(at.x, y), colour, size)
			y += size + 3
			line = word
		else:
			line = trial
	if line != "":
		_glyphs(sheet, server, font, line, Vector2i(at.x, y), colour, size)

func _glyphs(sheet: Image, server: TextServer, font: Font, line: String, at: Vector2i, colour: Color,
		size: int) -> void:
	var shaped := server.create_shaped_text()
	server.shaped_text_add_string(shaped, line, font.get_rids(), size)
	server.shaped_text_shape(shaped)
	var pen := Vector2(at) + Vector2(0.0, font.get_ascent(size))
	for glyph: Dictionary in server.shaped_text_get_glyphs(shaped):
		var face: RID = glyph["font_rid"]
		var index: int = glyph["index"]
		var px := Vector2i(int(glyph["font_size"]), 0)
		if index != 0:
			server.font_render_glyph(face, px, index)
			var slot := server.font_get_glyph_texture_idx(face, px, index)
			if slot >= 0:
				var atlas := server.font_get_texture_image(face, px, slot)
				var uv := server.font_get_glyph_uv_rect(face, px, index)
				var offset := server.font_get_glyph_offset(face, px, index)
				if atlas != null and uv.has_area():
					var cut := atlas.get_region(Rect2i(uv))
					cut.convert(Image.FORMAT_RGBA8)
					_ink(cut, colour)
					var where := pen + Vector2(glyph["offset"]) + offset
					sheet.blend_rect(cut, Rect2i(Vector2i.ZERO, cut.get_size()), Vector2i(where.round()))
		pen.x += float(glyph["advance"])
	server.free_rid(shaped)

## Colours a glyph's coverage: its alpha stays, its colour is `colour`.
func _ink(glyph: Image, colour: Color) -> void:
	for x in glyph.get_width():
		for y in glyph.get_height():
			var cover := glyph.get_pixel(x, y)
			glyph.set_pixel(x, y, Color(colour, cover.a * colour.a))
