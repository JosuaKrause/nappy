//! The thought about a thing seen, on the drawn street: she walks right along its upper sidewalk and a loud thing
//! stands ahead.

use super::*;
use crate::{
    frame::HintFrame,
    testing::{Ground, frame},
};
use base::Cell;
use facts::WorldMap;
use ports::EventPhase;
use rows::EventDef;

fn avoided(row: &EventDef) -> bool {
    row.thought().raises() && !row.thought().may_be_crossed_for() && !row.detains_again()
}

fn crossed(row: &EventDef) -> bool {
    row.thought().raises() && row.thought().may_be_crossed_for() && !row.detains_again()
}

struct Walk {
    ground: Ground,
    watcher: SeenThingWatcher,
    id: EventId,
    tick: u64,
}

impl Walk {
    fn with(kind: fn(&EventDef) -> bool) -> Self {
        let mut ground = Ground::new();
        let her = ground.walk(0, 2);
        ground.look_from(her);
        let row = ground.row(kind);
        let id = ground.stand(&row, ground.walk(0, 6), 0.0);
        ground.noisy(id, 20.0, 70.0);
        let mut watcher = SeenThingWatcher::default();
        ground.ask(|ask| watcher.begin_walk(ask));
        Self {
            ground,
            watcher,
            id,
            tick: 0,
        }
    }

    fn now(&mut self, at: Vec2, heading: Vec2) -> HintFrame {
        self.tick += 1;
        let mut now = frame(self.tick, at, heading);
        now.delta = 0.2;
        now
    }

    fn ask(&mut self, at: Vec2, heading: Vec2) -> bool {
        let now = self.now(at, heading);
        let watcher = &mut self.watcher;
        self.ground.ask(|ask| watcher.asks(ask, &now))
    }

    fn ask_here(&mut self) -> bool {
        let her = self.ground.walk(0, 2);
        self.ask(her, Vec2::RIGHT)
    }

    fn shown(&mut self) {
        let watcher = &mut self.watcher;
        self.ground.ask(|ask| watcher.shown(ask));
    }

    fn way(&mut self) -> Way {
        let watcher = &self.watcher;
        self.ground.ask(|ask| watcher.way(ask))
    }

    fn thing(&mut self) -> Option<EventId> {
        let watcher = &self.watcher;
        self.ground.ask(|ask| watcher.thing(ask))
    }

    fn is_over(&mut self, at: Vec2, heading: Vec2) -> bool {
        let now = self.now(at, heading);
        let watcher = &mut self.watcher;
        self.ground.ask(|ask| watcher.is_over(ask, &now))
    }

    fn is_obsolete(&mut self, at: Vec2, heading: Vec2) -> bool {
        let now = self.now(at, heading);
        let watcher = &mut self.watcher;
        self.ground.ask(|ask| watcher.is_obsolete(ask, &now))
    }

    fn comes_back(&mut self, at: Vec2, heading: Vec2) -> bool {
        let now = self.now(at, heading);
        let watcher = &mut self.watcher;
        self.ground.ask(|ask| watcher.comes_back(ask, &now))
    }

    /// Asked and shown from where she starts.
    fn up(kind: fn(&EventDef) -> bool) -> Self {
        let mut walk = Self::with(kind);
        assert!(walk.ask_here());
        walk.shown();
        walk
    }
}

#[test]
fn it_is_counted_per_thing_once_a_run_and_shows_its_picture() {
    let mut walk = Walk::with(crossed);
    assert_eq!(walk.watcher.counted_as(), "walk_wide");
    assert!(walk.ask_here());
    let row = walk.ground.row(crossed);
    assert_eq!(walk.watcher.counted_as(), format!("walk_wide/{}", row.id()));
    assert_eq!(walk.watcher.shows_a_run(), 1);
    assert!(walk.watcher.counts_per_thing() && !walk.watcher.every_time());
    assert_eq!(
        walk.watcher.subject(),
        Some(Subject::Thought(row.picture()))
    );
}

#[test]
fn what_stands_carries_its_case_its_thing_and_what_she_calls_it() {
    for (kind, case) in [
        (avoided as fn(&EventDef) -> bool, "keep_away"),
        (crossed, "cross"),
    ] {
        let mut walk = Walk::with(kind);
        assert!(walk.ask_here());
        assert_eq!((walk.watcher.about(), walk.watcher.called()), ("", ""));
        assert_eq!(walk.thing(), None);
        walk.shown();
        let row = walk.ground.row(kind);
        assert_eq!(walk.watcher.about(), case);
        assert_eq!(walk.watcher.called(), row.thought().called_as());
        assert!(!walk.watcher.called().is_empty());
        assert_eq!(walk.thing(), Some(walk.id));
    }
}

#[test]
fn a_thing_to_cross_for_names_the_way_across_or_a_way_back_and_no_other_names_one() {
    let mut walk = Walk::with(crossed);
    let her = walk.ground.walk(0, 2);
    assert!(walk.ask_here());
    assert_eq!(walk.way(), Way::walk(Cell::DOWN));
    // Headed away from the far sidewalk, the thing still ahead: asked before she looks again.
    let mut soon = walk.now(her, Vec2::new(0.7, -0.714));
    soon.delta = 0.01;
    let watcher = &mut walk.watcher;
    walk.ground.ask(|ask| watcher.asks(ask, &soon));
    assert_eq!(walk.way(), Way::back(Cell::DOWN));
    let mut walk = Walk::with(avoided);
    assert!(walk.ask_here());
    assert_eq!(walk.way(), Way::NONE);
}

#[test]
fn it_speaks_of_a_thing_once_until_its_show_is_given_back() {
    let mut walk = Walk::up(crossed);
    assert!(!walk.ask_here(), "spoken for");
    let watcher = &mut walk.watcher;
    walk.ground.ask(|ask| watcher.show_given_back(ask));
    assert!(walk.ask_here());
}

#[test]
fn it_is_obsolete_once_the_thing_is_behind_out_of_view_gone_or_she_has_done_it() {
    for kind in [avoided as fn(&EventDef) -> bool, crossed] {
        let mut walk = Walk::up(kind);
        let her = walk.ground.walk(0, 2);
        let past = walk.ground.walk(0, 8);
        let road = (walk.ground.walk(0, 4) + walk.ground.walk(1, 4)) * 0.5;
        let over = walk.ground.walk(1, 4);
        assert!(!walk.is_obsolete(her, Vec2::RIGHT));
        assert!(walk.is_obsolete(past, Vec2::RIGHT), "behind her");
        assert!(walk.is_obsolete(over, Vec2::DOWN), "she is over");
        let crossing = walk.is_obsolete(road, Vec2::DOWN);
        assert_eq!(
            crossing,
            walk.watcher.about() == "cross",
            "crossing is what only the thing to cross for asks"
        );
        walk.ground.look_from(walk.ground.walk(0, 40));
        assert!(walk.is_obsolete(her, Vec2::RIGHT), "out of view");
        walk.ground.look_from(her);
        walk.ground.events.list[0].phase = EventPhase::Gone;
        assert!(walk.is_obsolete(her, Vec2::RIGHT), "gone");
        assert_eq!(walk.thing(), None);
    }
}

#[test]
fn a_thing_still_ahead_is_not_asked_for_once_she_is_over_on_the_other_side() {
    let mut walk = Walk::with(avoided);
    assert!(walk.ask_here());
    // A moment after the look, so that what it found still stands.
    let mut over = frame(1, walk.ground.walk(1, 2), Vec2::RIGHT);
    over.delta = 0.0;
    over.tick = walk.tick + 1;
    let watcher = &mut walk.watcher;
    assert!(!walk.ground.ask(|ask| watcher.asks(ask, &over)));
    assert!(walk.watcher.candidate.is_some(), "it is still ahead of her");
}

#[test]
fn it_comes_back_only_for_a_thing_she_still_sees_ahead_on_her_side() {
    let mut walk = Walk::up(crossed);
    let her = walk.ground.walk(0, 2);
    assert!(walk.comes_back(her, Vec2::RIGHT));
    walk.ask(her, Vec2::LEFT);
    assert!(!walk.comes_back(her, Vec2::LEFT), "her back to it");
    walk.ask_here();
    walk.ground.look_from(walk.ground.walk(0, 40));
    assert!(!walk.comes_back(her, Vec2::RIGHT), "out of view");
}

#[test]
fn the_arrow_across_is_over_once_crossing_no_longer_answers_and_stays_off() {
    let mut walk = Walk::up(crossed);
    let her = walk.ground.walk(0, 2);
    assert!(!walk.is_over(her, Vec2::RIGHT));
    walk.ground.close(&[walk.ground.tile(1, 7, 0)]);
    let road = (walk.ground.walk(0, 4) + walk.ground.walk(1, 4)) * 0.5;
    assert!(!walk.is_over(road, Vec2::DOWN), "she follows it");
    assert!(walk.is_over(her, Vec2::RIGHT));
    walk.ground.closed.clear();
    walk.ground.close(&[]);
    assert!(walk.is_over(her, Vec2::RIGHT), "off for that cloud");
    let mut walk = Walk::up(avoided);
    walk.ground.events.noise.clear();
    assert!(!walk.is_over(her, Vec2::RIGHT), "it has no arrow");
}

#[test]
fn going_up_it_gives_her_leave_to_cross_and_asking_ends_it() {
    let mut walk = Walk::up(crossed);
    let road = (walk.ground.walk(0, 4) + walk.ground.walk(1, 4)) * 0.5;
    let now = walk.now(road, Vec2::DOWN);
    let around = walk.ground.around();
    let mut things = walk.ground.things.clone();
    assert!(things.sent_her_across(&around, &now));
    // Far off, asking the watcher ends the leave.
    let her = walk.ground.walk(0, 2) - Vec2::new(3000.0, 0.0);
    walk.ask(her, Vec2::LEFT);
    let around = walk.ground.around();
    let mut things = walk.ground.things.clone();
    assert!(!things.sent_her_across(&around, &now));
}

#[test]
fn a_new_show_has_its_arrow_again_and_a_new_walk_forgets_what_was_spoken_for() {
    let mut walk = Walk::up(crossed);
    let her = walk.ground.walk(0, 2);
    walk.ground.close(&[walk.ground.tile(1, 7, 0)]);
    assert!(walk.is_over(her, Vec2::RIGHT));
    walk.ground.closed.clear();
    walk.ground.close(&[]);
    walk.shown();
    assert!(!walk.is_over(her, Vec2::RIGHT));
    let watcher = &mut walk.watcher;
    walk.ground.ask(|ask| watcher.begin_walk(ask));
    assert!(walk.ask_here());
}

#[test]
fn a_thought_to_cross_stands_while_she_walks_on_through_a_junctions_stripes() {
    let mut walk = Walk::up(crossed);
    let box_ahead = walk
        .ground
        .lattice
        .box_rect(crate::testing::JUNCTION + Cell::RIGHT);
    let row = walk.ground.tile(0, 0, 0).y;
    let end = walk.ground.street().end().x;
    // The thing stands on past the side street, and she sees all of the way there.
    let past = walk.ground.at(Cell::new(box_ahead.end().x + 4, row));
    let at = walk
        .ground
        .events
        .list
        .iter_mut()
        .find(|event| event.id == walk.id)
        .expect("the thing");
    at.place = past;
    at.body_place = past;
    at.drawn = base::Rect::at(past - Vec2::new(8.0, 8.0), Vec2::new(16.0, 16.0));
    walk.ground.view.picture =
        base::Rect::at(past - Vec2::new(2000.0, 2000.0), Vec2::new(4000.0, 4000.0));
    let mut stripes = 0;
    for x in end..box_ahead.end().x {
        let tile = Cell::new(x, row);
        let here = walk.ground.at(tile);
        stripes += i32::from(walk.ground.now().is_carriageway(tile));
        assert!(!walk.is_obsolete(here, Vec2::RIGHT), "at {tile:?}");
    }
    assert!(stripes > 0, "she walked over stripes");
}
