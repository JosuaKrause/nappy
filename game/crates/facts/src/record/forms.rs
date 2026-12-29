//! The forms themselves, one for each result of a dawn. How each is written is told at `Written`.

use super::{Form, FormField, Written as W};

/// The moments of a dawn at which the ground today is written, by the name of the file's result, with who reads it:
/// after the repaint (the routes, the walls and doors, the fires, the closures); after the closures are taken out and
/// the streets of the closures, the regions and the home are held (the seals); after the seals (the day's plan).
pub const TODAY_MOMENTS: [&str; 3] = ["today-painted", "today-closed", "today-sealed"];

/// Every form a file is written in, in the order of the chain.
pub const RESULTS: [&Form; 17] = [
    &CITY_FORM,
    &TAGS_FORM,
    &TODAY_FORM,
    &LESSON_WALK_FORM,
    &ROUTES_FORM,
    &HOUSE_DOORS_FORM,
    &UPPER_WINDOWS_FORM,
    &REGION_PLAN_FORM,
    &FIRES_FORM,
    &CLOSURES_FORM,
    &FALLS_FORM,
    &FALLEN_FORM,
    &DAY_PLAN_FORM,
    &LOCATIONS_FORM,
    &DRAWS_FORM,
    &DRESSING_FORM,
    &RUN_FORM,
];

const fn field(name: &'static str, written: W, old: &'static str) -> FormField {
    FormField { name, written, old }
}

/// One step of a block's arc.
pub const STEP_FORM: Form = Form {
    name: "step",
    old: "BlockPlan.Step",
    fields: &[
        field("purpose", W::Named("BlockPurpose"), "becomes()"),
        field("from_day", W::Whole, "earliest_day()"),
        field("cause", W::Named("BlockCause"), "needs()"),
    ],
};

/// What a block is to become over the run.
pub const BLOCK_PLAN_FORM: Form = Form {
    name: "block plan",
    old: "BlockPlan",
    fields: &[
        field("steps", W::List(&W::Of(&STEP_FORM)), "steps_in_order()"),
        field("forced_open_on", W::Whole, "forced_open_day()"),
    ],
};

/// What is carved into a block, an empty rect where nothing is.
pub const BLOCK_LAYOUT_FORM: Form = Form {
    name: "block layout",
    old: "BlockLayout",
    fields: &[
        field("open_ground", W::Tiles, "open_ground()"),
        field("playground", W::Tiles, "playground_rect()"),
        field("square", W::Tiles, "square_rect()"),
        field("alley", W::Tiles, "alley_rect()"),
        field("passages", W::List(&W::Tiles), "passage_rects()"),
        field("monument", W::Tiles, "monument_rect()"),
        field(
            "monument_kind",
            W::Named("BlockLayout.Monument"),
            "monument()",
        ),
    ],
};

/// One thing built into a sidewalk; what else is asked of it follows from these and the map.
pub const FIXTURE_FORM: Form = Form {
    name: "fixture",
    old: "Fixture",
    fields: &[
        field("kind", W::Named("Fixture.Kind"), "kind()"),
        field("place", W::Place, "_place"),
        field("tile", W::Tile, "tile()"),
        field(
            "street",
            W::Maybe(&W::Street),
            "_street, null where is_on_a_street() is false",
        ),
        field("faces", W::Tile, "_faces"),
        field("refused_extent", W::Place, "refused_extent()"),
        field("foot", W::Area, "_foot"),
        field("hides", W::Area, "_hides"),
        field("has_a_body", W::YesNo, "body() is there"),
    ],
};

/// The city of a run, with its regions. The names but the last three are near those of the old
/// `CityMap.capture()`. The tutorial's ground is not in it: `TutorialGround::for_city()` makes it again from the main
/// road, the seed, the home's block and the lattice. Nor are the sizes, which `Reading` hands in.
pub const CITY_FORM: Form = Form {
    name: "city",
    old: "CityMap",
    fields: &[
        field("seed", W::Whole, "city_seed()"),
        field("size", W::Tile, "size_in_tiles()"),
        field(
            "tiles",
            W::Bytes,
            "_tiles, right after the generator is done",
        ),
        field("main_road", W::Whole, "main_road_corridor()"),
        field("home_block", W::Tile, "home_block_coordinate()"),
        field("home_rect", W::Tiles, "home_tile_rect()"),
        field("power_station", W::Tiles, "power_station_blocks()"),
        field(
            "power_station_door_street",
            W::Maybe(&W::Street),
            "_power_station_door_key, null where it is (-1, -1, -1)",
        ),
        field("power_station_door", W::Tiles, "power_station_door_tiles()"),
        field(
            "block_plans",
            W::Pairs(&W::Tile, &W::Of(&BLOCK_PLAN_FORM)),
            "plans_by_block()",
        ),
        field(
            "block_layouts",
            W::Pairs(&W::Tile, &W::Of(&BLOCK_LAYOUT_FORM)),
            "_block_layouts",
        ),
        field("zones", W::Pairs(&W::Tile, &W::Tiles), "_zone_rects"),
        field(
            "precincts",
            W::List(&W::List(&W::Whole)),
            "precinct_stretches(), each its four numbers x, y, z, w",
        ),
        field("absent_streets", W::List(&W::Street), "_absent_segments"),
        field(
            "built_over",
            W::Pairs(&W::Street, &W::Tiles),
            "streets_built_over()",
        ),
        field("big_buildings", W::List(&W::Tiles), "big_building_pairs()"),
        field("building_lots", W::List(&W::Tiles), "building_lots()"),
        field("front_yards", W::List(&W::Tiles), "front_yard_lots()"),
        field("alleys", W::List(&W::Tiles), "alley_lots()"),
        field("squares", W::List(&W::Tiles), "square_lots()"),
        field("courtyards", W::List(&W::Tiles), "courtyard_lots()"),
        field(
            "region_of_junction",
            W::List(&W::Whole),
            "_region_of_junction",
        ),
        field("region_has_calm", W::List(&W::YesNo), "region_has_calm()"),
        field(
            "boundary_wall_at_a",
            W::Pairs(&W::Street, &W::YesNo),
            "_boundary_wall_at_a",
        ),
        field(
            "fixtures",
            W::List(&W::Of(&FIXTURE_FORM)),
            "fixtures().of_kind() of each FixtureKinds.laid(), one kind after the other",
        ),
        field("posts", W::List(&W::Tile), "post_tiles()"),
        field("diagnostics", W::List(&W::Text), "recipe_diagnostics()"),
    ],
};

/// The city's ground at one moment of a dawn (`TODAY_MOMENTS`), before a body stands. The day is the file's.
pub const TODAY_FORM: Form = Form {
    name: "today",
    old: "CityMap",
    fields: &[
        field("tiles", W::Bytes, "tile_types()"),
        field("calm_blocks", W::List(&W::Tile), "calm_blocks_now()"),
        field("playgrounds", W::List(&W::Tiles), "playground_rects()"),
        field("shut_calm", W::List(&W::Tile), "shut_calm()"),
        field(
            "fenced_park",
            W::Maybe(&W::Tile),
            "fenced_park_block(), null where it is (-1, -1)",
        ),
        field("fenced_park_act", W::Whole, "fenced_park_act()"),
        field("shut_tiles", W::List(&W::Tile), "_shut_tiles"),
        field("fenced_tiles", W::List(&W::Tile), "_fenced_tiles"),
        field("closed_tiles", W::List(&W::Tile), "closed_tile_set()"),
        field(
            "soft_sealed_tiles",
            W::List(&W::Tile),
            "soft_sealed_tiles()",
        ),
        field(
            "held",
            W::Pairs(&W::Street, &W::Whole),
            "held_streets()._reasons, the mask of HeldStreets.Why; without the key of a park's fence, which is no \
             street's (its third number 2 or 3) and under which nothing is ever found",
        ),
        field("closure_tree_pits", W::List(&W::Tile), "_closure_tree_pits"),
        field("seal_tree_pits", W::List(&W::Tile), "_seal_tree_pits"),
    ],
};

/// A lesson's place on the walk.
pub const SLOT_FORM: Form = Form {
    name: "slot",
    old: "TutorialLessons.Slot",
    fields: &[
        field("row_id", W::Text, "row_id()"),
        field(
            "street",
            W::Whole,
            "street(), its place among the lesson streets",
        ),
        field(
            "sidewalk",
            W::Named("TutorialLessons.Sidewalk"),
            "sidewalk()",
        ),
        field("from", W::Named("TutorialLessons.From"), "_from"),
    ],
};

/// The mouth of a side street on the lesson walk.
pub const MOUTH_FORM: Form = Form {
    name: "mouth",
    old: "TutorialRoute",
    fields: &[
        field("street", W::Street, "the first of the pair, its key()"),
        field("opens_at_a", W::YesNo, "the second of the pair"),
    ],
};

/// The mouth of an alley on the lesson walk.
pub const ALLEY_MOUTH_FORM: Form = Form {
    name: "alley mouth",
    old: "TutorialRoute",
    fields: &[
        field("alley", W::Tiles, "the first of the pair"),
        field("at_start", W::YesNo, "the second of the pair"),
    ],
};

/// A mouth with a seal picture of its own.
pub const NAMED_MOUTH_FORM: Form = Form {
    name: "named mouth",
    old: "TutorialRoute",
    fields: &[
        field("street", W::Street, "the first three numbers of the key"),
        field("at_a", W::YesNo, "the fourth"),
        field("picture", W::Text, "the value"),
    ],
};

/// One straight piece of the lesson walk's line.
pub const UNIT_FORM: Form = Form {
    name: "unit",
    old: "TutorialRoute._Unit",
    fields: &[
        field("rect", W::Tiles, "_rect"),
        field("step", W::Tile, "_step"),
        field("starts_after", W::Whole, "_start"),
        field("is_street", W::YesNo, "_is_street"),
    ],
};

/// Where the lesson walk turns.
pub const BEND_FORM: Form = Form {
    name: "bend",
    old: "TutorialRoute.Bend",
    fields: &[
        field("came_by", W::Tile, "came_by()"),
        field("way_on", W::Tile, "way_on()"),
        field("corners", W::List(&W::Tiles), "_corners"),
        field("ahead", W::List(&W::Tiles), "sidewalks_ahead()"),
        field("ground", W::List(&W::Tiles), "_ground"),
        field("beyond", W::List(&W::Tiles), "_beyond"),
    ],
};

/// The walk of a lesson day.
pub const LESSON_WALK_FORM: Form = Form {
    name: "lesson-walk",
    old: "TutorialRoute",
    fields: &[
        field("doorstep_street", W::Street, "doorstep_street().key()"),
        field("junctions", W::List(&W::Tile), "junctions()"),
        field("lesson_streets", W::List(&W::Street), "lesson_streets()"),
        field(
            "lessons",
            W::Pairs(&W::Named("TutorialLessons.Lesson"), &W::Whole),
            "_layout._streets",
        ),
        field("sides", W::List(&W::Whole), "_line()"),
        field("left_open", W::List(&W::Tiles), "left_open_units()"),
        field("also_open", W::List(&W::Street), "_also_open"),
        field("park_block", W::Tile, "park_block()"),
        field("park_rect", W::Tiles, "_park_rect"),
        field("park_street", W::Maybe(&W::Street), "_park_street"),
        field("remembered_park", W::Tiles, "remembered_park()"),
        field("units", W::List(&W::Of(&UNIT_FORM)), "_units"),
        field("slots", W::List(&W::Of(&SLOT_FORM)), "lesson_slots()"),
        field("bend", W::Maybe(&W::Of(&BEND_FORM)), "bend()"),
        field(
            "side_street_mouths",
            W::List(&W::Of(&MOUTH_FORM)),
            "side_street_mouths()",
        ),
        field(
            "alley_mouths",
            W::List(&W::Of(&ALLEY_MOUTH_FORM)),
            "alley_mouths()",
        ),
        field(
            "named_mouths",
            W::List(&W::Of(&NAMED_MOUTH_FORM)),
            "named_mouths()",
        ),
        field("kept_ground", W::List(&W::Tile), "kept_ground()"),
    ],
};

/// The routes to one calm area.
pub const BRANCH_FORM: Form = Form {
    name: "branch",
    old: "RouteTree.Branch",
    fields: &[
        field("area", W::Tile, "area"),
        field("routes", W::List(&W::List(&W::Tile)), "routes"),
    ],
};

/// The ground a day's routes run through.
pub const CORRIDOR_FORM: Form = Form {
    name: "corridor",
    old: "Corridor",
    fields: &[
        field("node_depth", W::Bytes, "_node_depth"),
        field(
            "segment_depth",
            W::Pairs(&W::Street, &W::Whole),
            "_segment_depth",
        ),
        field("gaps", W::List(&W::Street), "_gaps"),
        field("junctions", W::List(&W::Tile), "route_junctions()"),
        field("home_street", W::Maybe(&W::Street), "street_it_starts_in()"),
    ],
};

/// The routes of a day.
pub const ROUTES_FORM: Form = Form {
    name: "routes",
    old: "RouteTree",
    fields: &[
        field("branches", W::List(&W::Of(&BRANCH_FORM)), "branches()"),
        field("parents", W::Pairs(&W::Whole, &W::Whole), "_parent"),
        field(
            "branches_of_node",
            W::Pairs(&W::Whole, &W::List(&W::Whole)),
            "_colours, each set as a list in its order",
        ),
        field("home_nodes", W::List(&W::Whole), "_home"),
        field("home_street", W::Maybe(&W::Street), "street_it_starts_in()"),
        field("streets", W::List(&W::Street), "streets_on_the_walk()"),
        field("adopted", W::List(&W::List(&W::Tile)), "_adopted"),
        field("end_tiles", W::List(&W::Tile), "end_tiles()"),
        field("corridor", W::Of(&CORRIDOR_FORM), "corridor()"),
    ],
};

/// What was done to a row's body after the catalogue made it, each null or false where it was not. More than one may be.
pub const BODY_CHANGE_FORM: Form = Form {
    name: "body change",
    old: "BodySpec",
    fields: &[
        field(
            "point",
            W::Maybe(&W::Bits),
            "_shape.rounding_radius(), where reshaped() made it a point: the catalogue's has another shape",
        ),
        field(
            "as_wide_as",
            W::Maybe(&W::Bits),
            "the px as_wide_as() was handed, where _shape and _shape_up differ from the catalogue's and _fills_as does not",
        ),
        field(
            "spans_the_road",
            W::YesNo,
            "spans() is ROAD and the catalogue's is not",
        ),
        field(
            "vehicle",
            W::Maybe(&W::Text),
            "the one of vehicles(), where the catalogue's row may be any of several: a car of a row of burnt-out cars; null where they are the same",
        ),
        field(
            "heap",
            W::Maybe(&W::Text),
            "the name filling_a_street() was handed where _loops_as is not the catalogue's, a fallen front's heap (WallFall.heap()); the body is then that of filling_a_street(), walked_round() and parked(); null elsewhere",
        ),
    ],
};

/// The row a plan stands with. A seal, a wall, a door, a heated row and a row with the notice of its day are copies that
/// keep the id, so the row is made again: `by_id(id)`, `heated(level)`, `for_day(day)` where `notice_of_the_day` says so,
/// with the day of the file, then its redraft with every part below put in. **The recorder stops on a row that still
/// differs from what this makes again**, so that a change nobody named here is found at the first file. It compares the
/// two as they stand at the plan's place (`EventDef.on_the_street_at()`): a row read off a plan is already fitted to its
/// street, and a seal moved along its street is made from such a row.
pub const ROW_FORM: Form = Form {
    name: "row",
    old: "EventDef",
    fields: &[
        field("id", W::Text, "id()"),
        field(
            "level",
            W::Whole,
            "the level whose EventCatalogue.at_heat() copy it is or was redrafted from, 0 for none",
        ),
        field(
            "notice_of_the_day",
            W::YesNo,
            "notice() is that of for_day(day) and not the catalogue's",
        ),
        field("lane", W::Named("EventDef.Pavement"), "sidewalk_lane()"),
        field(
            "leaves_nothing",
            W::YesNo,
            "_aftermath is none and the catalogue's is not",
        ),
        field("guard_sides", W::List(&W::Whole), "look().guard_sides()"),
        field("body", W::Of(&BODY_CHANGE_FORM), "body()"),
    ],
};

/// One plan. A plan with no place has `[inf, inf]` by its bits, as the old one has.
pub const PLAN_FORM: Form = Form {
    name: "plan",
    old: "EventPlan",
    fields: &[
        field("row", W::Of(&ROW_FORM), "_declared"),
        field("position", W::Place, "placed_at()"),
        field("body_at", W::Place, "body_at()"),
        field("path", W::List(&W::Place), "walks()"),
        field("facing", W::Place, "faces()"),
        field("role", W::Named("BlockerRole"), "role()"),
        field("is_door", W::YesNo, "is_door()"),
        field("in_the_wall", W::YesNo, "is_in_the_wall()"),
        field("is_a_seal", W::YesNo, "_is_a_seal"),
        field("permanent", W::YesNo, "_permanent"),
        field(
            "gate",
            W::Maybe(&W::Whole),
            "the place of gate() in the list gates, null where it has none",
        ),
        field("mast_id", W::Text, "mast_id()"),
        field("silent_from_dawn", W::YesNo, "is_silenced()"),
        field("repeat_every", W::Bits, "_repeat_every"),
        field("first_comes_in", W::Bits, "first_comes_in()"),
        field("at_her", W::YesNo, "comes_where_she_stands()"),
        field("arrives_aged", W::Bits, "arrives_aged()"),
        field("stepped_on", W::Area, "_stepped_on"),
        field("stays_off", W::Area, "_stays_off"),
        field("comes_after_it", W::Bits, "comes_after_it()"),
    ],
};

/// One checkpoint's boom.
pub const GATE_FORM: Form = Form {
    name: "gate",
    old: "GateState",
    fields: &[
        field("position", W::Place, "ground_point()"),
        field("raised", W::YesNo, "is_boom_up()"),
        field("holds_cars", W::YesNo, "holds_cars()"),
    ],
};

/// The walls and doors between the regions today.
pub const REGION_PLAN_FORM: Form = Form {
    name: "region-plan",
    old: "RegionPlan",
    fields: &[
        field("walls", W::List(&W::Street), "wall_segments()"),
        field("doors", W::List(&W::Street), "door_segments()"),
        field("walled_alleys", W::List(&W::Tiles), "walled_alleys()"),
        field("wall_plans", W::List(&W::Of(&PLAN_FORM)), "wall_plans()"),
        field("door_plans", W::List(&W::Of(&PLAN_FORM)), "door_plans()"),
        field("gates", W::List(&W::Of(&GATE_FORM)), "gate_states()"),
        field("lights_down", W::List(&W::Place), "lights_taken_down()"),
    ],
};

/// The streets a building may burn on today.
pub const FIRES_FORM: Form = Form {
    name: "fires",
    old: "FireStreets",
    fields: &[
        field(
            "may_burn",
            W::List(&W::Street),
            "the keys the old may_burn_on() says yes to, in the order kept",
        ),
        field(
            "kept_open",
            W::List(&W::Street),
            "the keys keeps_open() says yes to, in the order kept",
        ),
    ],
};

/// One side of the fence round a park. `_segment` is the closure's own, a `ParkClosure.Edge`.
pub const FENCE_FORM: Form = Form {
    name: "fence",
    old: "ParkClosure",
    fields: &[
        field("anchor", W::Tile, "_segment.a"),
        field("area", W::Tiles, "_area"),
        field("strip", W::Tiles, "_segment.run"),
        field("outward", W::Tile, "outward()"),
        field("from_along", W::Bits, "_from_along"),
        field("to_along", W::Bits, "_to_along"),
        field("joined_start", W::YesNo, "start_turns_a_corner()"),
        field("joined_end", W::YesNo, "end_turns_a_corner()"),
    ],
};

/// One closure. Either `street` or `fence` is there.
pub const CLOSURE_FORM: Form = Form {
    name: "closure",
    old: "RoadClosure",
    fields: &[
        field("kind", W::Named("RoadClosure.Kind"), "kind()"),
        field(
            "street",
            W::Maybe(&W::Street),
            "street_key(), null for a park's fence, whose key is no street's",
        ),
        field(
            "fence",
            W::Maybe(&W::Of(&FENCE_FORM)),
            "the ParkClosure itself",
        ),
    ],
};

/// The closures of a day, in the order they were accepted.
pub const CLOSURES_FORM: Form = Form {
    name: "closures",
    old: "DayStreets",
    fields: &[field(
        "closures",
        W::List(&W::Of(&CLOSURE_FORM)),
        "closures()",
    )],
};

/// One wall that can fall into a street (`rows::WallFall`).
pub const FALL_FORM: Form = Form {
    name: "fall",
    old: "WallFall",
    fields: &[
        field("lot", W::Tiles, "lot_of_the_house()"),
        field("side", W::Named("WallFall.Wall"), "side()"),
        field("middle", W::Place, "middle()"),
        field("floors", W::Whole, "floors()"),
        field("bricks", W::Whole, "bricks()"),
    ],
};

/// The walls that can fall today, which the seals are handed: asked of the houses that stand, and none on a day no
/// front may fall on. Each street's walls are in the order they were added, which is part of the order they are tried
/// in.
pub const FALLS_FORM: Form = Form {
    name: "falls",
    old: "FallPlaces",
    fields: &[field(
        "streets",
        W::Pairs(&W::Street, &W::List(&W::Of(&FALL_FORM))),
        "_by_street, from CityFronts.falls()",
    )],
};

/// The walls the seals let fall, in the order they fell, which the houses are then told.
pub const FALLEN_FORM: Form = Form {
    name: "fallen",
    old: "FallPlaces",
    fields: &[field(
        "walls",
        W::List(&W::Of(&FALL_FORM)),
        "fallen(), as CityFronts.show_the_fallen() is handed it",
    )],
};

/// A day's plan. `plans` holds the rows, then the seals, the walls' bodies and the doors' bodies.
pub const DAY_PLAN_FORM: Form = Form {
    name: "day-plan",
    old: "DayPlanner.Plan",
    fields: &[
        field("plans", W::List(&W::Of(&PLAN_FORM)), "placements()"),
        field(
            "gates",
            W::List(&W::Of(&GATE_FORM)),
            "the day's region plan's gate_states()",
        ),
        field("doors", W::List(&W::Place), "doors()"),
        field("belongs_to_a_day", W::YesNo, "belongs_to_a_day()"),
        field("calm_blocks", W::List(&W::Tile), "calm().blocks()"),
        field(
            "calm_rects",
            W::List(&W::Tiles),
            "calm().rect_of() of each of them",
        ),
        field("used", W::List(&W::Tile), "calm().used()"),
        field("besides", W::Tile, "calm().besides()"),
        field("spoiled", W::List(&W::Tiles), "spoiled()"),
    ],
};

/// The doors people go in by, which the walls and doors and the seals of a day are handed. They are the houses' to say
/// once they stand (`base::FrontPlaces`), and are written at the moment the region's walls are planned.
pub const HOUSE_DOORS_FORM: Form = Form {
    name: "house-doors",
    old: "CityFronts",
    fields: &[field(
        "doors",
        W::List(&W::Place),
        "house_doors()._feet, each the foot of its front below the door",
    )],
};

/// The windows a dumpster's chute can hang from, which the seals of a day are handed.
pub const UPPER_WINDOWS_FORM: Form = Form {
    name: "upper-windows",
    old: "CityFronts",
    fields: &[field(
        "windows",
        W::List(&W::Place),
        "upper_windows()._feet, each the foot of its front below the window",
    )],
};

/// One place a dawn's draw may put an event on, as dawn left it (`plan::Location`).
pub const LOCATION_FORM: Form = Form {
    name: "location",
    old: "Location",
    fields: &[
        field("kind", W::Named("Location.Kind"), "kind()"),
        field(
            "street",
            W::Maybe(&W::Street),
            "segment().key(), null off the streets",
        ),
        field("section", W::Whole, "_section"),
        field("tiles", W::Tiles, "tiles()"),
        field("whole", W::Tiles, "_whole"),
        field("center", W::Place, "centre()"),
        field("view", W::Named("PlacementView.View"), "view()"),
        field("available", W::YesNo, "is_available()"),
        field(
            "plan",
            W::Maybe(&W::Whole),
            "_plan, by its place in the day-plan's plans, null where nothing is",
        ),
    ],
};

/// What the draw of a day's units starts from (`dawn-draws`), before a unit draws. Beside it the draw is handed the
/// day-plan's plans and the corridor of `routes`.
pub const LOCATIONS_FORM: Form = Form {
    name: "locations",
    old: "DayPlanner.Plan",
    fields: &[
        field("day_seed", W::Whole, "DawnContext.day_seed()"),
        field(
            "locations",
            W::List(&W::Of(&LOCATION_FORM)),
            "locations().all()",
        ),
        field(
            "judged_among",
            W::List(&W::Whole),
            "unit_draw()._dawn, by their places in the day-plan's plans",
        ),
        field(
            "rows",
            W::List(&W::Text),
            "the ids of unit_draw()._drawing._rows",
        ),
    ],
};

/// One unit of the day's locations and what its draw placed.
pub const DRAWN_UNIT_FORM: Form = Form {
    name: "drawn unit",
    old: "PlacementUnit",
    fields: &[
        field("name", W::Text, "name()"),
        field("kind", W::Named("PlacementGround.Kind"), "kind()"),
        field("tiles", W::Tiles, "tiles()"),
        field("rank", W::Whole, "_ranking()"),
        field("view", W::Named("PlacementView.View"), "view()"),
        field(
            "locations",
            W::List(&W::Whole),
            "locations(), by their places in the file locations",
        ),
        field(
            "touching",
            W::List(&W::Whole),
            "DayUnits.touching(), by their places in units",
        ),
        field("rows", W::List(&W::Of(&PLAN_FORM)), "drawn()"),
        field(
            "holds",
            W::List(&W::Maybe(&W::Whole)),
            "for each of its locations the one of rows its _plan is after the draw, null where the draw put none there",
        ),
    ],
};

/// The draws of a day's units, every one of them, as a walk that came near all of them at once would draw them
/// (`dawn-draws`). A unit's rows are the same in whatever order they draw.
pub const DRAWS_FORM: Form = Form {
    name: "draws",
    old: "UnitDraw",
    fields: &[
        field("units", W::List(&W::Of(&DRAWN_UNIT_FORM)), "DayUnits.all()"),
        field(
            "order",
            W::List(&W::Whole),
            "the places in units of the units as they drew",
        ),
        field(
            "shut_by_dawn",
            W::List(&W::Tile),
            "DayReach.shut() before the first draw",
        ),
        field(
            "shut",
            W::List(&W::Tile),
            "DayReach.shut() after the last draw",
        ),
    ],
};

/// One place a tag of the run may take.
pub const TAG_FORM: Form = Form {
    name: "tag",
    old: "GraffitiPlaces",
    fields: &[
        field("tile", W::Tile, "_tiles"),
        field("sign", W::Named("GraffitiLook.Sign"), "look().which_sign()"),
        field("pair", W::Whole, "look().pair()"),
        field("shift", W::Bits, "look().shift()"),
    ],
};

/// The places of the run's tags, laid once when the city is stood (`city-dressing`), and the walls' cells they are
/// chosen from, which the houses say.
pub const TAGS_FORM: Form = Form {
    name: "tags",
    old: "GraffitiPlaces",
    fields: &[
        field("cells", W::List(&W::Tile), "PosterWalls.cells_for_tags()"),
        field("door", W::Tile, "CityMap.home_tile()"),
        field(
            "places",
            W::List(&W::Of(&TAG_FORM)),
            "look() of each index in order",
        ),
    ],
};

/// One sack or heap of a day's garbage.
pub const SACK_FORM: Form = Form {
    name: "sack",
    old: "GarbageSacks.Placed",
    fields: &[
        field("picture", W::Text, "picture()"),
        field("at", W::Place, "at()"),
        field("tile", W::Tile, "site().tile()"),
        field("stops_her", W::YesNo, "stops_her()"),
    ],
};

/// What lies on the city of a day, as it is put out once the day is planned and every unit drawn (`city-dressing`).
/// The plans it gives way to are the day-plan's and then each unit's rows in the order the units drew.
pub const DRESSING_FORM: Form = Form {
    name: "dressing",
    old: "City",
    fields: &[
        field(
            "kept_free",
            W::List(&W::Area),
            "CityFronts.doorways() and then _ground_shut_off",
        ),
        field(
            "kept_open",
            W::List(&W::Area),
            "CityFronts.sheet_ground() from GarbageSacks.LARGE_DAY on, empty before",
        ),
        field(
            "sacks",
            W::List(&W::Of(&SACK_FORM)),
            "_garbage, in the order put out",
        ),
        field(
            "litter",
            W::Pairs(&W::Text, &W::Place),
            "_decals._placed, each its picture's name and its place",
        ),
        field("tags_standing", W::Whole, "Graffiti.standing()"),
    ],
};

/// The run between two days, as its save has it: the text of `run_data()` read as JSON, whose numbers are not by their bits: Godot rounds them, so the
/// seconds of the last day may differ in the last bit, and it sorts the keys. Compared as values, never as text.
pub const RUN_FORM: Form = Form {
    name: "run",
    old: "RunState",
    fields: &[field(
        "data",
        W::Text,
        "JSON.stringify(run_parts().run_data())",
    )],
};
