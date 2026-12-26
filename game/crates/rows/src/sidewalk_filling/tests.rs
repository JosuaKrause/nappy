//! Carried over from `tests/test_sidewalk_filling.gd`. Every row is made with its people, which are
//! `sidewalk_people`'s, so these wait for that body; what it reads off the pictures' pixels (how far each is
//! drawn past its ground) waits for a part that reads pictures.

use super::*;
use crate::test_art;
use base::tuning;

const THINGS: [&str; 5] = [
    "restaurant",
    "dumpster",
    "scaffolding",
    "dug_up_sidewalk",
    "market_stall",
];

#[test]
#[ignore = "needs the people of the sidewalk, sidewalk_people's body"]
fn every_picture_is_there_and_holds_its_own_middle() {
    for thing in THINGS {
        let filling = SidewalkFilling::of(thing);
        for place in [Place::Upper, Place::Lower, Place::Left, Place::Right] {
            for toward in [Vec2::LEFT, Vec2::RIGHT, Vec2::UP, Vec2::DOWN] {
                let here = filling.at(place, toward);
                assert!(test_art::lies_on(here.middle(), &here.picture()), "{thing}");
                assert!(
                    test_art::lies_on(here.middle_of_the_shadow(), &here.shadow()),
                    "{thing}"
                );
            }
        }
        assert!(filling.pictures().contains(&filling.icon()), "{thing}");
    }
}

#[test]
#[ignore = "needs the people of the sidewalk, sidewalk_people's body"]
fn it_is_as_wide_as_whatever_sidewalk_it_stands_on() {
    for thing in THINGS {
        for wide in [64.0, 72.0, 80.0] {
            for runs_up in [false, true] {
                let half = SidewalkFilling::of(thing).half_extents(runs_up, wide);
                assert!(
                    base::floats::is_equal_approx(half.y() * 2.0, wide),
                    "{thing}"
                );
            }
        }
    }
}

#[test]
#[ignore = "needs the people of the sidewalk, sidewalk_people's body"]
fn a_dumpster_moved_to_a_window_is_clear_of_the_corner() {
    let filling = SidewalkFilling::of("dumpster");
    let reach = filling.reach_along_its_street(false);
    let kept = filling.half_extents(false, 80.0).x() + tuning::PLAYER_BODY_RADIUS;
    assert!(base::floats::maxf(reach.x(), reach.y()) <= kept);
}

#[test]
#[ignore = "needs the people of the sidewalk, sidewalk_people's body"]
fn a_scaffold_has_no_picture_for_the_sidewalk_that_shows_no_front() {
    let scaffolding = SidewalkFilling::of("scaffolding");
    assert!(!scaffolding.stands_at(Place::Lower));
    for place in [Place::Upper, Place::Left, Place::Right] {
        assert!(scaffolding.stands_at(place));
    }
}

#[test]
#[ignore = "needs the people of the sidewalk, sidewalk_people's body"]
fn only_the_stall_has_a_front_and_shows_it_the_way_it_faces() {
    for thing in THINGS {
        let filling = SidewalkFilling::of(thing);
        assert_eq!(filling.turns(), thing == "market_stall", "{thing}");
        for (place, one, other) in [
            (Place::Upper, Vec2::LEFT, Vec2::RIGHT),
            (Place::Left, Vec2::UP, Vec2::DOWN),
        ] {
            if place == Place::Left || thing != "dumpster" {
                assert_eq!(
                    filling.at(place, one).picture() != filling.at(place, other).picture(),
                    filling.turns(),
                    "{thing}"
                );
            }
        }
    }
}

#[test]
#[ignore = "needs the people of the sidewalk, sidewalk_people's body"]
fn the_dumpster_has_its_chute_only_turned_to_a_house() {
    let dumpster = SidewalkFilling::of("dumpster");
    assert!(dumpster.at(Place::Upper, Vec2::UP).hangs_from_a_window());
    assert!(!dumpster.at(Place::Upper, Vec2::RIGHT).leans_on_a_front());
    for toward in [Vec2::UP, Vec2::RIGHT] {
        assert!(!dumpster.at(Place::Lower, toward).leans_on_a_front());
    }
}
