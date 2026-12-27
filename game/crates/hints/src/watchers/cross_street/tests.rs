//! Cross the street, on the drawn street: she walks right along its upper sidewalk and a body stands ahead.

use super::*;
use crate::testing::{Ground, frame};
use base::Vec2;
use facts::EventId;
use rows::EventDef;

fn mute(row: &EventDef) -> bool {
    !row.thought().raises() && !row.detains_again() && !row.is_a_boom()
}

struct Walk {
    ground: Ground,
    watcher: CrossStreet,
}

impl Walk {
    fn on(mut ground: Ground) -> Self {
        let her = ground.walk(0, 2);
        ground.look_from(her);
        let mut watcher = CrossStreet::default();
        ground.ask(|ask| watcher.begin_walk(ask));
        Self { ground, watcher }
    }

    fn new() -> Self {
        Self::on(Ground::new())
    }

    /// With a body as wide as the sidewalk ahead of her.
    fn shut() -> Self {
        let mut walk = Self::new();
        walk.body(walk.ground.walk(0, 6), 70.0);
        walk
    }

    fn body(&mut self, at: Vec2, size: f64) -> EventId {
        let row = self.ground.row(mute);
        self.ground.stand(&row, at, size)
    }

    fn her(&self) -> Vec2 {
        self.ground.walk(0, 2)
    }

    fn ask(&mut self, at: Vec2, heading: Vec2) -> bool {
        let watcher = &mut self.watcher;
        self.ground
            .ask(|ask| watcher.asks(ask, &frame(1, at, heading)))
    }

    fn ask_here(&mut self) -> bool {
        let her = self.her();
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

    fn is_obsolete(&mut self, at: Vec2, heading: Vec2) -> bool {
        let watcher = &mut self.watcher;
        self.ground
            .ask(|ask| watcher.is_obsolete(ask, &frame(2, at, heading)))
    }

    fn comes_back(&mut self, at: Vec2, heading: Vec2) -> bool {
        let watcher = &mut self.watcher;
        self.ground
            .ask(|ask| watcher.comes_back(ask, &frame(2, at, heading)))
    }

    fn is_over(&mut self) -> bool {
        let watcher = &mut self.watcher;
        self.ground
            .ask(|ask| watcher.is_over(ask, &frame(2, Vec2::ZERO, Vec2::ZERO)))
    }
}

#[test]
fn a_body_that_leaves_her_no_room_ahead_asks_once_with_the_arrow_across() {
    let mut walk = Walk::shut();
    assert!(walk.ask_here());
    assert_eq!(walk.way(), Way::walk(Cell::DOWN));
    assert_eq!(walk.watcher.across_the_street(), Cell::DOWN);
    assert!(walk.ask_here(), "it asks until it is shown");
    walk.shown();
    assert!(!walk.ask_here(), "once for this body");
    walk.ground.events.ids.clear();
    assert!(!walk.ask_here());
    walk.body(walk.ground.walk(0, 6), 70.0);
    assert!(walk.ask_here(), "armed again once it did not apply");
}

#[test]
fn its_standing_arrow_is_not_read_off_the_street_she_turns_into_at_a_corner() {
    let mut walk = Walk::shut();
    assert!(walk.ask_here());
    walk.shown();
    // The corner square up and right of the box behind her, and a body up the street that leaves it.
    let lattice = std::rc::Rc::clone(&walk.ground.lattice);
    let corner = walk.ground.at(lattice
        .corner_rect(crate::testing::JUNCTION, Cell::new(1, 0))
        .position);
    let up = lattice.street_rect(crate::testing::JUNCTION + Cell::UP, false);
    let right = lattice.sidewalk_bands(up, false)[1];
    let ahead = walk
        .ground
        .now()
        .tile_rect_to_world(base::CellRect::new(
            right.position.x,
            right.end().y - 3,
            right.size.x,
            1,
        ))
        .center();
    walk.body(ahead, 70.0);
    walk.ground.look_from(corner);
    let mut fresh = CrossStreet::default();
    assert!(
        walk.ground
            .ask(|ask| fresh.asks(ask, &frame(1, corner, Vec2::UP))),
        "that street is shut ahead too"
    );
    assert_ne!(walk.ground.ask(|ask| fresh.way(ask)), Way::walk(Cell::DOWN));
    walk.ask(corner, Vec2::UP);
    assert_eq!(walk.way(), Way::walk(Cell::DOWN));
    assert!(!walk.is_over());
}

#[test]
fn from_the_lower_sidewalk_the_arrow_points_up() {
    let mut walk = Walk::new();
    walk.body(walk.ground.walk(1, 6), 70.0);
    let her = walk.ground.walk(1, 2);
    walk.ground.look_from(her);
    assert!(walk.ask(her, Vec2::RIGHT));
    assert_eq!(walk.way(), Way::walk(Cell::UP));
}

#[test]
fn a_body_she_can_pass_one_behind_one_she_does_not_see_and_an_open_sidewalk_ask_nothing() {
    for (along, size, why) in [(6, 8.0, "room beside it"), (0, 70.0, "behind her")] {
        let mut walk = Walk::new();
        walk.body(walk.ground.walk(0, along), size);
        assert!(!walk.ask_here(), "{why}");
    }
    let mut walk = Walk::new();
    assert!(!walk.ask_here(), "nothing there");
    let mut walk = Walk::shut();
    let at = walk.ground.walk(0, 6);
    walk.ground.look_from(Vec2::new(at.x() - 325.0, at.y()));
    assert!(!walk.ask_here(), "less than half of it seen");
    let mut walk = Walk::shut();
    let her = walk.her();
    assert!(!walk.ask(her, Vec2::new(0.6, -0.8)), "not walking along");
}

#[test]
fn a_door_she_may_walk_through_and_a_boom_shut_nothing() {
    let kinds: [fn(&EventDef) -> bool; 2] = [EventDef::detains_again, EventDef::is_a_boom];
    for kind in kinds {
        let mut walk = Walk::new();
        let row = walk.ground.row(kind);
        walk.ground.stand(&row, walk.ground.walk(0, 6), 70.0);
        assert!(!walk.ask_here());
    }
}

#[test]
fn a_far_side_that_is_no_way_or_no_crosswalk_near_asks_nothing() {
    let mut walk = Walk::shut();
    walk.body(walk.ground.walk(1, 6), 70.0);
    assert!(!walk.ask_here(), "shut across too");
    let mut walk = Walk::on(Ground::without_crossings());
    walk.body(walk.ground.walk(0, 6), 70.0);
    assert!(!walk.ask_here());
}

#[test]
fn it_is_not_asked_and_is_obsolete_while_she_crosses() {
    let mut walk = Walk::shut();
    assert!(walk.ask_here());
    walk.shown();
    let her = walk.her();
    let road = (walk.ground.walk(0, 2) + walk.ground.walk(1, 2)) * 0.5;
    let over = walk.ground.walk(1, 2);
    assert!(!walk.is_obsolete(her, Vec2::RIGHT));
    assert!(
        walk.is_obsolete(her, Vec2::DOWN),
        "stepping toward the road"
    );
    assert!(
        !walk.is_obsolete(her, Vec2::new(0.8, 0.6)),
        "a slant is not yet"
    );
    assert!(walk.is_obsolete(road, Vec2::RIGHT), "between the sidewalks");
    assert!(walk.is_obsolete(over, Vec2::UP), "headed back over");
    assert!(!walk.comes_back(road, Vec2::DOWN));
    let mut fresh = Walk::shut();
    let across = fresh.her();
    assert!(!fresh.ask(across, Vec2::DOWN));
}

#[test]
fn it_comes_back_only_while_her_sidewalk_is_still_shut_ahead() {
    let mut walk = Walk::shut();
    assert!(walk.ask_here());
    walk.shown();
    let her = walk.her();
    assert!(walk.comes_back(her, Vec2::RIGHT));
    assert!(!walk.comes_back(her, Vec2::LEFT), "walking away");
    walk.ground.events.ids.clear();
    assert!(!walk.comes_back(her, Vec2::RIGHT), "gone");
}

#[test]
fn the_arrow_is_untrue_once_the_way_across_is_another() {
    let mut walk = Walk::shut();
    assert!(walk.ask_here());
    walk.shown();
    assert!(!walk.is_over());
    let below = walk.ground.walk(1, 2);
    walk.ask(below, Vec2::RIGHT);
    assert!(walk.is_over(), "from the other sidewalk across is up");
    walk.watcher.cloud_down();
}

#[test]
fn from_the_road_it_asks_nothing() {
    let mut walk = Walk::shut();
    let road = (walk.ground.walk(0, 2) + walk.ground.walk(1, 2)) * 0.5;
    assert!(!walk.ask(road, Vec2::RIGHT));
}

#[test]
fn a_body_she_stands_alongside_or_slants_away_from_shuts_nothing() {
    let mut walk = Walk::new();
    walk.body(walk.her() + Vec2::new(3.0, 14.0), 70.0);
    assert!(!walk.ask_here(), "alongside");
    let mut walk = Walk::shut();
    let her = walk.her();
    assert!(!walk.ask(her, Vec2::new(0.8, 0.6)), "walking away from it");
}

#[test]
fn a_body_inside_a_hut_shuts_nothing() {
    let mut walk = Walk::shut();
    walk.ground.events.list[0].is.inside = true;
    assert!(!walk.ask_here());
}

#[test]
fn once_its_cloud_is_down_the_street_she_walks_is_read_as_hers_again() {
    let mut walk = Walk::shut();
    assert!(walk.ask_here());
    walk.shown();
    // A street running down the screen, and its road, level with no part of the first street.
    let down = walk
        .ground
        .lattice
        .street_rect(crate::testing::JUNCTION + Cell::new(0, 2), false);
    let beside = walk.ground.at(down.position + Cell::new(0, 5));
    let road = walk
        .ground
        .at(down.position + Cell::new(down.size.x / 2, 5));
    walk.ask(beside, Vec2::DOWN);
    let stale = walk.is_obsolete(road, Vec2::RIGHT);
    walk.watcher.cloud_down();
    walk.ask(beside, Vec2::DOWN);
    assert!(walk.is_obsolete(road, Vec2::RIGHT), "between its sidewalks");
    assert!(
        !stale,
        "while its cloud stood it was still the first street"
    );
}

#[test]
fn from_the_lane_of_the_road_beside_her_sidewalk_it_asks_nothing() {
    let mut walk = Walk::shut();
    let road = walk.ground.at(walk.ground.tile(0, 2, 1) + Cell::DOWN);
    assert!(!walk.ask(road, Vec2::RIGHT));
}

#[test]
fn a_body_past_where_her_way_ends_shuts_nothing() {
    let mut walk = Walk::new();
    walk.ground
        .close(&[walk.ground.tile(0, 5, 0), walk.ground.tile(0, 5, 1)]);
    walk.body(walk.ground.walk(0, 8), 70.0);
    assert!(!walk.ask_here());
}

#[test]
fn a_body_that_leaves_less_than_her_own_width_shuts_her_sidewalk() {
    let mut walk = Walk::new();
    walk.body(walk.ground.walk(0, 6), 32.0);
    assert!(walk.ask_here());
}

#[test]
fn a_slant_into_the_houses_still_walks_along_the_street() {
    let mut walk = Walk::shut();
    let her = walk.her();
    assert!(walk.ask(her, Vec2::new(0.8, -0.6)));
}

#[test]
fn from_inside_a_junction_box_it_asks_nothing() {
    let mut walk = Walk::shut();
    let middle = walk.ground.walk(0, 0) - Vec2::new(100.0, 0.0);
    walk.ground.look_from(middle + Vec2::new(150.0, 0.0));
    assert!(!walk.ask(middle, Vec2::RIGHT));
}

#[test]
fn a_slant_of_45_degrees_over_the_curb_is_crossing_though_it_runs_along_too() {
    // The body near enough that the slant does not carry her past it.
    let mut walk = Walk::new();
    let near = walk.ground.walk(0, 3);
    walk.body(near, 70.0);
    assert!(walk.ask_here());
    walk.shown();
    let her = walk.her();
    let slant = Vec2::new(1.0, 0.999).normalized();
    assert!(walk.comes_back(her, Vec2::RIGHT));
    assert!(!walk.comes_back(her, slant));
    assert!(walk.is_obsolete(her, slant));
}
