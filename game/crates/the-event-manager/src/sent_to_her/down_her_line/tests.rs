//! The places a warned thing comes from, on open ground and with places the fake search refuses.

use super::*;
use crate::sent_to_her::testing::{Street, at};

const RIDER: &str = "cyclist";

#[test]
fn a_route_down_her_line_goes_past_her_as_far_as_it_comes_to_her() {
    let street = Street::new();
    let her = at(Cell::new(30, 2));
    let place = at(Cell::new(40, 2));
    let route = route_down_her_line(&street.ground, place, her, Vec2::RIGHT);
    assert_eq!(route, [place, at(Cell::new(20, 2))]);
}

#[test]
fn a_route_down_her_line_ends_inside_the_map() {
    let street = Street::new();
    let her = at(Cell::new(3, 2));
    let place = at(Cell::new(40, 2));
    let [_, end] = route_down_her_line(&street.ground, place, her, Vec2::RIGHT);
    assert!(end.x() >= 0.0 && end.x() < her.x(), "{end:?}");
}

#[test]
fn a_place_kept_for_her_moves_out_along_its_line_alone() {
    let mut street = Street::new();
    let row = street.row(RIDER);
    let warned_at = street.her.place;
    let chosen = at(Cell::new(20, 2));
    let aside = warned_at + Vec2::new(64.0, 32.0);
    let around = street.around();
    let from = |her| further_along_the_line(&row, chosen, warned_at, her, Vec2::RIGHT, &around);
    let (stood, walked) = (from(warned_at).expect("open"), from(aside).expect("open"));
    assert_eq!((stood.y(), walked.y()), (chosen.y(), chosen.y()));
    assert_eq!(walked.x() - stood.x(), 0.0, "her picture has not moved");
}

#[test]
fn a_place_shut_off_from_her_is_none() {
    let mut street = Street::new();
    let row = street.row(RIDER);
    street.ways.shut.push(Cell::new(10, 2));
    let her = street.her.place;
    let chosen = at(Cell::new(20, 2));
    let around = street.around();
    assert_eq!(
        further_along_the_line(&row, chosen, her, her, Vec2::RIGHT, &around),
        None
    );
}

#[test]
fn a_place_in_its_lane_is_ahead_against_the_way_it_drives() {
    let mut street = Street::new();
    let row = street.row("police_patrol").as_sent_ahead();
    street.her.place = at(Cell::new(40, 2));
    street.view.picture = Rect::at(
        street.her.place - Vec2::new(300.0, 200.0),
        Vec2::new(600.0, 400.0),
    );
    let her = street.her.place;
    let around = street.around();
    let lane = Lane {
        at: at(Cell::new(0, 3)),
        going: Vec2::LEFT,
        low: 16.0,
        high: 80.0 * 32.0 - 16.0,
    };
    let place = in_its_lane(&row, her, &lane, &around).expect("the lane is open");
    assert_eq!(place.y(), lane.at.y());
    assert!(place.x() > around.view.picture().end().x(), "{place:?}");
}
