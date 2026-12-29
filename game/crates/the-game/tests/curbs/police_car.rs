//! **The patrol car gives way at a crosswalk to somebody who wants to cross there, goes on past who will not, and never
//! strikes her on a far one**: the crosswalk cases of `tests/test_police_car.gd`. What else the car is held to is in
//! `an-event`'s own suites.

use crate::events::{Car, Road, STEP, lane_line};
use crate::rig::{MAIN_ROAD, a_crosswalk, eased, lane_to_the_main_road, street_map, turned_toward};
use crate::step_out::HOLDS_SECONDS;
use base::floats::deg_to_rad;
use base::{Cell, Vec2, tuning};
use facts::{CityMap, WorldMap as _};
use rows::EventDef;
use std::rc::Rc;

const PATROL: &str = "police_patrol";

fn patrol(map: &CityMap) -> Rc<EventDef> {
    Road::new(map).row(PATROL)
}

/// From the middle of `car` to its nose, as it heads.
fn to_its_nose(row: &EventDef, car: &Car) -> f64 {
    let ground = row.vehicle_ground().expect("a row that drives");
    ground.half_extents(car.facing()).x()
}

/// One frame of the car with no time passing for her wish, so that she goes on wanting to cross for as long as she
/// stands at a curb.
fn drive(road: &mut Road, car: &mut Car) {
    road.wish_follows(0.0);
    road.step(car);
}

/// Whether the car holds still for one more step with her where she is.
fn stands(road: &mut Road, car: &mut Car) -> bool {
    let was = car.place();
    drive(road, car);
    car.place().is_equal_approx(was)
}

/// On a street whose traffic gives way, it stops short of the crosswalk she is on, never warns her and never strikes her
/// there, and drives over once she has crossed.
#[test]
fn it_gives_way_at_a_crosswalk_she_waits_at() {
    let map = street_map(MAIN_ROAD);
    let crosswalk = a_crosswalk(&map);
    let row = patrol(&map);
    let route = [
        crosswalk - Vec2::new(160.0, 0.0),
        crosswalk + Vec2::new(400.0, 0.0),
    ];
    let mut road = Road::new(&map);
    road.put_her(crosswalk, Vec2::UP, Vec2::ZERO);
    let mut car = road.car(&row, &route);
    let (mut struck, mut warned) = (false, false);
    for _ in 0..(5.0 / STEP) as u32 {
        drive(&mut road, &mut car);
        struck |= road.strikes(&car);
        warned |= road.warns(&car);
    }
    let nose = car.place().x() + to_its_nose(&row, &car);
    let paint = map.grid().start_of(map.grid().tile_at(crosswalk)).x();
    assert!(
        !struck && !warned,
        "on the crosswalk she is never warned or struck"
    );
    assert!(
        stands(&mut road, &mut car) && nose <= paint,
        "it stands short of the paint (nose {nose}, paint {paint})"
    );
    road.put_her(
        crosswalk + Vec2::new(0.0, -tuning::TILE_SIZE as f64 * 5.0),
        Vec2::UP,
        Vec2::ZERO,
    );
    let stood_at = car.place();
    for _ in 0..(2.0 / STEP) as u32 {
        drive(&mut road, &mut car);
    }
    assert!(
        car.place().x() > stood_at.x() + 60.0,
        "and drives over once she has crossed"
    );
}

/// It drives on past her where she stands beside the crosswalk, on the sidewalk against the wall, and waits for her who
/// walks to the road from there.
#[test]
fn it_goes_on_past_somebody_who_does_not_want_to_cross() {
    let map = street_map(MAIN_ROAD);
    let crosswalk = a_crosswalk(&map);
    let row = patrol(&map);
    let across = map.lattice().across();
    let tile_row = i64::from(map.grid().tile_at(crosswalk).y);
    let street = across.index_at(tile_row);
    let her = Vec2::new(crosswalk.x(), across.start_px(street) + 12.0);
    for wanting in [true, false] {
        let going = if wanting {
            Vec2::new(0.0, tuning::WALK_SPEED)
        } else {
            Vec2::ZERO
        };
        let mut road = Road::new(&map);
        road.put_her_without_her_stroller(her);
        let route = [
            crosswalk - Vec2::new(160.0, 0.0),
            crosswalk + Vec2::new(400.0, 0.0),
        ];
        let mut car = road.car(&row, &route);
        for _ in 0..(5.0 / STEP) as u32 {
            road.wish_follows_her_going(STEP, going);
            road.step(&mut car);
        }
        assert!(
            (car.place().x() < crosswalk.x()) == wanting,
            "wanting to cross {wanting}, the car is at {} and the crosswalk at {}",
            car.place().x(),
            crosswalk.x()
        );
    }
}

/// **While it drives on past her at the curb of a crosswalk, a step off it is never into the moving car**: whenever she
/// runs out, straight across or at an angle, from the curb's edge or half a tile behind it, facing the road or along it,
/// from the car a street off to the car beside her, it stands before any of her ground meets its front or its side.
#[test]
fn it_stands_when_she_steps_off_the_curb_in_front_of_it() {
    let map = street_map(MAIN_ROAD);
    let crosswalk = a_crosswalk(&map);
    let row = patrol(&map);
    let across = map.lattice().across();
    let tile_row = i64::from(map.grid().tile_at(crosswalk).y);
    let edge = across.start_px(across.index_at(tile_row)) + across.sidewalk_px();
    let travel = *map.ground_rule().travel();
    let route = [
        crosswalk - Vec2::new(160.0, 0.0),
        crosswalk + Vec2::new(400.0, 0.0),
    ];
    let (mut close, mut after) = (0, 0_u32);
    let (mut struck, mut touched) = (Vec::new(), Vec::new());
    for back_by in [2.0, 18.0] {
        for turned in [0.0, 15.0, -15.0, 30.0, -30.0, 45.0, -45.0] {
            for faced in [Vec2::DOWN, Vec2::RIGHT] {
                for _ in 0..2 {
                    after = (after + 37) % 132;
                    let case = format!(
                        "{after} ticks in, {back_by} px behind the curb, turned {turned}, facing {faced:?}"
                    );
                    let mut at = Vec2::new(crosswalk.x(), edge - back_by);
                    let mut faces = faced;
                    let mut road = Road::new(&map);
                    road.put_her(at, faces, Vec2::ZERO);
                    road.wish_follows(HOLDS_SECONDS);
                    let mut car = road.car(&row, &route);
                    let mut going = Vec2::ZERO;
                    let angle = deg_to_rad(turned);
                    let way = Vec2::DOWN.rotated(angle);
                    let crosses = (across.road_px() / tuning::RUN_SPEED / STEP).ceil() as u32;
                    for i in 0..after + crosses {
                        if i == after {
                            let ahead = at.x() - car.place().x();
                            close += u32::from(ahead > -30.0 && ahead < 90.0);
                        }
                        if i >= after {
                            going = eased(&travel, going, way, tuning::RUN_SPEED, STEP);
                            faces = turned_toward(faces, way, STEP);
                            at += going * STEP;
                        }
                        road.put_her(at, faces, going);
                        road.wish_follows(STEP);
                        if !road.is_level_with_a_crosswalk(false) {
                            // Off the end of the crosswalk.
                            break;
                        }
                        let was = car.place();
                        road.step(&mut car);
                        if road.strikes(&car) {
                            struck.push(case.clone());
                            break;
                        }
                        let ground = &road.her().ground;
                        if car.touch().there(car.place(), car.facing()).gap(ground) <= 1.0 {
                            if !car.place().is_equal_approx(was)
                                && at.x() > car.place().x() - to_its_nose(&row, &car)
                            {
                                touched.push(case.clone());
                            }
                            break;
                        }
                    }
                }
            }
        }
    }
    assert!(
        struck.is_empty(),
        "it strikes her on steps off the curb:\n{}",
        struck.join("\n")
    );
    assert!(
        touched.is_empty(),
        "its front or side touches her while it moves:\n{}",
        touched.join("\n")
    );
    assert!(close >= 15, "she stepped out close to it {close} times");
}

/// **It stops for her at the crosswalk it comes to and at no other**: with her on the road of one further off than it
/// sees, it drives on, mid-block and with its nose in a junction a street back alike.
#[test]
fn it_does_not_stand_for_her_on_a_crosswalk_far_off() {
    let map = street_map(MAIN_ROAD);
    let row = patrol(&map);
    let lattice = map.lattice();
    let (up, across) = (lattice.up(), lattice.across());
    let lane = a_crosswalk(&map).y();
    let tile_row = i64::from(map.grid().tile_at(Vec2::new(0.0, lane)).y);
    let curb = across.start_px(across.index_at(tile_row)) + across.sidewalk_px();
    // In the other lane, since a car stands for her in its own lane however far its horn reaches.
    let her = Vec2::new(
        up.start_px(4) + up.sidewalk_px() * 0.5,
        lane + across.road_px() * 0.5,
    );
    assert!(
        Road::new(&map).city().is_crossing(map.grid().tile_at(her)),
        "she stands on a crosswalk"
    );
    let reach = row
        .vehicle_ground()
        .expect("a row that drives")
        .half_length(false);
    for from in [
        her.x() - tuning::CAR_ZEBRA_SIGHT - reach - 20.0,
        up.start_px(3) + up.sidewalk_px() + 10.0 - reach,
        up.start_px(1) - 100.0,
    ] {
        for walks_to_it in [false, true] {
            let at = if walks_to_it {
                Vec2::new(her.x(), curb - 20.0)
            } else {
                her
            };
            let going = if walks_to_it {
                Vec2::new(0.0, tuning::WALK_SPEED)
            } else {
                Vec2::ZERO
            };
            let mut road = Road::new(&map);
            road.put_her_without_her_stroller(at);
            let mut car = road.car(
                &row,
                &[Vec2::new(from, lane), Vec2::new(her.x() + 400.0, lane)],
            );
            for _ in 0..(0.5 / STEP) as u32 {
                road.wish_follows_her_going(STEP, going);
                road.step(&mut car);
            }
            let steps_out = road
                .on_the_street()
                .crossings
                .iter()
                .any(|one| !one.road_runs_up && one.steps_out);
            assert!(
                steps_out && car.place().x() > from + 20.0,
                "{} px off, walking to the road {walks_to_it}: steps out {steps_out}, it came {} px",
                her.x() - from,
                car.place().x() - from
            );
        }
    }
}

/// **Nothing enters a box it cannot leave.** With her at the crosswalk on the far side of a junction, the car holds at
/// the box's entry line rather than standing inside the box short of that crosswalk: at an ordinary junction, and at the
/// main road on the side street's green, where the main road's traffic would otherwise be held up behind it; driving
/// east and driving west; with her on either tile of that crosswalk, in its lane or at the curb (40 px out). Back by the
/// wall (64 px out) she wants nothing, nor at the curb of the main road's junction, where the light tells her when:
/// there the car drives on.
#[test]
fn a_far_crosswalk_holds_it_out_of_the_box() {
    let map = street_map(MAIN_ROAD);
    let row = patrol(&map);
    let lattice = map.lattice();
    let (up, across) = (lattice.up(), lattice.across());
    let lane_row = lane_to_the_main_road(&map);
    let period = up.period();
    let has_crosswalks = |c: i64| {
        let tile = |x: i64| map.laid_tile(Cell::new(x as i32, lane_row));
        let paint = [
            c * period,
            c * period + 1,
            c * period + up.width() - 2,
            c * period + up.width() - 1,
        ];
        paint.iter().all(|&x| tile(x) == base::TileType::Crossing)
            && tile(c * period - 4) == base::TileType::Road
            && tile(c * period + up.width() + 4) == base::TileType::Road
    };
    let ordinary = (1..map.main_road_corridor())
        .find(|&c| has_crosswalks(c))
        .expect("an ordinary junction on that lane with crosswalks either side");
    let street = across.index_at(i64::from(lane_row));
    let lane =
        facts::CrowdLanes::lane_center(across, street, across.offset_at(i64::from(lane_row)));
    let green = Cell::new(map.main_road_corridor() as i32, street as i32);
    let columns = map.grid().columns();
    let mut worst = f64::NEG_INFINITY;
    let mut cases = 0;
    for c in [ordinary, map.main_road_corridor()] {
        let what = if c == map.main_road_corridor() {
            "the main road"
        } else {
            "an ordinary junction"
        };
        let low = up.start_px(c);
        for direction in [1.0, -1.0] {
            let near = if direction > 0.0 {
                low
            } else {
                low + up.width_px()
            };
            let first = c * period
                + if direction > 0.0 {
                    up.width() - lattice.sidewalk()
                } else {
                    0
                };
            let start = Vec2::new(near - direction * 220.0, lane);
            let route = [start, start + Vec2::new(direction * 820.0, 0.0)];
            for k in 0..lattice.sidewalk() {
                for out in [0.0, 40.0, 64.0] {
                    let her = Vec2::new(columns.middle_of(first + k), lane - out);
                    let mut road = Road::new(&map);
                    let lights = road.lights();
                    lights.restart_cycle();
                    while !lights.green_for(green, false) {
                        lights.advance(0.25);
                    }
                    road.put_her(her, Vec2::UP, Vec2::ZERO);
                    let mut car = road.car(&row, &route);
                    let mut furthest = f64::NEG_INFINITY;
                    for _ in 0..(6.0 / STEP) as u32 {
                        drive(&mut road, &mut car);
                        let nose = (car.place().x() - near) * direction + to_its_nose(&row, &car);
                        furthest = furthest.max(nose);
                    }
                    cases += 1;
                    worst = worst.max(furthest);
                    if out == 64.0 || out == 40.0 && c == map.main_road_corridor() {
                        assert!(
                            furthest > 0.0,
                            "at {what}, her on the sidewalk {out} px out: it drives on"
                        );
                        continue;
                    }
                    assert!(
                        furthest <= -tuning::CAR_STOP_LINE_SPARE + 0.5
                            && stands(&mut road, &mut car),
                        "at {what}, driving {direction}, her at the far crosswalk's tile {}, {out} px out: it holds at the \
                         box's entry line (nose {furthest} px from the box)",
                        k + 1
                    );
                }
            }
        }
    }
    assert_eq!(
        cases, 24,
        "every case ran; the furthest nose {worst} px from the box"
    );
}

/// **Every corner of its route is known to it before the junction, not the first alone**: once round one, it waits before
/// the box it turns off in next while she is on the crosswalk it turns onto there.
#[test]
fn the_crosswalk_of_its_second_corner_holds_it_out_of_the_box() {
    let map = street_map(MAIN_ROAD);
    let row = patrol(&map);
    let lattice = map.lattice();
    let (up, across) = (lattice.up(), lattice.across());
    let down = lane_line(&map, true, 2, 1.0);
    let into = lane_line(&map, false, 1, 1.0);
    let out = lane_line(&map, false, 2, 1.0);
    let her = Vec2::new(up.end_px(2) - up.sidewalk_px() * 0.5, out);
    assert!(
        Road::new(&map).city().is_crossing(map.grid().tile_at(her)),
        "she stands on the crosswalk past the second corner"
    );
    let mut road = Road::new(&map);
    road.put_her_without_her_stroller(her);
    let route = [
        Vec2::new(down - 200.0, into),
        Vec2::new(down, into),
        Vec2::new(down, out),
        Vec2::new(down + 400.0, out),
    ];
    let mut car = road.car(&row, &route);
    let nose = row
        .vehicle_ground()
        .expect("a row that drives")
        .half_length(true);
    for _ in 0..(12.0 / STEP) as u32 {
        road.wish_follows(STEP);
        road.step(&mut car);
    }
    let short = across.start_px(2) - car.place().y() - nose;
    assert!(
        (car.place().x() - down).abs() < 0.01 && (0.0..40.0).contains(&short),
        "it waits before the junction it turns off in ({short} px short of it)"
    );
}

/// **A driving car with its nose in the box strikes her on the far crosswalk only after the shortest fair horn**: the
/// patrol drives east or west with its nose 60 px into the box, and she walks at her own pace over the far crosswalk from
/// the sidewalk 97 px off its lane. Driving on out of the box over it would strike her well inside the horn's warning;
/// the car stops short of the paint, and nobody is struck at all.
#[test]
fn a_driving_car_in_the_box_never_strikes_her_walking_over_the_far_crosswalk() {
    const BOX: i64 = 1;
    let map = street_map(MAIN_ROAD);
    let row = patrol(&map);
    let lattice = map.lattice();
    let up = lattice.up();
    for direction in [1.0, -1.0] {
        let near = if direction > 0.0 {
            up.start_px(BOX)
        } else {
            up.end_px(BOX)
        };
        let lane = lane_line(&map, false, BOX, direction);
        let half = row
            .vehicle_ground()
            .expect("a row that drives")
            .half_length(false);
        let start = Vec2::new(near + direction * 60.0, lane) - Vec2::new(direction * half, 0.0);
        let route = [start, start + Vec2::new(direction * 820.0, 0.0)];
        let mut road = Road::new(&map);
        road.put_her_without_her_stroller(Vec2::ZERO);
        let mut car = road.car(&row, &route);
        // It is one already driving before it is told of her.
        road.step(&mut car);
        let tile = BOX * up.period() + if direction > 0.0 { up.width() - 1 } else { 0 };
        let mut at = Vec2::new(map.grid().columns().middle_of(tile), lane - 97.0);
        road.put_her(at, Vec2::DOWN, Vec2::ZERO);
        let (mut warned_at, mut struck_at) = (None, None);
        for i in 0..(6.0 / STEP) as u32 {
            let walks = at.y() < lane;
            let going = if walks {
                Vec2::DOWN * tuning::WALK_SPEED
            } else {
                Vec2::ZERO
            };
            road.put_her(at, Vec2::DOWN, going);
            drive(&mut road, &mut car);
            at += going * STEP;
            road.put_her(at, Vec2::DOWN, going);
            let now = f64::from(i) * STEP;
            if warned_at.is_none() && road.warns(&car) {
                warned_at = Some(now);
            }
            if struck_at.is_none() && road.strikes(&car) {
                struck_at = Some(now);
            }
        }
        let owed = tuning::required_horn_time(lattice.widest_road_px());
        assert!(
            struck_at.is_none_or(|struck| warned_at.is_some_and(|warned| struck - warned >= owed)),
            "driving {direction} with its nose in the box and her walking over the far crosswalk, struck at {struck_at:?} \
             with the horn from {warned_at:?} (needs {owed} s, or no strike)"
        );
    }
}
