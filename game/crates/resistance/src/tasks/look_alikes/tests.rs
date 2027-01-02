//! Which of several has the task.

use super::*;
use crate::tasks::contact::Touch;
use crate::tasks::lending::Bench;
use crate::testing::{Stage, town};
use rows::resistance_steps;

fn the_note() -> Step {
    let steps = resistance_steps::all();
    let note = |step: &Step| step.day == 6 && !step.is_pickup;
    steps.into_iter().find(note).expect("day 6 has a task")
}

fn a_man(stage: &mut Stage, at: Vec2) -> EventId {
    let row = stage.rows.by_id("homeless_yeller").expect("a row");
    stage.events.stand(EventNow::standing(&row, at))
}

fn follow(stage: &mut Stage, offer: &mut OnOffer, a_way_stands: bool) {
    let mut alike = LookAlikes::of(&the_note(), offer.rider.expect("somebody"));
    Bench::where_a_way(a_way_stands).lend(stage, |lent| alike.follow_her(offer, lent));
}

#[test]
fn the_note_goes_to_the_nearest_shouting_man_in_reach_and_only_where_she_can_stand() {
    let mut stage = Stage::on(town());
    let her = stage.her.place;
    let first = a_man(&mut stage, her + Vec2::new(300.0, 0.0));
    // Three in reach, the nearest neither the first nor the last of them.
    let far = a_man(&mut stage, her + Vec2::new(-30.0, 0.0));
    let near = a_man(&mut stage, her + Vec2::new(20.0, 0.0));
    let last = a_man(&mut stage, her + Vec2::new(0.0, 35.0));
    let start = her + Vec2::new(300.0, 0.0);
    let mut offer = OnOffer::of_a_place(the_note(), start, Default::default(), Touch::Near, REACH);
    offer.rider = Some(first);
    follow(&mut stage, &mut offer, false);
    assert_eq!(offer.rider, Some(first), "no way to where she stands");
    follow(&mut stage, &mut offer, true);
    assert_eq!(offer.rider, Some(near));
    assert_eq!(offer.at, her + Vec2::new(20.0, 0.0));
    // The other one alone within reach, and then nobody: it stays with the last.
    stage.events.live.take(near);
    stage.events.live.take(last);
    follow(&mut stage, &mut offer, true);
    assert_eq!(offer.rider, Some(far));
    stage.her.place = her + Vec2::new(0.0, 400.0);
    follow(&mut stage, &mut offer, true);
    assert_eq!(offer.rider, Some(far));
}

#[test]
fn beside_any_place_of_the_beat_he_paces_is_beside_him_for_the_arrow() {
    let stage = Stage::on(town());
    let rows = stage.rows.all();
    for paces in [true, false] {
        let row = rows.iter().find(|row| row.paces_a_beat() == paces);
        let mut event = EventNow::standing(row.expect("a row"), Vec2::new(100.0, 100.0));
        event.ways = vec![Vec2::new(50.0, 100.0), Vec2::new(150.0, 100.0)];
        let place = place_of(&event);
        assert_eq!(place.at, event.place);
        assert_eq!(place.beat, if paces { event.ways } else { Vec::new() });
    }
}

#[test]
fn the_arrow_chooses_among_those_an_open_way_leads_to_and_among_all_where_none_has_one() {
    let mut stage = Stage::on(town());
    let her = stage.her.place;
    let men = [300.0, 900.0].map(|east| a_man(&mut stage, her + Vec2::new(east, 0.0)));
    let pointed_at = |stage: &mut Stage| {
        let alike = LookAlikes::of(&the_note(), men[0]);
        let places = Bench::where_a_way(true).lend(stage, |lent| alike.places(lent));
        let targets: Vec<Target> = places.iter().map(|place| place.target).collect();
        targets
    };
    let both = men.map(Target::Event);
    assert_eq!(pointed_at(&mut stage), both);
    let round = |stage: &Stage, east: f64| {
        let at = her + Vec2::new(east, 0.0);
        goal_of(&stage.city, 0, at, 200.0, &[]).1
    };
    stage.reach.along_a_road = round(&stage, 300.0);
    assert_eq!(pointed_at(&mut stage), [both[1]]);
    let other = round(&stage, 900.0);
    stage.reach.along_a_road.extend(other);
    assert_eq!(pointed_at(&mut stage), both);
}
