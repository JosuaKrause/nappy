//! How long he stays when he took the note.

use super::*;
use crate::testing::{Stage, town};
use ports::EventNow;

fn a_man(stage: &mut Stage, at: Vec2) -> EventId {
    let row = stage.rows.by_id("homeless_yeller").expect("a row");
    stage.events.stand(EventNow::standing(&row, at))
}

#[test]
fn a_man_with_the_note_shouts_on_for_two_and_a_half_seconds_and_leaves_once() {
    let mut stage = Stage::on(town());
    let man = a_man(&mut stage, Vec2::ZERO);
    let mut errand = Errand {
        lingering: Some((man, LINGERS_FOR)),
        ..Errand::default()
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
