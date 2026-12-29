//! Who is told of the men of a vehicle, and which vehicle lets any out.

use super::*;
use crate::sent_to_her::testing::{Street, at};
use base::Cell;
use ports::{EventNow, VehicleNow};

/// A patrol car standing with `owed` men still in it.
fn car(street: &mut Street, owed: u32) -> EventId {
    let row = street.row("police_patrol");
    let door = at(Cell::new(10, 2));
    let mut event = EventNow::standing(&row, door);
    event.vehicle = Some(VehicleNow {
        has_parked: false,
        officers_owed: owed,
        lets_out: None,
        officers: Vec::new(),
        doors: vec![vec![door]],
    });
    street.events.stand(event)
}

fn a_step(street: &mut Street) {
    step(&DaySpec::for_day(9, 300.0), &mut street.around());
}

#[test]
fn a_vehicle_is_told_in_every_step_who_would_get_out_with_her_where_she_is() {
    let mut street = Street::new();
    let id = car(&mut street, 0);
    a_step(&mut street);
    let [(to, EventWord::LetsOutAs(_))] = &street.events.told[..] else {
        panic!("one word: {:?}", street.events.told);
    };
    assert_eq!(*to, id);
    assert_eq!(street.events.told_of_her, [(id, street.her.place)]);
}

#[test]
fn a_vehicle_that_owes_no_man_lets_none_out() {
    let mut street = Street::new();
    car(&mut street, 0);
    a_step(&mut street);
    assert!(street.events.spawned.is_empty());
    assert!(street.log().is_empty());
}

#[test]
fn what_is_no_vehicle_is_told_of_no_men() {
    let mut street = Street::new();
    let row = street.row("dog_walker");
    street
        .events
        .stand(EventNow::standing(&row, at(Cell::new(10, 2))));
    a_step(&mut street);
    assert!(street.events.told.is_empty());
}

#[test]
fn a_man_gets_out_of_every_door_that_has_one() {
    let mut street = Street::new();
    let id = car(&mut street, 2);
    let doors = [10, 12].map(|x| vec![at(Cell::new(x, 2))]).to_vec();
    if let Some(vehicle) = street
        .events
        .live
        .get_mut(id)
        .and_then(|e| e.vehicle.as_mut())
    {
        vehicle.doors = doors;
    }
    a_step(&mut street);
    assert_eq!(street.events.spawned.len(), 2);
}
