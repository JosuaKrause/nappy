//! **The log changes nothing.** All that a walk is lent is, after a walk that was watched and written down, what it was
//! before, to the bit; the log takes nothing of the store but its own names, and of the page only its lines' pictures.
//!
//! What a part is lent here is a shared borrow, so the compiler rules out every plain write; what this holds is that
//! nothing asked of it changes it from inside. That the whole game plays the same with the log as without is the root's
//! to hold, on two walks of the same steps.

use crate::testing::{Rig, Routes, Walking, at};
use crate::{Keeping, session};
use base::{BabyState, Cell, DayResult, Vec2};
use facts::EventPlan;
use ports::{Alert, DaysPlans, EventNow, FakeStore, Store, Told};

/// A day with something for every watch.
fn busy() -> Rig {
    let mut rig = Rig::new();
    rig.gives(3.0, 2.0);
    rig.routes = Some(Routes {
        corridor: vec![Cell::new(8, 3)],
        branches: vec![1],
        cells: vec![Cell::new(0, 0)],
    });
    rig.contact = Some(at(9, 4));
    let def = rig.rows.all()[0].clone();
    let plan = rig.plans.add(EventPlan::new(&def, at(9, 4), &[]));
    let mut event = EventNow::standing(&def, at(9, 4));
    event.reach.heard = 500.0;
    event.is.pursuing = true;
    let id = rig.events.stand(event);
    rig.events.of_plans = vec![(plan, id)];
    rig
}

/// Every part of what is lent, as its own words say it, which say a float by all its digits.
fn lent(rig: &Rig) -> String {
    format!("{rig:?}")
}

#[test]
fn a_walk_watched_and_written_down_leaves_all_that_it_is_lent_as_it_was() {
    let mut walk = Walking::on(busy());
    session::picture_asked(&mut walk.book, "here", &mut walk.page);
    let mut store = FakeStore::default();
    store.write("the save", "day 4");
    let mut keeping = Keeping::open(&store);
    let places = [at(8, 3), at(2, 3), at(2, 6), at(11, 2), at(8, 4)];
    for (turn, place) in places.into_iter().enumerate() {
        walk.rig.her.place = place;
        walk.rig.her.velocity = Vec2::new(if turn % 2 == 0 { 90.0 } else { -90.0 }, 0.0);
        walk.rig.her.run_excess = 1.0;
        walk.rig.her.alert = Alert::Now;
        walk.rig.baby.excitement = 90.0;
        let before = lent(&walk.rig);
        let told = [
            Told::ReturnBegan,
            Told::BabyStateChanged(BabyState::Awake),
            Told::CrowdBumped(place, None),
            Told::CarNearMiss(place, 1.0),
        ];
        for _ in 0..15 {
            walk.step_told(0.1, &told);
            walk.rig.day.seconds_left += 0.1;
        }
        assert_eq!(lent(&walk.rig), before, "the steps at {place:?}");
        let lines = walk.book.take_lines();
        assert!(!lines.is_empty());
        keeping.keep(&mut store, &lines);
    }
    let before = lent(&walk.rig);
    walk.end(DayResult::LostHardFail, "car", "It never slowed down.");
    keeping.keep(&mut store, &walk.book.take_lines());
    assert_eq!(lent(&walk.rig), before, "the day's end and its picture");
    assert!(walk.page.counts.is_empty() && walk.page.start.is_empty());
    assert_eq!(store.read("the save").as_deref(), Some("day 4"));
    let others = store.0.iter().filter(|(key, _)| key != "the save");
    assert!(others.clone().count() > 0);
    assert!(
        others
            .map(|(key, _)| key)
            .all(|key| key.starts_with("nappy-log-"))
    );
}
