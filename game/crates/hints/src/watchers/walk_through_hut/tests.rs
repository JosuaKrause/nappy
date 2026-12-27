//! The hut's thought, on the drawn street: she walks right and a door she may walk through stands ahead.

use super::*;
use crate::testing::{Ground, frame};
use base::Vec2;
use ports::GuardNow;
use rows::EventDef;

struct Walk {
    ground: Ground,
    watcher: WalkThroughHut,
    door: EventId,
}

impl Walk {
    fn new() -> Self {
        let mut ground = Ground::new();
        let her = ground.walk(0, 2);
        ground.look_from(her);
        let row = ground.row(EventDef::detains_again);
        let door = ground.stand(&row, ground.walk(0, 6), 0.0);
        let mut watcher = WalkThroughHut::default();
        ground.ask(|ask| watcher.begin_walk(ask));
        Self {
            ground,
            watcher,
            door,
        }
    }

    fn ask(&mut self, heading: Vec2) -> bool {
        let at = self.ground.walk(0, 2);
        let watcher = &mut self.watcher;
        self.ground
            .ask(|ask| watcher.asks(ask, &frame(1, at, heading)))
    }

    fn shown(&mut self) {
        let watcher = &mut self.watcher;
        self.ground.ask(|ask| watcher.shown(ask));
    }

    fn thing(&mut self) -> Option<EventId> {
        let watcher = &self.watcher;
        self.ground.ask(|ask| watcher.thing(ask))
    }

    fn is_obsolete(&mut self) -> bool {
        let watcher = &mut self.watcher;
        self.ground
            .ask(|ask| watcher.is_obsolete(ask, &frame(2, Vec2::ZERO, Vec2::RIGHT)))
    }

    fn comes_back(&mut self, heading: Vec2) -> bool {
        let at = self.ground.walk(0, 2);
        let watcher = &mut self.watcher;
        self.ground
            .ask(|ask| watcher.comes_back(ask, &frame(2, at, heading)))
    }

    fn chat(&mut self) {
        self.ground.events.list[0].guard = Some(GuardNow {
            is_a_boom: false,
            is_raised: false,
            moved_at: 0.0,
            detains_her: false,
            detains_again: true,
            inspects_her: false,
            is_chatting: false,
            has_chatted: true,
            is_warning: false,
            is_gone: false,
            detain_distance: 0.0,
            detains_for: 0.0,
            feet: Vec2::ZERO,
        });
    }
}

#[test]
fn a_door_on_her_way_is_asked_about_as_its_picture_and_its_name_once() {
    let mut walk = Walk::new();
    assert!(walk.ask(Vec2::RIGHT));
    let row = walk.ground.row(EventDef::detains_again);
    assert_eq!(walk.watcher.subject(), Some(Subject::Badge(row.picture())));
    assert!(!walk.watcher.called().is_empty());
    assert_eq!(walk.watcher.called(), row.thought().called_as());
    assert_eq!(walk.thing(), None, "nothing stands yet");
    walk.shown();
    assert_eq!(walk.thing(), Some(walk.door));
    assert!(!walk.ask(Vec2::RIGHT), "met");
    let watcher = &mut walk.watcher;
    walk.ground.ask(|ask| watcher.begin_walk(ask));
    assert!(walk.ask(Vec2::RIGHT), "a new walk meets it afresh");
}

#[test]
fn every_door_in_view_as_it_goes_up_is_met() {
    let mut walk = Walk::new();
    let row = walk.ground.row(EventDef::detains_again);
    walk.ground.stand(&row, walk.ground.walk(0, 8), 0.0);
    assert!(walk.ask(Vec2::RIGHT));
    walk.shown();
    assert!(!walk.ask(Vec2::RIGHT));
}

#[test]
fn a_door_not_on_her_way_or_that_has_held_her_or_with_no_picture_asks_nothing() {
    let mut walk = Walk::new();
    assert!(!walk.ask(Vec2::LEFT), "behind her");
    walk.chat();
    assert!(!walk.ask(Vec2::RIGHT), "it has held her");
    let mut walk = Walk::new();
    walk.ground.events.ids.clear();
    let row = walk.ground.row(|row| !row.detains_again());
    walk.ground.stand(&row, walk.ground.walk(0, 6), 0.0);
    assert!(!walk.ask(Vec2::RIGHT), "no door");
}

#[test]
fn it_is_obsolete_once_the_door_is_out_of_view_or_has_held_her() {
    let mut walk = Walk::new();
    assert!(walk.ask(Vec2::RIGHT));
    walk.shown();
    assert!(!walk.is_obsolete());
    assert!(walk.comes_back(Vec2::RIGHT));
    assert!(!walk.comes_back(Vec2::LEFT), "her back to it");
    walk.ground.look_from(walk.ground.walk(0, 40));
    assert!(walk.is_obsolete());
    assert!(!walk.comes_back(Vec2::RIGHT));
    walk.ground.look_from(walk.ground.walk(0, 2));
    walk.chat();
    assert!(walk.is_obsolete());
    let mut walk = Walk::new();
    assert!(walk.ask(Vec2::RIGHT));
    walk.shown();
    walk.ground.events.ids.clear();
    walk.ground.events.list.clear();
    assert!(walk.is_obsolete());
    assert_eq!(walk.thing(), None);
}

#[test]
fn a_thing_that_is_no_door_is_not_walked_through() {
    let mut walk = Walk::new();
    walk.ground.events.ids.clear();
    walk.ground.events.list.clear();
    let row = walk
        .ground
        .row(|row| !row.detains_again() && row.thought().raises());
    walk.ground.stand(&row, walk.ground.walk(0, 6), 0.0);
    assert!(!walk.ask(Vec2::RIGHT));
}
