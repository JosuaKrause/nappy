//! What is told of the things she meets. An event is a value in the fake list; what it put on her is said by the list.

use super::*;
use crate::sent_to_her::testing::{Street, at};
use base::{Cell, Vec2, tuning};
use ports::{EventNow, Landed};

const A_LOOK: f64 = 0.5;

/// A dog walker of 20 px so many tiles down the street from her; her picture ends ten tiles off.
fn stand(street: &mut Street, tiles: i32) -> EventId {
    let place = at(Cell::new(2 + tiles, 2));
    let mut event = EventNow::standing(&street.row("dog_walker"), place);
    event.drawn = Rect::at(place, Vec2::new(20.0, 20.0));
    street.events.stand(event)
}

fn has_put_on_her(street: &mut Street, id: EventId, points: f64) {
    street.events.landed = vec![(
        id,
        Landed {
            lately: points,
            ever: points,
        },
    )];
}

fn told(street: &mut Street) -> Vec<&'static str> {
    let all = std::mem::take(&mut street.told);
    all.iter().map(Told::signal).collect()
}

fn influenced_unseen(day: u32) -> Told {
    Told::EncounterInfluenced {
        day,
        name: "dog_walker".to_owned(),
        seen: false,
    }
}

#[test]
fn a_thing_in_her_picture_is_seen_once_and_passed_once_it_is_gone() {
    let mut street = Street::new();
    let mut encounters = Encounters::default();
    let id = stand(&mut street, 3);
    encounters.watch(A_LOOK, &mut street.around());
    encounters.watch(A_LOOK, &mut street.around());
    assert_eq!(told(&mut street), ["encounter_seen"]);
    street.events.live.take(id);
    encounters.watch(A_LOOK, &mut street.around());
    assert_eq!(told(&mut street), ["encounter_passed"]);
}

#[test]
fn a_thing_out_of_her_picture_that_does_nothing_is_no_encounter() {
    let mut street = Street::new();
    let mut encounters = Encounters::default();
    stand(&mut street, 30);
    encounters.watch(A_LOOK, &mut street.around());
    assert!(told(&mut street).is_empty());
    assert!(encounters.end_day().is_empty());
}

#[test]
fn what_influenced_her_unseen_is_told_as_the_day_ends_under_its_own_day() {
    let mut street = Street::new();
    let mut encounters = Encounters::default();
    encounters.count_under(5);
    let id = stand(&mut street, 30);
    has_put_on_her(&mut street, id, tuning::METER_MAX * 0.2);
    encounters.watch(A_LOOK, &mut street.around());
    assert!(told(&mut street).is_empty(), "she may still come to see it");
    let end = encounters.end_day();
    assert_eq!(format!("{end:?}"), format!("{:?}", [influenced_unseen(5)]));
    assert!(encounters.end_day().is_empty(), "it is told once");
}

#[test]
fn an_influence_waits_until_she_sees_what_it_came_from() {
    let mut street = Street::new();
    let mut encounters = Encounters::default();
    let id = stand(&mut street, 30);
    has_put_on_her(&mut street, id, tuning::METER_MAX * 0.2);
    encounters.watch(A_LOOK, &mut street.around());
    let near = at(Cell::new(5, 2));
    let event = street.events.live.get_mut(id).expect("it stands");
    event.drawn = Rect::at(near, Vec2::new(20.0, 20.0));
    encounters.watch(A_LOOK, &mut street.around());
    assert_eq!(
        told(&mut street),
        ["encounter_seen", "encounter_influenced"]
    );
    assert!(encounters.end_day().is_empty());
}

#[test]
fn a_run_taken_up_again_at_once_is_the_same_bout() {
    let mut street = Street::new();
    let mut encounters = Encounters::default();
    for (runs, seconds) in [(1.0, 1.0), (0.0, 5.0), (1.0, 1.0), (0.0, 20.0), (1.0, 1.0)] {
        street.her.run_excess = runs;
        encounters.watch(seconds, &mut street.around());
    }
    assert_eq!(told(&mut street), ["run_bout_began"; 2]);
}

fn looks(encounters: &mut Encounters, street: &mut Street, seconds: f64) {
    for _ in 0..(seconds / A_LOOK).round() as u32 {
        encounters.watch(A_LOOK, &mut street.around());
    }
}

/// Takes it out of her picture, or back in.
fn moved(street: &mut Street, id: EventId, tiles: i32) {
    let place = at(Cell::new(2 + tiles, 2));
    if let Some(event) = street.events.live.get_mut(id) {
        event.drawn = Rect::at(place, Vec2::new(20.0, 20.0));
    }
}

#[test]
fn back_inside_the_gap_it_is_the_same_encounter_and_after_it_a_second_one() {
    let mut street = Street::new();
    let mut encounters = Encounters::default();
    let id = stand(&mut street, 3);
    looks(&mut encounters, &mut street, A_LOOK);
    moved(&mut street, id, 40);
    looks(&mut encounters, &mut street, 3.0);
    moved(&mut street, id, 3);
    looks(&mut encounters, &mut street, A_LOOK);
    assert_eq!(told(&mut street), ["encounter_seen"], "one bout of it");
    moved(&mut street, id, 40);
    looks(&mut encounters, &mut street, 8.0);
    moved(&mut street, id, 3);
    looks(&mut encounters, &mut street, A_LOOK);
    assert_eq!(told(&mut street), ["encounter_passed", "encounter_seen"]);
}

#[test]
fn a_sliver_at_the_edge_of_her_picture_is_not_seen() {
    let mut street = Street::new();
    let id = stand(&mut street, 3);
    let edge = street.view.picture.end().x();
    if let Some(event) = street.events.live.get_mut(id) {
        event.drawn = Rect::at(
            Vec2::new(edge - 2.0, street.her.place.y()),
            Vec2::new(40.0, 20.0),
        );
    }
    let mut encounters = Encounters::default();
    looks(&mut encounters, &mut street, A_LOOK);
    assert!(told(&mut street).is_empty());
}

#[test]
fn what_is_after_her_or_would_hold_or_end_her_has_influenced_her() {
    for which in 0..3 {
        let mut street = Street::new();
        let id = stand(&mut street, 3);
        match which {
            0 => {
                street
                    .events
                    .live
                    .get_mut(id)
                    .expect("it stands")
                    .is
                    .chasing = true
            }
            1 => street.events.deadly.push(id),
            _ => street.events.would_hold_her = Some(id),
        }
        let mut encounters = Encounters::default();
        looks(&mut encounters, &mut street, 3.0);
        let expected = ["encounter_seen", "encounter_influenced"];
        assert_eq!(told(&mut street), expected, "{which}");
    }
}

#[test]
fn two_of_a_row_are_two_encounters_and_a_tenth_of_the_meter_influences_once() {
    let mut street = Street::new();
    let one = stand(&mut street, 3);
    stand(&mut street, 4);
    let mut encounters = Encounters::default();
    looks(&mut encounters, &mut street, A_LOOK);
    assert_eq!(told(&mut street), ["encounter_seen", "encounter_seen"]);
    has_put_on_her(&mut street, one, tuning::METER_MAX * 0.09);
    looks(&mut encounters, &mut street, A_LOOK);
    assert!(told(&mut street).is_empty());
    for points in [0.11, 0.5] {
        has_put_on_her(&mut street, one, tuning::METER_MAX * points);
        looks(&mut encounters, &mut street, A_LOOK);
    }
    assert_eq!(told(&mut street), ["encounter_influenced"]);
}
