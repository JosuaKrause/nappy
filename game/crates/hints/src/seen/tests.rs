//! What she has seen ahead and the case each thing is to her way, on the drawn street: she walks right along its
//! upper sidewalk and the things stand where a test puts them.

use super::*;
use crate::{
    frame::HintFrame,
    testing::{Ground, JUNCTION, frame},
};
use base::{Cell, Rect, Vec2};
use ports::EventPhase;
use rows::EventDef;

/// A noise above the walking decay, and how far it reaches: her own sidewalk and not the far one.
const LOUD: f64 = 20.0;
const NEAR: f64 = 70.0;

fn avoided(row: &EventDef) -> bool {
    row.thought().raises() && !row.thought().may_be_crossed_for() && !row.detains_again()
}

fn crossed(row: &EventDef) -> bool {
    row.thought().raises() && row.thought().may_be_crossed_for() && !row.detains_again()
}

fn mute(row: &EventDef) -> bool {
    !row.thought().raises() && !row.detains_again() && !row.is_a_boom()
}

struct Walk {
    ground: Ground,
    things: SeenThings,
    crossings: NearestCrossing,
    tick: u64,
}

impl Walk {
    fn on(mut ground: Ground) -> Self {
        let her = ground.walk(0, 2);
        ground.look_from(her);
        Self {
            ground,
            things: SeenThings::default(),
            crossings: NearestCrossing::default(),
            tick: 0,
        }
    }

    fn new() -> Self {
        Self::on(Ground::new())
    }

    fn her(&self) -> Vec2 {
        self.ground.walk(0, 2)
    }

    fn stand(&mut self, kind: fn(&EventDef) -> bool, at: Vec2, solid: f64) -> EventId {
        let row = self.ground.row(kind);
        self.ground.stand(&row, at, solid)
    }

    fn loud(&mut self, kind: fn(&EventDef) -> bool, at: Vec2) -> EventId {
        let id = self.stand(kind, at, 0.0);
        self.ground.noisy(id, LOUD, NEAR);
        id
    }

    fn step(&mut self, frame: HintFrame) {
        let around = self.ground.around();
        self.things.look(&around, &mut self.crossings, &frame);
    }

    /// A step of `seconds` with her at `at` facing `heading`.
    fn walk(&mut self, at: Vec2, heading: Vec2, seconds: f64) {
        self.tick += 1;
        let mut next = frame(self.tick, at, heading);
        next.delta = seconds;
        self.step(next);
    }

    /// A step long enough for a fresh look, walking right from where she starts.
    fn look(&mut self) {
        let her = self.her();
        self.walk(her, Vec2::RIGHT, 0.2);
    }

    fn found(&self) -> Option<Rc<SeenThing>> {
        self.things.nearest(&self.ground.around())
    }

    fn case(&mut self) -> Option<seen_case::Kind> {
        self.look();
        self.found().map(|thing| thing.case)
    }

    fn still_to_cross_for(&mut self, thing: &SeenThing) -> bool {
        let around = self.ground.around();
        is_still_to_cross_for(&around, &mut self.crossings, thing)
    }

    fn event(&mut self, id: EventId) -> &mut ports::EventNow {
        self.ground
            .events
            .list
            .iter_mut()
            .find(|event| event.id == id)
            .expect("stood")
    }

    /// Moves a thing: its place, its body and what it draws.
    fn move_to(&mut self, id: EventId, at: Vec2) {
        let event = self.event(id);
        event.place = at;
        event.body_place = at;
        event.drawn = Rect::at(at - Vec2::new(8.0, 8.0), Vec2::new(16.0, 16.0));
    }
}

#[test]
fn nothing_is_offered_before_her_first_step() {
    let mut walk = Walk::new();
    walk.loud(avoided, walk.ground.walk(0, 6));
    walk.tick += 1;
    let mut standing = frame(walk.tick, walk.her(), Vec2::RIGHT);
    standing.walking = false;
    walk.step(standing);
    assert!(walk.found().is_none());
    walk.look();
    assert!(walk.found().is_some(), "after her own first step");
}

#[test]
fn a_loud_thing_on_her_sidewalk_is_to_keep_away_from_and_one_that_may_be_is_to_cross_for() {
    for (kind, case) in [
        (avoided as fn(&EventDef) -> bool, seen_case::Kind::KeepAway),
        (crossed, seen_case::Kind::Cross),
    ] {
        let mut walk = Walk::new();
        let id = walk.loud(kind, walk.ground.walk(0, 6));
        walk.look();
        let found = walk.found().expect("named");
        assert_eq!((found.id, found.case), (id, case));
        assert_eq!(found.called(), found.row.thought().called_as());
        assert!(!found.called().is_empty());
    }
}

#[test]
fn a_quiet_thing_and_one_whose_row_declares_no_thought_are_not_named() {
    let mut walk = Walk::new();
    let id = walk.stand(avoided, walk.ground.walk(0, 6), 0.0);
    walk.ground
        .noisy(id, tuning::EXCITEMENT_DECAY_WALKING, NEAR);
    assert_eq!(walk.case(), None, "no louder than walking calms her");
    let mut walk = Walk::new();
    walk.loud(mute, walk.ground.walk(0, 6));
    assert_eq!(walk.case(), None);
}

#[test]
fn nothing_across_the_street_is_named_however_loud() {
    let mut walk = Walk::new();
    let id = walk.stand(avoided, walk.ground.walk(1, 6), 0.0);
    walk.ground.noisy(id, LOUD, 1000.0);
    assert_eq!(walk.case(), None);
}

#[test]
fn a_thing_partly_in_view_is_not_named_however_long_it_stands() {
    let mut walk = Walk::new();
    let at = walk.ground.walk(0, 6);
    walk.loud(avoided, at);
    // The picture's right edge cuts the thing's middle.
    walk.ground.look_from(Vec2::new(at.x() - 320.0, at.y()));
    for _ in 0..3 {
        assert_eq!(walk.case(), None);
    }
    walk.ground.look_from(walk.her());
    assert!(walk.case().is_some());
}

#[test]
fn a_thing_she_no_longer_sees_ahead_is_not_offered_before_the_next_look() {
    let mut walk = Walk::new();
    let id = walk.loud(avoided, walk.ground.walk(0, 6));
    walk.look();
    assert!(walk.found().is_some());
    // Out of the picture, with no new look.
    walk.ground.look_from(walk.ground.walk(0, 40));
    assert!(walk.found().is_none());
    walk.ground.look_from(walk.her());
    assert!(walk.found().is_some());
    // Her back to it, between two looks: a look keeps what it found, the question does not offer it.
    let her = walk.her();
    walk.walk(her, Vec2::LEFT, 0.01);
    assert!(walk.found().is_none());
    walk.look();
    assert!(walk.found().is_some());
    walk.event(id).phase = EventPhase::Gone;
    assert!(walk.found().is_none(), "a thing that is gone");
    walk.event(id).phase = EventPhase::Leaving;
    assert!(walk.found().is_none(), "nor one on its way out");
}

#[test]
fn only_what_is_ahead_is_named_and_the_nearest_first() {
    let mut walk = Walk::new();
    walk.loud(avoided, walk.ground.walk(0, 0));
    assert_eq!(walk.case(), None, "behind her");
    let far = walk.loud(avoided, walk.ground.walk(0, 9));
    let near = walk.loud(avoided, walk.ground.walk(0, 6));
    walk.look();
    assert_eq!(walk.found().map(|thing| thing.id), Some(near));
    walk.things.spend(near);
    assert_eq!(walk.found().map(|thing| thing.id), Some(far));
    walk.things.spend(far);
    assert!(walk.found().is_none(), "each thing is spoken for once");
    walk.things.give_back(near);
    assert_eq!(walk.found().map(|thing| thing.id), Some(near));
}

#[test]
fn a_new_walk_forgets_what_was_seen_and_spoken_for() {
    let mut walk = Walk::new();
    let id = walk.loud(avoided, walk.ground.walk(0, 6));
    walk.look();
    walk.things.spend(id);
    walk.things.begin_walk();
    assert!(walk.found().is_none(), "nothing seen");
    walk.look();
    assert!(walk.found().is_some(), "and nothing spent");
}

#[test]
fn she_looks_ten_times_a_second_and_at_once_as_she_turns_to_another_line() {
    let mut walk = Walk::new();
    walk.look();
    walk.loud(avoided, walk.ground.walk(0, 6));
    let her = walk.her();
    walk.walk(her, Vec2::RIGHT, 0.05);
    assert!(walk.found().is_none(), "no look yet");
    walk.walk(her, Vec2::RIGHT, 0.06);
    assert!(walk.found().is_some());
    // Turned to face down the screen and back: looked afresh on each of those ticks.
    walk.walk(her, Vec2::DOWN, 0.001);
    assert!(walk.found().is_none());
    walk.walk(her, Vec2::RIGHT, 0.001);
    assert!(walk.found().is_some());
}

#[test]
fn one_step_is_looked_at_once() {
    let mut walk = Walk::new();
    walk.look();
    walk.loud(avoided, walk.ground.walk(0, 6));
    let mut same = frame(walk.tick, walk.her(), Vec2::RIGHT);
    same.delta = 1.0;
    walk.step(same);
    assert!(walk.found().is_none());
}

#[test]
fn what_she_walks_away_from_at_a_slant_is_not_named() {
    let out = Vec2::new(0.8, 0.6);
    let into_the_houses = Vec2::new(0.8, -0.6);
    for (heading, named) in [(out, false), (into_the_houses, true), (Vec2::RIGHT, true)] {
        let mut walk = Walk::new();
        walk.loud(avoided, walk.ground.walk(0, 8));
        let her = walk.her();
        walk.walk(her, heading, 0.2);
        assert_eq!(walk.found().is_some(), named, "heading {heading:?}");
    }
}

#[test]
fn a_body_from_the_road_that_reaches_her_sidewalk_is_on_her_side() {
    for (deep, named) in [(120.0, true), (16.0, false)] {
        let mut walk = Walk::new();
        let road = (walk.ground.walk(0, 6) + walk.ground.walk(1, 6)) * 0.5;
        let id = walk.stand(avoided, road, deep);
        walk.ground.noisy(id, LOUD, 200.0);
        assert_eq!(walk.case().is_some(), named, "a body {deep} across");
    }
}

#[test]
fn a_thing_on_open_ground_beside_her_sidewalk_is_on_her_side_and_one_behind_a_wall_is_not() {
    for (ground, named) in [(Ground::with_a_square(), true), (Ground::new(), false)] {
        let beside = ground.at(ground.tile(0, 6, 0) + Cell::new(0, -2));
        let mut walk = Walk::on(ground);
        let id = walk.stand(crossed, beside, 0.0);
        walk.ground.noisy(id, LOUD, 130.0);
        walk.look();
        let found = walk.found();
        assert_eq!(found.is_some(), named);
        if let Some(found) = found {
            assert_eq!(found.case, seen_case::Kind::Cross);
            assert!(walk.still_to_cross_for(&found), "and stays so");
        }
    }
}

#[test]
fn a_thing_in_the_box_on_her_way_is_judged_on_the_sidewalk_she_walks() {
    let mut walk = Walk::new();
    let end = walk.ground.lattice.box_rect(JUNCTION + Cell::RIGHT);
    let row = walk.ground.tile(0, 0, 0).y;
    let at = walk.ground.at(Cell::new(end.position.x + 1, row));
    let her = at - Vec2::new(128.0, 0.0);
    walk.ground.look_from(her);
    walk.loud(avoided, at);
    walk.walk(her, Vec2::RIGHT, 0.2);
    assert!(walk.found().is_some());
    let mut walk = Walk::new();
    walk.ground.look_from(her);
    // In the middle of the box, on no sidewalk.
    let at = walk.ground.at(Cell::new(end.position.x + 3, row));
    walk.loud(crossed, at);
    walk.walk(her - Vec2::new(64.0, 0.0), Vec2::RIGHT, 0.2);
    assert_eq!(
        walk.found().map(|thing| thing.case),
        Some(seen_case::Kind::Cross)
    );
}

#[test]
fn crossing_is_no_answer_past_a_body_that_leaves_no_room_across_or_with_no_crosswalk() {
    for (size, case) in [
        (64.0, seen_case::Kind::KeepAway),
        (6.0, seen_case::Kind::Cross),
    ] {
        let mut walk = Walk::new();
        walk.loud(crossed, walk.ground.walk(0, 6));
        walk.stand(mute, walk.ground.walk(1, 6), size);
        assert_eq!(walk.case(), Some(case), "a body {size} wide across");
    }
    let mut walk = Walk::on(Ground::without_crossings());
    walk.loud(crossed, walk.ground.walk(0, 6));
    assert_eq!(walk.case(), Some(seen_case::Kind::KeepAway));
}

#[test]
fn crossing_is_no_answer_where_a_walk_past_across_would_raise_her_meter() {
    let mut walk = Walk::new();
    let id = walk.stand(crossed, walk.ground.walk(0, 6), 0.0);
    walk.ground.noisy(id, LOUD, 1000.0);
    assert_eq!(walk.case(), Some(seen_case::Kind::KeepAway));
}

#[test]
fn a_thing_to_cross_for_stops_being_one_as_it_quiets_is_walled_in_across_or_goes() {
    let sorted = || {
        let mut walk = Walk::new();
        let id = walk.loud(crossed, walk.ground.walk(0, 6));
        walk.look();
        let thing = walk.found().expect("to cross for");
        assert!(walk.still_to_cross_for(&thing));
        (walk, id, thing)
    };
    let (mut walk, id, thing) = sorted();
    walk.move_to(id, walk.ground.walk(0, 8));
    assert!(
        walk.still_to_cross_for(&thing),
        "it walks on along her sidewalk"
    );
    let (mut walk, id, thing) = sorted();
    walk.move_to(id, walk.ground.walk(1, 6));
    assert!(!walk.still_to_cross_for(&thing), "gone over");
    let (mut walk, _, thing) = sorted();
    walk.ground.events.noise.clear();
    assert!(!walk.still_to_cross_for(&thing), "quiet");
    let (mut walk, _, thing) = sorted();
    walk.ground.close(&[walk.ground.tile(1, 7, 0)]);
    assert!(!walk.still_to_cross_for(&thing), "shut across");
    let (mut walk, id, thing) = sorted();
    walk.move_to(
        id,
        walk.ground.at(walk.ground.tile(0, 6, 0) + Cell::new(0, -3)),
    );
    assert!(!walk.still_to_cross_for(&thing), "off her street");
    let (mut walk, id, thing) = sorted();
    walk.event(id).phase = EventPhase::Gone;
    assert!(!walk.still_to_cross_for(&thing), "gone");
}

#[test]
fn a_thought_that_waited_is_named_again_only_while_a_look_names_it_the_same() {
    let mut walk = Walk::new();
    walk.loud(crossed, walk.ground.walk(0, 6));
    walk.look();
    let thing = walk.found().expect("named");
    walk.things.spend(thing.id);
    assert!(walk.things.is_still_named(&walk.ground.around(), &thing));
    // Crossing shut: the look names it another case.
    walk.ground.close(&[walk.ground.tile(1, 7, 0)]);
    walk.look();
    assert!(!walk.things.is_still_named(&walk.ground.around(), &thing));
}

#[test]
fn the_leave_to_cross_holds_on_the_way_over_and_ends_once_over_or_once_the_thing_is_behind() {
    let start = || {
        let mut walk = Walk::new();
        let id = walk.loud(crossed, walk.ground.walk(0, 6));
        walk.look();
        let thing = walk.found().expect("named");
        let her = walk.her();
        walk.things.give_leave(thing, her);
        (walk, id)
    };
    let sent = |walk: &mut Walk, at: Vec2, heading: Vec2| {
        walk.tick += 1;
        let around = walk.ground.around();
        walk.things
            .sent_her_across(&around, &frame(walk.tick, at, heading))
    };
    let (mut walk, _) = start();
    let road = (walk.ground.walk(0, 4) + walk.ground.walk(1, 4)) * 0.5;
    let (her, over) = (walk.her(), walk.ground.walk(1, 4));
    assert!(!sent(&mut walk, her, Vec2::RIGHT), "not yet on the road");
    assert!(sent(&mut walk, road, Vec2::DOWN));
    assert!(!sent(&mut walk, road, Vec2::RIGHT), "along the road");
    assert!(!sent(&mut walk, over, Vec2::DOWN), "over");
    assert!(!sent(&mut walk, road, Vec2::DOWN), "one crossing only");
    let (mut walk, id) = start();
    let beyond = walk.ground.walk(0, 8);
    assert!(!sent(&mut walk, beyond, Vec2::RIGHT), "it is behind her");
    walk.move_to(id, walk.ground.walk(0, 12));
    assert!(!sent(&mut walk, road, Vec2::DOWN), "and the leave is gone");
    let (mut walk, id) = start();
    walk.event(id).phase = EventPhase::Gone;
    assert!(!sent(&mut walk, her, Vec2::RIGHT));
    assert!(!sent(&mut walk, road, Vec2::DOWN), "its thing is gone");
}

#[test]
fn a_door_is_on_her_way_only_seen_whole_ahead_on_her_sidewalk() {
    let mut walk = Walk::new();
    let id = walk.stand(EventDef::detains_again, walk.ground.walk(0, 6), 0.0);
    let other = walk.stand(EventDef::detains_again, walk.ground.walk(1, 6), 0.0);
    let her = walk.her();
    let asks = |walk: &Walk, id: EventId, heading: Vec2| {
        let around = walk.ground.around();
        let door = around.event(id).expect("there");
        is_a_door_on_her_way(&around, door, &frame(1, her, heading))
    };
    assert!(asks(&walk, id, Vec2::RIGHT));
    assert!(!asks(&walk, other, Vec2::RIGHT), "the other sidewalk's");
    assert!(!asks(&walk, id, Vec2::LEFT), "her back to it");
    assert!(!asks(&walk, id, Vec2::DOWN), "facing across");
    assert!(!asks(&walk, id, Vec2::new(0.7, 0.72)), "leaving it behind");
    let at = walk.ground.walk(0, 6);
    walk.ground.look_from(Vec2::new(at.x() - 320.0, at.y()));
    assert!(!asks(&walk, id, Vec2::RIGHT), "half seen");
}

#[test]
fn what_stands_past_where_the_route_turns_off_is_not_named() {
    for (routed, named) in [(false, true), (true, false)] {
        let mut walk = Walk::new();
        if routed {
            walk.ground.lay_route(true, false);
        }
        // The route comes right to left along this street and turns up at its box: she walks left through the box,
        // and the thing stands in the street past it, straight on.
        let end = walk.ground.lattice.box_rect(JUNCTION);
        let row = walk.ground.tile(0, 0, 0).y;
        let her = walk.ground.at(Cell::new(end.end().x - 2, row));
        let at = walk.ground.at(Cell::new(end.position.x - 2, row));
        walk.ground.look_from((her + at) * 0.5);
        walk.loud(avoided, at);
        walk.walk(her, Vec2::LEFT, 0.2);
        assert_eq!(walk.found().is_some(), named, "with a route: {routed}");
    }
}

#[test]
fn what_she_did_not_see_at_a_look_waits_for_the_next_one() {
    for cut in [true, false] {
        let mut walk = Walk::new();
        let at = walk.ground.walk(0, 6);
        walk.loud(avoided, at);
        if cut {
            // Partly in view.
            walk.ground.look_from(Vec2::new(at.x() - 320.0, at.y()));
            walk.look();
        } else {
            // Behind her.
            walk.walk(
                walk.ground.walk(0, 6) + Vec2::new(20.0, 0.0),
                Vec2::RIGHT,
                0.2,
            );
        }
        walk.ground.look_from(walk.her());
        walk.walk(walk.her(), Vec2::RIGHT, 0.01);
        assert!(walk.found().is_none());
    }
}

#[test]
fn a_new_walk_waits_for_her_first_step_again_and_drops_the_leave() {
    let mut walk = Walk::new();
    walk.loud(crossed, walk.ground.walk(0, 6));
    walk.look();
    let thing = walk.found().expect("named");
    walk.things.give_leave(thing, walk.her());
    walk.things.begin_walk();
    walk.tick += 1;
    let mut standing = frame(walk.tick, walk.her(), Vec2::RIGHT);
    standing.walking = false;
    walk.step(standing);
    assert!(walk.found().is_none());
    let road = (walk.ground.walk(0, 4) + walk.ground.walk(1, 4)) * 0.5;
    let around = walk.ground.around();
    assert!(
        !walk
            .things
            .sent_her_across(&around, &frame(99, road, Vec2::DOWN))
    );
}

#[test]
fn the_leave_ends_once_she_is_farther_than_a_crosswalk_is_looked_for() {
    let mut walk = Walk::new();
    walk.loud(crossed, walk.ground.walk(0, 6));
    walk.look();
    let thing = walk.found().expect("named");
    walk.things.give_leave(thing, walk.her());
    let road = (walk.ground.walk(0, 4) + walk.ground.walk(1, 4)) * 0.5;
    let far = walk.her() - Vec2::new(3000.0, 0.0);
    let around = walk.ground.around();
    walk.things
        .end_the_leave(&around, &frame(98, far, Vec2::LEFT));
    assert!(
        !walk
            .things
            .sent_her_across(&around, &frame(99, road, Vec2::DOWN))
    );
}

#[test]
fn a_door_ahead_that_her_slant_leads_past_is_not_on_her_way() {
    let mut walk = Walk::new();
    let id = walk.stand(EventDef::detains_again, walk.ground.walk(0, 8), 0.0);
    let around = walk.ground.around();
    let door = around.event(id).expect("there");
    assert!(!is_a_door_on_her_way(
        &around,
        door,
        &frame(1, walk.her(), Vec2::new(0.8, 0.6))
    ));
}

#[test]
fn a_thing_she_walks_toward_from_a_junction_box_is_judged_on_the_street_ahead() {
    let mut walk = Walk::new();
    let box_at = walk.ground.lattice.box_rect(JUNCTION);
    let row = walk.ground.tile(0, 0, 0).y;
    let her = walk.ground.at(Cell::new(box_at.position.x + 2, row));
    let at = walk.ground.at(Cell::new(box_at.end().x - 1, row));
    walk.ground.look_from(her);
    walk.loud(avoided, at);
    walk.walk(her, Vec2::RIGHT, 0.2);
    assert_eq!(
        walk.found().map(|thing| thing.case),
        Some(seen_case::Kind::KeepAway)
    );
}

#[test]
fn a_thing_to_cross_for_that_has_grown_loud_across_is_none_even_out_of_sight() {
    let mut walk = Walk::new();
    walk.loud(crossed, walk.ground.walk(0, 6));
    walk.look();
    let thing = walk.found().expect("named");
    walk.ground.events.noise[0].2 = 1000.0;
    walk.ground.look_from(walk.ground.walk(0, 40));
    assert!(!walk.still_to_cross_for(&thing));
}

#[test]
fn a_thing_inside_a_hut_is_not_seen_and_a_large_one_is_plain_when_half_of_it_is() {
    let mut walk = Walk::new();
    let id = walk.loud(avoided, walk.ground.walk(0, 6));
    walk.event(id).is.inside = true;
    assert!(!is_in_sight(&walk.ground.around(), id));
    assert_eq!(walk.case(), None);
    let event = walk.event(id);
    event.is.inside = false;
    let at = event.place;
    for (size, seen) in [(700.0, true), (100.0, false)] {
        let corner = Vec2::new(at.x() - size * 0.5, at.y() - 8.0);
        walk.event(id).drawn = Rect::at(corner, Vec2::new(size, 16.0));
        // The picture ends at the middle of what it draws.
        walk.ground.look_from(Vec2::new(at.x() - 320.0, at.y()));
        let around = walk.ground.around();
        let event = around.event(id).expect("there");
        assert_eq!(around.sees_plainly(event), seen, "{size} wide");
    }
}

#[test]
fn a_thing_on_its_way_out_is_not_in_sight() {
    let mut walk = Walk::new();
    let id = walk.loud(avoided, walk.ground.walk(0, 6));
    assert!(is_in_sight(&walk.ground.around(), id));
    walk.event(id).phase = EventPhase::Leaving;
    assert!(!is_in_sight(&walk.ground.around(), id));
}

#[test]
fn what_stands_on_a_side_streets_sidewalk_above_the_box_is_not_named() {
    let mut walk = Walk::new();
    let box_at = walk.ground.lattice.box_rect(JUNCTION + Cell::RIGHT);
    let row = walk.ground.tile(0, 0, 0).y;
    let at = walk.ground.at(Cell::new(box_at.position.x, row - 2));
    let her = walk.ground.walk(0, 6);
    walk.ground.look_from(her);
    let id = walk.stand(avoided, at, 0.0);
    walk.ground.noisy(id, LOUD, 200.0);
    walk.walk(her, Vec2::RIGHT, 0.2);
    assert!(walk.found().is_none());
}

#[test]
fn a_quarter_turn_makes_her_look_at_once_for_what_is_ahead_now() {
    let mut walk = Walk::new();
    let her = walk.her();
    walk.walk(her, Vec2::DOWN, 0.2);
    walk.loud(avoided, walk.ground.walk(0, 6));
    walk.walk(her, Vec2::RIGHT, 0.001);
    assert!(walk.found().is_some());
}

#[test]
fn the_near_lane_of_the_far_sidewalk_is_not_her_sidewalk() {
    let mut walk = Walk::new();
    let at = walk.ground.at(walk.ground.tile(1, 6, 0));
    let id = walk.stand(avoided, at, 0.0);
    walk.ground.noisy(id, LOUD, 1000.0);
    assert_eq!(walk.case(), None);
}
