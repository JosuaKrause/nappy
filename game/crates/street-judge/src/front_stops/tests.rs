//! Where the engine stops for a front whose own road is cut short.

use super::{CLEAR, stops_for};
use crate::drawn::{FAR_OFF, Street, a_street_with, far_off, key};
use base::TileType;
use base::Vec2;
use facts::{ClosureKind, PrecinctSpan, RoadClosure, WorldMap};
use ports::StopOnAWay;

fn front(street: &Street) -> Vec2 {
    let length = street
        .map
        .street_network()
        .by_key(far_off())
        .expect("a street")
        .tile_rect()
        .size
        .x;
    street
        .city()
        .tile_to_world(street.tile(far_off(), length / 2, 0))
}

#[test]
fn a_front_short_of_road_has_the_ends_of_road_beside_it_too_nearest_first() {
    let street = a_street_with(|draft| {
        for corridor in [i64::from(FAR_OFF.0), i64::from(FAR_OFF.0) + 1] {
            draft.add_precinct(PrecinctSpan {
                runs_up: true,
                corridor,
                from_block: i64::from(FAR_OFF.1) - 2,
                to_block: i64::from(FAR_OFF.1) + 1,
            });
        }
    });
    let at = front(&street);
    assert!(ports::is_short_of_road(
        street.city(),
        street.city().world_to_tile(at)
    ));
    let stops = stops_for(street.city(), at, 2000.0, at);
    assert!(stops.len() > 2, "{stops:?}");
    let off: Vec<f64> = stops[1..]
        .iter()
        .map(|stop| stop.0[0].at.distance_to(at))
        .collect();
    assert!(off.is_sorted(), "{off:?}");
    let near = stops_for(street.city(), at, off[0] - 1.0, at);
    assert_eq!(near.len(), 1, "an end past the reach asked is none");
}

/// Precincts across the street at the two junctions west and east of the front's block, so its road is cut short.
fn cut_short(draft: &mut facts::CityDraft) {
    for corridor in [i64::from(FAR_OFF.0), i64::from(FAR_OFF.0) + 1] {
        draft.add_precinct(PrecinctSpan {
            runs_up: true,
            corridor,
            from_block: i64::from(FAR_OFF.1) - 2,
            to_block: i64::from(FAR_OFF.1) + 1,
        });
    }
}

/// How many ends of road a front has, each a stop of one way.
fn ends(street: &Street) -> Vec<StopOnAWay> {
    let at = front(street);
    let stops = stops_for(street.city(), at, 2000.0, at);
    let alone = stops.into_iter().filter(|stop| stop.0.len() == 1);
    alone.map(|stop| stop.0[0]).collect()
}

#[test]
fn an_end_of_road_is_one_with_road_all_along_the_engine_and_open_today() {
    let street = a_street_with(cut_short);
    let all = ends(&street);
    let west = all
        .iter()
        .find(|end| end.out == Vec2::new(-1.0, 0.0))
        .expect("an end beyond the western junction");
    // The last tile of road the engine would stand on there.
    let engine = base::VehicleFootprint::of("fire_truck").half_length(false);
    let tail = street.city().world_to_tile(west.at + west.out * engine);
    let dug = a_street_with(|draft| {
        cut_short(draft);
        draft.set_tile(tail, TileType::Park);
    });
    assert_eq!(
        ends(&dug).len(),
        all.len() - 1,
        "the middle of its place is road still"
    );
    let mut shut = a_street_with(cut_short);
    let segments = shut.map.street_network().segments();
    let beside = key(FAR_OFF.0 - 1, FAR_OFF.1);
    let beside = segments.iter().find(|one| one.key() == beside).expect("it");
    let closure = RoadClosure::of_a_street(ClosureKind::Crash, *beside);
    shut.today.close_streets(&shut.map, &[closure], &[]);
    assert!(ends(&shut).len() < all.len());
}

#[test]
fn no_engine_stops_on_paving() {
    let street = a_street_with(|draft| {
        draft.add_precinct(PrecinctSpan {
            runs_up: false,
            corridor: i64::from(FAR_OFF.1),
            from_block: i64::from(FAR_OFF.0) - 1,
            to_block: i64::from(FAR_OFF.0) + 1,
        });
    });
    let at = front(&street);
    let stops = stops_for(street.city(), at, 2000.0, at);
    assert!(stops.iter().all(|stop| stop.0.len() == 1), "{stops:?}");
}

#[test]
fn a_fire_abreast_of_a_junction_is_met_from_whichever_block_is_nearer() {
    let street = a_street_with(|_| {});
    let front = front(&street);
    let junction = street
        .map
        .lattice()
        .box_rect(base::Cell::new(FAR_OFF.0 + 1, FAR_OFF.1));
    for (column, is_west_of_it) in [(junction.position.x, true), (junction.end().x - 1, false)] {
        let x = street
            .city()
            .tile_to_world(base::Cell::new(column, junction.position.y));
        let burning = Vec2::new(x.x(), front.y());
        let stops = stops_for(street.city(), front, 2000.0, burning);
        let at = stops[0].0[0].at.x();
        assert_eq!(at < burning.x(), is_west_of_it, "{at} {}", burning.x());
    }
}

/// Carried from `tests/test_roads_to_a_front.gd`: a front on a street of road is come to from either way, in the lane
/// the engine drives in, none of it over the curb, before the middle of what burns and with none of it over a
/// crosswalk, and it can stop as far short of there as its road runs.
#[test]
fn the_engine_stops_in_its_lane_before_the_fire_and_clear_of_the_crosswalks() {
    let street = a_street_with(|_| {});
    let city = street.city();
    let lattice = city.map.lattice();
    let (mut moved, mut asked) = (0, 0);
    for runs_up in [false, true] {
        let (road, crossing) = (lattice.streets(runs_up), lattice.cross_streets(runs_up));
        let engine = base::VehicleFootprint::of("fire_truck");
        let half = engine.half_length(runs_up);
        let (from, to) = (crossing.end_px(3), crossing.start_px(4));
        let sidewalk = road.middle_px(7) - road.road_px() * 0.5 - 1.0;
        let point = |beside: f64, along: f64| super::on_the_line(runs_up, beside, along);
        for burning in [from, from + 32.0, (from + to) * 0.5, to - 32.0, to] {
            for tile_at in [from + 1.0, to - 1.0] {
                let stops = stops_for(
                    city,
                    point(sidewalk, tile_at),
                    0.0,
                    point(sidewalk, burning),
                );
                assert_eq!(stops.len(), 1, "{stops:?}");
                assert_eq!(stops[0].0.len(), 2, "{stops:?}");
                for stop in &stops[0].0 {
                    let along = |at: Vec2| if runs_up { at.y() } else { at.x() };
                    let into = if runs_up { stop.at.x() } else { stop.at.y() };
                    let into = road.into_px(into);
                    let onward = stop.out.x() + stop.out.y();
                    let lane = road
                        .lane(facts::CrowdLanes::road_lane(road, -onward))
                        .expect("a lane of the road");
                    let side = engine.half_width(runs_up);
                    assert!(lane.holds(into), "{stop:?}");
                    assert!(
                        lane.band().x() <= into - side && into + side <= lane.band().y(),
                        "over the curb: {stop:?}"
                    );
                    let here = along(stop.at);
                    let further = along(stop.furthest);
                    for place in [here, further] {
                        assert!(place - half >= from && place + half <= to, "{stop:?}");
                    }
                    let is_there = (here - burning).abs() < 0.01;
                    assert!(
                        is_there
                            || (here - half - from).abs() <= CLEAR + 0.01
                            || (here + half - to).abs() <= CLEAR + 0.01,
                        "{burning}: {stop:?}"
                    );
                    assert!((here - further) * onward >= 0.0, "{stop:?}");
                    moved += u32::from(!is_there);
                    asked += 1;
                }
            }
        }
    }
    assert_eq!((moved, asked), (32, 40));
}
