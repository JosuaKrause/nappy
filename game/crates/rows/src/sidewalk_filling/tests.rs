//! Carried over from `tests/test_sidewalk_filling.gd`, with what it reads off the pictures' pixels: how far each is
//! drawn past the middle of its ground, held against the numbers its row keeps.

use super::*;
use crate::city_kit::drawn_art::{self, SOLID};
use crate::test_art;
use base::{Rect, tuning};

const THINGS: [&str; 5] = [
    "restaurant",
    "dumpster",
    "scaffolding",
    "dug_up_sidewalk",
    "market_stall",
];

#[test]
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
fn a_dumpster_moved_to_a_window_is_clear_of_the_corner() {
    let filling = SidewalkFilling::of("dumpster");
    let reach = filling.reach_along_its_street(false);
    let kept = filling.half_extents(false, 80.0).x() + tuning::PLAYER_BODY_RADIUS;
    assert!(base::floats::maxf(reach.x(), reach.y()) <= kept);
}

#[test]
fn a_scaffold_has_no_picture_for_the_sidewalk_that_shows_no_front() {
    let scaffolding = SidewalkFilling::of("scaffolding");
    assert!(!scaffolding.stands_at(Place::Lower));
    for place in [Place::Upper, Place::Left, Place::Right] {
        assert!(scaffolding.stands_at(place));
    }
}

#[test]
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
fn the_dumpster_has_its_chute_only_turned_to_a_house() {
    let dumpster = SidewalkFilling::of("dumpster");
    assert!(dumpster.at(Place::Upper, Vec2::UP).hangs_from_a_window());
    assert!(!dumpster.at(Place::Upper, Vec2::RIGHT).leans_on_a_front());
    for toward in [Vec2::UP, Vec2::RIGHT] {
        assert!(!dumpster.at(Place::Lower, toward).leans_on_a_front());
    }
}

#[test]
fn an_ask_hands_out_the_tables_own_row() {
    let row = SidewalkFilling::of("market_stall");
    let drawn = SidewalkFilling::drawn_as(crate::event_def::Look::Stall).expect("it is drawn so");
    assert!(std::ptr::eq(row, drawn));
}

/// **What the rule at a house's corner reads is what the pictures show** (`reach_along_its_street()`): on every
/// picture it has, the pixels more than half opaque lie within the reach at both ends of its street, and the reach is
/// no further than the widest picture's pixels or the body's own ground: at each end on a street running up, at the
/// further of the two on one running across.
#[test]
fn it_reaches_as_far_along_its_street_as_it_is_drawn_and_no_further() {
    for thing in THINGS {
        let filling = SidewalkFilling::of(thing);
        for runs_up in [false, true] {
            let places = if runs_up {
                [Place::Left, Place::Right]
            } else {
                [Place::Upper, Place::Lower]
            };
            // Toward the low end of its street and toward the high one.
            let mut drawn = Vec2::ZERO;
            for place in places {
                if !filling.stands_at(place) {
                    continue;
                }
                for toward in [Vec2::LEFT, Vec2::RIGHT] {
                    let here = filling.at(place, toward);
                    let art = drawn_art::picture(&here.picture());
                    let whole = (0, 0, art.width(), art.height());
                    let solid = art
                        .rect_within(whole, SOLID + 1)
                        .expect("something solid");
                    let box_ = Rect::at(solid.position - here.middle(), solid.size);
                    let ends = if runs_up {
                        Vec2::new(-box_.position.y(), box_.end().y())
                    } else {
                        Vec2::new(-box_.position.x(), box_.end().x())
                    };
                    drawn = drawn.max(ends);
                }
            }
            let reach = filling.reach_along_its_street(runs_up);
            let half = filling.half_extents(runs_up, 80.0).x();
            assert!(
                drawn.x() <= reach.x() && drawn.y() <= reach.y(),
                "{thing}, runs up {runs_up}: drawn {drawn:?} past its reach {reach:?}"
            );
            // Across a street the row keeps one number for both sides, so the further of the two is what it is
            // held to.
            let most = base::floats::maxf(drawn.x(), drawn.y());
            let widest = if runs_up {
                drawn
            } else {
                Vec2::new(most, most)
            };
            assert!(
                reach.x() <= base::floats::maxf(widest.x(), half)
                    && reach.y() <= base::floats::maxf(widest.y(), half),
                "{thing}, runs up {runs_up}: reach {reach:?} past what is drawn {drawn:?} and its ground {half}"
            );
        }
    }
}
