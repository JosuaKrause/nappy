extends RefCounted
## Every constant of `base` that the old game has a namesake of, asked by its name, and the table of the vehicles'
## sizes row by row. The unit test `base/src/old_constants/tests.rs` writes the same names in the same order.

const Asking := preload("asking.gd")
const Inputs := Asking.Inputs
const Answers := Asking.Answers

## Each script with the names asked of it.
const ASKED: Array[Array] = [
	["res://src/city/city_sizes.gd", [
		"BLOCK_TILES", "TILE_PX", "SIDEWALK_PX", "ROAD_PX", "ROAD_TILES", "HOUSE_ROWS", "ARCHWAYS",
		"ROOF_REACH_PX", "SETTINGS"
	]],
	["res://src/crowd/long_turn.gd", [
		"LONGER_THAN"
	]],
	["res://src/crowd/crowd.gd", [
		"BUMP_SHOVE_SPEED", "BUMP_PLAYER_SHARE", "BUMP_INNER_RADIUS", "BUMP_OUTER_RADIUS", "BUMP_RADIUS",
		"BUMP_DURATION", "BUMP_INTENSITY"
	]],
	["res://src/world/give_way.gd", [
		"CAR_ZEBRA_WAIT_RADIUS"
	]],
	["res://src/crowd/car_strategy.gd", [
		"CAR_ACCELERATE", "CRAWLS_AT", "CAR_ZEBRA_APPROACH_BRAKE", "STANDS_FOR_PEOPLE", "FIGURE_SETBACK"
	]],
	["res://src/crowd/lane_mover.gd", [
		"STEER_SPEED", "STANDS_IN_THE_BOX"
	]],
	["res://src/crowd/walker_strategy.gd", [
		"WALKER_DOOR_COOLDOWN_RADIUS", "WALKER_DOOR_HOLD_SECONDS", "WALKER_DOOR_QUEUE_SPACING",
		"WALKER_DOOR_STOP_DISTANCE", "YIELD_HURRY"
	]],
	["res://src/crowd/clear_ground.gd", [
		"CAR_VERTICAL", "CAR_HORIZONTAL"
	]],
	["res://src/crowd/long_turn.gd", [
		"BACK"
	]],
	["res://src/world/navigator.gd", [
		"MAKES_GROUND"
	]],
	["res://src/visuals/eight_direction.gd", [
		"SECTOR_DEGREES", "HYSTERESIS_DEGREES", "_DIAGONAL", "_WAYS"
	]],
	["res://src/field.gd", [
		"FIELD_ECCENTRICITY_SPEED"
	]],
	["res://src/city/front_grid.gd", [
		"TILE", "BAY_TILES", "FLOOR_TILES", "SHOP_BAYS"
	]],
	["res://src/city/front_places.gd", [
		"_SAME_LINE"
	]],
	["res://src/city/building.gd", [
		"WAY_IN_HEIGHT"
	]],
	["res://src/ground_rule.gd", [
		"LEAST", "SETTINGS"
	]],
	["res://src/ground_shape.gd", [
		"BAND_RADIUS", "SHADOW_SQUASH", "_ELLIPSE_SAMPLES", "MIN_DRAWN_SHADOW_RADIUS", "POINT_WHEEL_SHARE",
		"WHEEL_OVAL_SHARE", "WHEEL_DEPTH", "_PICTURE_SUPERSAMPLES"
	]],
	["res://src/her_ground.gd", [
		"TURNS_AT", "HALVINGS"
	]],
	["res://src/player/stroller.gd", [
		"OBLIQUE_Y", "BABY_ZZZ", "PRAM_BODY_RADIUS", "FIGURE_HEIGHT"
	]],
	["res://src/palette.gd", [
		"OUTLINE", "LIGHT_MIDDAY", "LIGHT_DUSK", "_ACT_TINT", "ESCAPE_HALLWAY_GLOOM", "ESCAPE_GLOOM",
		"ESCAPE_BASEMENT_GLOOM", "ESCAPE_EMERGENCY_RED", "ESCAPE_FLASH_LIGHT", "ASPHALT", "SIDEWALK", "GRASS",
		"ALLEY_FLOOR", "SQUARE_STONE", "HOME_STOOP", "PLAYGROUND", "FOREST_FLOOR", "QUIET_STONE",
		"COURTYARD_STONE", "STATION_YARD_GRAVEL", "SPOILED_GROUND", "MARK_COSTLY", "MARK_LETHAL",
		"MARK_HOLLOW_MIDDLE", "HALO_WEAK", "HALO_STRONG", "HALO_MID", "SIGNAL_AMBER", "SIGNAL_GREEN",
		"ROUTE_KERB_TINT", "TITLE_TEXT", "GAME_OVER", "GAME_OVER_ON_GREY", "CHALK_DONE", "HOME_ARROW",
		"TASK_ARROW", "BUTTON_FILL", "BUTTON_HOVER", "BUTTON_PRESSED", "BUTTON_SYMBOL", "_ROOFS", "_WALLS",
		"GRAFFITI_PAIRS", "COATS", "CAR_PAINT", "TAXI_PAINT", "SHADOW"
	]],
	["res://src/events/data/parts/pursuit_spec.gd", [
		"PURSUIT_REACTION"
	]],
	["res://src/events/model/rect_buckets.gd", [
		"CELL"
	]],
	["res://src/visuals/rolling_wheels.gd", [
		"STEP", "PICTURES", "CYCLE", "SETTLING_STEPS_PER_PX", "SEEN_FROM_AN_END"
	]],
	["res://src/city/scenery_ground.gd", [
		"CHUNK_TILES"
	]],
	["res://src/ui/button_geometry.gd", [
		"CATCH_SCALE"
	]],
	["res://src/ui/screen_orientation.gd", [
		"DESIGN_SIZE", "ROTATED_SIZE"
	]],
	["res://src/ui/touch_controls.gd", [
		"DOUBLE_TAP_SECONDS", "FOCUS_LEFT", "FOCUS_RIGHT"
	]],
	["res://src/visuals/sixteen_direction.gd", [
		"SECTOR_DEGREES", "WAYS"
	]],
	["res://src/city/street_section.gd", [
		"GRAIN", "TOO_WIDE_PX"
	]],
	["res://src/autoload/tuning.gd", [
		"WALK_SPEED", "RUN_SPEED", "ACCELERATION", "FRICTION", "IDLE_SPEED_THRESHOLD", "METER_MAX",
		"SLEEPINESS_GAIN_WALKING", "SLEEPINESS_CALM_ZONE_MULTIPLIER", "EXCITEMENT_CALM_THRESHOLD",
		"EXCITEMENT_WAKE_THRESHOLD", "EXCITEMENT_DECAY_WALKING", "CHAT_EXCITEMENT", "EXPECTED_IMPACT_POINTS",
		"EXPECTED_IMPACT_HORIZON", "TELEGRAPH_HARD_FAIL_MARGIN", "RUN_LENGTH_DAYS", "STARTING_NERVES",
		"DAY_LENGTH_SECONDS", "CURFEW_DAY_LENGTH_SECONDS", "RESISTANCE_GOAL", "GRAFFITI_AFTER_TASKS",
		"COLUMN_TRUCKS", "COLUMN_SPACING", "OFFICER_STOP_SECONDS", "PURSUER_SPEED", "TILE_SIZE",
		"BLOCK_TILES_WIDE", "BLOCK_TILES_DEEP", "SIDEWALK_WIDTH", "ROAD_TILES_ACROSS", "ROAD_TILES_UP",
		"SIDEWALK_PX_ACROSS", "ROAD_PX_ACROSS", "SIDEWALK_PX_UP", "ROAD_PX_UP", "COURTYARD_ARCHWAYS",
		"MIN_BUILDING_ROWS", "ROOF_REACH_PX", "CITY_BLOCKS", "SPEEDS_UP_THE_SCREEN", "DISTANCES_UP_THE_SCREEN",
		"PICTURES_UP_THE_SCREEN", "PRECINCT_BLOCKS", "SIGNAL_SIDE_GREEN_SECONDS", "SIGNAL_PROGRESSION_BLOCKS",
		"MAX_CALM_BLOCKS", "CALM_ZONE_BLOCKS", "CALM_ZONE_SHAPES", "MAX_CALM_ZONES", "MAX_CUL_DE_SACS",
		"POWER_STATION_DAY", "MAX_COURTYARD_BLOCKS", "MAX_APARTMENT_COMPLEXES", "ALLEY_WIDTH_TILES",
		"CLOSURES_PER_ACT", "CLOSURE_BARRIER_DEPTH", "REGION_COUNT", "REGION_WALL_FIRST_DAY",
		"CHECKPOINT_EVENT_GAP", "CAR_STOPPED_SPEED", "CROWD_PEDESTRIANS_PER_ACT", "CROWD_CARS_PER_ACT",
		"CROWD_FIELD_RADIUS", "PEDESTRIAN_SPEED", "CROWD_WAITS_AT_RED", "CAR_SPEED", "PEDESTRIAN_INNER_RADIUS",
		"PEDESTRIAN_OUTER_RADIUS", "CAR_INNER_RADIUS", "CAR_OUTER_RADIUS", "PLAYER_BODY_RADIUS",
		"WALL_SHIELD_DEPTH", "THIN_WALL_SHIELD_DEPTH", "BUMP_CLEAR_RADIUS", "BUMP_STEP_ASIDE",
		"BUMP_STEP_ASIDE_TIME", "CROWD_YIELD_DISTANCE", "CAR_STRIKE_MIN_SPEED", "FAIR_TIME_SPARE",
		"CAR_HORN_CROSSINGS", "CAR_HORN_INTENSITY", "CAR_HORN_DURATION", "CAR_HORN_INNER_RADIUS",
		"CAR_HORN_OUTER_RADIUS", "CAR_HEADWAY_TIME", "CAR_QUEUE_NOSE", "CAR_BRAKE", "CAR_ZEBRA_SIGHT",
		"CAR_STOP_LINE_SPARE", "CAR_STOP_LINE_SETBACK", "CAR_JUNCTION_SIGHT", "CAR_TURN_SPEED",
		"EVENT_STREAM_RADIUS", "EVENT_STREAM_HYSTERESIS", "CAMERA_LOOK_AHEAD", "CAMERA_LOOK_AHEAD_UP",
		"CAMERA_LEAD_GROWS_ACROSS", "CAMERA_LEAD_GROWS_DOWN", "CAMERA_LEAD_GROWS_UP",
		"CAMERA_LEAD_GROWS_ACROSS_MOST", "VIEW_SHAKE_PX", "OUT_OF_SIGHT_SPARE", "OUT_OF_SIGHT",
		"AHEAD_LEAD_DISTANCE", "VIEW_HALF_EXTENT", "ENCOUNTER_SEEN_SHARE", "OFFSCREEN_NOTICE", "AHEAD_MIN_SPEED",
		"RUN_TAUGHT_DAY", "HINT_SHOWS_PER_LESSON", "PURSUIT_TIME", "PURSUIT_MIN_MARGIN", "OFFSCREEN_WARNING_MIN",
		"WARNING_ALONE_MAX", "PURSUIT_MIN_NOTICE", "PURSUIT_SHAKEN_OFF", "ACT_START_DAYS", "DEGRADATION_FIRST_DAY",
		"FIELD_ECCENTRICITY_MAX", "FINALE_DISTANT_FLASH_MEAN_SECONDS", "MAST_COUNT", "MAST_FIRST_DAY"
	]],
	["res://src/vehicle_footprint.gd", [
		"CROWD_CAR", "CROWD_CAR_LONG", "EVENTS_VEHICLE_TURNING", "_AT_A_CORNER", "_HEIGHTS_SHOWN"
	]],
	["res://src/vehicle_there.gd", [
		"NOWHERE", "CLEAR_BY"
	]],
	["res://src/vehicle_touch.gd", [
		"TOUCHES_WITHIN", "MOVES_FROM", "SEES_HER_COME", "WALKS_IN_STEPS"
	]],
	["res://src/visuals/wheel_bob.gd", [
		"HEIGHT", "WAVELENGTH"
	]],
	["res://src/events/simulation/events_ahead.gd", [
		"WORK_AHEAD_BUDGET_USEC"
	]],
	["res://src/city/scenery_residency.gd", [
		"BUDGET_USEC"
	]],
	]


func ask_all(a: Asking) -> void:
	# A constant has one value, so it is asked the fewest times a question can be.
	a.ask("constants", _constants, 1000000000)


func _constants(_i: Inputs, o: Answers) -> void:
	for group in ASKED:
		var script: Script = load(group[0] as String)
		var constants := script.get_script_constant_map()
		for name: String in group[1]:
			o.text(name)
			_value(o, constants[name])
	o.text("STEPS_PER_SECOND")
	o.whole(ProjectSettings.get_setting("physics/common/physics_ticks_per_second") as int)
	var sizes: Dictionary = (load("res://src/vehicle_footprint.gd") as Script).get_script_constant_map()["_SIZES"]
	for vehicle: StringName in sizes:
		var size: Vector3 = sizes[vehicle]
		o.text(vehicle)
		o.number(size.x)
		o.number(size.y)
		o.number(size.z)


## A value in the bytes of its own kind, a list or a table with its length before it.
func _value(o: Answers, value: Variant) -> void:
	match typeof(value):
		TYPE_FLOAT:
			o.number(value as float)
		TYPE_INT:
			o.whole(value as int)
		TYPE_STRING, TYPE_STRING_NAME:
			o.text(str(value))
		TYPE_VECTOR2:
			o.place(value as Vector2)
		TYPE_VECTOR2I:
			o.cell(value as Vector2i)
		TYPE_COLOR:
			o.color(value as Color)
		TYPE_DICTIONARY:
			var table: Dictionary = value
			o.bytes.put_32(table.size())
			for key: Variant in table:
				_value(o, key)
				_value(o, table[key])
		TYPE_ARRAY, TYPE_PACKED_STRING_ARRAY, TYPE_PACKED_INT32_ARRAY, TYPE_PACKED_VECTOR2_ARRAY:
			var list: Array = []
			for entry: Variant in value:
				list.append(entry)
			o.bytes.put_32(list.size())
			for entry: Variant in list:
				_value(o, entry)
		_:
			push_error("a constant of a kind nothing writes: %s" % type_string(typeof(value)))
