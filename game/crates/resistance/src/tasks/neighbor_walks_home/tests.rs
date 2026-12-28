//! The neighbor's end: home before she comes, and gone once she does not look.

use super::*;
use crate::tasks::lending::Bench;
use crate::testing::{Stage, town};
use ports::{EventNow, SeenGround};
use rows::resistance_steps;

#[test]
fn home_the_neighbor_is_lost_and_taken_once_she_does_not_see_it() {
    let mut stage = Stage::on(town());
    let row = stage.rows.neighbor_heading_home();
    let at = stage.her.place;
    let rider = stage.events.stand(EventNow::standing(&row, at));
    let steps = resistance_steps::all();
    let step = steps
        .into_iter()
        .find(|step| step.day == 10 && !step.is_pickup);
    let step = step.expect("day 10 has a task");
    let mut offer = OnOffer::of_a_place(step, at, Cell::default(), Touch::Near, REACH);
    offer.rider = Some(rider);
    let mut task = NeighborWalksHome::default();
    assert_eq!(stage.lend(|around, _| task.why_lost(&offer, around)), None);
    stage.events.live.get_mut(rider).expect("it stands").phase = EventPhase::Parked;
    let why = stage.lend(|around, _| task.why_lost(&offer, around));
    assert_eq!(why, Some("expired: the neighbor walked home into the vans"));
    // In her view it stays; the fake siting refuses that one place.
    stage.view = SeenGround {
        picture: Rect::at(at, Vec2::new(10.0, 10.0)),
        margin: 0.0,
        covered: None,
    };
    stage.ways.refused = vec![at];
    let mut bench = Bench::where_a_way(true);
    bench.lend(&mut stage, |lent| task.after(0.5, lent));
    assert!(stage.events.told.is_empty());
    stage.ways.refused.clear();
    for _ in 0..2 {
        bench.lend(&mut stage, |lent| task.after(0.5, lent));
    }
    assert_eq!(stage.events.told.len(), 1);
    assert_eq!(stage.said(), ["the neighbor is taken with the raid"]);
}

#[test]
fn warned_the_neighbor_runs() {
    let mut stage = Stage::on(town());
    let row = stage.rows.neighbor_heading_home();
    let rider = stage
        .events
        .stand(EventNow::standing(&row, stage.her.place));
    let step = resistance_steps::all()
        .into_iter()
        .find(|step| step.day == 10 && !step.is_pickup)
        .expect("day 10 has a task");
    let mut offer = OnOffer::of_a_place(step, Vec2::ZERO, Cell::default(), Touch::Near, REACH);
    offer.rider = Some(rider);
    let mut task = NeighborWalksHome::default();
    Bench::where_a_way(true).lend(&mut stage, |lent| task.done(&offer, lent));
    assert!(matches!(
        stage.events.told[..],
        [(id, EventWord::LeaveForACompletedTask)] if id == rider
    ));
}

#[test]
fn the_walk_home_goes_straight_on_to_each_of_its_corners_and_ends_at_the_doorstep() {
    let stage = Stage::on(town());
    let city = CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    };
    let size = city.map.size_in_tiles();
    let mut field = vec![-1; usize::try_from(size.x * size.y).expect("tiles")];
    // Three tiles east and two up from the last tile.
    let last = Cell::new(20, 20);
    let way = [(0, 0), (0, 1), (0, 2), (1, 2), (2, 2), (3, 2)];
    for (far, (east, down)) in (0..).zip(way) {
        let tile = last + Cell::new(east, down);
        field[usize::try_from(tile.y * size.x + tile.x).expect("on the map")] = far;
    }
    let walk = walk_home(city, &field, last + Cell::new(3, 2));
    let at = |east: i32, down: i32| city.tile_to_world(last + Cell::new(east, down));
    let door = city.map.doorstep_world_position();
    assert_eq!(walk, [at(3, 2), at(0, 2), door]);
}
