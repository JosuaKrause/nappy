//! The walls and doors of a day, on the drawn city's two regions: the day half of the old `tests/test_regions.gd`.
//! The split lies across the streets that run up between the rows of junctions `SPLIT - 1` and `SPLIT`.

use super::*;
use crate::drawn::{City, MAIN_ROAD, SPLIT, city, city_with, key, rows, tree_along};
use base::tuning::{DAY_LENGTH_SECONDS, PLAYER_BODY_RADIUS, RUN_LENGTH_DAYS};
use base::{Cell, FrontPlaces, OrderedMap, StreetId, TileType};
use facts::{CityFixtures, WorldMap};
use rows::DaySpec;
use rows::fixture::{Fixture, Kind as FixtureKind};

fn walled_day() -> i64 {
    (1..=RUN_LENGTH_DAYS)
        .find(|&day| DaySpec::for_day(day, DAY_LENGTH_SECONDS).region_wall_stands())
        .expect("the wall stands on some day")
}

fn planned(city: &City, walked: &[StreetId], day: i64) -> RegionPlan {
    let spec = DaySpec::for_day(day, DAY_LENGTH_SECONDS);
    let tree = tree_along(city, walked);
    let day = DayToPlan {
        spec: &spec,
        tree: &tree,
    };
    crate::plan_walls_and_doors(day, &rows(), city.now(), None)
}

fn keys(segments: &[Segment]) -> Vec<StreetId> {
    segments.iter().map(Segment::key).collect()
}

/// The boundary street of column `x`.
fn border(x: i64) -> StreetId {
    key(x as i32, SPLIT - 1, true)
}

fn bodies_on<'a>(city: &City, bodies: &'a [EventPlan], segment: &Segment) -> Vec<&'a EventPlan> {
    let rect = segment.tile_rect();
    bodies
        .iter()
        .filter(|body| rect.has_cell(city.map.grid().tile_at(body.placed_at())))
        .collect()
}

#[test]
fn no_wall_stands_before_its_day() {
    let plan = planned(&city(), &[border(2)], walled_day() - 1);
    assert!(plan.wall_segments().is_empty() && plan.door_segments().is_empty());
    assert!(plan.wall_plans().is_empty() && plan.door_plans().is_empty());
}

#[test]
fn a_boundary_street_is_a_door_where_a_route_or_the_main_road_crosses_and_a_wall_elsewhere() {
    let city = city();
    let plan = planned(&city, &[border(2), key(9, 2, true)], walled_day());
    assert_eq!(keys(plan.door_segments()), [border(2), border(MAIN_ROAD)]);
    let walls = keys(plan.wall_segments());
    assert_eq!(walls.len(), 12 - 2, "every other street across the split");
    for street in walls {
        assert_eq!((street.junction.y, street.runs_up), (SPLIT - 1, true));
    }
}

#[test]
fn a_door_is_a_hut_on_each_sidewalk_and_a_gate_that_holds_cars_off_the_main_road_alone() {
    let city = city();
    let plan = planned(&city, &[border(2)], walled_day());
    assert_eq!(plan.gates().all().len(), 2);
    for (gate, door) in plan.gates().all().iter().zip(plan.door_segments()) {
        assert_eq!(gate.holds_cars(), !city.map.is_main_road_segment(door));
        let bodies = bodies_on(&city, plan.door_plans(), door);
        let ids: Vec<String> = bodies.iter().map(|body| body.row_id()).collect();
        assert_eq!(ids, [HUT_ROW, GATE_ROW, HUT_ROW]);
        for body in bodies {
            let tile = city.map.grid().tile_at(body.placed_at());
            let ground = city.now().tile_at(tile);
            let is_the_road = body.row_id() == GATE_ROW;
            assert_eq!(ground == TileType::Road, is_the_road, "{ground:?}");
            // The boom is drawn up and let down by its own door's gate: with none it reads as down and stays across
            // the road while the cars drive through.
            let boom_of = body.gate().map(|id| plan.gates().gate(id).ground_point());
            assert_eq!(boom_of, is_the_road.then(|| gate.ground_point()));
        }
    }
}

#[test]
fn a_wall_leaves_no_way_along_its_street_and_stands_at_the_lower_regions_end() {
    let city = city();
    let plan = planned(&city, &[], walled_day());
    for segment in plan.wall_segments() {
        let bodies = bodies_on(&city, plan.wall_plans(), segment);
        assert!(!bodies.is_empty(), "{:?}", segment.key());
        let street = city.now().tile_rect_to_world(segment.tile_rect());
        for body in &bodies {
            assert!(
                body.body_at().y() < street.center().y(),
                "region 0 is above"
            );
        }
        let y = bodies[0].body_at().y();
        let mut x = street.position.x() + PLAYER_BODY_RADIUS;
        while x < street.end().x() - PLAYER_BODY_RADIUS {
            let at = Vec2::new(x, y);
            assert!(
                bodies
                    .iter()
                    .any(|body| body.shut_ground().is_within(at, PLAYER_BODY_RADIUS)),
                "a way past the wall of {:?} at {x}",
                segment.key()
            );
            x += 4.0;
        }
    }
}

#[test]
fn a_wall_takes_down_the_traffic_lights_it_stands_on_and_no_other() {
    let bare = city();
    let plan = planned(&bare, &[], walled_day());
    let segment = bare.street(3, SPLIT - 1, true);
    let under = bodies_on(&bare, plan.wall_plans(), &segment)[0].body_at();
    // A light on every tile down one side of the street, so that no place along it is free of them.
    let rect = segment.tile_rect();
    let column = bare.map.grid().tile_at(under).x;
    let lights: Vec<Fixture> = (rect.position.y..rect.end().y)
        .map(|row| {
            let tile = Cell::new(column, row);
            let at = bare.map.grid().middle_of(tile);
            Fixture::in_a_crossing(FixtureKind::TrafficLight, at, tile, Cell::DOWN)
        })
        .collect();
    let fixtures = CityFixtures::new(&lights, bare.map.grid());
    let lit = city_with(&crate::drawn::PARKS, |draft| draft.lay_fixtures(fixtures));
    let plan = planned(&lit, &[], walled_day());
    let wall = bodies_on(&lit, plan.wall_plans(), &segment);
    let down: Vec<Vec2> = plan
        .lights_taken_down()
        .iter()
        .copied()
        .filter(|light| rect.has_cell(lit.map.grid().tile_at(*light)))
        .collect();
    assert!(!down.is_empty());
    for light in &down {
        assert!(
            wall.iter()
                .any(|body| body.body_ground().is_within(*light, PLAYER_BODY_RADIUS)),
            "no wall stands on the light at {light:?}"
        );
    }
    assert!(down.len() < lights.len(), "the others stand");
}

#[test]
fn a_walls_end_is_the_one_the_city_records() {
    let mut ends = OrderedMap::new();
    ends.insert(border(3), false);
    let city = city_with(&[], |draft| draft.record_wall_ends(&ends));
    let plan = planned(&city, &[], walled_day());
    let segment = city.street(3, SPLIT - 1, true);
    let street = city.now().tile_rect_to_world(segment.tile_rect());
    let bodies = bodies_on(&city, plan.wall_plans(), &segment);
    assert!(!bodies.is_empty());
    for body in bodies {
        assert!(body.body_at().y() > street.center().y());
    }
}

/// An alley running up through the middle of `block`, from street to street.
fn alley_in(block: Cell) -> CellRect {
    let rect = crate::drawn::lattice().block_rect(block);
    CellRect::new(rect.position.x + 2, rect.position.y, 2, rect.size.y)
}

#[test]
fn an_alley_that_comes_out_in_both_regions_is_walled_at_both_mouths_and_no_other() {
    // The block between junction rows SPLIT - 1 and SPLIT has a border street on either side of it, and its alley
    // runs across: the other blocks' alleys come out in one region.
    let lattice = crate::drawn::lattice();
    let across = {
        let rect = lattice.block_rect(Cell::new(4, SPLIT - 1));
        CellRect::new(rect.position.x, rect.position.y + 2, rect.size.x, 2)
    };
    let crossing = alley_in(Cell::new(4, SPLIT - 2));
    let inside = alley_in(Cell::new(6, 1));
    let city = city_with(&[], |draft| {
        for lot in [across, crossing, inside] {
            draft.fill_rect(lot, TileType::Alley);
            draft.add_alley(lot);
        }
        let regions: Vec<i32> = (0..12 * 12).map(|node| i32::from(node % 12 >= 5)).collect();
        draft.record_junction_regions(&regions);
    });
    let plan = planned(&city, &[], walled_day());
    assert_eq!(plan.walled_alleys(), [across]);
    let mouths: Vec<&EventPlan> = plan
        .wall_plans()
        .iter()
        .filter(|body| across.has_cell(city.map.grid().tile_at(body.body_at())))
        .collect();
    assert_eq!(mouths.len(), 2);
    let columns: Vec<i32> = mouths
        .iter()
        .map(|body| city.map.grid().tile_at(body.body_at()).x)
        .collect();
    assert_eq!(columns, [across.position.x, across.end().x - 1]);
    let guards: Vec<Vec<i64>> = mouths
        .iter()
        .map(|body| body.row().look().guard_sides().to_vec())
        .collect();
    assert_eq!(guards, [vec![-1], vec![1]]);
    for body in mouths {
        assert_shuts_the_alley(&city, across, body);
    }
}

/// The wall `body` in the alley `lot` reaches from house to house, and no place across it is left her to get by.
fn assert_shuts_the_alley(city: &City, lot: CellRect, body: &EventPlan) {
    let ground = city.now().tile_rect_to_world(lot);
    let runs_up = lot.size.x < lot.size.y;
    let (from, to) = if runs_up {
        (ground.position.x(), ground.end().x())
    } else {
        (ground.position.y(), ground.end().y())
    };
    let wall = body.shut_ground().bounds(0.0);
    let (first, last) = if runs_up {
        (wall.position.x(), wall.end().x())
    } else {
        (wall.position.y(), wall.end().y())
    };
    assert!(
        first <= from && last >= to,
        "the wall in {lot:?} reaches from {first} to {last}, the alley from {from} to {to}"
    );
    let mut at = from + PLAYER_BODY_RADIUS;
    while at <= to - PLAYER_BODY_RADIUS {
        let place = if runs_up {
            Vec2::new(at, body.body_at().y())
        } else {
            Vec2::new(body.body_at().x(), at)
        };
        assert!(
            body.shut_ground().is_within(place, PLAYER_BODY_RADIUS),
            "a way past the wall in {lot:?} at {at}"
        );
        at += 4.0;
    }
}

/// Whether an alley running across the block above the split is walled, where the street at its western mouth is gone
/// but for the one junction at its upper end (`at_a`) or its lower, and the street at its eastern one lies in the
/// region `eastern`.
fn walled_beside_a_gone_street(at_a: bool, eastern: i64) -> bool {
    let block = Cell::new(4, SPLIT - 1);
    let rect = crate::drawn::lattice().block_rect(block);
    let across = CellRect::new(rect.position.x, rect.position.y + 2, rect.size.x, 2);
    let gone = key(4, SPLIT - 1, true);
    let city = city_with(&[], |draft| {
        draft.fill_rect(across, TileType::Alley);
        draft.add_alley(across);
        // A street between two regions is in the region of the end its wall does not stand at.
        let mut ends = OrderedMap::new();
        ends.insert(key(5, SPLIT - 1, true), eastern == 1);
        draft.record_wall_ends(&ends);
        let segment = draft
            .laid()
            .street_network()
            .by_key(gone)
            .expect("a street");
        let ground = segment.tile_rect();
        draft.mark_street_absent(gone);
        draft.fill_rect(ground, TileType::Building);
        let row = if at_a {
            ground.position.y
        } else {
            ground.end().y - 1
        };
        draft.set_tile(
            Cell::new(ground.position.x + ground.size.x / 2, row),
            TileType::Sidewalk,
        );
    });
    let plan = planned(&city, &[], walled_day());
    plan.walled_alleys() == [across]
}

#[test]
fn an_alley_beside_a_street_that_is_gone_is_walled_by_the_region_of_the_junction_it_still_reaches()
{
    // The junction above the split is region 0, the one below it region 1.
    for (at_a, region) in [(true, 0), (false, 1)] {
        for eastern in [0, 1] {
            assert_eq!(
                walled_beside_a_gone_street(at_a, eastern),
                region != eastern,
                "out at region {region}, the other mouth at {eastern}"
            );
        }
    }
}

#[test]
fn an_alley_running_up_across_the_split_is_shut_from_side_to_side_at_both_mouths() {
    let lot = alley_in(Cell::new(4, SPLIT - 1));
    let city = city_with(&[], |draft| {
        draft.fill_rect(lot, TileType::Alley);
        draft.add_alley(lot);
    });
    let plan = planned(&city, &[], walled_day());
    assert_eq!(plan.walled_alleys(), [lot]);
    let mouths: Vec<&EventPlan> = plan
        .wall_plans()
        .iter()
        .filter(|body| lot.has_cell(city.map.grid().tile_at(body.body_at())))
        .collect();
    assert_eq!(mouths.len(), 2);
    for body in mouths {
        assert_shuts_the_alley(&city, lot, body);
    }
}

#[test]
fn a_doors_bodies_stand_as_a_door_and_face_along_their_street() {
    let city = city();
    let plan = planned(&city, &[border(2)], walled_day());
    assert!(!plan.door_plans().is_empty());
    for body in plan.door_plans() {
        assert!(body.is_door());
        assert_eq!(body.faces(), Vec2::DOWN);
    }
}

#[test]
fn a_wall_stands_before_no_houses_door() {
    // Split between two columns of junctions, so that the boundary's streets run across, under houses.
    let city = city_with(&[], |draft| {
        let regions: Vec<i32> = (0..12 * 12).map(|node| i32::from(node % 12 >= 5)).collect();
        draft.record_junction_regions(&regions);
    });
    let spec = DaySpec::for_day(walled_day(), DAY_LENGTH_SECONDS);
    let tree = tree_along(&city, &[]);
    let walled = |doors: Option<&FrontPlaces>| {
        let day = DayToPlan {
            spec: &spec,
            tree: &tree,
        };
        crate::plan_walls_and_doors(day, &rows(), city.now(), doors)
    };
    let bare = walled(None);
    // A door in front of every wall as it stands where nothing asks it to make way.
    let mut doors = FrontPlaces::default();
    let mut feet = Vec::new();
    for segment in bare.wall_segments() {
        let street = city.now().tile_rect_to_world(segment.tile_rect());
        let bodies = bodies_on(&city, bare.wall_plans(), segment);
        let foot = Vec2::new(bodies[0].body_at().x(), street.position.y());
        doors.add(foot);
        feet.push(foot);
    }
    assert!(!feet.is_empty());
    let before = foot_of_a_door_shut(&bare, &feet);
    assert_eq!(before, feet.len());
    assert_eq!(foot_of_a_door_shut(&walled(Some(&doors)), &feet), 0);
}

/// How many of the doors at `feet` have no place left before them.
fn foot_of_a_door_shut(plan: &RegionPlan, feet: &[Vec2]) -> usize {
    feet.iter()
        .filter(|&&foot| {
            let before = foot + Vec2::new(0.0, PLAYER_BODY_RADIUS);
            plan.wall_plans()
                .iter()
                .any(|body| body.body_ground().is_within(before, PLAYER_BODY_RADIUS))
        })
        .count()
}

/// A wall across a street posts a guard at each end of each sidewalk's barrier and none in the road.
#[test]
fn a_wall_across_a_street_posts_two_guards_on_each_sidewalk_and_none_in_the_road() {
    let city = city();
    let plan = planned(&city, &[], walled_day());
    assert!(!plan.wall_segments().is_empty());
    for segment in plan.wall_segments() {
        let guards: Vec<usize> = bodies_on(&city, plan.wall_plans(), segment)
            .iter()
            .map(|body| body.row().look().guard_sides().len())
            .collect();
        assert_eq!(guards, [2, 0, 2], "{:?}", segment.key());
    }
}
