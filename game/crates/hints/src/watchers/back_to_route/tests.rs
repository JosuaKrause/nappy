//! The wrong-way bubble on the drawn city, whose lesson route runs right to left along [`Ground::street`] to its
//! junction and up to its park.

use super::*;
use crate::testing::{Ground, JUNCTION, frame};
use facts::WorldMap;

struct Walk {
    ground: Ground,
    watcher: BackToRoute,
    tick: u64,
}

impl Walk {
    fn new() -> Self {
        let mut ground = Ground::new();
        ground.lay_route(false, false);
        let mut watcher = BackToRoute::default();
        ground.ask(|ask| watcher.begin_walk(ask));
        Self {
            ground,
            watcher,
            tick: 0,
        }
    }

    /// A step of `seconds` with her at `at` facing `heading`.
    fn ask(&mut self, at: Vec2, heading: Vec2, seconds: f64) -> bool {
        self.tick += 1;
        let mut now = frame(self.tick, at, heading);
        now.delta = seconds;
        let watcher = &mut self.watcher;
        self.ground.ask(|ask| watcher.asks(ask, &now))
    }

    fn shown(&mut self) {
        let watcher = &mut self.watcher;
        self.ground.ask(|ask| watcher.shown(ask));
    }

    fn way(&mut self) -> Way {
        let watcher = &self.watcher;
        self.ground.ask(|ask| watcher.way(ask))
    }

    fn is_over(&mut self) -> bool {
        let now = frame(self.tick, Vec2::ZERO, Vec2::ZERO);
        let watcher = &mut self.watcher;
        self.ground.ask(|ask| watcher.is_over(ask, &now))
    }

    fn is_obsolete(&mut self) -> bool {
        let now = frame(self.tick, Vec2::ZERO, Vec2::ZERO);
        let watcher = &mut self.watcher;
        self.ground.ask(|ask| watcher.is_obsolete(ask, &now))
    }

    /// On the route, `along` tiles from the junction box: fewer is farther along the lesson.
    fn on(&self, along: i32) -> Vec2 {
        self.ground.walk(0, along)
    }

    /// Off the route, on the street past the next junction, `along` tiles from that box.
    fn off(&self, along: i32) -> Vec2 {
        let street = self
            .ground
            .lattice
            .street_rect(JUNCTION + Cell::RIGHT, true);
        self.ground.at(street.position + Cell::new(along, 0))
    }

    /// Walks her off the route until the bubble asks, and shows it.
    fn go_wrong(&mut self) {
        let off = self.off(3);
        assert!(!self.ask(off, Vec2::RIGHT, 0.5));
        assert!(self.ask(off, Vec2::RIGHT, 0.2));
        self.shown();
    }
}

#[test]
fn walking_the_route_toward_the_park_asks_nothing() {
    let mut walk = Walk::new();
    for along in (0..10).rev() {
        let at = walk.on(along);
        assert!(!walk.ask(at, Vec2::LEFT, 1.0), "{along}");
    }
    assert!(walk.watcher.pre_empts() && walk.watcher.every_time());
}

#[test]
fn walking_the_route_backwards_asks_after_six_tiles_with_the_routes_way() {
    let mut walk = Walk::new();
    for along in 1..=6 {
        let at = walk.on(along);
        assert!(!walk.ask(at, Vec2::RIGHT, 0.1), "{along}: not yet six back");
    }
    let at = walk.on(7);
    assert!(walk.ask(at, Vec2::RIGHT, 0.1));
    walk.shown();
    assert_eq!(walk.way(), Way::back(Cell::LEFT));
    assert_eq!(walk.watcher.about(), "");
}

#[test]
fn off_the_route_asks_only_after_a_moment_and_points_back() {
    let mut walk = Walk::new();
    let off = walk.off(3);
    assert!(!walk.ask(off, Vec2::RIGHT, 0.3), "a corner cut");
    assert!(!walk.ask(off, Vec2::RIGHT, 0.2));
    assert!(walk.ask(off, Vec2::RIGHT, 0.2));
    assert_eq!(walk.way(), Way::back(Cell::LEFT));
    let on = walk.on(4);
    assert!(!walk.ask(on, Vec2::LEFT, 0.1));
    assert!(
        !walk.ask(off, Vec2::RIGHT, 0.3),
        "the moment is counted afresh"
    );
}

#[test]
fn it_is_silent_while_she_already_walks_the_arrows_way() {
    let mut walk = Walk::new();
    let off = walk.off(3);
    walk.ask(off, Vec2::LEFT, 1.0);
    assert!(!walk.ask(off, Vec2::LEFT, 1.0));
    assert!(
        !walk.ask(off, Vec2::new(-0.8, 0.6), 0.1),
        "near enough its way"
    );
    assert!(walk.ask(off, Vec2::new(-0.6, 0.8), 0.1));
}

#[test]
fn one_bubble_each_time_she_goes_wrong() {
    let mut walk = Walk::new();
    walk.go_wrong();
    let farther = walk.off(5);
    assert!(!walk.ask(farther, Vec2::RIGHT, 1.0), "said already");
    let on = walk.on(2);
    walk.ask(on, Vec2::LEFT, 0.1);
    // One step the right way on the route arms it again.
    let on = walk.on(1);
    walk.ask(on, Vec2::LEFT, 0.1);
    let off = walk.off(3);
    walk.ask(off, Vec2::RIGHT, 0.5);
    assert!(walk.ask(off, Vec2::RIGHT, 0.2));
}

#[test]
fn walking_the_route_backwards_is_never_a_shut_way() {
    let mut walk = Walk::new();
    let end = walk.ground.street().size.x - 1;
    let across: Vec<Cell> = [(0, 0), (0, 1), (1, 0), (1, 1)]
        .iter()
        .map(|&(side, lane)| walk.ground.tile(side, end, lane))
        .collect();
    walk.ground.close(&across);
    assert!(is_shut(walk.ground.now(), walk.ground.tile(0, 7, 0)));
    for along in 1..=6 {
        let at = walk.on(along);
        walk.ask(at, Vec2::RIGHT, 0.1);
    }
    let at = walk.on(7);
    assert!(walk.ask(at, Vec2::RIGHT, 0.1));
    walk.shown();
    assert_eq!(walk.watcher.about(), "");
}

#[test]
fn coming_nearer_while_still_off_the_route_does_not_arm_it_again() {
    let mut walk = Walk::new();
    walk.go_wrong();
    for along in [1, 3, 5] {
        let off = walk.off(along);
        assert!(!walk.ask(off, Vec2::RIGHT, 0.7), "{along}: said once");
    }
}

#[test]
fn a_bubble_on_a_shut_street_says_so() {
    let mut walk = Walk::new();
    let street = walk
        .ground
        .lattice
        .street_rect(JUNCTION + Cell::RIGHT, true);
    let across: Vec<Cell> = (0..street.size.y)
        .map(|lane| street.position + Cell::new(8, lane))
        .collect();
    walk.ground.close(&across);
    assert!(
        is_shut(walk.ground.now(), street.position),
        "the street is shut"
    );
    walk.go_wrong();
    assert_eq!(walk.watcher.about(), picture_names::SHUT_WAY);
}

#[test]
fn the_arrow_is_untrue_once_the_way_turns_or_no_walk_back_is_left() {
    let mut walk = Walk::new();
    walk.go_wrong();
    assert!(!walk.is_over());
    let on = walk.on(4);
    walk.ask(on, Vec2::LEFT, 0.1);
    assert!(!walk.is_over(), "she is back and has followed it");
    let mut walk = Walk::new();
    walk.go_wrong();
    // The box past the street leads back by another step.
    let below = walk
        .ground
        .lattice
        .street_rect(JUNCTION + Cell::RIGHT, false)
        .position
        + Cell::new(0, 3);
    let at = walk.ground.at(below);
    walk.ask(at, Vec2::DOWN, 0.7);
    assert!(walk.is_over(), "{:?}", walk.way());
    let mut walk = Walk::new();
    walk.go_wrong();
    let nowhere = walk
        .ground
        .at(walk.ground.lattice.map_tiles() * Cell::new(3, 3));
    walk.ask(nowhere, Vec2::DOWN, 0.1);
    assert!(walk.is_over(), "off the route with no walk back");
}

#[test]
fn it_is_obsolete_once_she_has_walked_the_arrows_way() {
    let mut walk = Walk::new();
    walk.go_wrong();
    assert!(!walk.is_obsolete());
    let start = walk.off(3);
    let farther = start + Vec2::new(20.0, 0.0);
    walk.ask(farther, Vec2::RIGHT, 0.1);
    walk.ask(farther - Vec2::new(7.0, 0.0), Vec2::LEFT, 0.1);
    assert!(!walk.is_obsolete(), "not yet a quarter tile");
    walk.ask(farther - Vec2::new(9.0, 0.0), Vec2::LEFT, 0.1);
    assert!(walk.is_obsolete(), "from her furthest point against it");
}

#[test]
fn beside_the_park_nothing_asks_and_in_it_nothing_more_this_walk() {
    let mut walk = Walk::new();
    let route = walk.ground.route.clone().expect("laid");
    let size = walk.ground.lattice.map_tiles();
    let city = walk.ground.now();
    let tiles = || (0..size.x).flat_map(move |x| (0..size.y).map(move |y| Cell::new(x, y)));
    let beside = tiles()
        .find(|tile| {
            route.is_beside_its_park(*tile)
                && !route.has_in_its_park(city, *tile)
                && !route.runs_over(*tile)
                && city.is_walkable(*tile)
        })
        .expect("ground beside the park off the route");
    let inside = tiles()
        .find(|tile| route.has_in_its_park(city, *tile))
        .expect("the park");
    let beside = walk.ground.at(beside);
    let inside = walk.ground.at(inside);
    assert!(!walk.ask(beside, Vec2::DOWN, 5.0));
    assert!(walk.is_obsolete());
    let off = walk.off(3);
    walk.ask(off, Vec2::RIGHT, 0.1);
    assert!(!walk.is_obsolete());
    assert!(!walk.ask(inside, Vec2::UP, 0.1));
    assert!(walk.is_obsolete());
    assert!(
        !walk.ask(off, Vec2::RIGHT, 5.0),
        "not for the rest of the walk"
    );
    let watcher = &mut walk.watcher;
    walk.ground.ask(|ask| watcher.begin_walk(ask));
    assert!(walk.ask(off, Vec2::RIGHT, 5.0), "the next walk asks again");
}

#[test]
fn with_no_route_there_is_no_bubble() {
    let mut walk = Walk::new();
    walk.ground.route = None;
    let off = walk.off(3);
    assert!(!walk.ask(off, Vec2::RIGHT, 5.0));
    assert!(walk.is_obsolete());
}

#[test]
fn stepping_off_from_beside_the_park_counts_the_moment_afresh() {
    let mut walk = Walk::new();
    let route = walk.ground.route.clone().expect("laid");
    let size = walk.ground.lattice.map_tiles();
    let city = walk.ground.now();
    let beside = (0..size.x)
        .flat_map(|x| (0..size.y).map(move |y| Cell::new(x, y)))
        .find(|tile| {
            route.is_beside_its_park(*tile)
                && !route.has_in_its_park(city, *tile)
                && !route.runs_over(*tile)
                && city.is_walkable(*tile)
        })
        .expect("ground beside the park off the route");
    let beside = walk.ground.at(beside);
    let off = walk.off(3);
    walk.ask(off, Vec2::RIGHT, 0.5);
    walk.ask(beside, Vec2::DOWN, 0.1);
    assert!(!walk.ask(off, Vec2::RIGHT, 0.3));
}

#[test]
fn the_field_is_swept_as_the_walk_is_made_ready_and_again_for_a_new_walk() {
    let mut walk = Walk::new();
    let watcher = &mut walk.watcher;
    walk.ground.ask(|ask| watcher.get_ready(ask));
    let off = walk.off(3);
    let street = walk
        .ground
        .lattice
        .street_rect(JUNCTION + Cell::RIGHT, true);
    let across: Vec<Cell> = (0..street.size.y)
        .map(|lane| street.position + Cell::new(1, lane))
        .collect();
    walk.ground.close(&across);
    walk.ask(off, Vec2::RIGHT, 0.5);
    assert!(
        walk.ask(off, Vec2::RIGHT, 0.5),
        "swept before the street was shut"
    );
    assert_eq!(walk.way(), Way::back(Cell::LEFT));
    let watcher = &mut walk.watcher;
    walk.ground.ask(|ask| watcher.begin_walk(ask));
    walk.ask(off, Vec2::RIGHT, 0.5);
    let asks = walk.ask(off, Vec2::RIGHT, 0.5);
    assert!(!asks || walk.way() != Way::back(Cell::LEFT), "swept anew");
}

#[test]
fn standing_still_on_the_route_after_the_bubble_does_not_arm_it_again() {
    let mut walk = Walk::new();
    for along in 1..=7 {
        let at = walk.on(along);
        walk.ask(at, Vec2::RIGHT, 0.1);
    }
    walk.shown();
    let at = walk.on(7);
    walk.ask(at, Vec2::RIGHT, 0.1);
    let off = walk.off(3);
    walk.ask(off, Vec2::RIGHT, 0.5);
    assert!(!walk.ask(off, Vec2::RIGHT, 0.5));
}
