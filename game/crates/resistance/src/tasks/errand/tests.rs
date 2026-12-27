//! What an errand does once it stands: who of several has it, and how long he stays when he took it.

use super::*;
use crate::tasks::{ForTheTask, Ways};
use crate::testing::{Stage, town};
use crate::{BesideHer, ResistanceHappenings};
use base::Random;
use ports::{EventNow, FakeConfirms, FakePark};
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
    stage.lend(|around, beside: &mut BesideHer<'_>| {
        let mut lent = Lent {
            around,
            task: &mut ForTheTask {
                confirms: &mut FakeConfirms(a_way_stands),
                sender: &mut *beside.sender,
                happenings: &mut ResistanceHappenings::new(),
                cordon: &mut *beside.cordon,
                neighbors_walks: [&mut FakePark::default(), &mut FakePark::default()],
                districts: None,
            },
            chance: &mut Random::new(7),
            ways: &mut Ways::default(),
        };
        Errand::default().step(offer, &mut lent);
    });
}

#[test]
fn the_note_goes_to_the_nearest_shouting_man_in_reach_and_only_where_she_can_stand() {
    let mut stage = Stage::on(town());
    let her = stage.her.place;
    let first = a_man(&mut stage, her + Vec2::new(300.0, 0.0));
    let far = a_man(&mut stage, her + Vec2::new(-30.0, 0.0));
    let near = a_man(&mut stage, her + Vec2::new(20.0, 0.0));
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
    follow(&mut stage, &mut offer, true);
    assert_eq!(offer.rider, Some(far));
    stage.her.place = her + Vec2::new(0.0, 400.0);
    follow(&mut stage, &mut offer, true);
    assert_eq!(offer.rider, Some(far));
}

#[test]
fn a_man_with_the_note_shouts_on_for_two_and_a_half_seconds_and_leaves_once() {
    let mut stage = Stage::on(town());
    let man = a_man(&mut stage, Vec2::ZERO);
    let mut errand = Errand {
        lingering: Some((man, LINGERS_FOR)),
    };
    for _ in 0..4 {
        stage.lend(|around, _| errand.after(0.5, around));
    }
    assert!(stage.events.told.is_empty());
    for _ in 0..2 {
        stage.lend(|around, _| errand.after(0.5, around));
    }
    let told: Vec<EventId> = stage.events.told.iter().map(|(id, _)| *id).collect();
    assert_eq!(told, [man]);
    assert!(matches!(
        stage.events.told[0].1,
        EventWord::LeaveForACompletedTask
    ));
}
