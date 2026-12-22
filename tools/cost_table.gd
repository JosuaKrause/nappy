extends Node
## Generates and checks `docs/COSTS.md` — the checked-in survey of what every catalogue row
## costs, computed from the same `EventDef`/`EventInstance`/`Tuning` code the game charges with.
## See that file's own header for what each table means; see `tools/cost-table.sh` for the
## entry point anybody should use.
##
##     godot --headless --path . res://tools/cost_table.tscn --            # rewrite the file
##     godot --headless --path . res://tools/cost_table.tscn -- --check    # compare, write nothing
##
## Runs as a scene, not via `--script`: every column reads the `Tuning` autoload and walks a real
## `EventCatalogue`, and `--script` starts no scene tree of the project's own, so no autoload
## exists there — see `tests/run_tests.gd`'s own doc comment for the same reason stated about the
## test suite. `EventDef`, `EventScheduler` and `M174Pass` (`tests/probes/m174_pass.gd`) resolve
## by their global `class_name` the same way from here as from anywhere else in the project —
## `tools/` being excluded from the resource scan (`tools/.gdignore`) keeps this script's own
## class out of that registry, it does not stop this script reading classes registered by others.
##
## PLAYTEST-115: *"the 'survey' should happen automatically every time and should show up in the
## commit diff if it changes"*; *"do computations at fixed distances across all objects ... that
## way we can get the real impact and not the relative impact dependent on the object"*.

const OUTPUT_PATH := "res://docs/COSTS.md"

## `current_intensity()`'s pulse envelope (`0.25 + 0.75·(0.5 − 0.5·cos(phase))`) averages to
## exactly this over one full period, regardless of pulse period — see
## `tests/probes/m174_walk_beside.gd`'s own derivation, reused here rather than re-argued.
const PULSE_MEAN := 0.625

## Fixed distances in px, identical for every row — dense inside the first hundred where the
## inner radii sit, and the last one past the widest outer radius in the catalogue so it reads
## the bare decay for every row. `_assert_distances_clear_every_outer_radius()` checks that
## assumption rather than trusting the comment.
const DISTANCES: Array[float] = [0.0, 25.0, 50.0, 75.0, 100.0, 150.0, 200.0, 300.0, 400.0, 550.0]
const DISTANCE_COLS: Array[String] = ["d0", "d25", "d50", "d75", "d100", "d150", "d200", "d300",
		"d400", "d550"]
const DISTANCE_HEADERS: Array[String] = ["0px", "25px", "50px", "75px", "100px", "150px", "200px",
		"300px", "400px", "550px"]

## The pass offsets are `M174Pass.OFFSETS` itself, read live rather than copied, so the two can
## never silently disagree about which px a column is. `PASS_COLS`/`PASS_HEADERS` still have to
## be declared here in the matching order; `_assert_pass_offsets_match()` checks that pairing
## once at start-up instead of trusting it. The last column is the far sidewalk: the offset the
## lattice gives (`M174Pass.far_sidewalk_offset()`), not one of `OFFSETS`.
const PASS_COLS: Array[String] = ["p0", "p20", "p40", "p80", "p120", "far"]
const PASS_HEADERS: Array[String] = ["0px", "20px", "40px", "80px", "120px", "far sidewalk"]
const FAR_COL := "far"

const GEOMETRY_COLS: Array[String] = ["role", "intensity", "core_intensity", "core_radius",
		"inner_radius", "outer_radius", "pulse_period", "pulse_trough", "speed",
		"walk_through_cost"]
const GEOMETRY_HEADERS: Array[String] = ["role", "intensity", "core_intensity", "core_radius",
		"inner_radius", "outer_radius", "pulse_period", "pulse_trough", "speed",
		"walk_through_cost"]

const TITLE_GEOMETRY := "Geometry and role"
const TITLE_DISTANCE_AWAKE := "Walking at a fixed distance — awake"
const TITLE_DISTANCE_ASLEEP := "Walking at a fixed distance — asleep"
const TITLE_PASS_AWAKE := "The pass — awake"
const TITLE_PASS_ASLEEP := "The pass — asleep"

const ID_WIDTH := 20

## The lattice every row is placed on and the far sidewalk is measured from.
var _lattice := StreetLattice.new(CitySizes.of_the_game())

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var check_mode := false
	for arg in args:
		if arg == "--check":
			check_mode = true
		else:
			push_error("tools/cost_table.gd: unknown argument '%s' (want --check or nothing)" % arg)
			get_tree().quit(2)
			return

	var rows := _included_rows()
	if not _assert_distances_clear_every_outer_radius(rows):
		get_tree().quit(1)
		return
	if not _assert_pass_offsets_match():
		get_tree().quit(1)
		return
	if not _assert_every_row_is_on_a_day(rows):
		get_tree().quit(1)
		return

	var tables := _build_tables(rows)
	var content := _render(tables)

	if check_mode:
		get_tree().quit(_check(tables, content))
	else:
		_write(content)
		get_tree().quit(0)

# ------------------------------------------------------------------ row selection ---

## Every catalogue row, in catalogue order rather than sorted: a new row appended to
## `EventCatalogue._build()` appends here too, which is what "fixed row order" means for a table
## that is meant to diff cleanly when one row's numbers move rather than when the whole table gets
## re-sorted under it. `curfew_announce` and `loudspeaker` are masts now, with a real place and a
## real edge like any other row's — see `docs/EVENTS.md`, "No row is `city_wide`".
func _included_rows() -> Array[EventDef]:
	var out: Array[EventDef] = []
	for def in EventCatalogue.new(EventCatalogue.shipped_charger_timing(), _lattice).all():
		out.append(def)
	return out

## Rows whose notice/chase state (`is_waiting()`, `EventPursuit`) is driven by `EventInstance.
## player_at`, which `M174Pass`'s rig never sets — its own `_pass_net()` walks a fixed straight
## line and never tells the instance where "she" is except through the field it samples. Run
## through the rig anyway, a pursuer would just read as permanently `is_waiting()` (full
## intensity, never chasing) for the whole simulated pass, which is not a pass and would look
## exactly like a measured one. Dashed instead, the way `docs/EVENTS.md`'s own run-through column
## is already empty for every pursuer: "they follow, so there is no crossing to price."
func _pass_excluded(def: EventDef) -> bool:
	return def.pursues() or def.waits_for_her()

# ------------------------------------------------------------------------ asserts ---

## The guard behind `tests/catalogue_rows.gd`: the suites sweep the rows `available_on()`
## returns on days 0 to the run's length, so a row of `all()` available on none of them would drop out of
## every sweep unseen. It fails here, naming the row.
func _assert_every_row_is_on_a_day(rows: Array[EventDef]) -> bool:
	var ok := true
	for def in rows:
		var on_a_day := false
		for day: int in range(0, Tuning.RUN_LENGTH_DAYS + 1):
			if def.available_on(day):
				on_a_day = true
				break
		if not on_a_day:
			push_error(("tools/cost_table.gd: %s is available on no day from 0 to %d, so the "
					% [def.id(), Tuning.RUN_LENGTH_DAYS]) + "suites' CatalogueRows.every() never walks it")
			ok = false
	return ok

func _assert_distances_clear_every_outer_radius(rows: Array[EventDef]) -> bool:
	var last: float = DISTANCES[DISTANCES.size() - 1]
	var ok := true
	for def in rows:
		if def.heard_within() >= last:
			push_error(("tools/cost_table.gd: %s has outer_radius %.1fpx, at or past the table's "
					% [def.id(), def.heard_within()])
					+ "own last distance %.1fpx — widen DISTANCES so the last column still reads "
					% last + "the bare decay for it")
			ok = false
	return ok

func _assert_pass_offsets_match() -> bool:
	var offsets: Array = M174Pass.OFFSETS
	if offsets.size() + 1 != PASS_COLS.size() or PASS_COLS[PASS_COLS.size() - 1] != FAR_COL:
		push_error("tools/cost_table.gd: M174Pass.OFFSETS has %d entries, PASS_COLS has %d "
				% [offsets.size(), PASS_COLS.size()] + "(the offsets in the same order, then the "
				+ "far sidewalk's)")
		return false
	return true

# --------------------------------------------------------------------- row data ---

func _role_str(def: EventDef) -> String:
	match EventScheduler.role_for(def):
		GameEnums.BlockerRole.WALL:
			return "wall"
		GameEnums.BlockerRole.FRICTION:
			return "friction"
		GameEnums.BlockerRole.SET_PIECE:
			return "set_piece"
		_:
			return "none"

func _geometry_row(def: EventDef) -> Dictionary:
	var row := {}
	row["role"] = _role_str(def)
	row["intensity"] = "%.1f" % def.peak()
	if def.core_rate() > 0.0:
		row["core_intensity"] = "%.1f" % def.core_rate()
		row["core_radius"] = "%.1f" % def.core_reach()
	else:
		row["core_intensity"] = "—"
		row["core_radius"] = "—"
	row["inner_radius"] = "%.1f" % def.core_within()
	row["outer_radius"] = "%.1f" % def.heard_within()
	if def.pulses_every() > 0.0:
		row["pulse_period"] = "%.1f" % def.pulses_every()
		row["pulse_trough"] = "%.1f" % (def.peak() * 0.25)
	else:
		row["pulse_period"] = "—"
		row["pulse_trough"] = "—"
	# A pursuer's relevant speed is how fast it closes once it notices, not its cold route speed
	# (almost always 0 for one, since most pursuers wait rather than patrol); everything else
	# that moves reads its own route speed (`RouteSpec.speed()`).
	if def.pursues():
		row["speed"] = "%.1f" % def.chase_speed()
	elif def.moves() and def.speed() > 0.0:
		row["speed"] = "%.1f" % def.speed()
	else:
		row["speed"] = "—"
	row["walk_through_cost"] = "%.1f" % def.walk_through_cost()
	return row

## Net points a second standing at a fixed distance — the field averaged over the pulse, times
## sensitivity, less the walking decay. A pure query on the def's own data: no instance, no
## notice or chase state, so this is safe and meaningful for every included row, pursuers and
## detainers among them, the same way `EventDef.walk_through_cost()` already prices them.
func _distance_row(def: EventDef, sensitivity: float) -> Dictionary:
	var row := {}
	for i in DISTANCES.size():
		var d: float = DISTANCES[i]
		var base := def.emission_at(Vector2(d, 0.0))
		if def.pulses_every() > 0.0:
			base *= PULSE_MEAN
		var net := base * sensitivity - Tuning.EXCITEMENT_DECAY_WALKING
		row[DISTANCE_COLS[i]] = "%.1f" % net
	return row

## Net points from one real pass, `M174Pass.pass_net_averaged()` — the same simulation
## `tests/test_event_phase.gd` runs, moving a real instance the way the game moves it and
## averaging over its own pulse phase. Offset 0 is dashed for a row with a solid, still body
## (`obstructs_within() > 0.0`; anything mobile is exempt from that rule and so never sets one):
## her own body cannot occupy the same line as a thing she cannot walk through.
func _pass_row(def: EventDef, sensitivity: float) -> Dictionary:
	var row := {}
	if _pass_excluded(def):
		for key in PASS_COLS:
			row[key] = "—"
		return row
	var offsets: Array = M174Pass.OFFSETS.duplicate()
	offsets.append(M174Pass.far_sidewalk_offset(_lattice))
	for i in offsets.size():
		var offset: float = offsets[i]
		var key: String = PASS_COLS[i]
		if is_zero_approx(offset) and def.obstructs_within() > 0.0:
			row[key] = "—"
			continue
		var net := M174Pass.pass_net_averaged(def, offset, Tuning.EXCITEMENT_DECAY_WALKING, sensitivity)
		row[key] = "%.1f" % net
	return row

# ------------------------------------------------------------------- table model ---
# One `TableModel` per section: a title, the ordered column keys, the display header for each,
# and one `Dictionary` per row keyed by id, in the row order the table renders and diffs in.

class TableModel:
	var title := ""
	var cols: Array[String] = []
	var headers: Array[String] = []
	var order: Array[String] = []
	var rows: Dictionary = {}  # id -> Dictionary(col -> String)

func _build_tables(rows: Array[EventDef]) -> Array[TableModel]:
	var geometry := TableModel.new()
	geometry.title = TITLE_GEOMETRY
	geometry.cols = GEOMETRY_COLS
	geometry.headers = GEOMETRY_HEADERS

	var distance_awake := TableModel.new()
	distance_awake.title = TITLE_DISTANCE_AWAKE
	distance_awake.cols = DISTANCE_COLS
	distance_awake.headers = DISTANCE_HEADERS

	var distance_asleep := TableModel.new()
	distance_asleep.title = TITLE_DISTANCE_ASLEEP
	distance_asleep.cols = DISTANCE_COLS
	distance_asleep.headers = DISTANCE_HEADERS

	var pass_awake := TableModel.new()
	pass_awake.title = TITLE_PASS_AWAKE
	pass_awake.cols = PASS_COLS
	pass_awake.headers = PASS_HEADERS

	var pass_asleep := TableModel.new()
	pass_asleep.title = TITLE_PASS_ASLEEP
	pass_asleep.cols = PASS_COLS
	pass_asleep.headers = PASS_HEADERS

	for def in rows:
		geometry.order.append(def.id())
		geometry.rows[def.id()] = _geometry_row(def)
		distance_awake.order.append(def.id())
		distance_awake.rows[def.id()] = _distance_row(def, 1.0)
		distance_asleep.order.append(def.id())
		distance_asleep.rows[def.id()] = _distance_row(def, Baby.SLEEPING_SENSITIVITY)
		pass_awake.order.append(def.id())
		pass_awake.rows[def.id()] = _pass_row(def, 1.0)
		pass_asleep.order.append(def.id())
		pass_asleep.rows[def.id()] = _pass_row(def, Baby.SLEEPING_SENSITIVITY)

	return [geometry, distance_awake, distance_asleep, pass_awake, pass_asleep]

# ---------------------------------------------------------------------- render ---

func _pad(s: String, width: int) -> String:
	if s.length() >= width:
		return s
	return s + " ".repeat(width - s.length())

func _pad_right_align(s: String, width: int) -> String:
	if s.length() >= width:
		return s
	return " ".repeat(width - s.length()) + s

## Every column's own fixed width — the header name's own length or 9, whichever is larger, fixed
## once per column rather than measured off the data, so a row whose number gets a digit longer
## can never push a neighbour's column out of place.
func _col_width(header: String) -> int:
	return maxi(9, header.length())

func _render_table(t: TableModel) -> String:
	var out := "## %s\n\n" % t.title
	var header_cells := [_pad("id", ID_WIDTH)]
	var sep_cells := ["-".repeat(ID_WIDTH)]
	for i in t.cols.size():
		var w := _col_width(t.headers[i])
		header_cells.append(_pad_right_align(t.headers[i], w))
		sep_cells.append("-".repeat(w))
	out += "| " + " | ".join(header_cells) + " |\n"
	out += "| " + " | ".join(sep_cells) + " |\n"
	for id in t.order:
		var row: Dictionary = t.rows[id]
		var cells := [_pad(id, ID_WIDTH)]
		for i in t.cols.size():
			var w := _col_width(t.headers[i])
			cells.append(_pad_right_align(String(row[t.cols[i]]), w))
		out += "| " + " | ".join(cells) + " |\n"
	return out

func _header_text() -> String:
	var lines := PackedStringArray()
	lines.append("# What an event costs")
	lines.append("")
	lines.append("Computed from the real catalogue (`EventCatalogue.all()`, catalogue order) and " +
			"the real `Tuning` constants below — never a second copy of the falloff or the decay. " +
			"Regenerate with `tools/cost-table.sh`; `tools/cost-table.sh --check` compares this file " +
			"against a fresh run and names every row and column that moved, old → new, without " +
			"writing anything.")
	lines.append("")
	lines.append("Every figure is on quiet sidewalk (ground multiplier 1.0) with nothing built " +
			"between her and the row; other grounds are not in this version, and nor is a building " +
			"between them, which silences a row entirely once the line from it to her passes the " +
			"middle of a wall one tile thick or a tile deep into a thicker building " +
			"(`CityMap.wall_between()`). " +
			"The constants each figure below was computed under, one line each so " +
			"a change to any of them shows here as this line moving:")
	lines.append("")
	lines.append("- `Tuning.EXCITEMENT_DECAY_WALKING` = %.1f points/s" % Tuning.EXCITEMENT_DECAY_WALKING)
	lines.append("- `Baby.SLEEPING_SENSITIVITY` = %.2f" % Baby.SLEEPING_SENSITIVITY)
	lines.append("- `Tuning.WALK_SPEED` = %.1f px/s" % Tuning.WALK_SPEED)
	lines.append("- `EventScheduler.WALL_WORTH_OF_COST` = %.1f points" % EventScheduler.WALL_WORTH_OF_COST)
	lines.append("")
	lines.append("**`" + TITLE_GEOMETRY + "`** is what a row's own data says, unconditionally: " +
			"`role` is `EventScheduler.role_for()` at day 0 (a row's cold shape, before any " +
			"resistance heat); `core_intensity`/`core_radius` are a dash where a row has no core; " +
			"`pulse_trough` is `intensity * 0.25`, the low point of the pulse envelope " +
			"`current_intensity()` uses, and a dash where a row does not pulse; `speed` is a " +
			"pursuer's `PursuitSpec.speed()` (almost always faster than its own cold route speed, which is " +
			"usually 0), a moving row's own route speed (`RouteSpec.speed()`), and a dash for anything that does not move; " +
			"`walk_through_cost()` is the field integrated along a straight line through the " +
			"centre, less the walking decay over the same crossing.")
	lines.append("")
	lines.append("**`" + TITLE_DISTANCE_AWAKE + "`/`" + TITLE_DISTANCE_ASLEEP + "`** are the net " +
			"points a second while she walks and stays a fixed distance from a row's centre: the field " +
			"(`EventDef.emission_at()`, which is what `contribution_at()` charges) averaged over " +
			"the row's own pulse, times the sleeping sensitivity where the baby is asleep, less " +
			"the walking decay. A pure query on the row's own data — no instance, no notice or " +
			"chase state — so every included row gets a real number here, pursuers and the three " +
			"detainers (`chatting_mother`, `checkpoint_hut`, `checkpoint_post`) included, the same " +
			"way `walk_through_cost()` already prices them: a detainer's real cost is " +
			"`Tuning.CHAT_EXCITEMENT` over the hold rather than this field, so its figures here are " +
			"notional, exactly as `docs/EVENTS.md` already says of its own column.")
	lines.append("")
	lines.append("**`" + TITLE_PASS_AWAKE + "`/`" + TITLE_PASS_ASLEEP + "`** are the net points " +
			"from one real pass at `Tuning.WALK_SPEED` — she and the row's own instance going " +
			"different directions, the row moving exactly as the game moves it (pacing, mobile, " +
			"or held still), averaged over 8 samples of its own pulse phase except where the two " +
			"paragraphs below say otherwise. `M174Pass." +
			"pass_net_averaged()` (`tests/probes/m174_pass.gd`) is the simulation, shared rather " +
			"than duplicated — `tests/test_event_phase.gd`'s own relationship tests run the " +
			"identical code. Dashed for a row that pursues or waits (`EventDef.pursues()` or " +
			"`EventDef.waits_for_her()`: alley_mouse, " +
			"pigeon_flock, squirrels, charging_dog, door_guard, alley_robbery, robber_giving_chase, " +
			"van_guard_giving_chase, policeman_giving_chase, guardsman_giving_chase) — its notice " +
			"and chase " +
			"state is driven by where the player is, which the rig never tells it, so there is no " +
			"pass to measure, the same reason `docs/EVENTS.md`'s own run-through column is empty " +
			"for such a row. The 0px column is dashed for a row with a solid, still body " +
			"(`obstructs_within() > 0.0`) — she cannot walk the same line as a thing she cannot walk " +
			"through.")
	lines.append("")
	lines.append("**The `far sidewalk` column of the pass is what the same walk costs from the middle " +
			"of the sidewalk across the street**, a street running across the screen, as the other " +
			"columns are measured: the offset is the lattice's own, from the middle of her sidewalk " +
			"to the middle of the far one (`StreetSection.sidewalk_middle_px()`), never a number written " +
			"here. It is what a pass on the far side costs beside what the near columns say, so a " +
			"change that makes a noise reach across a street, or stop short of it, shows in this " +
			"column alone.")
	lines.append("")
	lines.append("**A row that comes at her is met the moment it is created, its telegraph " +
			"already spent.** A `TOWARD_PLAYER` row (`loose_dog`, `schoolchildren`, `street_chase`, " +
			"`cyclist`) is not " +
			"on a tile: it is " +
			"created just off screen down her own line, after its screen-edge warning when it " +
			"telegraphs (the cyclist, `EventManager.spawn_warned()`) and at once when it does not " +
			"(the loose dog, the schoolchildren and the street chase, " +
			"`EventsAhead._send_down_her_line()`), coming at " +
			"her at its own intensity. So its pass is " +
			"simulated from that creation, at the closest it can be made on any heading " +
			"(`Offscreen.min_boundary()`, the view's half height, so the figure " +
			"does not depend on which way a walk was going), moving as it moves. Such a row is " +
			"measured once rather than averaged over 8 pulse phases: it is created at the age that " +
			"has it reach her, walking into it from where it is created closest, at the loud of " +
			"its beat (`EventSpawner.age_when_warned()`), so how far through the beat it is when it " +
			"reaches her is fixed, not a phase she happens to arrive on.")
	lines.append("")
	lines.append("**Every other row is walked up to, and its telegraph is long over by then** — a " +
			"`MAP` placement was made at dawn — so those passes start after the telegraph and " +
			"nothing above changes what they say. The dog walker the director sends ahead of her " +
			"down her line is priced the same: it is created past its telegraph at a point of its " +
			"beat drawn on the director's stream (`EventDirector.age_it_is_sent_at()`), so the point " +
			"that reaches her is as free as for one she walks up to, wherever it is created.")
	lines.append("")
	lines.append("Deterministic: fixed row order, fixed decimals (one), a fixed pulse sampling, " +
			"a heading-free siting, no clock and no seed anywhere in the arithmetic — two runs on " +
			"the same tree write the same bytes.")
	lines.append("")
	return "\n".join(lines)

func _render(tables: Array[TableModel]) -> String:
	var out := _header_text()
	for i in tables.size():
		out += _render_table(tables[i])
		if i < tables.size() - 1:
			out += "\n"
	return out

func _write(content: String) -> void:
	var file := FileAccess.open(OUTPUT_PATH, FileAccess.WRITE)
	if file == null:
		push_error("tools/cost_table.gd: could not write %s (%s)"
				% [OUTPUT_PATH, FileAccess.get_open_error()])
		return
	file.store_string(content)
	file.close()
	print("wrote %s" % OUTPUT_PATH)

# ----------------------------------------------------------------------- check ---

## Parses a rendered table back into `id -> Dictionary(col -> String)`, trusting the same column
## order `_build_tables()` used to write it — this file only ever reads its own format, generated
## by the same code that is about to compare against it, so there is nothing here to be lenient
## about. Returns `{}` and reports a problem through `problems` if the title's section is missing
## or a row's cell count does not match, rather than misreading columns into each other.
func _parse_table(text: String, t: TableModel, problems: Array[String]) -> Dictionary:
	var heading := "## %s" % t.title
	var start := text.find(heading)
	if start < 0:
		problems.append("docs/COSTS.md is missing the '%s' section entirely" % t.title)
		return {}
	var section_start := text.find("\n", start) + 1
	var next_heading := text.find("\n## ", section_start)
	var section := text.substr(section_start) if next_heading < 0 \
			else text.substr(section_start, next_heading - section_start)
	var parsed := {}
	var seen_header := false
	var seen_sep := false
	# The file's own column names, in its own order: a column the table has gained is absent
	# here, and is reported once by name where the rows are compared rather than as a row of
	# the wrong width.
	var file_headers: Array[String] = []
	for line in section.split("\n"):
		if not line.begins_with("|"):
			continue
		var cells := line.split("|")
		# A well-formed `| a | b | c |` splits into an empty leading piece, the cells, and an
		# empty trailing piece.
		if cells.size() < 2:
			continue
		cells.remove_at(0)
		cells.remove_at(cells.size() - 1)
		if not seen_header:
			seen_header = true
			for i in range(1, cells.size()):
				file_headers.append(cells[i].strip_edges())
			continue
		if not seen_sep:
			seen_sep = true
			continue
		if cells.size() != file_headers.size() + 1:
			problems.append("'%s': a row in docs/COSTS.md has %d cells, wanted %d — regenerate it"
					% [t.title, cells.size(), file_headers.size() + 1])
			continue
		var id := cells[0].strip_edges()
		var row := {}
		for i in t.cols.size():
			var at := file_headers.find(t.headers[i])
			if at >= 0:
				row[t.cols[i]] = cells[at + 1].strip_edges()
		parsed[id] = row
	return parsed

## Compares the freshly built `tables` against what is on disk at `OUTPUT_PATH`, cell by cell, and
## prints every row and column that moved, old → new. Returns the exit code: 0 identical,
## 1 different (or the checked-in file cannot be read or parsed at all).
func _check(tables: Array[TableModel], fresh_content: String) -> int:
	if not FileAccess.file_exists(OUTPUT_PATH):
		print("FAIL: %s does not exist — run tools/cost-table.sh once to create it" % OUTPUT_PATH)
		return 1
	var file := FileAccess.open(OUTPUT_PATH, FileAccess.READ)
	var old_content := file.get_as_text()
	file.close()

	if old_content == fresh_content:
		print("docs/COSTS.md is up to date")
		return 0

	var problems: Array[String] = []
	var moved: Array[String] = []
	for t in tables:
		var old_rows := _parse_table(old_content, t, problems)
		if old_rows.is_empty() and not problems.is_empty():
			continue
		var old_ids: Array = old_rows.keys()
		var new_ids: Array = t.order
		if not old_ids.is_empty():
			var first: Dictionary = old_rows[old_ids[0]]
			for i in t.cols.size():
				if t.cols[i] not in first:
					moved.append("'%s': new column '%s'" % [t.title, t.headers[i]])
		for id: String in new_ids:
			if id not in old_rows:
				moved.append("'%s': new row '%s'" % [t.title, id])
				continue
			var old_row: Dictionary = old_rows[id]
			var new_row: Dictionary = t.rows[id]
			for i in t.cols.size():
				var col: String = t.cols[i]
				if col not in old_row:
					continue
				var old_value: String = String(old_row[col])
				var new_value: String = String(new_row[col])
				if old_value != new_value:
					moved.append("'%s': %s · %s: %s → %s"
							% [t.title, id, t.headers[i], old_value, new_value])
		for id: String in old_ids:
			if id not in t.rows:
				moved.append("'%s': row '%s' is gone" % [t.title, id])

	print("FAIL: docs/COSTS.md is stale. tools/cost-table.sh to regenerate it.")
	for problem in problems:
		print("  %s" % problem)
	for line in moved:
		print("  %s" % line)
	if problems.is_empty() and moved.is_empty():
		# The bytes differ (whitespace, header prose) but no cell parsed as different — still a
		# real diff, just not one this parser can attribute to a row/column. Said plainly rather
		# than reported as "0 checks, 0 failures" while still exiting non-zero.
		print("  (the checked-in file differs outside the data rows this parser reads — the " +
				"header prose or a constant line likely moved; regenerate and read the file diff)")
	return 1
