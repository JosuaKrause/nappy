//! The rules of the lessons' layouts: what stands where the line crosses onto her sidewalk, and that no layout has a
//! lesson it does not teach.

use super::{
    Lesson, SHUTS_HER_SIDEWALK, ShutWith, Sidewalk, Slot, TAKES_THE_SIDEWALK_SHE_COMES_BY, Toward,
    layout_for,
};
use crate::day_spec::TutorialWalk;

#[test]
fn no_walk_has_no_lesson() {
    let layout = layout_for(TutorialWalk::None);
    assert!(layout.slots().is_empty() && layout.named_mouths().is_empty());
    assert_eq!(layout.street_of(Lesson::AShutSidewalk), -1);
    assert!(!layout.is_crossed_onto(0));
}

/// The crossing no van sends her over is the junction at the far end of the street she crosses with cars about.
#[test]
fn a_crossing_with_no_van_is_a_junction_and_no_street() {
    let layout = layout_for(TutorialWalk::First);
    assert_eq!(layout.street_of(Lesson::CrossingWithNoVan), -1);
    let with_cars = layout.street_of(Lesson::CrossingWithCars);
    let mut van = layout.slots().iter();
    let van = van.find(|slot| slot.row_id() == SHUTS_HER_SIDEWALK);
    assert_eq!(van.map(Slot::street), Some(with_cars));
}

/// Every row of a lesson that takes the sidewalk she comes by stands across the carriageway from the line.
#[test]
fn a_row_that_takes_the_sidewalk_she_comes_by_stands_on_the_far_one() {
    let mut taking = 0;
    for walk in [TutorialWalk::First, TutorialWalk::Second] {
        let layout = layout_for(walk);
        for slot in layout.slots() {
            if layout.is_crossed_onto(slot.street()) {
                taking += 1;
                assert_eq!(slot.sidewalk(), Sidewalk::Far, "{}", slot.row_id());
            }
        }
    }
    assert!(taking > 0);
}

/// What stands on the sidewalk she comes by shuts it, so the line has to have crossed there.
#[test]
fn the_line_crosses_where_a_row_stands_on_the_sidewalk_she_comes_by() {
    for walk in [TutorialWalk::First, TutorialWalk::Second] {
        let layout = layout_for(walk);
        let far = layout.slots().iter();
        for slot in far.filter(|slot| slot.sidewalk() == Sidewalk::Far) {
            assert!(layout.is_crossed_onto(slot.street()), "{}", slot.row_id());
        }
    }
}

#[test]
fn every_street_of_a_lesson_that_takes_a_sidewalk_is_crossed_onto() {
    for walk in [TutorialWalk::First, TutorialWalk::Second] {
        let layout = layout_for(walk);
        for &lesson in TAKES_THE_SIDEWALK_SHE_COMES_BY {
            let street = layout.street_of(lesson);
            if street >= 0 {
                assert!(layout.is_crossed_onto(street), "{lesson:?}");
            }
        }
    }
}

/// Only the inner side of the bend is shut from house to house, and it always is, so that she walks on no road there (inbox
/// #3111 in breezy-llama). The second day shuts no way besides.
#[test]
fn the_ways_shut_are_shut_across_on_the_inner_side_alone() {
    let first = layout_for(TutorialWalk::First);
    assert!(!first.shut_ways().is_empty());
    for way in first.shut_ways() {
        let is_across = matches!(way.with(), ShutWith::AcrossTheStreet(_));
        assert_eq!(is_across, way.toward() == Toward::TheInnerSide, "{way:?}");
    }
    assert!(layout_for(TutorialWalk::Second).shut_ways().is_empty());
}
