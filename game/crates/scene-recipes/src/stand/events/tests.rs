//! The way an event takes, held to what the scene shows.

use super::*;
use crate::city::tests::{built, recipe_of, with};
use crate::stand::tests::with_day;
use base::TileType;
use facts::Segment;
use facts::map::held_streets::HeldFor;

#[test]
fn a_way_that_leaves_the_scene_is_refused() {
    let hall = with(&recipe_of("power-station-hall.json"), "setup.day", "1");
    let city = built(&hall).expect("the station's hall");
    let at = *city.anchors().get(&"start".to_owned()).expect("a start");
    let far = Vec2::new(16.0, 16.0);
    let row = crate::tests::catalogue()
        .by_id("homeless_yeller")
        .expect("a row");
    let entry = Json::parse(r#"{"name": "walker"}"#).expect("JSON");
    let goes = |to: Vec2| {
        with_day(&hall, &city, (&[], &[]), |day, _, with| {
            let asked = Asked {
                setup: object(&hall, "setup"),
                city: &city,
                with,
                day,
            };
            let mut errors = Vec::new();
            its_way(
                &asked,
                &entry,
                &EventPlan::new(&row, at, &[at, to]),
                &mut errors,
            );
            errors
        })
        .0
    };
    assert_eq!(goes(at), Vec::<String>::new());
    assert_eq!(goes(far), ["event walker route leaves the authored extent"]);
}

#[test]
fn a_mast_keeps_off_a_door_a_closed_street_and_a_held_one() {
    let plain = with(&recipe_of("task-11-two-masts.json"), "setup.posters", "[]");
    let city = built(&plain).expect("a city");
    let map = city.map().whole_city();
    let rows = crate::tests::catalogue();
    let row = rows.by_id("loudspeaker").expect("the mast's row");
    with_day(&plain, &city, (&[], &[]), |_, today, with| {
        let makes = StreetRules::new(Rc::new(PlacementPictures::new(Rc::new(with.sizes.clone()))));
        let stands = |today: &facts::Today, at: Vec2| {
            let now = CityNow { map: &map, today };
            a_mast(&row, now, at, &[], &makes, 11).is_some()
        };
        let now = CityNow { map: &map, today };
        let on_a_street = |at: Vec2| {
            let network = map.street_network();
            network
                .segment_containing(map.grid().tile_at(at))
                .map(Segment::key)
        };
        let size = map.size_in_tiles();
        let doors = map.possible_door_points();
        let by_a_door = base::CellRect::new(0, 0, size.x, size.y)
            .cells()
            .filter(|tile| matches!(now.tile_at(*tile), TileType::Sidewalk | TileType::Square))
            .filter(|tile| !now.is_held_at(*tile) && !map.is_on_home_block(*tile))
            .map(|tile| now.tile_to_world(tile))
            .find(|at| {
                a_mast_may_stand(&row, *at, now, &[Vec2::new(-1.0e7, -1.0e7)])
                    && !a_mast_may_stand(&row, *at, now, &doors)
            })
            .expect("a place only a door rules out");
        let site = base::CellRect::new(0, 0, size.x, size.y)
            .cells()
            .map(|tile| now.tile_to_world(tile))
            .filter(|at| on_a_street(*at).is_some())
            .find(|at| stands(today, *at))
            .expect("a site on a street");
        assert!(stands(today, site));
        assert!(!stands(today, by_a_door));
        let is_on_a_square = |at: &Vec2| now.tile_at(map.grid().tile_at(*at)) == TileType::Square;
        assert!(
            base::CellRect::new(0, 0, size.x, size.y)
                .cells()
                .map(|tile| now.tile_to_world(tile))
                .filter(is_on_a_square)
                .any(|at| stands(today, at)),
            "a mast may stand on a square"
        );
        let street = on_a_street(site).expect("the site is on a street");
        let mut held = today.clone();
        held.hold_segment(street, HeldFor::Seal);
        assert!(!stands(&held, site));
    });
}

/// The way a file names no facing for is south, and each word of the four is a way of its own.
#[test]
fn each_word_of_a_facing_is_its_way() {
    let ways = ["north", "east", "south", "west", "up"].map(heading);
    assert_eq!(
        ways,
        [Vec2::UP, Vec2::RIGHT, Vec2::DOWN, Vec2::LEFT, Vec2::DOWN]
    );
}

/// A file that names no seed for an event's way gets the old game's 1, not 0.
#[test]
fn an_event_without_a_seed_takes_the_old_games() {
    let seed = |text: &str| route_seed(&Json::parse(text).expect("JSON"));
    assert_eq!(
        (
            seed("{}"),
            seed(r#"{"route_seed": 0}"#),
            seed(r#"{"route_seed": 9}"#)
        ),
        (1, 0, 9)
    );
}
