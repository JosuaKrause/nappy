//! Carried over from `tests/test_vehicle_kit.gd`: the table against the pictures it names, the membership of the
//! pages and the numbers the renders wrote beside them. A ground point, a margin and a corner are held twice, so
//! that neither a number nor a picture moves alone. With it the one rule of `tests/test_vehicle_footprint.gd` that
//! reads pictures: the crowd's car is drawn as large as its ground. Which doors show is `ports`'.

use super::*;
use crate::city_kit::drawn_art;
use crate::{BodySpec, test_art};
use base::{Json, Rect, VehicleFootprint, rolling_wheels, vehicle_footprint};
use std::collections::BTreeSet;

/// The view a heading is seen in, as `canvas_margins()` is keyed.
fn view(way: &str) -> &'static str {
    match way {
        "east" | "west" => "side",
        "south" => "front",
        "north" => "back",
        "south-east" | "south-west" => "front_diagonal",
        _ => "back_diagonal",
    }
}

/// Every picture a vehicle names, its wheels at each step of their roll with them.
fn named_by(vehicle: &VehicleKit) -> Vec<String> {
    let mut names = Vec::new();
    for way in vehicle.headings() {
        names.push(vehicle.body(way));
        names.push(vehicle.shadow(way));
        for step in 0..rolling_wheels::PICTURES {
            let wheels = vehicle.wheels(way, step as f64 * rolling_wheels::STEP);
            if !wheels.is_empty() {
                names.push(wheels);
            }
        }
        for overlay in vehicle.doors(way).iter().chain(vehicle.people(way)) {
            names.push(overlay.picture().to_owned());
        }
        for lamp in vehicle.lamps() {
            if vehicle.shows_lamp(way, lamp) {
                names.push(vehicle.lamp(way, lamp));
            }
        }
    }
    names
}

/// The pictures of the page `page`, by the names a row would use.
fn members_of(page: &str) -> BTreeSet<String> {
    test_art::json("assets/atlases/membership.json")
        .get("groups")
        .and_then(|groups| groups.get(page))
        .and_then(|group| group.get("members"))
        .and_then(Json::as_list)
        .expect("the page's members")
        .iter()
        .filter_map(Json::as_str)
        .filter_map(|member| {
            member
                .strip_prefix("art/")
                .and_then(|path| path.rsplit_once('.'))
                .map(|(name, _)| name.to_owned())
        })
        .collect()
}

#[test]
fn every_row_has_a_name_of_its_own() {
    let all = VehicleKit::all();
    let names: BTreeSet<&str> = all.iter().map(VehicleKit::name).collect();
    assert!(!all.is_empty());
    assert_eq!(names.len(), all.len());
}

#[test]
fn every_picture_is_there_and_on_the_vehicles_page() {
    for vehicle in VehicleKit::all() {
        let members = members_of(vehicle.page());
        for name in named_by(vehicle) {
            assert!(test_art::exists(&name), "{name}");
            assert!(
                members.contains(&name),
                "{name} is not on {}",
                vehicle.page()
            );
        }
    }
}

/// A picture on a vehicle's page that no row names would be loaded with the page and never drawn.
#[test]
fn the_pages_hold_nothing_but_what_rows_name() {
    let all = VehicleKit::all();
    let named: BTreeSet<String> = all.iter().flat_map(named_by).collect();
    let pages: BTreeSet<&str> = all.iter().map(VehicleKit::page).collect();
    for page in pages {
        let members = members_of(page);
        assert!(!members.is_empty());
        for name in members {
            assert!(
                named.contains(&name),
                "{name} is on {page} and no row names it"
            );
        }
    }
}

#[test]
fn the_canvases_margins_and_corners_are_the_renders() {
    for vehicle in VehicleKit::all() {
        let written = test_art::json(&format!(
            "art/illustrated/event-vehicles/{}_places.json",
            vehicle.name()
        ));
        let canvases = written.get("canvas").expect("the canvases");
        assert_eq!(
            canvases.as_record().map(|record| record.len()),
            Some(vehicle.headings().len()),
            "{}",
            vehicle.name()
        );
        let empty_rows = written.get("empty rows").expect("the empty rows");
        let corners = written.get("overlays").expect("the corners");
        let mut overlays = 0;
        for way in vehicle.headings() {
            let size = test_art::size(&vehicle.body(way));
            assert_eq!(test_art::pair(canvases.get(way)), Some(size), "{way}");
            assert_eq!(
                vehicle.canvas_margins().get(&view(way)).copied(),
                empty_rows.get(way).and_then(Json::as_f64),
                "{} {way}",
                vehicle.name()
            );
            let body = format!("{}_", vehicle.body(way));
            for overlay in vehicle.doors(way).iter().chain(vehicle.people(way)) {
                overlays += 1;
                let name = overlay
                    .picture()
                    .strip_prefix(&body)
                    .expect("named by its body");
                let what = format!("{way}_{name}");
                assert_eq!(
                    test_art::pair(corners.get(&what)),
                    Some(overlay.at()),
                    "{} {what}",
                    vehicle.name()
                );
            }
        }
        assert_eq!(
            corners.as_record().map(|record| record.len()),
            Some(overlays),
            "{}",
            vehicle.name()
        );
    }
}

#[test]
fn the_shadow_is_laid_by_the_renders_point() {
    let written = test_art::json("art/illustrated/long-shadows/shadows.json");
    for vehicle in VehicleKit::all() {
        let kind = written.get(vehicle.name()).expect("the vehicle's shadows");
        assert_eq!(
            test_art::pair(kind.get("anchor")),
            Some(vehicle.ground_point_on_the_shadow()),
            "{}",
            vehicle.name()
        );
        for way in vehicle.headings() {
            assert_eq!(
                test_art::pair(kind.get("canvas")),
                Some(test_art::size(&vehicle.shadow(way))),
                "{} {way}",
                vehicle.name()
            );
        }
    }
}

#[test]
fn a_vehicle_that_stands_has_no_wheels_apart() {
    for vehicle in VehicleKit::all().iter().filter(|vehicle| !vehicle.drives()) {
        for way in vehicle.headings() {
            assert!(vehicle.wheels(way, 0.0).is_empty(), "{}", vehicle.name());
        }
    }
}

#[test]
fn a_driving_one_heads_every_way_and_rolls_but_where_it_is_seen_from_an_end() {
    for vehicle in VehicleKit::all().iter().filter(|vehicle| vehicle.drives()) {
        assert_eq!(vehicle.headings(), EIGHT_WAYS);
        for (sector, way) in vehicle.headings().into_iter().enumerate() {
            let shown: BTreeSet<String> = (0..3)
                .map(|step| vehicle.wheels(way, step as f64 * 8.0))
                .collect();
            let from_an_end = sector == 2 || sector == 6;
            assert_eq!(shown.len(), if from_an_end { 1 } else { 3 }, "{way}");
            for wheels in shown {
                assert_eq!(test_art::size(&wheels), test_art::size(&vehicle.body(way)));
            }
        }
    }
}

#[test]
fn an_ask_hands_out_the_tables_own_row() {
    let row = VehicleKit::of("fire_truck").expect("the table has the fire truck");
    let drawn = VehicleKit::driving_as(crate::event_def::Look::FireEngine).expect("it drives");
    assert!(std::ptr::eq(row, drawn));
    assert!(VehicleKit::all().iter().any(|kit| std::ptr::eq(kit, row)));
}

#[test]
fn a_vehicle_that_stands_is_pictured_the_way_it_is_parked_and_a_wreck_by_an_end_it_has() {
    let van = VehicleKit::of("delivery_van").expect("a van");
    let along = BodySpec::vehicle(&["delivery_van"]);
    for (sector, way) in [(0, "east"), (2, "south"), (4, "west"), (6, "north")] {
        assert_eq!(van.standing_way(&along, sector), way);
    }
    // A wreck lies up and down the screen on every street: its back where it has that picture, else its front.
    let across = BodySpec::vehicle(&["delivery_van"]).across_its_street();
    let ends: Vec<&str> = VehicleKit::all()
        .iter()
        .filter(|kit| !kit.drives() && kit.name().starts_with("burnt"))
        .map(|kit| {
            let way = kit.standing_way(&across, 0);
            let has_north = kit.headings().contains(&"north");
            assert_eq!(way == "north", has_north, "{}", kit.name());
            way
        })
        .collect();
    assert!(!ends.is_empty());
    assert_eq!(van.standing_way(&across, 2), "north");
}

#[test]
fn a_vehicle_backed_into_a_house_has_its_nose_at_the_curb_of_that_ground() {
    let van = VehicleKit::of("moving_van").expect("a van");
    let half = base::VehicleFootprint::of("moving_van").half_length(false);
    let house = Rect::new(-20.0, -30.0, 100.0, 60.0);
    // Heading west, its nose is at the ground's west edge; heading east, at its east edge.
    assert_eq!(van.middle_of_a_backed_in_one(house, "west"), -20.0 + half);
    assert_eq!(van.middle_of_a_backed_in_one(house, "east"), 80.0 - half);
    assert_eq!(van.middle_of_a_backed_in_one(Rect::default(), "east"), 0.0);
}

/// The box a vehicle is in her view by is its body seen from the side: nearly as long as the side picture, and no
/// higher than it, the roof the picture shows over the body left out.
#[test]
fn the_box_in_her_view_lies_in_the_side_picture() {
    for vehicle in VehicleKit::all() {
        let side = if vehicle.headings().contains(&"east") {
            "east"
        } else {
            "west"
        };
        let size = test_art::size(&vehicle.body(side));
        let seen = VehicleFootprint::seen_from_the_side(vehicle.name());
        assert!(
            seen.x() <= size.x()
                && seen.x() >= size.x() * 0.8
                && seen.y() < size.y()
                && seen.y() >= size.y() * 0.35,
            "{} is in her view by {seen:?} and drawn {size:?} from the side",
            vehicle.name()
        );
    }
}

/// The table's length and width are the model's, so the render of it is as long seen from the side and as wide seen
/// from the front, give or take the line round it and the pixels its edge falls on.
#[test]
fn the_crowds_car_is_drawn_as_large_as_its_ground() {
    let car = VehicleFootprint::of(vehicle_footprint::CROWD_CAR);
    for (view, stands) in [
        ("side", car.half_length(false)),
        ("front", car.half_width(true)),
        ("back", car.half_width(true)),
    ] {
        let named = format!("illustrated/crowd-car/car_{view}_body");
        let used = drawn_art::picture(&named).drawn_rect().expect("a car");
        assert!(
            (used.size.x() - 2.0 * stands).abs() <= 3.0,
            "the car seen from the {view} is drawn {} px wide and its ground is {:.1}",
            used.size.x(),
            2.0 * stands
        );
    }
}
