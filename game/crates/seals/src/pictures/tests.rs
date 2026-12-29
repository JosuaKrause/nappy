//! Which picture a street is offered on which day: the rules of the old `tests/test_seals.gd` about its candidates.

use super::*;
use crate::drawn::rows;
use base::tuning::RUN_LENGTH_DAYS;

fn offered(id: &str, day: i64, trees: bool, precinct: bool) -> bool {
    let picture = candidate_named(id).expect("a picture");
    offers(&rows(), &picture, day, trees, precinct)
}

#[test]
fn the_crash_seals_from_day_two_and_no_picture_before_its_rows_begin() {
    assert!(!offered("car_accident_seal", 1, false, false));
    assert!(offered("car_accident_seal", 2, false, false));
    let rows = rows();
    for picture in candidates() {
        for day in 1..=RUN_LENGTH_DAYS {
            let has_begun = picture
                .def_ids
                .iter()
                .all(|id| day >= rows.by_id(id).expect("a row").own_first_day());
            if !has_begun {
                assert!(
                    !offers(&rows, picture, day, true, false),
                    "{} {day}",
                    picture.id
                );
            }
        }
    }
}

#[test]
fn a_tree_needs_a_tree_and_a_pedestrian_street_takes_only_what_shuts_it_wall_to_wall() {
    assert!(!offered(FALLEN_TREE_SEAL_ID, 3, false, false));
    assert!(offered(FALLEN_TREE_SEAL_ID, 3, true, false));
    let last = RUN_LENGTH_DAYS;
    assert!(offered("works_fence_seal", last, false, true));
    assert!(
        !offered("works_fence_seal", last, false, false),
        "no street with a road"
    );
    assert!(
        !offered("cafe_pair", last, false, true),
        "a soft pair leaves the road"
    );
    assert!(
        !offered("car_accident_seal", last, false, true),
        "its own gaps are walkable"
    );
    assert!(offered("barricade_seal", last, false, true));
}

#[test]
fn the_escape_has_hard_pictures_of_its_own() {
    let spec = DaySpec::for_section(2, 60.0, "", "E");
    assert_eq!(spec.seal_pictures(), SealPictures::Escape);
    let offered = pictures_for(&spec);
    assert!(!offered.is_empty());
    assert!(
        offered
            .iter()
            .all(|picture| picture.strength == Strength::Hard)
    );
    assert!(
        offered
            .iter()
            .all(|picture| picture.id.starts_with("finale_"))
    );
}
