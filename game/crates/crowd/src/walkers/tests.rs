//! The rules of what a walker asks: the lines at the huts, the places at a curb, the clear runs, his plan; and a crowd of
//! walkers on the bare streets of a city, over which the body, the walker and the field are held together, since none of
//! them moves anybody by itself.

use super::curb_ground::CurbGrounds;
use super::lane_plan::LanePlan;
use super::{ClearGround, Curbs, Field, Huts, Kit};
use base::{Cell, CellRect, CitySizes, Random, Rect, StreetLattice, TileType, Vec2};
use facts::{CityDraft, CityMap, CityNow, GateId, Moves, Today, TrafficSignals, WorldMap};
use ports::{
    ClearRuns, CrowdBody, CrowdField, CrowdId, CrowdView, Curb, CurbLines, CurbPlace, FakeField,
    FakePastHer, FakeTraffic, FakeWays, HutLines, InLine, MakesBodies, SetDown, Streets, WalkerId,
};
use std::rc::Rc;

/// Sidewalks and roads round blocks of buildings, with no home and no calm ground.
fn bare_streets() -> CityMap {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
    for tile in CellRect::at(Cell::ZERO, lattice.map_tiles()).cells() {
        let at = lattice.offsets_at(tile);
        let is_road = at.x >= 0 && lattice.up().is_road(i64::from(at.x))
            || at.y >= 0 && lattice.across().is_road(i64::from(at.y));
        if is_road {
            draft.set_tile(tile, TileType::Road);
        } else if at.x >= 0 || at.y >= 0 {
            draft.set_tile(tile, TileType::Sidewalk);
        }
    }
    draft.finish()
}

fn walker(number: u32) -> InLine {
    InLine::Walker(WalkerId(number))
}

#[test]
fn a_hut_takes_one_at_a_time_and_every_way_out_gives_it_back() {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let mut huts = Huts::new(&lattice);
    let hut = GateId(0);
    huts.open_for_the_day(&[(hut, Vec2::new(40.0, 500.0))]);
    huts.join(hut, walker(1));
    huts.join(hut, walker(2));
    huts.join(hut, walker(1));
    assert_eq!(huts.committed(hut), 2, "nobody stands in the line twice");
    assert!(!huts.admit(hut, walker(2)), "the first one goes first");
    assert!(huts.admit(hut, walker(1)));
    assert!(!huts.admit(hut, walker(2)), "somebody is inside");
    assert_eq!(huts.committed(hut), 2);
    huts.leave(hut, walker(1));
    assert_eq!(huts.place_of(hut, walker(2)), Some(0));
    huts.leave(hut, walker(2));
    assert_eq!(huts.committed(hut), 0);
}

#[test]
fn a_hut_is_before_whoever_comes_to_it_in_its_lane() {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    let mut huts = Huts::new(&lattice);
    let hut = GateId(0);
    let across = lattice.up().start_px(1) + 20.0;
    huts.open_for_the_day(&[(hut, Vec2::new(across, 500.0))]);
    let ahead = |at: Vec2, reach: f64| huts.in_front_of(hut, at, Vec2::DOWN, reach);
    assert_eq!(ahead(Vec2::new(across, 400.0), 100.0), Some(100.0));
    assert_eq!(ahead(Vec2::new(across, 400.0), 99.0), None, "too far");
    assert_eq!(ahead(Vec2::new(across, 501.0), 100.0), None, "behind him");
    assert_eq!(ahead(Vec2::new(across + 32.0, 450.0), 100.0), Some(50.0));
    assert_eq!(ahead(Vec2::new(across + 33.0, 450.0), 100.0), None);
}

#[test]
fn the_places_at_a_curb_fill_from_the_road_and_are_given_back() {
    let map = bare_streets();
    let grounds = Rc::new(CurbGrounds::new(&map));
    let mut curbs = Curbs::new(&map, &grounds);
    let curb = Curb {
        runs_up: true,
        road: 2,
        street: 3,
        forward: true,
        first_lane: 0,
    };
    let within = grounds.along(true).corner_px();
    let mut take = |who: u32, file: u32| curbs.take(WalkerId(who), curb, file, within);
    assert_eq!(take(1, 0), Some(CurbPlace { row: 0, file: 0 }));
    assert_eq!(take(1, 1), Some(CurbPlace { row: 0, file: 0 }), "his own");
    assert_eq!(take(2, 0), Some(CurbPlace { row: 0, file: 1 }));
    assert_eq!(take(3, 1), Some(CurbPlace { row: 1, file: 1 }));
    assert!(curbs.has_somebody_before(curb, CurbPlace { row: 1, file: 1 }));
    assert!(curbs.has_somebody_behind(curb, CurbPlace { row: 0, file: 1 }));
    curbs.give_back(WalkerId(2));
    assert!(!curbs.has_somebody_before(curb, CurbPlace { row: 1, file: 1 }));
    assert_eq!(
        curbs.take(WalkerId(4), curb, 0, within + 1.0),
        None,
        "while the corner has room nobody lines up behind it, and he has not come to it yet"
    );
}

#[test]
fn a_clear_run_ends_at_the_first_tile_something_stands_on() {
    let map = bare_streets();
    let mut today = Today::new(&map);
    let mut clear = ClearGround::default();
    let lattice = map.lattice();
    let first = Cell::new(lattice.up().start_of(1) as i32, 30);
    let run = |clear: &ClearGround| clear.clear_run(ClearGround::WALKER, first, Cell::DOWN, 9);
    clear.refresh(CityNow {
        map: &map,
        today: &today,
    });
    assert_eq!(run(&clear), 9);
    let owner = facts::BodyOwner::Garbage(0);
    today.obstruct_tiles(owner, &[first + Cell::new(0, 4)], false);
    clear.refresh(CityNow {
        map: &map,
        today: &today,
    });
    assert_eq!(run(&clear), 3, "the tile it stands on is not counted");
    today.release_obstruction(owner);
    clear.refresh(CityNow {
        map: &map,
        today: &today,
    });
    assert_eq!(run(&clear), 9, "what is taken away is clear again");
}

#[test]
fn a_plan_is_cut_and_its_quiet_steps_with_it() {
    let mut plan = LanePlan::default();
    plan.lay(2.0, Vec2::LEFT, 5);
    plan.be_quiet_for(9);
    assert_eq!(plan.go_quietly(Vec2::ZERO), Some(Vec2::new(-2.0, 0.0)));
    plan.cut_to(1);
    assert!(plan.go_quietly(Vec2::ZERO).is_some());
    assert_eq!(plan.go_quietly(Vec2::ZERO), None);
    assert!(!plan.is_laid());
    assert_eq!(plan.take_the_quiet_steps(), 2);
    assert_eq!(plan.take_the_quiet_steps(), 0, "each is told once");
}

/// So many walkers in the streets round `center`, walked for so many steps, all of them in the picture or none.
fn walked(walkers: u32, steps: u32, are_seen: bool) -> Vec<Vec<Vec2>> {
    let map = bare_streets();
    let today = Today::new(&map);
    let city = CityNow {
        map: &map,
        today: &today,
    };
    let kit = Kit::new(&map, &rows::PictureSizes::default());
    let mut curbs = Curbs::new(&map, kit.curb_grounds());
    let mut huts = Huts::new(map.lattice());
    let mut field = Field::new(&map);
    let mut clear = ClearGround::default();
    let (mut traffic, mut moves) = (FakeTraffic::default(), Moves::default());
    let mut lights = TrafficSignals::new(&map);
    let (past_her, ways) = (FakePastHer::default(), FakeWays::default());
    let center = city.world_size() / 2.0;
    field.center_on(city, center);
    clear.refresh(city);
    let everything = Rect::at(Vec2::ZERO, city.world_size()).grow(1000.0);
    let nowhere = Rect::at(Vec2::new(-9000.0, -9000.0), Vec2::ONE);
    let view = CrowdView {
        drawn: if are_seen { everything } else { nowhere },
        ..CrowdView::default()
    };
    let pockets = FakeField(Rect::default());
    let mut day = Random::new(4242);
    let mut bodies: Vec<Box<dyn CrowdBody>> = Vec::new();
    let mut walks = Vec::new();
    for step in 0..=steps {
        moves.keepers.gather(&moves.proposed);
        lights.advance(1.0 / 30.0);
        curbs.a_step_goes_by(city, &lights);
        let inside = field.well_inside();
        let mut streets = Streets {
            traffic: &mut traffic,
            curbs: &mut curbs,
            huts: &mut huts,
            past_her: &past_her,
            turns: &past_her,
            ways: &ways,
            field: &field,
            pockets: &pockets,
            clear: &clear,
            view: &view,
            city,
            lights: &lights,
            moves: &mut moves,
        };
        if step == 0 {
            for number in 0..walkers {
                let down = SetDown::SomewhereInTheField {
                    axis_roll: f64::from(number % 2),
                };
                let id = CrowdId::Walker(WalkerId(number));
                let body = kit.make(id, day.randi(), down, &mut streets);
                bodies.push(body.expect("nobody is refused who is rolled a place"));
            }
        }
        for body in &mut bodies {
            if step > 0 && !body.goes_on_quietly(&mut streets, 1.0 / 30.0, inside) {
                body.step(&mut streets, 1.0 / 30.0);
            }
            streets.traffic.sees(body.now());
        }
        walks.push(bodies.iter().map(|body| body.now().place).collect());
    }
    walks
}

#[test]
#[ignore = "until ports has the body of StandingMotion and the keeper that of Excitement::advance"]
fn walkers_walk_and_stay_on_the_street() {
    let map = bare_streets();
    let today = Today::new(&map);
    let city = CityNow {
        map: &map,
        today: &today,
    };
    let walks = walked(120, 900, true);
    for (step, places) in walks.iter().enumerate() {
        for (who, place) in places.iter().enumerate() {
            let tile = city.world_to_tile(*place);
            assert!(
                city.in_bounds(tile) && city.is_street(tile),
                "walker {who} at step {step} is at {place:?}"
            );
        }
    }
    let has_moved = |who: &usize| walks[0][*who].distance_to(walks[900][*who]) > 100.0;
    let moved = (0..120).filter(has_moved).count();
    assert!(moved > 80, "{moved} of 120 came anywhere in half a minute");
}

/// The rule of the plans: whoever goes on by one stands where he would have stood without.
#[test]
#[ignore = "until ports has the body of StandingMotion and the keeper that of Excitement::advance"]
fn nobody_seen_or_not_walks_another_way_for_it() {
    let (seen, unseen) = (walked(120, 900, true), walked(120, 900, false));
    for (step, (one, other)) in seen.iter().zip(&unseen).enumerate() {
        for (who, (one, other)) in one.iter().zip(other).enumerate() {
            assert_eq!(one, other, "walker {who} at step {step}");
        }
    }
}

/// What a step costs, timed from outside: a release build of the tests, run with `WALKERS`, `STEPS` and, for a picture
/// that has everybody, `SEEN` in the environment, less the same run of no steps.
#[test]
#[ignore = "a figure and no rule"]
fn what_the_steps_of_the_walkers_cost() {
    let read = |name: &str| std::env::var(name).ok().and_then(|word| word.parse().ok());
    let walkers = read("WALKERS").unwrap_or(200);
    let steps = read("STEPS").unwrap_or(0);
    let are_seen = std::env::var("SEEN").is_ok();
    let walks = walked(walkers, steps, are_seen);
    assert_eq!(walks.len(), steps as usize + 1);
}
