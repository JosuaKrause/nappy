//! What is asked about the pictures of the events, and the small tables and rules that stand beside the rows.

use crate::rows::{PLACES, TILES};
use crate::said::{Said, Say, Tables};
use base::{Cell, Color, Vec2, floats::deg_to_rad};
use rows::barrier_kit::Force;
use rows::event_pictures::*;
use rows::picture_sizes::LOOKS;
use rows::{
    PictureSizes, PlacementView, city_edge_sizes, distant_flash, event_boxes, event_catalogue,
    event_def, event_rules, event_scenery_parts, look_boxes, park_person_clock, picture_names,
    picture_sizes, placement_density, placement_ground, poster_art, seen_case, sidewalk_people,
    sidewalk_stance,
};

const DAYS: i64 = 14;

/// Says every constant named, a table of pairs as a list of pairs.
macro_rules! names {
    ($tables:ident, [$($name:ident),* $(,)?]) => {
        $($tables.answer(stringify!($name), $name);)*
    };
}

pub fn ask_all(tables: &mut Tables, sizes: &PictureSizes) {
    tables.begin("the names", &["answer"]);
    names!(
        tables,
        [
            CAT_CROUCHED,
            CAT_RUNNING,
            MOUSE,
            MOUSE_B,
            PROTESTER,
            PROTESTER_POINT_N,
            PROTESTER_POINT_NE,
            PROTESTER_POINT_E,
            PROTESTER_POINT_SE,
            PROTESTER_POINT_S,
            PROTESTER_POINT_SW,
            PROTESTER_POINT_W,
            PROTESTER_POINT_NW,
            GUNMAN,
            UNMARKED_VAN,
            UNMARKED_VAN_FRONT,
            UNMARKED_VAN_BACK,
            UNMARKED_VAN_FRONT_DIAGONAL,
            UNMARKED_VAN_BACK_DIAGONAL,
            ARMY_TRUCK,
            ARMY_TRUCK_FRONT,
            ARMY_TRUCK_BACK,
            ARMY_TRUCK_FRONT_DIAGONAL,
            ARMY_TRUCK_BACK_DIAGONAL,
            FLAME,
            GUARD_SHADOW_RADIUS,
            BARRICADE_PILE,
            CYCLIST,
            PIGEON,
            PIGEON_DOWN,
            FOOD_CART,
            FOOD_CART_END,
            COLLAPSED_FRONTAGE,
            EIGHT_VIEW_BY_SECTOR,
            NEIGHBOR_BY_VIEW,
            NEIGHBOR_BY_VIEW_B,
            BUSKER_BY_VIEW,
            BUSKER_BY_VIEW_B,
            POSTER_CREW_BY_VIEW,
            POSTER_CREW_BY_VIEW_B,
            POSTER_CREW_SQUARE_BY_VIEW,
            PROTESTER_BY_VIEW,
            PROTESTER_BY_VIEW_B,
            CHATTING_MOTHER_WALKING_BY_VIEW,
            CHATTING_MOTHER_WALKING_BY_VIEW_B,
            CHATTING_MOTHER_TALKING_BY_VIEW,
            MOUSE_BY_VIEW,
            MOUSE_BY_VIEW_B,
            CAT_CROUCHED_BY_VIEW,
            CAT_RUNNING_BY_VIEW,
            CAT_RUNNING_BY_VIEW_B,
            CYCLIST_BY_VIEW,
            CYCLIST_BY_VIEW_B,
            PELICAN_BY_VIEW,
            PELICAN_BY_VIEW_B,
            PIGEON_BY_VIEW,
            PIGEON_DOWN_BY_VIEW,
            SQUIRREL_SITTING,
            SQUIRREL_SITTING_BY_VIEW,
            SQUIRREL_RUNNING_BY_VIEW,
            SQUIRREL_RUNNING_BY_VIEW_B,
            SCHOOLCHILD_A,
            SCHOOLCHILD_A_BY_VIEW,
            SCHOOLCHILD_A_BY_VIEW_B,
            SCHOOLCHILD_B_BY_VIEW,
            SCHOOLCHILD_B_BY_VIEW_B,
            UNMARKED_VAN_BY_VIEW,
            ARMY_TRUCK_BY_VIEW,
            UNMARKED_VAN_WHEELS_BY_VIEW,
            ARMY_TRUCK_WHEELS_BY_VIEW,
            WHEELS_BY_LOOK,
            WHEELS_BEHIND_THE_BODY,
            HELD_PASSER_BY_BODY_BY_VIEW,
            HELD_PASSER_BY_BODY_BY_VIEW_B,
            HELD_PASSER_BY_TRIM_BY_VIEW,
            HELD_PASSER_BY_TRIM_BY_VIEW_B,
            HELD_SHADOW_RADIUS,
            MAST,
            MAST_LAMP,
            SOUND_PULSE,
            MAST_LAMP_AT,
            MAST_PULSE_AT,
            IMPACT_CRATER,
            CRATER_ANCHOR,
            LANE_CRATER,
            LANE_CRATER_ANCHOR,
            BOB_PER_PX,
            BOB_HEIGHT,
            BUSKER_STRUM_PERIOD,
            POSTER_CREW_PASTE_PERIOD,
            MARK_HEIGHT,
            MARK_WIDTH,
            MARK_FLASHES_PER_SECOND,
            ATLAS_GROUP,
            VEHICLE_PAGES,
            POINTING_POSES
        ]
    );
    ask_the_looks(tables);
    tables.begin("the pictures", &["answer"]);
    tables.answer("largest_mark_rect", largest_mark_rect());
    for view in ["front", "back", "side", "front_diagonal", "back_diagonal"] {
        tables.answer(
            &format!("held_feet({view})"),
            [held_feet(view, false), held_feet(view, true)],
        );
    }
    let from = Vec2::new(100.0, 50.0);
    for degree in (0..360).step_by(5) {
        let way = Vec2::from_angle(deg_to_rad(f64::from(degree)));
        tables.answer(
            &format!("protester_texture({degree})"),
            protester_texture(from, from + 80.0 * way),
        );
    }
    tables.answer(
        "protester_texture(nowhere)",
        protester_texture(Vec2::ZERO, Vec2::INF),
    );
    tables.answer(
        "protester_texture(there)",
        protester_texture(Vec2::ONE, Vec2::ONE),
    );
    for &way in PLACES {
        tables.answer(
            &format!("gate_runs_north_south{}", way.say()),
            gate_runs_north_south(way),
        );
    }
    tables.answer(
        "dog_walker_look_box",
        look_boxes::dog_walker_look_box(sizes),
    );
    tables.answer(
        "leaf_blower_look_box",
        look_boxes::leaf_blower_look_box(sizes),
    );
    tables.answer("loose_dog_look_box", look_boxes::loose_dog_look_box(33.5));
    tables.answer("rat_box", look_boxes::BOX);
    tables.answer("steam_box", look_boxes::STEAM_LOOK_BOX);
    ask_the_guards(tables);
    ask_the_rest(tables);
    ask_what_other_parts_read(tables);
}

fn ask_the_looks(tables: &mut Tables) {
    tables.begin("the looks", &["answer"]);
    for look in LOOKS {
        let name = look.name();
        for force in [Force::Police, Force::Army] {
            tables.answer(
                &format!("silhouette_of({name}, {})", force as i64),
                silhouette_of(look, force),
            );
        }
        tables.answer(
            &format!("rolls_on_its_wheels({name})"),
            rolls_on_its_wheels(look),
        );
        tables.answer(
            &format!("wide_scene_texture({name})"),
            [
                wide_scene_texture(look, false),
                wide_scene_texture(look, true),
            ],
        );
        tables.answer(&format!("family_sources({name})"), family_sources(look));
        let margins: Vec<(&str, f64)> = canvas_margins(look)
            .iter()
            .map(|(view, margin)| (*view, *margin))
            .collect();
        tables.answer(&format!("canvas_margins({name})"), margins);
        tables.answer(
            &format!("is_anchored_over_its_body({name})"),
            is_anchored_over_its_body(look),
        );
        tables.answer(
            &format!("trails_along_its_heading({name})"),
            trails_along_its_heading(look),
        );
        tables.answer(
            &format!("lies_where_it_ran({name})"),
            lies_where_it_ran(look),
        );
        tables.answer(
            &format!("followers({name})"),
            look_boxes::followers(look, 41.5),
        );
    }
}

fn ask_the_guards(tables: &mut Tables) {
    for up in [false, true] {
        for side in [-1, 1] {
            tables.answer(
                &format!("guard_post_offset({up}, {side})"),
                event_boxes::guard_post_offset(up, side),
            );
            tables.answer(
                &format!("guard_post_heading({up}, {side})"),
                event_boxes::guard_post_heading(up, side),
            );
        }
        for &way in PLACES {
            tables.answer(
                &format!("guard_side_toward({up}, {})", way.say()),
                event_boxes::guard_side_toward(up, way),
            );
            let her = Vec2::new(500.0, 300.5) + way;
            tables.answer(
                &format!("warning_guard_rect({up}, {})", way.say()),
                event_boxes::warning_guard_rect(up, Vec2::new(500.25, 300.0), her),
            );
        }
    }
    tables.answer(
        "raised_hand_rect",
        event_boxes::raised_hand_rect(Vec2::new(3.0, 4.5)),
    );
    for doorway in [Cell::UP, Cell::DOWN, Cell::LEFT, Cell::RIGHT, Cell::ZERO] {
        tables.answer(
            &format!("hut_place{}", doorway.say()),
            event_boxes::hut_place(doorway),
        );
        tables.answer(
            &format!("hut_guard_beside{}", doorway.say()),
            event_boxes::hut_guard_beside(doorway),
        );
    }
}

fn ask_the_rest(tables: &mut Tables) {
    use placement_ground::Kind;
    let grounds = [Kind::Street, Kind::Junction, Kind::Alley, Kind::Open];
    tables.begin("the rest", &["answer"]);
    for day in 1..=DAYS {
        tables.answer(
            &format!("moments_on({day})"),
            placement_density::moments_on(day),
        );
        for view in [
            PlacementView::OnTheRoute,
            PlacementView::RouteAdjacent,
            PlacementView::OffTheRoute,
        ] {
            tables.answer(
                &format!("events_per_hundred({}, {day})", view as i64),
                grounds.map(|ground| placement_density::events_per_hundred(&view, ground, day)),
            );
        }
    }
    for ground in grounds {
        let holds: Vec<bool> = TILES
            .iter()
            .map(|&tile| placement_ground::holds(ground, tile))
            .collect();
        tables.answer(&format!("holds({})", ground as i64), holds);
    }
    for kind in [
        seen_case::Kind::Cross,
        seen_case::Kind::KeepAway,
        seen_case::Kind::None,
    ] {
        tables.answer(&format!("case({})", kind as i64), seen_case::id_of(kind));
    }
    for step in 0..=100 {
        tables.answer(
            &format!("distant_flash_wait({step})"),
            distant_flash::distant_flash_wait(f64::from(step) / 100.0),
        );
    }
    for sector in 0..16 {
        tables.answer(
            &format!("stroller_region({sector})"),
            picture_names::stroller_region(sector),
        );
    }
    tables.answer(
        "named_for_the_log",
        [false, true].map(|pelican| picture_names::named_for_the_log("cyclist", pelican)),
    );
    tables.answer(
        "own_light",
        picture_names::own_light(Color::new(0.35, 0.8, 0.6)),
    );
    tables.answer(
        "added_mast_id",
        [Vec2::new(812.5, 96.25), Vec2::new(-0.5, 1.49)].map(event_rules::added_mast_id),
    );
    for kind in 0..5 {
        for tear in -1..poster_art::TEARS {
            for taken in [false, true] {
                tables.answer(
                    &format!("part_for({kind}, {tear}, {taken})"),
                    poster_art::part_for(kind, tear, taken).picture(),
                );
            }
        }
    }
    let mut people = vec![
        ("across".to_owned(), sidewalk_people::at_the_tables_across()),
        (
            "left".to_owned(),
            sidewalk_people::at_the_tables_on_the_left(),
        ),
        (
            "right".to_owned(),
            sidewalk_people::at_the_tables_on_the_right(),
        ),
    ];
    for way in ["north", "east", "south", "west", "nowhere"] {
        people.push((
            format!("stall {way}"),
            sidewalk_people::behind_the_stall(way),
        ));
    }
    for (there, all) in people {
        for (i, one) in all.iter().enumerate() {
            let said = [
                one.middle().say(),
                one.has_shadows().say(),
                one.round_seconds().say(),
                one.pictures().say(),
            ];
            tables.answer(&format!("people({there}, {i})"), said.map(Said));
            let shown: Vec<i64> = (0..90)
                .map(|step| one.step_at(f64::from(step) * 0.1 + 0.05))
                .collect();
            tables.answer(&format!("shown({there}, {i})"), shown);
        }
    }
}

/// The numbers and names that only other parts read, each by the name the old game has it under.
fn ask_what_other_parts_read(tables: &mut Tables) {
    tables.begin("the numbers", &["answer"]);
    tables.answer(
        "EventScheduler.WALL_WORTH_OF_COST",
        event_rules::WALL_WORTH_OF_COST,
    );
    tables.answer(
        "EventScheduler.EVENT_SPACING_ANY",
        event_rules::EVENT_SPACING_ANY,
    );
    tables.answer(
        "EventScheduler.EVENT_SPACING_SAME",
        event_rules::EVENT_SPACING_SAME,
    );
    tables.answer("DawnMasts.SILENCED_MAST", event_rules::SILENCED_MAST);
    tables.answer(
        "DawnDraw.ROUTES_STAY_ON_THE_RUN",
        event_rules::ROUTES_STAY_ON_THE_RUN,
    );
    tables.answer(
        "EventDirector.ON_HER_WAY_AFTER",
        event_rules::ON_HER_WAY_AFTER,
    );
    tables.answer(
        "EventDirector.ON_HER_WAY_LOOK",
        event_rules::ON_HER_WAY_LOOK,
    );
    tables.answer(
        "CityEdge.TUNNEL_DEPTH_TILES",
        city_edge_sizes::TUNNEL_DEPTH_TILES,
    );
    tables.answer("CityEdge.DARK_FROM_PX", city_edge_sizes::DARK_FROM_PX);
    tables.answer("CityEdge.BRIDGE_DECK_PX", city_edge_sizes::BRIDGE_DECK_PX);
    tables.answer("CityEdge.ROOF_PX", city_edge_sizes::ROOF_PX);
    tables.answer(
        "GroundPaving.MOUNTAIN_HIGH_PX",
        city_edge_sizes::MOUNTAIN_HIGH_PX,
    );
    tables.answer("ParkPersonClock.BLINK", park_person_clock::BLINK);
    tables.answer(
        "ParkPersonClock.BETWEEN_BLINKS",
        park_person_clock::BETWEEN_BLINKS,
    );
    tables.answer("ParkPersonClock.HELD_TURN", park_person_clock::HELD_TURN);
    tables.answer(
        "ParkPersonClock.BETWEEN_TURNS",
        park_person_clock::BETWEEN_TURNS,
    );
    tables.answer("ParkPersonClock.BREATH", park_person_clock::BREATH);
    tables.answer(
        "ParkPersonClock.BREATH_IN_SHARE",
        park_person_clock::BREATH_IN_SHARE,
    );
    tables.answer("ParkPersonClock.ON_ONE_LEG", park_person_clock::ON_ONE_LEG);
    tables.answer(
        "ParkPersonClock.ON_BOTH_LEGS",
        park_person_clock::ON_BOTH_LEGS,
    );
    tables.answer("EventInstance.PELICAN_NAME", picture_names::PELICAN_NAME);
    tables.answer("ThoughtBubble.FOOT_HEIGHT", picture_names::FOOT_HEIGHT);
    tables.answer("ThoughtBubble.CLOUD", picture_names::CLOUD);
    tables.answer("HelpText.CONTROLS_GROUP", picture_names::CONTROLS_GROUP);
    tables.answer("BuildingRooms.GROUP", picture_names::GROUP);
    tables.answer("FixtureSprite.GROUP", picture_names::FIXTURE_SPRITE_GROUP);
    tables.answer("ParkFigure.CROWD_ATLAS", picture_names::CROWD_ATLAS);
    tables.answer("CarriedPoles.ATLAS_GROUP", picture_names::ATLAS_GROUP);
    tables.answer("CarriedPoles.EMPTY", picture_names::EMPTY);
    tables.answer("CarriedPoles.HOLDING", picture_names::HOLDING);
    tables.answer("ClosureMarker.FENCE_ACROSS", picture_names::FENCE_ACROSS);
    tables.answer("ParkFenceMarker.MOUNTED_SIGN", picture_names::MOUNTED_SIGN);
    tables.answer(
        "Prop.MONUMENT_FOOTING_RADIUS",
        picture_names::MONUMENT_FOOTING_RADIUS,
    );
    tables.answer("City.SEALED_DOOR_SCAR", picture_names::SEALED_DOOR_SCAR);
    tables.answer("PosterWalls.PRESS_TO_TEAR", picture_names::PRESS_TO_TEAR);
    tables.answer("PosterWalls.PRESS_REACH", picture_names::PRESS_REACH);
    tables.answer("ContactPoint.MARK", picture_names::MARK);
    tables.answer("TelemetryMap.CORRIDOR_MARK", picture_names::CORRIDOR_MARK);
    tables.answer("BackToRouteWatcher.SHUT_WAY", picture_names::SHUT_WAY);
    tables.answer("WalkThroughHutWatcher.HUT", picture_names::HUT);
    tables.answer("WayConfirmation.STEP", picture_names::STEP);
    tables.answer("GraffitiPlaces.MOST_SHIFT", picture_names::MOST_SHIFT);
    tables.answer("PosterArt.UNDER_OFFSET", poster_art::UNDER_OFFSET);
    tables.answer("PosterArt.OVER_OFFSET", poster_art::OVER_OFFSET);
    tables.answer("PosterState.INTACT", poster_art::INTACT);
    tables.answer("EntityHalo.HALO_MARGIN", picture_sizes::HALO_MARGIN);
    tables.answer("EventSceneryParts.LAYERS", layers());
    tables.answer(
        "EventCatalogue.BURNT_SHELL_ID",
        event_catalogue::BURNT_SHELL_ID,
    );
    tables.answer(
        "EventCatalogue.CAR_ACCIDENT_GAPS_ARE_LETHAL",
        event_catalogue::CAR_ACCIDENT_GAPS_ARE_LETHAL,
    );
    tables.answer(
        "EventCatalogue.CAR_ACCIDENT_INTENSITY",
        event_catalogue::CAR_ACCIDENT_INTENSITY,
    );
    tables.answer(
        "EventCatalogue.CAR_ACCIDENT_LETHAL_INNER_RADIUS",
        event_catalogue::CAR_ACCIDENT_LETHAL_INNER_RADIUS,
    );
    tables.answer(
        "EventCatalogue.CHARGER_WARNING",
        event_catalogue::CHARGER_WARNING,
    );
    tables.answer(
        "EventCatalogue.CHARGER_REACH",
        event_catalogue::CHARGER_REACH,
    );
    tables.answer(
        "EventCatalogue.CHECKPOINT_DETAIN_REACH",
        event_catalogue::CHECKPOINT_DETAIN_REACH,
    );
    tables.answer(
        "EventCatalogue.CHECKPOINT_DETAIN_SECONDS",
        event_catalogue::CHECKPOINT_DETAIN_SECONDS,
    );
    tables.answer(
        "EventCatalogue.FINALE_EXPLOSION_INTERVAL",
        event_catalogue::FINALE_EXPLOSION_INTERVAL,
    );
    tables.answer(
        "EventCatalogue.FINALE_EXPLOSION_HEARD_WITHIN",
        event_catalogue::FINALE_EXPLOSION_HEARD_WITHIN,
    );
    tables.answer(
        "EventCatalogue.FINALE_EXPLOSION_SECONDS",
        event_catalogue::FINALE_EXPLOSION_SECONDS,
    );
    tables.answer(
        "EventCatalogue.FINALE_EXPLOSION_SET_OFF_WITHIN",
        event_catalogue::FINALE_EXPLOSION_SET_OFF_WITHIN,
    );
    tables.answer(
        "EventCatalogue.FINALE_EXPLOSION_FELT_WITHIN",
        event_catalogue::FINALE_EXPLOSION_FELT_WITHIN,
    );
    tables.answer(
        "EventCatalogue.FINALE_STEAM_BLOWS_FOR",
        event_catalogue::FINALE_STEAM_BLOWS_FOR,
    );
    tables.answer(
        "EventCatalogue.OFFICER_STOP_EXCITEMENT",
        event_catalogue::OFFICER_STOP_EXCITEMENT,
    );
    tables.answer("EventCatalogue.PERSON_BODY", event_catalogue::PERSON_BODY);
    tables.answer(
        "EventCatalogue.STEAM_VENT_BODY",
        event_catalogue::STEAM_VENT_BODY,
    );
    tables.answer(
        "EventCatalogue.MASKED_MAN_REACH",
        event_catalogue::MASKED_MAN_REACH,
    );
    tables.answer(
        "EventCatalogue.MASKED_PURSUER_CATCH",
        event_catalogue::MASKED_PURSUER_CATCH,
    );
    tables.answer(
        "EventCatalogue.MASKED_PURSUER_BADGE_ALONE",
        event_catalogue::MASKED_PURSUER_BADGE_ALONE,
    );
    tables.answer(
        "EventCatalogue.MASKED_PURSUER_STARTS_WITHIN",
        event_catalogue::MASKED_PURSUER_STARTS_WITHIN,
    );
    tables.answer("EventCatalogue.MAST_BODY", event_catalogue::MAST_BODY);
    tables.answer(
        "EventCatalogue.LOOSE_LEAD_REACH",
        event_catalogue::LOOSE_LEAD_REACH,
    );
    tables.answer(
        "EventCatalogue.SCHOOLCHILDREN_TRAIL",
        event_catalogue::SCHOOLCHILDREN_TRAIL,
    );
    tables.answer("EventCatalogue.CHASE_TRAIL", event_catalogue::CHASE_TRAIL);
    tables.answer(
        "EventCatalogue.TASK_GUARD_CHASES_FOR_GROUND",
        event_catalogue::TASK_GUARD_CHASES_FOR_GROUND,
    );
    tables.answer(
        "EventCatalogue.NEIGHBOR_WALK_SPEED",
        event_catalogue::NEIGHBOR_WALK_SPEED,
    );
    tables.answer(
        "EventCatalogue.SQUIRRELS_NOTICE_SECONDS",
        event_catalogue::SQUIRRELS_NOTICE_SECONDS,
    );
    tables.answer(
        "EventCatalogue.MOUSE_HOLDS_FOR_GROUND",
        event_catalogue::MOUSE_HOLDS_FOR_GROUND,
    );
    tables.answer(
        "EventCatalogue.NEIGHBOR_RUN_SPEED",
        event_catalogue::NEIGHBOR_RUN_SPEED,
    );
    tables.answer(
        "EventCatalogue.VAN_BODY_RADIUS",
        event_catalogue::VAN_BODY_RADIUS,
    );
    tables.answer(
        "EventCatalogue.VAN_BODY_HALF_LENGTH",
        event_catalogue::VAN_BODY_HALF_LENGTH,
    );
    tables.answer("EventCatalogue.VAN_PEAK", event_catalogue::VAN_PEAK);
    tables.answer(
        "EventCatalogue.VAN_TELEGRAPH",
        event_catalogue::VAN_TELEGRAPH,
    );
    tables.answer(
        "EventCatalogue.CHECKPOINT_BOOM_RADIUS",
        event_catalogue::CHECKPOINT_BOOM_RADIUS,
    );
    tables.answer("EventDef.HEAT_HUNTS_LEVEL", event_def::HEAT_HUNTS_LEVEL);
    tables.answer("EventDef.HEAT_HUNTS_WITHIN", event_def::HEAT_HUNTS_WITHIN);
    tables.answer(
        "EventDef.HEAT_INVESTIGATES_LEVEL",
        event_def::HEAT_INVESTIGATES_LEVEL,
    );
    tables.answer(
        "EventDef.HEAT_INVESTIGATE_WITHIN",
        event_def::HEAT_INVESTIGATE_WITHIN,
    );
    tables.answer(
        "EventDef.HEAT_PRESSES_INTENSITY",
        event_def::HEAT_PRESSES_INTENSITY,
    );
    tables.answer(
        "EventDef.HEAT_PRESSES_POPULATION",
        event_def::HEAT_PRESSES_POPULATION,
    );
    tables.answer("SidewalkStance.HER_WIDTH", sidewalk_stance::HER_WIDTH);
    tables.answer("SidewalkStance.BEHIND_PX", sidewalk_stance::BEHIND_PX);
    tables.answer(
        "SidewalkStance.CLEAR_OF_THE_CURB_PX",
        sidewalk_stance::CLEAR_OF_THE_CURB_PX,
    );
    tables.answer(
        "SidewalkStance.CLEAR_OF_THE_ROOF_PX",
        sidewalk_stance::CLEAR_OF_THE_ROOF_PX,
    );
    tables.answer(
        "EventFootprints.GUARD_POST_BESIDE",
        event_boxes::GUARD_POST_BESIDE,
    );
    tables.answer(
        "EventFootprints.GUARD_POST_BEHIND",
        event_boxes::GUARD_POST_BEHIND,
    );
    tables.answer(
        "EventFootprints.GUARD_POST_BEFORE",
        event_boxes::GUARD_POST_BEFORE,
    );
    tables.answer(
        "PlacementDensity.EVENTS_PER_HUNDRED",
        placement_density::EVENTS_PER_HUNDRED,
    );
    tables.answer(
        "PlacementDensity.MOMENTS_PER_ACT",
        placement_density::MOMENTS_PER_ACT,
    );
    tables.answer(
        "InteriorScene.FINALE_DISTANT_FLASH_MAX_SECONDS",
        distant_flash::FINALE_DISTANT_FLASH_MAX_SECONDS,
    );
    tables.answer(
        "InteriorScene.FINALE_DISTANT_FLASH_MIN_SECONDS",
        distant_flash::FINALE_DISTANT_FLASH_MIN_SECONDS,
    );
    tables.answer(
        "InteriorScene.FINALE_DISTANT_FLASH_SHAPE_B",
        distant_flash::FINALE_DISTANT_FLASH_SHAPE_B,
    );
}

/// The figures drawn in parts, each part as the old list holds it.
fn layers() -> Vec<(&'static str, Vec<[Said; 6]>)> {
    event_scenery_parts::LAYERS
        .iter()
        .map(|&(figure, parts)| {
            let said = parts
                .iter()
                .map(|&(name, x, y, width, height, moves)| {
                    [
                        name.say(),
                        x.to_string(),
                        y.to_string(),
                        width.to_string(),
                        height.to_string(),
                        moves.say(),
                    ]
                    .map(Said)
                })
                .collect();
            (figure, said)
        })
        .collect()
}
