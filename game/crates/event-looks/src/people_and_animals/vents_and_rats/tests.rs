//! The steam vent through its rise, its blowing and its last puffs, and the rat that runs or waits and sniffs.

use super::{RatLook, SteamLook, steam_puffs};
use crate::people_and_animals::testing::{Every, Shot, list, place, seen};
use base::{Rect, Vec2};
use paint::{Pictures, SHADOW_WAYS, Shape};
use ports::EventSeen;

fn cloud() -> Rect {
    Rect::at(place() + Vec2::new(-24.0, -74.0), Vec2::new(48.0, 84.0))
}

#[test]
fn a_vent_rises_picture_by_picture_and_then_roils_drawn_smooth() {
    let mut vent = seen("basement_steam");
    for (age, name) in [
        (0.0, "steam_rise_0"),
        (0.19, "steam_rise_0"),
        (0.25, "steam_rise_1"),
        (1.55, "steam_rise_14"),
        (1.66, "steam_1"),
        (1.71, "steam_2"),
        (2.46, "steam_1"),
    ] {
        vent.age = age;
        let shot = Shot::of(&SteamLook, &vent);
        assert_eq!(
            shot.names(),
            [format!("illustrated/escape-basement/{name}")],
            "at {age}"
        );
        assert_eq!(shot.pictures()[0].on, cloud());
        assert!(shot.lines[0].is_smooth);
        assert_eq!(shot.lines[0].feet, place().y());
    }
}

#[test]
fn the_last_puffs_lift_and_thin_and_are_gone_before_half_the_vents_rest() {
    let puff = |seconds: f64, rest: f64| {
        let (table, mut all) = (Every::default(), list());
        steam_puffs(seconds, rest, place(), &table, &mut all);
        all.drawn().first().map(|line| {
            let Shape::Picture { picture, on, .. } = line.what else {
                panic!("a picture")
            };
            assert_eq!(on, cloud());
            assert!(line.is_smooth);
            table.name(picture).to_owned()
        })
    };
    let end = |n: i64| Some(format!("illustrated/escape-basement/steam_end_{n}"));
    for (seconds, rest, expected) in [
        (0.0, 10.0, end(0)),
        (0.1, 10.0, end(4)),
        (0.15, 10.0, end(7)),
        (0.55, 10.0, end(11)),
        (0.949, 10.0, end(14)),
        (0.951, 10.0, None),
        (0.29, 0.6, end(14)),
        (0.3, 0.6, None),
    ] {
        assert_eq!(puff(seconds, rest), expected, "{seconds} of {rest}");
    }
}

fn rat() -> EventSeen {
    let mut one = seen("building_rat");
    one.has_a_way = true;
    one
}

fn rat_box() -> Rect {
    Rect::at(place() + Vec2::new(-15.0, -15.0), Vec2::new(30.0, 25.0))
}

fn shown(one: &EventSeen) -> (String, Rect) {
    let mut all = Shot::of(&RatLook, one).pictures();
    assert_eq!(all.len(), 1);
    let one = all.remove(0);
    let name = one.name.strip_prefix("illustrated/escape-basement/rat_");
    (name.expect("a rat").to_owned(), one.on)
}

#[test]
fn a_rat_runs_the_way_it_goes_through_six_pictures_of_four_px_each_on_the_ground() {
    let mut one = rat();
    one.covered_last_step = 1.0;
    for way in 0..8 {
        one.way = way;
        one.travelled = 9.0;
        let (name, on) = shown(&one);
        assert_eq!(name, format!("run_{}_2", SHADOW_WAYS[usize::from(way)]));
        assert!(
            on.position.distance_to(rat_box().position) < 0.001,
            "no hop: {on:?}"
        );
    }
    one.way = 0;
    let mut counted = std::collections::BTreeMap::new();
    for ground in 0..24 {
        one.travelled = f64::from(ground);
        *counted.entry(shown(&one).0).or_insert(0) += 1;
    }
    assert_eq!(counted.len(), 6);
    assert!(counted.values().all(|n| *n == 4), "{counted:?}");
    assert!(!Shot::of(&RatLook, &one).shadows().is_empty());
}

#[test]
fn a_waiting_rat_lifts_its_nose_and_puts_it_down_where_it_stands() {
    let mut one = rat();
    one.travelled = 1.0;
    let at = |clock: f64, offset: f64| {
        let mut one = one.clone();
        one.clock = clock;
        one.carried.idle_offset = offset;
        shown(&one)
    };
    let beats: Vec<String> = (0..5)
        .map(|k| at(f64::from(k) * 0.13 + 0.01, 0.0).0)
        .collect();
    assert_eq!(
        beats,
        [
            "run_east_0",
            "wait_east_0",
            "run_east_0",
            "wait_east_1",
            "run_east_0"
        ]
    );
    assert_eq!(
        at(0.01, 0.75).0,
        "wait_east_1",
        "each starts where it was put down"
    );
    assert_eq!(at(0.14, 0.0).1, rat_box());
}
