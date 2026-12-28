//! Where the lanes of the crowd lie, which way each goes, and how busy a street is (the old `test_crowd_lanes.gd`, and
//! what `CrowdLanes`, `LaneRun.of_the_cars()`, the lane's key and `Navigator.makes_ground()` hold).

use super::*;
use crate::map::city_map::PrecinctSpan;
use base::{CitySizes, tuning};

fn lattice() -> StreetLattice {
    StreetLattice::new(&CitySizes::of_the_game(), None)
}

/// Streets drawn over the first `blocks` blocks of the lattice each way: road where a street's road runs, sidewalk on the
/// rest of it, buildings in the blocks; `posted` blocks of the second street running up are a precinct.
fn streets(blocks: i32, main_road: i64, precinct: Option<(i64, i64)>) -> CityDraft {
    let lattice = lattice();
    let size = lattice.box_origin(Cell::ONE * blocks) + lattice.box_size();
    let rows: Vec<String> = (0..size.y)
        .map(|y| {
            (0..size.x)
                .map(|x| {
                    let across = lattice.up().offset_at(i64::from(x));
                    let down = lattice.across().offset_at(i64::from(y));
                    let road =
                        |street: &StreetSection, offset: i64| offset >= 0 && street.is_road(offset);
                    if road(lattice.up(), across) || road(lattice.across(), down) {
                        '='
                    } else if across >= 0 || down >= 0 {
                        '.'
                    } else {
                        '#'
                    }
                })
                .collect()
        })
        .collect();
    let rows: Vec<&str> = rows.iter().map(String::as_str).collect();
    let mut draft = CityDraft::drawn(&lattice, &rows).expect("it is well drawn");
    draft.lay_main_road(main_road);
    draft.generated_from(77);
    if let Some((from_block, to_block)) = precinct {
        draft.add_precinct(PrecinctSpan {
            runs_up: true,
            corridor: 2,
            from_block,
            to_block,
        });
    }
    draft
}

#[test]
fn the_traffic_beside_a_sidewalk_is_its_own_lanes() {
    let lattice = lattice();
    let city = streets(3, 0, None);
    let now = city.so_far();
    let origin = lattice.box_origin(Cell::ONE);
    let width = lattice.box_size();
    let near = [0, 1];
    let far = |size: i32| [size - 2, size - 1];
    let sides = [
        (true, near, Vec2::DOWN),
        (true, far(width.x), Vec2::UP),
        (false, near, Vec2::LEFT),
        (false, far(width.y), Vec2::RIGHT),
    ];
    for (vertical, offsets, expected) in sides {
        for offset in offsets {
            let across = if vertical {
                Cell::new(offset, width.y + 1)
            } else {
                Cell::new(width.x + 1, offset)
            };
            let way = CrowdLanes::way_beside(&now, origin + across);
            assert_eq!(way, expected, "vertical {vertical}, tile {offset}");
        }
        // A car going that way drives the lane touching that curb.
        let street = lattice.streets(vertical);
        let lane = CrowdLanes::road_lane(street, expected.x() + expected.y());
        let curb = i64::from(if offsets == near {
            offsets[1]
        } else {
            offsets[0]
        });
        assert_eq!((lane - curb).abs(), 1, "vertical {vertical}");
    }
}

#[test]
fn there_is_no_way_beside_a_tile_with_no_curb() {
    let lattice = lattice();
    let city = streets(3, 0, None);
    let now = city.so_far();
    let origin = lattice.box_origin(Cell::ONE);
    let width = lattice.box_size();
    for tile in [
        origin,
        origin + Cell::new(3, width.y + 1),
        origin + Cell::new(width.x + 1, width.y + 1),
    ] {
        assert_eq!(CrowdLanes::way_beside(&now, tile), Vec2::ZERO, "{tile:?}");
    }
}

#[test]
fn walkers_take_the_two_sidewalks_and_the_whole_of_a_precinct() {
    let lattice = lattice();
    let city = streets(3, 0, Some((0, 2)));
    let map = city.laid();
    let inside = lattice.across().start_of(0) + lattice.across().width() + 1;
    let up = lattice.up();
    assert_eq!(
        CrowdLanes::walkable_offsets(map, true, 1, inside),
        up.sidewalk_lanes()
    );
    assert_eq!(
        CrowdLanes::walkable_offsets(map, true, 2, inside),
        up.every_lane()
    );
    assert_eq!(
        CrowdLanes::walkable_offsets(map, false, 2, inside),
        lattice.across().sidewalk_lanes()
    );
}

/// A walker keeps to its side of the lane's middle: the two lanes of a sidewalk are `SIDEWALK_LANE_SPREAD` farther apart
/// each, the inner one toward the curb and the outer toward the fronts.
#[test]
fn a_walker_is_pushed_off_the_middle_of_its_own_tile() {
    let lattice = lattice();
    let up = lattice.up();
    let sidewalks = up.sidewalk_lanes();
    assert_eq!(sidewalks, [0, 1, 5, 6]);
    let expected = [-8.0, 8.0, -8.0, 8.0];
    for (&offset, push) in sidewalks.iter().zip(expected) {
        let lane = CrowdLanes::lane_center(up, 1, offset);
        assert_eq!(lane, up.start_px(1) + up.axis().middle_of(offset));
        let walker = CrowdLanes::walker_lane_center(up, 1, offset, sidewalks);
        assert_eq!(walker - lane, push, "lane {offset}");
    }
    assert_eq!(CrowdLanes::SIDEWALK_LANE_SPREAD, 8.0);
}

/// In a precinct every tile across is a lane and no walker is pushed.
#[test]
fn a_walker_on_the_whole_of_a_street_keeps_the_middle_of_its_tile() {
    let lattice = lattice();
    let up = lattice.up();
    for &offset in up.every_lane() {
        let walker = CrowdLanes::walker_lane_center(up, 1, offset, up.every_lane());
        assert_eq!(walker, up.start_px(1) + up.axis().middle_of(offset));
    }
}

#[test]
fn a_place_is_in_a_corridor_or_in_a_block() {
    let lattice = lattice();
    let up = lattice.up();
    assert_eq!(CrowdLanes::corridor_at(up, up.start_px(3) + 1.0), 3);
    assert_eq!(CrowdLanes::corridor_at(up, up.start_px(3) - 1.0), -1);
    assert_eq!(CrowdLanes::corridor_count(11), 12);
    assert_eq!(CrowdLanes::arterial_index(11), 5);
}

/// The nearest sidewalk lane, the low one of two as near.
#[test]
fn a_walker_turning_keeps_to_the_nearer_sidewalk() {
    let lattice = lattice();
    let up = lattice.up();
    let lanes = up.sidewalk_lanes();
    let at = |offset| CrowdLanes::lane_center(up, 2, offset);
    assert_eq!(
        CrowdLanes::nearest_sidewalk(up, 2, at(lanes[1]) + 5.0),
        lanes[1]
    );
    assert_eq!(
        CrowdLanes::nearest_sidewalk(up, 2, at(lanes[3]) + 500.0),
        lanes[3]
    );
    let between = (at(lanes[1]) + at(lanes[2])) * 0.5;
    assert_eq!(CrowdLanes::nearest_sidewalk(up, 2, between), lanes[1]);
}

/// The city drives on the right: down the screen on the low side of a street running up, and right along the low side's
/// other of one running across.
#[test]
fn a_carriageway_lane_and_a_direction_name_each_other() {
    let lattice = lattice();
    for (street, down_the_axis) in [(lattice.up(), 0), (lattice.across(), 1)] {
        let lanes = street.road_lanes();
        assert_eq!(CrowdLanes::road_lane(street, 1.0), lanes[down_the_axis]);
        assert_eq!(
            CrowdLanes::road_lane(street, -1.0),
            lanes[1 - down_the_axis]
        );
        assert_eq!(CrowdLanes::road_lane(street, 0.0), lanes[1 - down_the_axis]);
        for direction in [1.0, -1.0] {
            let lane = CrowdLanes::road_lane(street, direction);
            assert_eq!(CrowdLanes::road_direction(street, lane), direction);
        }
    }
}

#[test]
fn the_main_road_is_the_busiest_and_a_precinct_is_busy_on_foot_only() {
    let city = streets(3, 3, Some((0, 2)));
    let map = city.laid();
    let busy = |vertical, index, cars| CrowdLanes::busyness_for(map, vertical, index, cars);
    assert_eq!(busy(true, 3, false), CrowdLanes::ARTERIAL_BUSYNESS);
    assert_eq!(busy(true, 3, true), CrowdLanes::ARTERIAL_CAR_BUSYNESS);
    assert_eq!(busy(true, 2, false), CrowdLanes::PRECINCT_BUSYNESS);
    let car_weight = busy(true, 2, true);
    assert!((0.5..=1.7).contains(&car_weight), "{car_weight}");
    assert_eq!(
        (
            CrowdLanes::ARTERIAL_BUSYNESS,
            CrowdLanes::ARTERIAL_CAR_BUSYNESS
        ),
        (5.0, 4.0)
    );
    assert_eq!(CrowdLanes::PRECINCT_BUSYNESS, 3.6);
    // Its own from the city's seed, the same at every asking, and not the street's across.
    assert_eq!(busy(true, 1, false), busy(true, 1, true));
    assert_eq!(busy(false, 3, false), busy(false, 3, false));
    assert_ne!(busy(true, 1, false), busy(false, 1, false));
    let text = format!("busy:{}:v:1", map.city_seed());
    let drawn = Random::new(base::hash::hash_text(&text)).randf_range(0.5, 1.7);
    assert_eq!(busy(true, 1, false), drawn);
}

/// There is exactly one main road: every other street, up the picture and across it, the one across of the same number
/// too, is quieter for cars.
#[test]
fn there_is_one_main_road_and_every_other_street_is_quieter() {
    let city = streets(3, 3, None);
    let map = city.laid();
    let main = CrowdLanes::busyness_for(map, true, 3, true);
    for (vertical, blocks) in [
        (true, tuning::CITY_BLOCKS.x),
        (false, tuning::CITY_BLOCKS.y),
    ] {
        for index in 0..CrowdLanes::corridor_count(blocks.into()) {
            let busy = CrowdLanes::busyness_for(map, vertical, index, true);
            if vertical && index == 3 {
                assert_eq!(busy, main);
            } else {
                assert!(busy < main, "{vertical} {index}: {busy} of {main}");
            }
        }
    }
}

#[test]
fn a_corridor_is_drawn_from_the_range_in_proportion_to_how_busy_it_is() {
    let city = streets(3, 3, None);
    let map = city.laid();
    let mut counts = [0; 6];
    let mut rng = Random::new(5);
    for _ in 0..2000 {
        let found = CrowdLanes::pick_corridor_in_range(&mut rng, map, true, Cell::new(2, 4), true);
        counts[found as usize] += 1;
    }
    assert_eq!(counts[0] + counts[1] + counts[5], 0, "{counts:?}");
    assert!(counts[2] > 0 && counts[4] > 0 && counts[3] > counts[2] + counts[4]);
    // One draw a pick, and an empty range is its low end.
    let mut one = Random::new(9);
    let mut two = Random::new(9);
    CrowdLanes::pick_corridor_in_range(&mut one, map, true, Cell::new(2, 4), true);
    two.randf();
    assert_eq!(one.randf(), two.randf());
    let low = CrowdLanes::pick_corridor_in_range(&mut one, map, true, Cell::new(4, 1), true);
    assert_eq!(low, 4);
}

#[test]
fn the_arterial_sidewalk_is_beside_the_main_road_half_way_down() {
    let lattice = lattice();
    let city = streets(3, 2, None);
    let map = city.laid();
    let tile = map.grid().tile_at(CrowdLanes::arterial_sidewalk(map));
    let up = lattice.up();
    assert_eq!(i64::from(tile.x), up.start_of(2) + up.curb_lanes()[0]);
    assert_eq!(tile.y, map.size_in_tiles().y / 2);
}

/// Every lane whose line lies between the two places, both included, both ways of each street, in the streets' order.
#[test]
fn the_lanes_of_the_cars_between_two_places() {
    let lattice = lattice();
    let up = lattice.up();
    let first = CrowdLanes::lane_center(up, 1, up.road_lanes()[0]);
    let last = CrowdLanes::lane_center(up, 2, up.road_lanes()[0]);
    let found = lanes_of_the_cars(&lattice, true, first, last);
    let told: Vec<(i64, i64, f64)> = found
        .iter()
        .map(|lane| (lane.corridor, lane.offset, lane.direction))
        .collect();
    let [low, high] = [up.road_lanes()[0], up.road_lanes()[1]];
    assert_eq!(told, [(1, low, 1.0), (1, high, -1.0), (2, low, 1.0)]);
    assert!(found.iter().all(|lane| lane.vertical));
    assert!(lanes_of_the_cars(&lattice, true, first + 1.0, first + 2.0).is_empty());
    // Nothing past the city's last street, nor before its first.
    let everything = lanes_of_the_cars(&lattice, false, -1e6, 1e6);
    assert_eq!(everything.len(), 2 * 12);
}

#[test]
fn a_lane_as_one_number_is_the_same_only_for_the_same_lane() {
    let key = lane_key(true, 2, 5, 1.0);
    assert_eq!(key, (((2 + 1) * 64 + 5 + 1) * 2 + 1) * 4 + 2);
    let mut seen = Vec::new();
    for vertical in [false, true] {
        for corridor in [0, 1, 12] {
            for lane in [0, 6, 63] {
                for direction in [1.0, 0.0, -1.0] {
                    seen.push(lane_key(vertical, corridor, lane, direction));
                }
            }
        }
    }
    let count = seen.len();
    seen.sort_unstable();
    seen.dedup();
    assert_eq!(seen.len(), count);
    // The direction is told by its whole part: a half is no way.
    assert_eq!(lane_key(true, 2, 5, 0.5), lane_key(true, 2, 5, 0.0));
    assert_eq!(lane_key(true, 2, 5, -2.5), lane_key(true, 2, 5, -1.0));
}

#[test]
fn a_step_makes_ground_from_a_share_of_its_length_on() {
    let share = base::crowd_numbers::MAKES_GROUND;
    let step = 8.0;
    let moved = |x: f64| Vec2::new(x, 0.0);
    assert!(makes_ground(moved(step * share), step));
    assert!(!makes_ground(moved(step * share - 0.001), step));
}
