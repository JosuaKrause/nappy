//! What a day's streets answer: the escape's walk, the streets a fire may be on, and the closures in words.

use super::*;
use crate::EventPlan;
use crate::map::today::drawn::{game_lattice, streets};
use crate::{FoundCorridor, GrownRoutes, ReachabilityGrid};
use base::{Disc, GroundShape, Vec2};
use rows::{BodySpec, EventDraft};
use std::rc::Rc;

/// A body that reaches `radius` from its middle, put down at `at`.
fn body(radius: f64, at: Vec2) -> EventPlan {
    let mut draft = EventDraft::new("", &Rc::new(game_lattice()));
    draft.body = BodySpec::solid(GroundShape::point(radius));
    EventPlan::new(&draft.build(), at, &[])
}

fn segment(x: i32, y: i32, runs_across: bool) -> Segment {
    Segment::new(&game_lattice(), Cell::new(x, y), runs_across)
}

fn escape(open: &[Segment], tiles: &[Cell]) -> DayWalk {
    DayWalk::Escape(Box::new(EscapeWalk {
        streets: open.iter().map(|segment| segment.key()).collect(),
        tiles: tiles.iter().copied().collect(),
        street_tiles: open
            .iter()
            .flat_map(|segment| segment.tile_rect().cells())
            .collect(),
        end_tiles: CellSet::new(),
        starts_in: open.first().map(|segment| segment.key()),
        start: Vec2::new(16.0, 32.0),
        ends: vec![Vec2::ZERO],
        corridor: None,
    }))
}

#[test]
fn an_escape_walk_walks_a_street_where_it_runs_through_its_middle_or_the_named_tile() {
    let street = segment(3, 3, true);
    let rect = street.tile_rect();
    let at_the_end = Cell::new(rect.position.x, rect.position.y + 1);
    let walk = escape(&[], &[at_the_end]);
    assert!(!walk.walks_the_street(&street, None));
    assert!(walk.walks_the_street(&street, Some(i64::from(rect.position.x))));
    let middle = Cell::new(rect.position.x + rect.size.x / 2, rect.position.y);
    assert!(escape(&[], &[middle]).walks_the_street(&street, None));
    assert!(walk.carries_a_route(at_the_end) && !walk.carries_a_route(middle));
}

#[test]
fn an_escape_walk_answers_its_own_streets_start_and_ends() {
    let street = segment(3, 3, false);
    let walk = escape(&[street], &[]);
    let inside = street.tile_rect().center();
    assert!(walk.marks_the_curb_at(inside));
    assert!(!walk.marks_the_curb_at(Cell::new(0, 0)));
    assert_eq!(walk.streets_on_the_walk(), [street.key()]);
    assert_eq!(walk.street_it_starts_in(), Some(street.key()));
    assert_eq!(walk.start(), Vec2::new(16.0, 32.0));
    assert_eq!(walk.ends(), [Vec2::ZERO]);
    assert!(walk.corridor().is_none() && walk.end_tiles().is_empty());
    let draft = streets(&game_lattice());
    assert!(!walk.reaches_the_alley(draft.laid(), CellRect::new(1, 1, 2, 8)));
}

#[test]
fn the_fire_streets_say_how_many_burn_and_how_many_are_kept_open() {
    let burning = segment(2, 2, true).key();
    let kept = segment(3, 2, true).key();
    let fires = FireStreets {
        may_burn: [burning].into_iter().collect(),
        kept_open: [burning, kept].into_iter().collect(),
    };
    assert!(fires.may_burn.has(&burning) && !fires.may_burn.has(&kept));
    assert!(fires.keeps_open(kept) && !fires.is_empty());
    assert_eq!(
        fires.summary_words(),
        "a house may burn on 1 streets, 2 kept open for its engine"
    );
    assert!(FireStreets::default().is_empty());
}

#[test]
fn the_days_closed_streets_are_listed_in_words_or_as_none() {
    let draft = streets(&game_lattice());
    let now = draft.so_far();
    let make = |closures: Vec<RoadClosure>| {
        DayStreets::new(
            now,
            escape(&[], &[]),
            None,
            RegionPlan::new(),
            closures,
            FireStreets::default(),
        )
    };
    assert_eq!(make(Vec::new()).closure_summary(), "none");
    let closures = vec![
        RoadClosure::of_a_street(ClosureKind::Roadworks, segment(3, 4, true)),
        RoadClosure::of_a_street(ClosureKind::Crash, segment(1, 2, false)),
    ];
    let day = make(closures);
    assert_eq!(day.closure_summary(), "roadworks h(3,4), accident v(1,2)");
    assert!(day.routes().is_none() && day.tutorial().is_none());
    assert!(day.siting_region().discs.is_empty());
}

#[test]
fn a_new_region_plan_takes_the_siting_region_with_it() {
    let draft = streets(&game_lattice());
    let now = draft.so_far();
    let mut day = DayStreets::new(
        now,
        escape(&[], &[]),
        None,
        RegionPlan::new(),
        Vec::new(),
        FireStreets::default(),
    );
    let mut plan = RegionPlan::new();
    plan.add_walled_alley(CellRect::new(4, 4, 2, 8));
    day.replace_region_plan(now, plan);
    assert_eq!(
        day.siting_region().walled_alleys,
        [CellRect::new(4, 4, 2, 8)]
    );
}

#[test]
fn the_siting_region_holds_the_walls_bodies_and_then_the_doors() {
    let draft = streets(&game_lattice());
    let wall = Vec2::new(336.0, 112.0);
    let first_door = Vec2::new(656.0, 304.0);
    let second_door = Vec2::new(720.0, 304.0);
    let mut plan = RegionPlan::new();
    plan.add_door_plan(body(18.0, first_door));
    plan.add_door_plan(body(24.0, second_door));
    plan.add_wall_plan(body(40.0, wall));
    let day = DayStreets::new(
        draft.so_far(),
        escape(&[], &[]),
        None,
        plan,
        Vec::new(),
        FireStreets::default(),
    );
    assert_eq!(
        day.siting_region().discs,
        [
            Disc::new(wall, 40.0),
            Disc::new(first_door, 18.0),
            Disc::new(second_door, 24.0),
        ]
    );
}

#[test]
fn an_escape_walk_walks_a_street_through_any_tile_across_it_at_its_middle() {
    for runs_across in [true, false] {
        let street = segment(3, 3, runs_across);
        let rect = street.tile_rect();
        let (middle, across) = if runs_across {
            (rect.position.x + rect.size.x / 2, rect.size.y)
        } else {
            (rect.position.y + rect.size.y / 2, rect.size.x)
        };
        for step in [0, across - 1] {
            let tile = if runs_across {
                Cell::new(middle, rect.position.y + step)
            } else {
                Cell::new(rect.position.x + step, middle)
            };
            let walk = escape(&[], &[tile]);
            assert!(walk.walks_the_street(&street, None), "{tile:?}");
        }
        let beside = if runs_across {
            Cell::new(middle - 1, rect.position.y)
        } else {
            Cell::new(rect.position.x, middle - 1)
        };
        assert!(!escape(&[], &[beside]).walks_the_street(&street, None));
    }
}

#[test]
fn the_days_fires_keep_nothing_open_whatever_may_burn() {
    let fires = FireStreets {
        may_burn: [segment(2, 2, true).key()].into_iter().collect(),
        kept_open: StreetSet::new(),
    };
    assert!(fires.is_empty());
}

#[test]
fn a_new_region_plan_is_the_one_the_day_answers() {
    let draft = streets(&game_lattice());
    let now = draft.so_far();
    let mut day = DayStreets::new(
        now,
        escape(&[], &[]),
        None,
        RegionPlan::new(),
        Vec::new(),
        FireStreets::default(),
    );
    let mut plan = RegionPlan::new();
    plan.add_walled_alley(CellRect::new(4, 4, 2, 8));
    day.replace_region_plan(now, plan);
    assert_eq!(
        day.region_plan().walled_alleys(),
        [CellRect::new(4, 4, 2, 8)]
    );
}

#[test]
fn a_days_routes_name_the_street_she_sets_off_in_and_no_end() {
    let draft = streets(&game_lattice());
    let now = draft.so_far();
    let home = segment(3, 3, true).key();
    let grid = Rc::new(ReachabilityGrid::build(now, None));
    let grown = GrownRoutes {
        branches: Vec::new(),
        parents: OrderedMap::new(),
        branches_of_node: OrderedMap::new(),
        home_nodes: Vec::new(),
        home_street: Some(home),
        streets: vec![home],
        adopted: Vec::new(),
        end_tiles: CellSet::new(),
    };
    let corridor = Corridor::new(FoundCorridor::default(), Rc::clone(&grid), now.map);
    let walk = DayWalk::Routes(Box::new(RouteTree::grown(grown, grid, corridor, now.map)));
    assert_eq!(walk.street_it_starts_in(), Some(home));
    assert_eq!(walk.streets_on_the_walk(), [home]);
    assert!(walk.ends().is_empty());
    assert_eq!(walk.start(), now.map.doorstep_world_position());
}
