use super::*;
use crate::testing::{Ground, JUNCTION, frame};

struct Walking {
    ground: Ground,
    watcher: WayToPark,
}

impl Walking {
    fn new(again: bool) -> Self {
        let mut ground = Ground::new();
        ground.lay_route(false, again);
        let mut watcher = WayToPark::default();
        ground.ask(|ask| watcher.begin_walk(ask));
        Self { ground, watcher }
    }

    /// One step of `seconds` at `at`, looking from there.
    fn step(&mut self, at: Vec2, seconds: f64) -> bool {
        self.ground.look_from(at);
        let mut step = frame(1, at, Vec2::LEFT);
        step.delta = seconds;
        self.ground.ask(|ask| self.watcher.asks(ask, &step))
    }
}

#[test]
fn on_the_doorstep_it_waits_eight_seconds_and_carries_the_routes_step() {
    let mut walk = Walking::new(false);
    let home = walk.ground.walk(0, 8);
    assert!(!walk.step(home, 7.9));
    assert!(walk.step(home, 0.2));
    assert_eq!(
        walk.ground.ask(|ask| walk.watcher.way(ask)),
        Way::walk(Cell::LEFT)
    );
}

#[test]
fn leaving_the_doorstep_first_keeps_it_quiet_and_makes_a_standing_one_obsolete() {
    let mut walk = Walking::new(false);
    let home = walk.ground.walk(0, 8);
    walk.step(home, 1.0);
    let off = home - Vec2::new(40.0, 0.0);
    assert!(!walk.step(off, 9.0));
    let mut walk = Walking::new(false);
    walk.step(home, 1.0);
    assert!(walk.step(home, 9.0));
    walk.ground.ask(|ask| walk.watcher.shown(ask));
    let obsolete = |walk: &mut Walking, at| {
        walk.ground
            .ask(|ask| walk.watcher.is_obsolete(ask, &frame(2, at, Vec2::LEFT)))
    };
    assert!(!obsolete(&mut walk, home));
    assert!(obsolete(&mut walk, off));
}

#[test]
fn it_speaks_again_once_the_park_comes_into_view_and_not_on_a_walk_walked_before() {
    let mut walk = Walking::new(true);
    let home = walk.ground.walk(0, 8) + Vec2::new(3000.0, 0.0);
    assert!(!walk.step(home, 9.0), "day 2 says nothing at the start");
    let park = walk.ground.lattice.block_rect(JUNCTION + Cell::new(0, -2));
    let near = walk
        .ground
        .at(base::Cell::new(park.position.x, park.end().y + 2));
    assert!(walk.step(near, 0.1));
    walk.ground.ask(|ask| walk.watcher.shown(ask));
    walk.watcher.cloud_down();
    assert!(!walk.step(near, 0.1), "once the park was seen");
}

#[test]
fn steps_the_game_leads_her_through_are_no_part_of_the_doorstep() {
    let mut walk = Walking::new(false);
    let home = walk.ground.walk(0, 8);
    let mut led = frame(1, home - Vec2::new(200.0, 0.0), Vec2::LEFT);
    led.led = true;
    led.delta = 9.0;
    assert!(!walk.ground.ask(|ask| walk.watcher.asks(ask, &led)));
    assert!(!walk.step(home, 7.9));
    assert!(
        walk.step(home, 0.2),
        "her own doorstep is where she takes control"
    );
}

#[test]
fn a_step_with_no_route_step_carries_no_arrow() {
    let mut walk = Walking::new(false);
    let home = walk.ground.walk(0, 8);
    walk.step(home, 9.0);
    walk.ground.ask(|ask| walk.watcher.shown(ask));
    walk.ground.route = None;
    walk.step(home, 0.1);
    assert_eq!(walk.ground.ask(|ask| walk.watcher.way(ask)), Way::NONE);
}

#[test]
fn the_doorsteps_cloud_is_not_put_up_again_once_it_is_down() {
    let mut walk = Walking::new(false);
    let home = walk.ground.walk(0, 8) + Vec2::new(3000.0, 0.0);
    assert!(walk.step(home, 9.0));
    walk.ground.ask(|ask| walk.watcher.shown(ask));
    walk.watcher.cloud_down();
    assert!(!walk.step(home, 9.0));
}

#[test]
fn its_standing_cloud_takes_the_arrow_of_each_new_step() {
    assert!(WayToPark::default().stands_again());
}
