//! The places a warned thing comes from, on open ground and with places the fake search refuses.

use super::*;
use crate::sent_to_her::testing::{Starts, Street, at, crossroads};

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
    let from = |her| {
        further_along_the_line(
            &row,
            chosen,
            warned_at,
            her,
            Vec2::RIGHT,
            around.view,
            &around,
        )
    };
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
        further_along_the_line(&row, chosen, her, her, Vec2::RIGHT, around.view, &around),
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
    let place = lane
        .place_for(&row, her, &around)
        .expect("the lane is open");
    assert_eq!(place.y(), lane.at.y());
    assert!(place.x() > around.view.picture().end().x(), "{place:?}");
}

// On the crossroads, in the middle of a block, with places that a test says are refused.

/// Where the rider and the charging dog would come from with her walking right, `None` for one with no place. How far each
/// is ahead of her and on which line is all that is looked at.
fn both_come_from(starts: &Starts<'_>) -> [Option<Vec2>; 2] {
    both_come_past(&[], starts)
}

/// The same with both lanes of her sidewalk shut so far ahead of her for each of `shut`.
fn both_come_past(shut: &[f64], starts: &Starts<'_>) -> [Option<Vec2>; 2] {
    let mut street = crossroads(false);
    for ahead in shut {
        for aside in [0.0, 36.0] {
            let place = street.her.place + Vec2::new(*ahead, aside);
            street.ways.shut.push((place / TILE).floor().to_cell());
        }
    }
    let (rider, dog) = (
        street.row(RIDER),
        street.row("charging_dog").as_warned_first(),
    );
    let her = street.her.place;
    let mut around = street.around();
    around.starts = starts;
    let rides = down_her_line(&rider, her, Vec2::RIGHT, &around);
    let is_his_ground = |place| stands_on_its_ground(&rider, place, &around);
    assert!(
        rides.is_none_or(is_his_ground),
        "not in the middle of a junction"
    );
    [
        rides.map(|place| place - her),
        down_her_heading(&dog, her, Vec2::RIGHT, &around).map(|place| place - her),
    ]
}

fn her_across() -> (Vec2, f64) {
    let street = crossroads(false);
    let middle = street.ground.map.lattice().across().middle_px(1);
    (street.her.place, middle)
}

#[test]
fn what_comes_down_her_line_is_made_on_it_and_out_of_her_sight() {
    let (her, _) = her_across();
    let open = both_come_from(&Starts::but_where(|_, _| false));
    let [Some(rider), Some(dog)] = open else {
        panic!("both have a place: {open:?}");
    };
    assert!(rider.x() > 0.0 && dog.x() > 0.0);
    let she_sees = |rule, at: Vec2| rule == StartRule::OutOfSight && at.x() < her.x() + 500.0;
    let farther = both_come_from(&Starts::but_where(she_sees));
    for place in farther {
        let place = place.expect("farther down the line");
        assert!(place.x() >= 500.0 && place.y() == 0.0, "{place:?}");
    }
}

#[test]
fn a_rider_comes_over_the_road_only_where_her_side_has_no_ground_at_all() {
    let (_, middle) = her_across();
    let of_her_side =
        |refuses: StartRule| move |rule: StartRule, at: Vec2| rule == refuses && at.y() < middle;
    // Something shut stands on her side: nobody comes past it down the other.
    let shut = both_come_from(&Starts::but_where(of_her_side(StartRule::OpenToIt)));
    assert_eq!(shut[0], None);
    let none = both_come_from(&Starts::but_where(of_her_side(StartRule::OutOfSight)));
    assert!(none[0].is_some_and(|place| place.y() > 100.0), "{none:?}");
}

#[test]
fn nothing_comes_from_where_it_has_no_way_to_her() {
    let mut starts = Starts::but_where(|_, _| false);
    starts.has_a_way = false;
    assert_eq!(both_come_from(&starts), [None, None]);
}

/// Wherever she runs while the badge is up, there is a place for the thing after it.
#[test]
fn no_badge_goes_up_where_the_line_ends_before_she_could_be() {
    let (her, _) = her_across();
    let she_runs = tuning::RUN_SPEED * crossroads(false).row(RIDER).warned_for();
    let just_short = tuning::VIEW_HALF_EXTENT.x() + she_runs * 0.95;
    for (from, comes) in [(480.0, false), (just_short, false), (3000.0, true)] {
        let shut = |rule, at: Vec2| rule == StartRule::OpenToIt && at.x() > her.x() + from;
        let places = both_come_from(&Starts::but_where(shut));
        assert_eq!(
            places.map(|place| place.is_some()),
            [comes, comes],
            "{from}"
        );
    }
}

#[test]
fn a_place_asked_again_is_neither_in_something_shut_nor_in_her_sight() {
    let mut street = crossroads(false);
    let row = street.row(RIDER);
    let her = street.her.place;
    let chosen = her + Vec2::RIGHT * 400.0;
    for rule in [StartRule::OpenToIt, StartRule::OutOfSight] {
        let starts = Starts::but_where(|asked, at: Vec2| asked == rule && at.x() < her.x() + 500.0);
        let mut around = street.around();
        around.starts = &starts;
        let place =
            further_along_the_line(&row, chosen, her, her, Vec2::RIGHT, around.view, &around);
        assert!(
            place.expect("farther on").x() >= her.x() + 500.0,
            "{rule:?}"
        );
    }
}

/// Nor where something stands on the line between the place chosen and those she may bring it to.
#[test]
fn no_badge_goes_up_where_the_line_is_shut_before_the_place_it_may_be_moved_to() {
    let open = Starts::but_where(|_, _| false);
    assert_eq!(both_come_past(&[500.0], &open), [None, None]);
    assert!(both_come_past(&[3000.0], &open).iter().all(Option::is_some));
}
