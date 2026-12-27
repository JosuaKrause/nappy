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
