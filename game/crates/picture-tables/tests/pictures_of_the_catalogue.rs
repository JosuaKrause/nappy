//! **What the pictures of the catalogue owe the player**, asked of the names in `rows` and the tables of this part
//! together, with the sizes the bake writes: no two rows look the same, each has a silhouette, what is named is on a
//! sheet, a thing that goes has its second step, and a protest points. The old rules of
//! `tests/test_events_catalogue.gd`, `tests/test_event_views.gd`, `tests/test_event_strides.gd`,
//! `tests/test_atlas_events.gd`, `tests/test_protest.gd` and `tests/test_placement_pictures.gd` that hold of a table.

use base::{CitySizes, Json, OrderedMap, StreetLattice, Vec2};
use picture_tables::{modelled, scenery_layers, thought_picture_of};
use rows::event_def::Look;
use rows::event_pictures as pictures;
use rows::{EventCatalogue, EventDef, PictureSizes, barrier_kit};
use std::rc::Rc;

fn baked() -> PictureSizes {
    let file = format!(
        "{}/../rows/data/picture_sizes.json",
        env!("CARGO_MANIFEST_DIR")
    );
    let text = std::fs::read_to_string(file).expect("the baked sizes");
    PictureSizes::read(&Json::parse(&text).expect("JSON")).expect("a whole table")
}

fn catalogue() -> EventCatalogue {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice)
}

fn every_row() -> Vec<Rc<EventDef>> {
    catalogue().all().to_vec()
}

#[test]
fn no_two_rows_look_the_same_and_each_has_a_silhouette_of_its_own() {
    let mut look_of: OrderedMap<Look, String> = OrderedMap::new();
    let mut badge_of: OrderedMap<String, String> = OrderedMap::new();
    for row in every_row() {
        let look = row.look().picture();
        let id = row.id().to_string();
        if look == Look::None {
            // Something else draws the ground it stands on, or a mast's own picture carries it.
            assert!(
                ["playground", "curfew_announce"].contains(&row.id()),
                "{id}"
            );
            continue;
        }
        assert!(
            look_of.get(&look).is_none(),
            "{id} looks as another row does"
        );
        look_of.insert(look, id.clone());
        let silhouette = pictures::silhouette_of(look, barrier_kit::Force::Police);
        let Some(badge) = silhouette.first() else {
            panic!("{id} has no silhouette for a badge");
        };
        assert!(
            badge_of.get(badge).is_none(),
            "{id} has another row's badge"
        );
        badge_of.insert(badge.clone(), id.clone());
        let parts = if pictures::rolls_on_its_wheels(look) {
            2
        } else {
            1
        };
        assert_eq!(
            silhouette.len(),
            parts,
            "{id}: its wheels over it where it rolls"
        );
    }
    assert!(look_of.iter().count() >= 25);
}

#[test]
fn every_picture_the_tables_name_is_on_a_sheet() {
    let sizes = baked();
    let mut asked = 0;
    let mut on_a_sheet = |name: &str, of: &str| {
        assert!(sizes.picture(name).is_some(), "{of} names {name}");
        asked += 1;
    };
    for row in every_row() {
        let look = row.look().picture();
        let flat = pictures::family_sources(look);
        for name in &flat {
            on_a_sheet(name, row.id());
        }
        // Somebody draws it: hand-drawn pictures, a model, or a look with pictures of its own. The explosion goes off
        // out of her sight and is drawn only in its badge.
        let drawn_otherwise = [
            Look::None,
            Look::Explosion,
            Look::LeafBlower,
            Look::Steam,
            Look::Rat,
        ];
        assert!(
            !flat.is_empty() || !modelled(look).is_empty() || drawn_otherwise.contains(&look),
            "{} draws nothing",
            row.id()
        );
        for force in [barrier_kit::Force::Police, barrier_kit::Force::Army] {
            for name in thought_picture_of(&sizes, look, force).names() {
                on_a_sheet(name, row.id());
            }
        }
    }
    for &(stem, _) in rows::event_scenery_parts::LAYERS {
        let layers = scenery_layers(&sizes, &format!("events/{stem}"));
        assert!(!layers.is_empty(), "{stem}");
        for layer in layers {
            on_a_sheet(&layer.picture, stem);
            if let Some(second) = &layer.picture_b {
                on_a_sheet(second, stem);
            }
        }
    }
    assert!(asked > 300);
}

type Views = &'static [(&'static str, &'static str)];

/// Every family seen from five sides, with the second frame of its stride where it goes by steps.
const FAMILIES: &[(&str, Views, Option<Views>)] = &[
    (
        "neighbor",
        pictures::NEIGHBOR_BY_VIEW,
        Some(pictures::NEIGHBOR_BY_VIEW_B),
    ),
    (
        "busker",
        pictures::BUSKER_BY_VIEW,
        Some(pictures::BUSKER_BY_VIEW_B),
    ),
    (
        "protester",
        pictures::PROTESTER_BY_VIEW,
        Some(pictures::PROTESTER_BY_VIEW_B),
    ),
    (
        "chatting mother",
        pictures::CHATTING_MOTHER_WALKING_BY_VIEW,
        Some(pictures::CHATTING_MOTHER_WALKING_BY_VIEW_B),
    ),
    (
        "mouse",
        pictures::MOUSE_BY_VIEW,
        Some(pictures::MOUSE_BY_VIEW_B),
    ),
    (
        "cat",
        pictures::CAT_RUNNING_BY_VIEW,
        Some(pictures::CAT_RUNNING_BY_VIEW_B),
    ),
    (
        "cyclist",
        pictures::CYCLIST_BY_VIEW,
        Some(pictures::CYCLIST_BY_VIEW_B),
    ),
    (
        "pelican",
        pictures::PELICAN_BY_VIEW,
        Some(pictures::PELICAN_BY_VIEW_B),
    ),
    (
        "squirrel",
        pictures::SQUIRREL_RUNNING_BY_VIEW,
        Some(pictures::SQUIRREL_RUNNING_BY_VIEW_B),
    ),
    (
        "schoolchild a",
        pictures::SCHOOLCHILD_A_BY_VIEW,
        Some(pictures::SCHOOLCHILD_A_BY_VIEW_B),
    ),
    (
        "schoolchild b",
        pictures::SCHOOLCHILD_B_BY_VIEW,
        Some(pictures::SCHOOLCHILD_B_BY_VIEW_B),
    ),
    (
        "held passer-by",
        pictures::HELD_PASSER_BY_BODY_BY_VIEW,
        Some(pictures::HELD_PASSER_BY_BODY_BY_VIEW_B),
    ),
    (
        "held passer-by's trim",
        pictures::HELD_PASSER_BY_TRIM_BY_VIEW,
        Some(pictures::HELD_PASSER_BY_TRIM_BY_VIEW_B),
    ),
    (
        "talking mother",
        pictures::CHATTING_MOTHER_TALKING_BY_VIEW,
        None,
    ),
    ("crouched cat", pictures::CAT_CROUCHED_BY_VIEW, None),
    ("poster crew", pictures::POSTER_CREW_BY_VIEW, None),
    (
        "square poster crew",
        pictures::POSTER_CREW_SQUARE_BY_VIEW,
        None,
    ),
    ("pigeon", pictures::PIGEON_BY_VIEW, None),
    ("pigeon down", pictures::PIGEON_DOWN_BY_VIEW, None),
    ("sitting squirrel", pictures::SQUIRREL_SITTING_BY_VIEW, None),
    ("unmarked van", pictures::UNMARKED_VAN_BY_VIEW, None),
    (
        "unmarked van's wheels",
        pictures::UNMARKED_VAN_WHEELS_BY_VIEW,
        None,
    ),
    ("army truck", pictures::ARMY_TRUCK_BY_VIEW, None),
    (
        "army truck's wheels",
        pictures::ARMY_TRUCK_WHEELS_BY_VIEW,
        None,
    ),
];

fn of_view(views: Views, view: &str) -> &'static str {
    let found = views.iter().find(|(named, _)| *named == view);
    found.unwrap_or_else(|| panic!("no {view}")).1
}

const VIEWS: [&str; 5] = ["front", "back", "side", "front_diagonal", "back_diagonal"];

#[test]
fn every_family_is_drawn_from_five_sides_and_each_step_has_its_second_picture() {
    for &(family, views, stride) in FAMILIES {
        let seen: Vec<&str> = VIEWS.iter().map(|view| of_view(views, view)).collect();
        for (at, picture) in seen.iter().enumerate() {
            assert!(!seen[..at].contains(picture), "{family}: {picture} twice");
        }
        if let Some(stride) = stride {
            for view in VIEWS {
                assert_ne!(
                    of_view(views, view),
                    of_view(stride, view),
                    "{family} {view}"
                );
            }
        }
    }
    // A crew is seen to paste from behind, which is how one stands that faces its wall.
    for view in VIEWS {
        let first = of_view(pictures::POSTER_CREW_BY_VIEW, view);
        let second = of_view(pictures::POSTER_CREW_BY_VIEW_B, view);
        assert_eq!(first != second, view == "back", "{view}");
    }
}

#[test]
fn a_state_the_player_reads_at_a_glance_has_pictures_of_its_own() {
    for (one, other) in [
        (
            pictures::CAT_CROUCHED_BY_VIEW,
            pictures::CAT_RUNNING_BY_VIEW,
        ),
        (
            pictures::CHATTING_MOTHER_WALKING_BY_VIEW,
            pictures::CHATTING_MOTHER_TALKING_BY_VIEW,
        ),
        (pictures::PIGEON_BY_VIEW, pictures::PIGEON_DOWN_BY_VIEW),
    ] {
        for view in VIEWS {
            assert_ne!(of_view(one, view), of_view(other, view), "{view}");
        }
    }
}

#[test]
fn every_vehicle_that_rolls_has_wheels_on_the_canvas_of_its_body() {
    let sizes = baked();
    let mut rolling = 0;
    for row in every_row() {
        let look = row.look().picture();
        if !pictures::rolls_on_its_wheels(look) {
            continue;
        }
        let silhouette = pictures::silhouette_of(look, barrier_kit::Force::Police);
        let [body, wheels] = silhouette.as_slice() else {
            panic!("{}: {silhouette:?}", row.id());
        };
        assert_eq!(
            pictures::native_size(&sizes, body),
            pictures::native_size(&sizes, wheels),
            "{}",
            row.id()
        );
        rolling += 1;
    }
    assert!(rolling >= 3);
}

#[test]
fn a_protester_points_at_the_objective_in_one_of_eight_poses() {
    let from = Vec2::new(100.0, 100.0);
    let toward = |x: f64, y: f64| pictures::protester_texture(from, from + Vec2::new(x, y));
    // North is up the screen, and the poses go round clockwise.
    for (way, pose) in [
        ((0.0, -10.0), pictures::PROTESTER_POINT_N),
        ((10.0, -10.0), pictures::PROTESTER_POINT_NE),
        ((10.0, 0.0), pictures::PROTESTER_POINT_E),
        ((10.0, 10.0), pictures::PROTESTER_POINT_SE),
        ((0.0, 10.0), pictures::PROTESTER_POINT_S),
        ((-10.0, 10.0), pictures::PROTESTER_POINT_SW),
        ((-10.0, 0.0), pictures::PROTESTER_POINT_W),
        ((-10.0, -10.0), pictures::PROTESTER_POINT_NW),
    ] {
        assert_eq!(toward(way.0, way.1), pose);
    }
    // A bearing off the middle of its sector still rounds to it.
    assert_eq!(toward(10.0, -3.0), pictures::PROTESTER_POINT_E);
    assert_eq!(toward(10.0, 3.0), pictures::PROTESTER_POINT_E);
    // With nothing to point at, and pointed at where she stands, he stands plain.
    assert_eq!(
        pictures::protester_texture(from, Vec2::INF),
        pictures::PROTESTER
    );
    assert_eq!(toward(0.0, 0.0), pictures::PROTESTER);
}

/// A row that stands where it is put has people a placement judges, or draws nobody, or draws somebody the day does not
/// judge: a new look fails here until a placement's boxes know which.
#[test]
fn every_standing_rows_look_is_known_to_have_somebody_or_nobody() {
    let judged = [
        Look::Busker,
        Look::LeafBlower,
        Look::PosterCrew,
        Look::PosterCrewSquare,
        Look::FoodCart,
        Look::Robber,
        Look::ChargingDog,
        Look::Protest,
        Look::Firefight,
        Look::Roadblock,
        Look::ClosingRoadblock,
    ];
    // Things, fire, smoke, holes and animals.
    let nobody = [
        Look::BurntShell,
        Look::LoudspeakerMast,
        Look::CheckpointGate,
        Look::Barricade,
        Look::FallenTree,
        Look::BurstMain,
        Look::CollapsedFrontage,
        Look::WorksFence,
        Look::Explosion,
        Look::LaneCrater,
        Look::ImpactCrater,
        Look::Steam,
        Look::Squirrels,
        Look::Birds,
        Look::BurningBuilding,
    ];
    // The guard at a checkpoint's hut and a region door's, and whoever is giving chase.
    let not_judged = [
        Look::CheckpointHut,
        Look::DoorGuard,
        Look::RobberGivingChase,
        Look::VanGuardGivingChase,
        Look::PolicemanGivingChase,
        Look::GuardsmanGivingChase,
    ];
    for row in every_row() {
        let look = row.look().picture();
        let elsewhere = row.moves()
            || look == Look::None
            || look == Look::CarAccident
            || !row.body().vehicles().is_empty()
            || !row.body().fills_as().is_empty();
        if elsewhere {
            continue;
        }
        let known = judged.contains(&look) || nobody.contains(&look) || not_judged.contains(&look);
        assert!(known, "{}", row.id());
        if nobody.contains(&look) {
            assert!(modelled(look).is_empty(), "{}", row.id());
        }
    }
}
