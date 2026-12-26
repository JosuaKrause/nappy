use super::*;
use base::{Cell, StreetId};

fn street(x: i32, y: i32, runs_up: bool) -> StreetId {
    StreetId {
        junction: Cell::new(x, y),
        runs_up,
    }
}

const fn a() -> StreetId {
    StreetId {
        junction: Cell::new(1, 2),
        runs_up: false,
    }
}

const fn b() -> StreetId {
    StreetId {
        junction: Cell::new(3, 4),
        runs_up: true,
    }
}

const fn c() -> StreetId {
    StreetId {
        junction: Cell::new(5, 6),
        runs_up: false,
    }
}

#[test]
fn a_held_segment_is_held_for_the_reasons_it_was_given() {
    let mut held = HeldStreets::default();
    held.hold(a(), HeldFor::Wall);
    held.hold(a(), HeldFor::Home);
    held.hold(b(), HeldFor::Seal);
    assert!(held.has(a()) && held.has(b()) && !held.has(c()));
    assert!(held.is_for(a(), HeldFor::Wall) && held.is_for(a(), HeldFor::Home));
    assert!(!held.is_for(a(), HeldFor::Seal) && !held.is_for(c(), HeldFor::Seal));
    assert_eq!(held.size(), 2);
    assert_eq!(held.keys(), vec![a(), b()]);
}

#[test]
fn only_a_door_or_a_home_street_is_crossable() {
    let mut held = HeldStreets::default();
    held.hold(a(), HeldFor::Door);
    held.hold(b(), HeldFor::Home);
    held.hold(c(), HeldFor::Closure);
    assert!(held.is_crossable(a()) && held.is_crossable(b()));
    assert!(!held.is_crossable(c()));
    held.hold(c(), HeldFor::Home);
    assert!(!held.is_crossable(c()));
    let wall = street(2, 2, false);
    let seal = street(4, 4, false);
    let door_seal = street(6, 6, false);
    held.hold(wall, HeldFor::Home);
    held.hold(wall, HeldFor::Wall);
    held.hold(seal, HeldFor::Home);
    held.hold(seal, HeldFor::Seal);
    held.hold(door_seal, HeldFor::Door);
    held.hold(door_seal, HeldFor::Seal);
    assert!(!held.is_crossable(wall));
    assert!(!held.is_crossable(seal));
    assert!(!held.is_crossable(door_seal));
}

#[test]
fn a_closure_a_wall_and_a_hard_seal_have_a_body_across() {
    let mut held = HeldStreets::default();
    held.hold(a(), HeldFor::Closure);
    held.hold(b(), HeldFor::Wall);
    held.hold(b(), HeldFor::Home);
    held.hold(c(), HeldFor::Seal);
    for key in [a(), b(), c()] {
        assert!(held.has_a_body_across(key));
    }
    let door = street(7, 8, false);
    let home = street(9, 9, false);
    held.hold(door, HeldFor::Door);
    held.hold(home, HeldFor::Home);
    assert!(!held.has_a_body_across(door) && !held.has_a_body_across(home));
    assert!(!held.has_a_body_across(street(0, 0, false)));
}

#[test]
fn a_seal_that_shuts_by_its_noise() {
    let mut held = HeldStreets::default();
    held.hold(a(), HeldFor::Seal);
    held.hold(a(), HeldFor::Noise);
    held.hold(b(), HeldFor::Seal);
    assert!(held.is_shut_by_noise(a()) && held.has_a_body_across(a()) && !held.is_crossable(a()));
    assert!(!held.is_shut_by_noise(b()) && !held.is_shut_by_noise(c()));
}

#[test]
fn a_copy_and_a_clear_are_independent() {
    let mut held = HeldStreets::default();
    held.hold(a(), HeldFor::Seal);
    let mut twin = held.duplicate();
    held.clear();
    assert!(held.size() == 0 && twin.has(a()));
    twin.hold(b(), HeldFor::Wall);
    assert!(!held.has(b()));
}

#[test]
fn each_reason_is_its_own() {
    let reasons = [
        HeldFor::Closure,
        HeldFor::Wall,
        HeldFor::Door,
        HeldFor::Home,
        HeldFor::Seal,
        HeldFor::Noise,
    ];
    for given in reasons {
        let mut held = HeldStreets::default();
        held.hold(a(), given);
        for asked in reasons {
            assert_eq!(
                held.is_for(a(), asked),
                given == asked,
                "{given:?} {asked:?}"
            );
        }
    }
}

#[test]
fn a_street_nobody_holds_is_neither_crossable_nor_barred() {
    let mut held = HeldStreets::default();
    assert!(!held.is_crossable(a()) && !held.has_a_body_across(a()));
    held.hold(b(), HeldFor::Door);
    assert!(!held.is_crossable(a()));
}
