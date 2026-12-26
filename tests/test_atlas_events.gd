extends RefCounted
## The events draw from the baked `events` page, and those drawn from a model from the `men` and the `dogs` page beside it, rather than from individually preloaded
## textures or a runtime-packed group per family. `tests/test_event_views.gd`,
## `tests/test_event_strides.gd` and `tests/test_events_catalogue.gd` pin the drawing selection
## itself — which picture a look, a view, a stride frame or a checkpoint fixture reaches for;
## this suite holds the two things the move onto the page adds, which none of those files has a
## natural home for: **every picture any of them can reach is actually on its page**, and
## `EventManager` holds both for its own life, read off the run log's lines for a page
## (`tests/atlas_page_log.gd`).
##
## **Why the completeness sweep is over the script's constants rather than over
## `EventPictures.family_sources()`.** `family_sources()` is read off the looks' `_draw_figure()`
## arms by hand, so a picture a new branch draws and nobody added there would be missing from both
## the sweep and the answer — the failure would be invisible to a test that asked `family_sources()`
## what to check. Every picture a draw can reach is a region-name string constant on
## `event_pictures.gd` or a value inside one of its tables, so walking `get_script_constant_map()`
## and recursing into the dictionaries and arrays asks the question of the file itself, and a
## picture added without a membership entry fails here on the next run.
##
## **Which page each one is on, and when a page may be read from disk at all, is
## `tests/test_atlas_loading.gd`'s.** The manager's hold watched here is what that rule rests on:
## with `main.RESIDENT_GROUPS` holding both from boot, the manager's acquire and release is only
## ever a count on a page that is already there.
##
## **`region()` is never called on an unacquired group here**, the same restraint
## `tests/test_atlas_stroller_crowd.gd` and `tests/test_atlas_library.gd` state for themselves: it
## answers null with a `push_error`, and an engine error in a suite makes the gate red whether or
## not a test expected it. Every check below reads `has_region()`, `group_of()` or the run log,
## none of which loads anything.

const ModelledPictures := preload("res://tests/modelled_pictures.gd")
const StreetMap := preload("res://tests/fixtures/street_map.gd")
const PageLog := preload("res://tests/atlas_page_log.gd")

## The pages an event is drawn from.
const PAGES: Array[StringName] = [EventPictures.ATLAS_GROUP, ModelledFigure.ATLAS_GROUP,
		ModelledFigure.DOGS_ATLAS_GROUP, &"vehicle_police_car", &"vehicle_fire_truck"]

func run(t: TestRunner) -> void:
	_test_every_picture_the_events_can_draw_is_on_the_events_page(t)
	_test_every_look_a_row_can_carry_has_pictures_on_the_page(t)
	_test_every_badge_silhouette_is_on_the_page(t)
	_test_the_pelican_has_no_illustrated_png(t)
	_test_the_manager_holds_its_page_for_its_own_life(t)
	_test_the_manager_holds_the_days_own_pages_for_that_day(t)
	_test_a_manager_freed_mid_day_still_gives_its_page_back(t)

# ------------------------------------------------------------- the whole page ---

## Every region name on `event_pictures.gd` — the plain constants, the eight-view and stride
## tables, the pointing poses, the checkpoint fixtures — is a region of `events`.
##
## This is the contract in the player's own words, *"all textures that are loaded in an atlas must
## not be loaded individually"* ([PLAYTEST-105](../docs/playtests/PLAYTEST-105.md)), made checkable:
## a path the bake does not know is a picture that would have to be loaded on its own to be drawn,
## and a path baked onto some *other* group is one this page's reference does not cover.
func _test_every_picture_the_events_can_draw_is_on_the_events_page(t: TestRunner) -> void:
	var script: Script = load("res://src/events/simulation/views/event_pictures.gd")
	var pictures: Dictionary = {}
	for value: Variant in script.get_script_constant_map().values():
		_collect_paths(value, pictures)
	# The guard that this swept something: an empty map would pass every check below in silence,
	# which is exactly how a constant walk goes vacuous when the thing it walks changes shape.
	t.check(pictures.size() > 200,
			"the sweep found the catalogue's pictures to check (%d)" % pictures.size())
	for picture: String in pictures.keys():
		var name := StringName(picture)
		t.check(AtlasTable.baked().has_region(name),
				"%s is baked, under the region name %s" % [picture.get_file(), name])
		if not AtlasTable.baked().has_region(name):
			continue
		t.check(AtlasTable.baked().group_of(name) == EventPictures.ATLAS_GROUP,
				"%s is on the '%s' page, not on '%s'"
				% [picture.get_file(), EventPictures.ATLAS_GROUP, AtlasTable.baked().group_of(name)])
		t.check(AtlasTable.baked().native_size(name) > Vector2i.ZERO,
				"%s has a real size in the region table (%s)"
				% [picture.get_file(), AtlasTable.baked().native_size(name)])

## Recurses into dictionaries and arrays, since a view table's pictures are its values and the
## pointing poses are an array. Keyed into `found` so a picture several arms share — the guard, the
## dog, the boom kit — is checked once.
##
## **What makes a constant a picture is its shape, not a prefix a path used to carry**: a region
## name is `<family>/<picture>`, one slash and no extension, which is what
## `AtlasLibrary.region_name_for()` writes and what the file's constants now hold. Deliberately
## not `AtlasTable.baked().has_region()` — that would make the sweep select exactly the names that pass
## the check below, which is the shape of a test that cannot fail.
func _collect_paths(value: Variant, found: Dictionary) -> void:
	if value is String:
		var text: String = value
		if text.count("/") == 1 and not text.contains("."):
			found[text] = true
		return
	if value is Dictionary:
		for entry: Variant in (value as Dictionary).values():
			_collect_paths(entry, found)
		return
	if value is Array:
		for entry: Variant in (value as Array):
			_collect_paths(entry, found)

## The other direction: every look a catalogue row can carry has pictures enumerated for it, and
## every one of those is on the page. `family_sources()`, and `modelled()` for who is drawn from a
## model, are what make "everything a look can draw" enumerable at all; this is what stops a new `Look` being added with nothing listed for it.
func _test_every_look_a_row_can_carry_has_pictures_on_the_page(t: TestRunner) -> void:
	var looks: Dictionary = {}
	for def in CatalogueRows.every():
		# A look drawn only in its badge (the explosion's) has nothing in the world to list; its
		# badge picture is checked with every badge's below.
		if def.look().is_drawn_in_the_world():
			looks[def.picture()] = def.id()
	# The basement's rat is no row of a day's own (`EventCatalogue.building_rat()`).
	looks[EventDef.Look.RAT] = "the basement's rat"
	var checked := 0
	for look: EventDef.Look in looks.keys():
		if look == EventDef.Look.NONE:
			continue
		var pages: Dictionary[String, StringName] = {}
		for picture in EventPictures.family_sources(look):
			var driving := VehicleKit.driving_as(look)
			pages[picture] = driving.page() if driving != null else EventPictures.ATLAS_GROUP
			if look == EventDef.Look.CAR_ACCIDENT:
				pages[picture] = CarCrash.PAGE
			elif look == EventDef.Look.COLLAPSED_FRONTAGE:
				# The heaps of every wall and color, beside what is left of their houses.
				pages[picture] = StreetLoop.FALLS_PAGE
		for standing in VehicleKit.standing_as(look):
			for picture in standing.standing_pictures():
				pages[picture] = standing.page()
		var filling := SidewalkFilling.drawn_as(look)
		if filling != null:
			for picture in filling.pictures():
				pages[picture] = SidewalkFilling.PAGE
			for one in filling.people():
				for picture in one.pictures():
					pages[picture] = SiteCrew.PAGE if look == EventDef.Look.ROADWORKS else SidewalkPeople.PAGE
		for its in BarrierKit.drawn_as(look):
			pages[its.picture()] = BarrierKit.PAGE
		if StreetLoop.drawn_as(look) != null and look != EventDef.Look.COLLAPSED_FRONTAGE:
			# The water of each street is a page of its own, named for it, and what stands still beside it is one page. What
			# never moves is on the page of the lamps and bollards it stands among.
			for runs_up: bool in [false, true]:
				for is_paved: bool in [false, true]:
					var parts := StreetLoop.drawn_as(look).on_a_street(runs_up, is_paved).parts()
					var stands_still := parts.all(func(part: StreetLoop.Part) -> bool: return not part.moves())
					for part in parts:
						for picture in part.pictures():
							pages[picture] = &"street_kit" if stands_still else StringName("%s_%s" % [looks[look],
									picture.get_file().left(-3) if part.pictures().size() > 1 else "still"])
		for figure in EventPictures.modelled(look):
			for picture: String in ModelledPictures.all(figure):
				pages[picture] = ModelledFigure.DOGS_ATLAS_GROUP if "-dog/" in picture else ModelledFigure.ATLAS_GROUP
		if look == EventDef.Look.LEAF_BLOWER:
			for way: String in ["east", "south", "west", "north"]:
				for n in LeafBlowerLook.SWEEP:
					pages["illustrated/sweeper/stand_%s_%d" % [way, n / 2]] = ModelledFigure.ATLAS_GROUP
					pages["illustrated/sweeper/air_%s_%d" % [way, n]] = ModelledFigure.ATLAS_GROUP
		if look == EventDef.Look.STEAM:
			for part: Array in [["steam_rise_%d", 15], ["steam_%d", 16], ["steam_end_%d", 15]]:
				for n: int in part[1]:
					pages["illustrated/escape-basement/" + str(part[0]) % n] = BuildingRooms.GROUP
		if look == EventDef.Look.RAT:
			for way in GroundShadow.WAYS:
				for n in 6:
					pages["illustrated/escape-basement/rat_run_%s_%d" % [way, n]] = BuildingRooms.GROUP
				for n in 2:
					pages["illustrated/escape-basement/rat_wait_%s_%d" % [way, n]] = BuildingRooms.GROUP
		t.check(not pages.is_empty(),
				"the look drawn by '%s' has pictures listed for it" % looks[look])
		for picture in pages:
			checked += 1
			t.check(AtlasTable.baked().group_of(StringName(picture)) == pages[picture],
					"'%s' draws %s from the '%s' page"
					% [looks[look], picture.get_file(), pages[picture]])
	t.check(checked > 0, "some look listed a picture to check (%d)" % checked)

## The screen-edge badge draws `EventPictures.icon_for()`'s own silhouette as a region of a page the thing in the street draws from — `DangerEdge._draw_arrow()` reads
## `AtlasTable.native_size()` for the badge's fit and `AtlasLibrary.region()` for the picture, so
## a silhouette missing from the page is an arrow that says nothing on a day the row appears.
func _test_every_badge_silhouette_is_on_the_page(t: TestRunner) -> void:
	var checked := 0
	var atlas := AtlasLibrary.new()
	for def in CatalogueRows.every():
		if def.picture() == EventDef.Look.NONE:
			continue
		var icon := EventPictures.icon_for(def.picture())
		t.check(not icon.is_empty(), "'%s' has a silhouette for the badge" % def.id())
		if icon.is_empty():
			continue
		checked += 1
		var name := StringName(icon)
		var pages := PAGES.duplicate()
		for standing in VehicleKit.standing_as(def.picture()):
			pages.append(standing.page())
		if SidewalkFilling.drawn_as(def.picture()) != null:
			pages.append(SidewalkFilling.PAGE)
		if def.picture() == EventDef.Look.CAR_ACCIDENT:
			pages.append(CarCrash.PAGE)
		if not BarrierKit.drawn_as(def.picture()).is_empty():
			pages.append(BarrierKit.PAGE)
		# Steam is met in the escape's building alone, which holds its rooms' page.
		if def.picture() == EventDef.Look.STEAM:
			pages.append(BuildingRooms.GROUP)
		t.check(AtlasTable.baked().group_of(name) in pages, "'%s' badge draws %s from one of %s"
				% [def.id(), icon.get_file(), pages])
		var small := EventPictures.silhouette_of(def.picture())
		small.append_array(EventPictures.thought_picture_of(def.picture()).names())
		for part in small:
			t.check(not atlas.is_by_number(part), "'%s' is shown small by %s in its colors, never by a picture of numbers"
					% [def.id(), part])
	t.check(checked > 0, "some row offered a badge silhouette to check (%d)" % checked)

## The pelican cyclist stays SVG: the bake rasterizes it like any SVG, and it is never a converted
## PNG *(inbox #437 in minty-hedgehog: "converted to PNG during atlas creation but otherwise it will
## always stay SVG never become a converted PNG")*. A PNG reaches the game two ways, so both are
## asked: no picture of the pelican's two view tables has a file at its transfer path, which the
## default bake would take over the SVG, and no PNG anywhere under `art/illustrated/` has
## "pelican" in its name, which is a converted pelican waiting for a membership line.
func _test_the_pelican_has_no_illustrated_png(t: TestRunner) -> void:
	var pictures: Array[String] = []
	for table: Dictionary in [EventPictures.PELICAN_BY_VIEW, EventPictures.PELICAN_BY_VIEW_B]:
		for view: String in table.keys():
			pictures.append(str(table[view]))
	t.check(not pictures.is_empty(), "the pelican had pictures to check (%d)" % pictures.size())
	for picture: String in pictures:
		var transfer := AtlasLibrary.illustrated_path_for("art/%s.svg" % picture)
		t.check(not FileAccess.file_exists(transfer),
				"%s has no transfer PNG (%s)" % [picture, transfer])
	var pngs: Array[String] = []
	_collect_pngs("res://art/illustrated", pngs)
	t.check(not pngs.is_empty(), "there were illustrated PNGs to read (%d)" % pngs.size())
	for png: String in pngs:
		t.check(not png.get_file().to_lower().contains("pelican"),
				"%s is no illustrated PNG of the pelican" % png)

## Every `.png` under `folder`, its subfolders included, as a `res://` path.
func _collect_pngs(folder: String, found: Array[String]) -> void:
	for file: String in DirAccess.get_files_at(folder):
		if file.get_extension().to_lower() == "png":
			found.append(folder.path_join(file))
	for sub: String in DirAccess.get_directories_at(folder):
		_collect_pngs(folder.path_join(sub), found)

# ------------------------------------------------------------- the lifetime ---

## A walk started on the manager with nothing planned (`start_recipe()`, the way a scene's recipe
## starts one): a day's planning is the planner's own work over a city, and what the lifetime
## tests ask is only what starting and clearing a walk does to the manager's hold on its page.
func _start_a_day(manager: EventManager, day: int) -> void:
	var none: Array[EventPlan] = []
	manager.start_recipe(none, DaySpec.for_day(day), day, Vector2.ZERO)

## The event manager the lifetime tests watch: the real one, over a world of its own (a map of
## streets and a run: `EventSurroundings.on()`, then `setup()`) and the library handed in where the
## game hands its own, so no city is built around it.
func _manager(t: TestRunner, atlas: AtlasLibrary) -> EventManager:
	var surroundings := EventSurroundings.new().reading(Shipped.rows()) \
			.on(StreetMap.full()).drawn_from(atlas)
	var manager := EventManager.new(Shipped.rows(), surroundings)
	manager.setup(RunState.new())
	t.add_child(manager)
	return manager

## `EventManager` takes one reference in `_enter_tree()` and gives it back in `_exit_tree()`, and
## nothing between those two moments drops the page: not a day starting, not a day's events being
## streamed in and out, not `clear()` between two days. That is the whole of the lifetime — the
## page carries any row in the catalogue, so there is no smaller set to hold and no later moment to
## hold it in, and a count that came and went with the last instance of a family would be a
## blocking read from disk the next time one streamed in (PLAYTEST-109, *"don't unload anything
## that might be needed in one day and in the next"*).
##
## With no boot behind this rig the reference is what loads and drops the page, which is what makes
## the pairing visible at all; in a booted game it is a count on a page `RESIDENT_GROUPS` holds. A
## reference a day's events took and never gave back would leave the page held after the manager is
## freed, so the one release line at the end is what says the counts balanced.
func _test_the_manager_holds_its_page_for_its_own_life(t: TestRunner) -> void:
	for group in PAGES:
		var atlas := AtlasLibrary.new()
		var pages := PageLog.new(atlas)
		var manager := _manager(t, atlas)
		t.check(pages.held(group) and pages.loads(group) == 1,
				"the manager holds '%s' from the moment it is in the tree" % group)
		_start_a_day(manager, 1)
		t.check(pages.loads(group) == 1 and pages.releases(group) == 0,
				"a day's events draw on the page the manager holds, reading nothing more")
		manager.stand_down()
		t.check(pages.releases(group) == 0,
				"clearing the day keeps the page held rather than releasing and reloading it")
		_start_a_day(manager, 2)
		t.check(pages.loads(group) == 1 and pages.releases(group) == 0,
				"and a second day starts on the same page (%d loads)" % pages.loads(group))
		manager.stand_down()
		manager.free()
		t.check(pages.releases(group) == 1,
				"freeing the manager is what finally gives the page back, with no reference left over")
		pages.stop()

## **What one day alone draws is held for that day** (`EventManager.hold_the_days_pages()`, the raid's vans, handed in
## by the resistance's happenings): read once as the day is started, held through a second hand-in of the same day,
## dropped when the next day hands in none, and given back by a manager torn down with it held.
func _test_the_manager_holds_the_days_own_pages_for_that_day(t: TestRunner) -> void:
	var raid := ResistanceHappenings.pages_of(ResistanceSteps.NEIGHBOR_DAY)
	var page := raid[0]
	var atlas := AtlasLibrary.new()
	var pages := PageLog.new(atlas)
	var manager := _manager(t, atlas)
	t.check(not pages.held(page), "an ordinary day does not hold '%s'" % page)
	manager.hold_the_days_pages(raid)
	manager.hold_the_days_pages(ResistanceHappenings.pages_of(ResistanceSteps.NEIGHBOR_DAY))
	t.check(pages.held(page) and pages.loads(page) == 1, "its own day holds it, read once")
	manager.hold_the_days_pages(ResistanceHappenings.pages_of(ResistanceSteps.NEIGHBOR_DAY + 1))
	t.check(not pages.held(page), "and the day after lets it go")
	manager.hold_the_days_pages(raid)
	manager.free()
	t.check(not pages.held(page), "a manager torn down on that day gives it back")
	pages.stop()

## The leak `clear()` cannot catch, since it never releases: a manager torn down mid-day — quitting to
## the title screen with a day still running. The library's counts outlive the freed node (in a
## booted game the library is the sitting's), so `EventManager._exit_tree()` is the only thing
## between this and a reference held for the rest of the process.
func _test_a_manager_freed_mid_day_still_gives_its_page_back(t: TestRunner) -> void:
	var atlas := AtlasLibrary.new()
	var pages := PageLog.new(atlas)
	var manager := _manager(t, atlas)
	_start_a_day(manager, 1)
	t.check(PAGES.all(pages.held), "the day's manager holds its pages before it is torn down")
	manager.free()
	t.check(not PAGES.any(pages.held),
			"freeing the manager mid-day releases them too, with no clear() in between")
	pages.stop()
