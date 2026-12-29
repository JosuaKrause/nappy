//! The man with the leaf blower: him, the air from his machine and his shadow, by the event's clock alone.

use super::LeafBlowerLook;
use crate::people_and_animals::testing::{Shot, place, seen, size};
use base::{Rect, Vec2};
use ports::EventSeen;
use std::collections::{BTreeMap, BTreeSet};

fn sweeping(facing: Vec2, clock: f64) -> EventSeen {
    let mut one = seen("leaf_blower");
    one.facing = facing;
    one.clock = clock;
    one
}

fn names(one: &EventSeen) -> Vec<String> {
    Shot::of(&LeafBlowerLook, one).names()
}

#[test]
fn he_and_the_air_out_of_his_tube_stand_on_his_own_place_the_air_behind_him_going_up() {
    for (facing, way) in [
        (Vec2::RIGHT, "east"),
        (Vec2::DOWN, "south"),
        (Vec2::LEFT, "west"),
        (Vec2::UP, "north"),
        (Vec2::new(0.7, 0.7), "east"),
    ] {
        let shot = Shot::of(&LeafBlowerLook, &sweeping(facing, 0.01));
        let man = (
            format!("illustrated/sweeper/stand_{way}_10"),
            Rect::at(place() - Vec2::new(29.0, 37.0), size()),
        );
        let air = (
            format!("illustrated/sweeper/air_{way}_0"),
            Rect::at(place() - Vec2::new(61.0, 46.0), size()),
        );
        let expected = if way == "north" {
            [air, man.clone()]
        } else {
            [man.clone(), air]
        };
        let got: Vec<(String, Rect)> = shot
            .pictures()
            .into_iter()
            .map(|p| (p.name, p.on))
            .collect();
        assert_eq!(got, expected, "{way}");
        assert_eq!(shot.loud(), [man.0], "the noise is his, not the air's");
        let shadows = shot.shadows();
        assert_eq!(shadows.len(), 1);
        assert_eq!(
            shadows[0].name,
            format!("illustrated/long-shadows/sweeper_stand_{way}_5")
        );
        assert_eq!(shadows[0].on.position, place() - Vec2::new(31.0, 16.0));
    }
}

#[test]
fn a_sweep_of_40_pictures_goes_out_and_back_while_the_air_goes_on() {
    let mut airs_of: BTreeMap<String, BTreeSet<String>> = BTreeMap::new();
    let mut airs = BTreeSet::new();
    for step in 0..40 {
        let all = names(&sweeping(Vec2::RIGHT, f64::from(step) * 0.05 + 0.01));
        airs.insert(all[1].clone());
        airs_of
            .entry(all[0].clone())
            .or_default()
            .insert(all[1].clone());
    }
    assert_eq!(airs.len(), 40, "a picture of the air for every step");
    assert_eq!(airs_of.len(), 21, "his own come out and go back");
    let twice = airs_of.values().filter(|of| of.len() == 2).count();
    assert_eq!(
        twice, 19,
        "each but the two at the ends shows with two of the air"
    );
}

#[test]
fn his_picture_goes_by_the_events_clock_alone() {
    let one = sweeping(Vec2::RIGHT, 0.01);
    let at = |between: f64| Shot::between(&LeafBlowerLook, &one, between).names();
    assert_eq!(at(0.0), at(1.0));
    assert_eq!(
        names(&sweeping(Vec2::RIGHT, 2.01)),
        at(1.0),
        "a sweep is 2 seconds"
    );
    assert_ne!(names(&sweeping(Vec2::RIGHT, 0.06)), at(1.0));
    let mut other = one.clone();
    other.carried.idle_offset = 0.5;
    assert_eq!(names(&other), names(&sweeping(Vec2::RIGHT, 1.01)));
}
