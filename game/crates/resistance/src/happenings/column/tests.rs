use super::{Column, bring_at, comes, fits_at};
use crate::testing::{Siting, Stage, town_with};
use base::{Random, Rect, Vec2, tuning};
use facts::{CityNow, CrowdLanes, WorldMap};
use ports::{Comes, ComesBy, SeenGround, StartRule, WarnedBy, WarningId};

/// The street up the town that is the main road.
const MAIN: i64 = 3;

fn stage() -> Stage {
    let map = town_with(|draft, _| draft.lay_main_road(MAIN));
    let mut stage = Stage::on(map);
    stage.run.start_run(7);
    let size = stage.city.size_in_tiles();
    let middle = stage.city.map.lattice().up().middle_px(MAIN);
    stage.her.place = Vec2::new(middle, f64::from(size.y) * 32.0 * 0.5);
    stage
}

fn step(stage: &mut Stage, column: &mut Column, walked: f64, elapsed: f64) -> usize {
    let mut chance = Random::new(3);
    stage.lend(|around, _| column.step(walked, elapsed, &mut chance, around));
    stage.warnings.badges().len()
}

fn middle(stage: &Stage) -> f64 {
    stage.city.map.lattice().up().middle_px(MAIN)
}

#[test]
fn it_comes_once_she_is_near_the_main_road_and_on_her_way_or_late_wherever_she_is() {
    let mut near = stage();
    let mut column = Column::of(true);
    let off = middle(&near);
    near.her.place = Vec2::new(off - 481.0, near.her.place.y());
    assert_eq!(step(&mut near, &mut column, 18.0, 99.0), 0, "too far");
    near.her.place = Vec2::new(off - 480.0, near.her.place.y());
    assert_eq!(
        step(&mut near, &mut column, 17.9, 99.0),
        0,
        "not on her way"
    );
    assert_eq!(step(&mut near, &mut column, 18.0, 99.0), 1);
    assert_eq!(step(&mut near, &mut column, 18.0, 99.0), 1, "once");
    for (off_the_middle, up) in [(481.0, 0), (480.0, 1)] {
        let mut east = stage();
        let x = middle(&east) + off_the_middle;
        east.her.place = Vec2::new(x, east.her.place.y());
        assert_eq!(step(&mut east, &mut Column::of(true), 18.0, 99.0), up);
    }
    let mut late = stage();
    late.her.place = Vec2::new(0.0, late.her.place.y());
    assert_eq!(step(&mut late, &mut Column::of(true), 0.0, 100.0), 1);
}

#[test]
fn a_day_that_owes_none_and_a_city_with_no_main_road_get_none() {
    let mut owed_none = stage();
    assert_eq!(
        step(&mut owed_none, &mut Column::of(false), 100.0, 100.0),
        0
    );
    let mut none = Stage::on(town_with(|_, _| {}));
    assert_eq!(step(&mut none, &mut Column::of(true), 100.0, 100.0), 0);
    assert!(none.said().is_empty());
}

/// The road's two ends a truck's middle may stand at.
fn ends(stage: &Stage) -> (f64, f64) {
    (16.0, stage.city.world_size().y() - 16.0)
}

/// The warning put up on a stage, with the way it goes.
fn warned(stage: &mut Stage) -> (ports::Warned, f64) {
    let mut column = Column::of(true);
    assert_eq!(step(stage, &mut column, 100.0, 100.0), 1);
    let warning = stage.warnings.get(WarningId(1)).expect("up").clone();
    let ComesBy::ItsLane { going, .. } = warning.way else {
        panic!("in its lane");
    };
    (warning, going.y())
}

#[test]
fn the_warning_is_for_the_resistance_and_comes_down_its_lane_just_out_of_her_sight() {
    let mut stage = stage();
    let (warning, going) = warned(&mut stage);
    let street = stage.city.map.lattice().up();
    let x = CrowdLanes::lane_center(street, MAIN, CrowdLanes::road_lane(street, going));
    let ComesBy::ItsLane {
        lane, low, high, ..
    } = warning.way
    else {
        unreachable!()
    };
    assert_eq!(warning.by, WarnedBy::Resistance);
    assert_eq!(lane, Vec2::new(x, 0.0));
    assert_eq!((low, high), ends(&stage));
    assert_eq!(warning.row.id(), "military_convoy");
    assert!(
        warning.row.warns_before_it_exists() && warning.along.is_none() && !warning.is_the_pelican
    );
    assert_eq!(warning.place.x(), Vec2::new(x, 0.0).x());
    assert_eq!(warning.logged_name, "military_convoy");
    assert_eq!(warning.her, stage.her.place);
    let off = (warning.place.y() - stage.her.place.y()) * going;
    assert!(off < 0.0, "up the road from her: {off}");
    let way = if going > 0.0 { "south" } else { "north" };
    assert_eq!(
        stage.said(),
        [format!(
            "a column of 3 trucks is coming down the main road {way}"
        )]
    );
}

#[test]
fn when_its_time_is_over_the_trucks_come_one_behind_the_other() {
    let mut stage = stage();
    let (warning, going) = warned(&mut stage);
    stage.said();
    let came = stage.lend(|around, _| comes(&warning, around));
    let Comes::Came(ids) = came else {
        panic!("there is room: {came:?}");
    };
    assert_eq!(ids.len(), 3);
    let spawned: Vec<_> = stage
        .events
        .spawned
        .iter()
        .map(|(_, spawn)| spawn.clone())
        .collect();
    let far = if going > 0.0 {
        ends(&stage).1
    } else {
        ends(&stage).0
    };
    let convoy = stage.rows.by_id("military_convoy").expect("the truck");
    for (i, spawn) in spawned.iter().enumerate() {
        let back = -going * tuning::COLUMN_SPACING * i as f64;
        assert_eq!(
            spawn.at,
            Vec2::new(warning.place.x(), spawned[0].at.y() + back)
        );
        assert_eq!(spawn.route, [spawn.at, Vec2::new(warning.place.x(), far)]);
        assert!(spawn.was_warned && spawn.row.warns_before_it_exists());
        assert_eq!(
            spawn.facing,
            Vec2::RIGHT,
            "east, as whatever parks along no street"
        );
        assert_eq!(spawn.aged, convoy.age_when_warned());
        assert!(spawn.aged > 0.0);
    }
    let way = if going > 0.0 { "south" } else { "north" };
    assert_eq!(
        stage.said(),
        [format!(
            "a column of 3 trucks comes down the main road {way}"
        )]
    );
}

/// Makes the whole road seen, and no place that an end of it holds the column at one she cannot see.
fn leave_no_place(stage: &mut Stage) {
    stage.view = SeenGround {
        picture: Rect::at(Vec2::new(-1.0e5, -1.0e5), Vec2::new(2.0e5, 2.0e5)),
        margin: 0.0,
        covered: None,
    };
    stage.siting = Some(Siting::that_allows(StartRule::LegalGround));
}

fn open_a_place(stage: &mut Stage) {
    stage.view = Stage::on(town_with(|_, _| {})).view;
    stage.siting = None;
}

#[test]
fn where_the_lane_has_no_place_out_of_her_sight_the_column_stays_owed_until_it_has() {
    let mut stage = stage();
    let mut column = Column::of(true);
    leave_no_place(&mut stage);
    assert_eq!(step(&mut stage, &mut column, 100.0, 100.0), 0);
    assert!(stage.said().is_empty(), "nothing is said to come");
    open_a_place(&mut stage);
    assert_eq!(step(&mut stage, &mut column, 100.0, 100.0), 1);
}

#[test]
fn a_warning_whose_time_is_over_waits_while_the_lane_has_no_place_out_of_her_sight() {
    let mut stage = stage();
    let (warning, _) = warned(&mut stage);
    leave_no_place(&mut stage);
    let answer = stage.lend(|around, _| comes(&warning, around));
    assert_eq!(answer, Comes::NotYet);
    assert!(stage.events.spawned.is_empty());
}

#[test]
fn the_trucks_are_made_level_with_where_she_has_walked_to_by_then() {
    let mut stage = stage();
    let (warning, _) = warned(&mut stage);
    let off = warning.place.y() - stage.her.place.y();
    stage.her.place += Vec2::new(0.0, 200.0);
    stage.lend(|around, _| comes(&warning, around));
    let front = stage.events.spawned[0].1.at;
    assert_eq!(front.y() - stage.her.place.y(), off);
    assert_ne!(front, warning.place);
}

#[test]
fn a_warning_that_is_no_column_is_not_answered() {
    let mut stage = stage();
    let (mut warning, _) = warned(&mut stage);
    warning.way = ComesBy::HerLine {
        direction: Vec2::RIGHT,
    };
    assert_eq!(
        stage.lend(|around, _| comes(&warning, around)),
        Comes::Never
    );
}

#[test]
fn from_the_end_with_room_for_it_behind_her() {
    // She is at the road's very top: a column coming south has no room behind her, so it comes north, whatever the draw
    // said, and at the very bottom the other way round.
    for (y, want) in [(20.0, -1.0), (f64::MAX, 1.0)] {
        for seed in 0..6 {
            let mut stage = stage();
            let deep = stage.city.world_size().y();
            stage.her.place = Vec2::new(stage.her.place.x(), y.min(deep - 20.0));
            let mut chance = Random::new(seed);
            let mut column = Column::of(true);
            stage.lend(|around, _| column.step(100.0, 100.0, &mut chance, around));
            if let Some(warning) = stage.warnings.get(WarningId(1)) {
                let ComesBy::ItsLane { going, .. } = warning.way else {
                    panic!("in its lane");
                };
                assert_eq!(going.y(), want, "seed {seed} at {y}");
            }
        }
    }
}

#[test]
fn a_column_fits_where_its_front_and_its_back_are_in_the_lane_and_on_the_map() {
    let stage = stage();
    let city = CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    };
    let street = stage.city.map.lattice().up();
    let x = CrowdLanes::lane_center(street, MAIN, CrowdLanes::road_lane(street, 1.0));
    let deep = stage.city.world_size().y();
    let back = tuning::COLUMN_SPACING * 2.0;
    assert!(fits_at(city, Vec2::new(x, 16.0 + back), 1.0));
    assert!(
        !fits_at(city, Vec2::new(x, 15.0 + back), 1.0),
        "its last is off the map"
    );
    assert!(fits_at(city, Vec2::new(x, deep - 16.0), 1.0));
    assert!(!fits_at(city, Vec2::new(x, deep - 15.0), 1.0));
    assert!(
        !fits_at(city, Vec2::new(x + 1.0, 500.0), 1.0),
        "out of the lane"
    );
    let north = CrowdLanes::lane_center(street, MAIN, CrowdLanes::road_lane(street, -1.0));
    assert!(fits_at(city, Vec2::new(north, deep - 16.0 - back), -1.0));
    assert!(!fits_at(city, Vec2::new(north, deep - 15.0 - back), -1.0));
}

#[test]
fn a_scene_sets_the_trucks_down_where_it_says() {
    let mut stage = stage();
    let street = stage.city.map.lattice().up();
    let x = CrowdLanes::lane_center(street, MAIN, CrowdLanes::road_lane(street, 1.0));
    let brought = stage.lend(|around, _| bring_at(Vec2::new(x, 600.0), 1.0, around));
    assert_eq!(brought.len(), 3);
    let at: Vec<f64> = stage
        .events
        .spawned
        .iter()
        .map(|(_, spawn)| spawn.at.y())
        .collect();
    assert_eq!(at, [600.0, 600.0 - 128.0, 600.0 - 256.0]);
}

#[test]
fn the_trucks_behind_are_kept_on_the_map_and_each_drives_to_the_far_end() {
    let mut stage = stage();
    let (top, bottom) = ends(&stage);
    let street = stage.city.map.lattice().up();
    let x = |going| CrowdLanes::lane_center(street, MAIN, CrowdLanes::road_lane(street, going));
    let (south, north) = (x(1.0), x(-1.0));
    stage.lend(|around, _| bring_at(Vec2::new(south, top + 100.0), 1.0, around));
    stage.lend(|around, _| bring_at(Vec2::new(north, 900.0), -1.0, around));
    let spawned: Vec<_> = stage
        .events
        .spawned
        .iter()
        .map(|(_, spawn)| spawn)
        .collect();
    let at: Vec<f64> = spawned.iter().map(|spawn| spawn.at.y()).collect();
    assert_eq!(at, [top + 100.0, top, top, 900.0, 1028.0, 1156.0]);
    let to: Vec<f64> = spawned.iter().map(|spawn| spawn.route[1].y()).collect();
    assert_eq!(to, [bottom, bottom, bottom, top, top, top]);
}

#[test]
fn a_column_going_north_does_not_fit_with_its_front_off_the_top() {
    let stage = stage();
    let city = CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    };
    let street = stage.city.map.lattice().up();
    let north = CrowdLanes::lane_center(street, MAIN, CrowdLanes::road_lane(street, -1.0));
    assert!(fits_at(city, Vec2::new(north, 16.0), -1.0));
    assert!(!fits_at(city, Vec2::new(north, 15.0), -1.0));
}

#[test]
fn which_end_it_comes_from_is_the_days_own_draw() {
    let mut both = [false, false];
    for seed in 0..12 {
        let mut stage = stage();
        stage.run.start_run(seed);
        let day = crate::COLUMN_DAY;
        let south = stage.run.day_rng(day, "happenings").randf() < 0.5;
        let mut happenings = crate::ResistanceHappenings::new();
        stage.lend(|around, beside| happenings.begin_day(day, true, around, beside));
        stage.her.velocity = Vec2::new(90.0, 0.0);
        stage.lend(|around, beside| happenings.step(100.0, around, beside));
        let warning = stage.warnings.get(WarningId(1)).expect("up");
        let ComesBy::ItsLane { going, .. } = warning.way else {
            panic!("in its lane");
        };
        assert_eq!(going.y() > 0.0, south, "seed {seed}");
        both[usize::from(south)] = true;
    }
    assert_eq!(both, [true, true]);
}

#[test]
fn the_end_the_day_picked_is_kept_down_to_just_the_room_for_its_place_behind_her() {
    let drawn_south = |seed| Random::new(seed).randf() < 0.5;
    let seed = (0..).find(|&seed| drawn_south(seed)).expect("a seed");
    for (short, want) in [(0.0, 1.0), (2.0, -1.0)] {
        let mut stage = stage();
        let convoy = stage.rows.by_id("military_convoy").expect("the truck");
        let lead = ports::lead_up_a_lane(rows::event_boxes::box_of(&stage.sizes, &convoy));
        let top = ends(&stage).0;
        stage.her.place = Vec2::new(stage.her.place.x(), top + lead - short);
        let mut chance = Random::new(seed);
        stage.lend(|around, _| Column::of(true).step(100.0, 100.0, &mut chance, around));
        let warning = stage.warnings.get(WarningId(1)).expect("up");
        let ComesBy::ItsLane { going, .. } = warning.way else {
            panic!("in its lane");
        };
        assert_eq!(going.y(), want, "{short} short of the lead");
    }
}
