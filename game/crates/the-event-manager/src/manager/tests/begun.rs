//! How a day begins, what a dawn decides between its parts, and the power that goes on the last night.

use super::super::{Blackout, PlannedBy, StreamsBy, before_the_rows, hold_the_streets};
use super::{EAST, Street, dressed};
use base::{CellRect, Vec2, tuning};
use facts::plan::day_events::DayEvents;
use facts::{CityNow, ClosureKind, EventPlan, HeldFor, RegionPlan, RoadClosure, WorldMap};
use ports::{DaysPlans, LiveEvents, SendAsk, Told};
use rows::DaySpec;
use std::rc::Rc;

fn spec(day: i64) -> DaySpec {
    DaySpec::for_day(day, tuning::day_length(day))
}

fn begin(street: &mut Street, planned: PlannedBy) {
    let mut sender = std::mem::take(&mut street.sender);
    street.with(|manager, around| manager.begin_day(&spec(1), planned, &mut sender, around));
    street.sender = sender;
}

fn has_bodies(street: &Street) -> bool {
    !street.ground.obstructed_tiles().is_empty()
}

#[test]
fn a_day_begins_with_its_bodies_on_the_ground_the_streets_round_her_drawn_and_what_is_near_there() {
    let mut street = Street::new(dressed::nothing);
    street.lay("market_stall", Vec2::new(2400.0, 48.0));
    street.lay("dog_walker", Vec2::new(300.0, 48.0));
    begin(&mut street, PlannedBy::Dawn);
    assert!(has_bodies(&street), "of the stall she is far from");
    assert_eq!(LiveEvents::ids(street.manager.living()).len(), 1);
    assert_eq!(street.sender.days_begun, 1);
    let drawn = |ask: &SendAsk| {
        matches!(ask, SendAsk::TheGroundRound(at, reach)
            if *at == street.her.place && *reach == tuning::EVENT_STREAM_RADIUS)
    };
    assert_eq!(
        street.sender.asked.iter().filter(|ask| drawn(ask)).count(),
        1
    );
}

#[test]
fn the_escape_writes_no_bodies_and_a_scene_does() {
    for (planned, writes) in [(PlannedBy::TheEscape, false), (PlannedBy::AScene, true)] {
        let mut street = Street::new(dressed::nothing);
        street.lay("market_stall", Vec2::new(2400.0, 48.0));
        begin(&mut street, planned);
        assert_eq!(has_bodies(&street), writes);
    }
}

#[test]
fn a_world_that_is_there_at_once_begins_with_all_of_it() {
    let mut street = Street::new(dressed::nothing);
    street.lay("dog_walker", Vec2::new(2400.0, 48.0));
    street.manager.living_mut().stream_by(StreamsBy::AllAtOnce);
    begin(&mut street, PlannedBy::TheEscape);
    assert_eq!(LiveEvents::ids(street.manager.living()).len(), 1);
}

/// One street of the drawn city by its place in the network.
fn segments(street: &Street) -> Vec<facts::Segment> {
    let network = street.ground.map.street_network();
    network.around_blocks(CellRect::new(3, 3, 1, 1))
}

#[test]
fn the_walls_the_doors_and_the_streets_round_her_home_are_held_and_yesterdays_are_let_go() {
    let mut street = Street::new(dressed::nothing);
    let some = segments(&street);
    let mut regions = RegionPlan::new();
    regions.add_wall(some[0]);
    regions.add_door(some[1]);
    let yesterday = some[3].key();
    street.ground.today.hold_segment(yesterday, HeldFor::Seal);
    let home = street.ground.map.home_block_coordinate();
    let round = CellRect::new(home.x, home.y, 1, 1);
    let network = street.ground.map.street_network();
    let round: Vec<base::StreetId> = network
        .around_blocks(round)
        .iter()
        .map(|one| one.key())
        .collect();
    assert!(!round.is_empty());
    let closed = RoadClosure::of_a_street(ClosureKind::Roadworks, some[2]);
    let ground = &mut street.ground;
    hold_the_streets(
        &mut ground.today,
        &ground.map,
        &spec(5),
        &[closed],
        &regions,
    );
    let held = ground.today.held_streets();
    assert!(held.is_for(some[0].key(), HeldFor::Wall));
    assert!(held.is_for(some[1].key(), HeldFor::Door));
    assert!(held.is_for(some[2].key(), HeldFor::Closure));
    assert!(!held.has(yesterday));
    assert!(
        round
            .iter()
            .all(|street| held.is_for(*street, HeldFor::Home))
    );
}

#[test]
fn a_days_plan_holds_its_rows_then_the_seals_the_walls_and_the_doors() {
    let street = Street::new(dressed::nothing);
    let at = |x: f64| EventPlan::as_it_stands(&street.row("dog_walker"), Vec2::new(x, 48.0), EAST);
    let mut regions = RegionPlan::new();
    regions.add_wall_plan(at(300.0));
    regions.add_door_plan(at(400.0));
    let city = CityNow {
        map: &street.ground.map,
        today: &street.ground.today,
    };
    let before = before_the_rows(
        city,
        &street.run,
        13,
        &street.rows,
        vec![at(200.0)],
        &regions,
    );
    assert_eq!(before.doors, [Vec2::new(400.0, 48.0)]);
    let stands: Vec<f64> = before
        .standing
        .iter()
        .map(|one| one.placed_at().x())
        .collect();
    assert_eq!(stands, [200.0, 300.0]);
    assert!(before.standing.iter().all(EventPlan::is_a_fixed_part));
    assert!(!before.standing[0].is_in_the_wall() && before.standing[1].is_in_the_wall());
    let roadblock = before.roadblock.as_ref().expect("the task of day 13");
    assert_eq!(roadblock.id(), rows::resistance_steps::guarded_row_on(13));
    let mut events = DayEvents::over(before.calm.clone(), before.standing.clone());
    events.add(at(100.0));
    let plan = before.with_the_rows(&events, &regions);
    let laid: Vec<f64> = plan.plans().iter().map(|one| one.placed_at().x()).collect();
    assert_eq!(laid, [100.0, 200.0, 300.0, 400.0]);
    assert!(plan.belongs_to_a_day() && plan.doors() == [Vec2::new(400.0, 48.0)]);
    let ordinary = before_the_rows(city, &street.run, 5, &street.rows, Vec::new(), &regions);
    assert!(ordinary.roadblock.is_none());
}

/// A mast she hears, one she is far from, and a dog walker.
fn a_street_with_masts() -> Street {
    let mut street = Street::new(dressed::nothing);
    for (x, mast) in [(300.0, "near"), (2400.0, "far"), (340.0, "")] {
        let id = street.lay("dog_walker", Vec2::new(x, 48.0));
        if !mast.is_empty() {
            street.plans.plan_mut(id).stand_as_a_mast(mast);
        }
    }
    street.step(0.1);
    street
}

fn look(street: &mut Street, power: &mut Blackout, is_sabotaged: bool) {
    let mut lights = street.lights.clone();
    let her = street.her.place;
    street.with(|manager, around| {
        power.step(
            her,
            is_sabotaged,
            &mut lights,
            manager.living_mut(),
            &mut around.on(),
        );
    });
    street.lights = lights;
}

#[test]
fn the_city_goes_dark_once_with_everything_that_burns_and_speaks_and_stays_so_until_the_day_is_given_back()
 {
    let mut street = a_street_with_masts();
    let city = CityNow {
        map: &street.ground.map,
        today: &street.ground.today,
    };
    let mut power = Blackout::of(city, &spec(14), false);
    look(&mut street, &mut power, false);
    assert!(power.has_power() && street.lights.is_powered());
    assert!(power.lamps(0.2).strength > 0.0 && power.lamps(0.6).strength == 0.0);
    street.told.clear();
    for _ in 0..2 {
        look(&mut street, &mut power, true);
    }
    assert_eq!(street.told, [Told::CityWentDark, Told::CityWentQuiet]);
    assert!(!power.has_power() && !street.lights.is_powered());
    let lamps = power.lamps(0.2);
    assert!(!lamps.has_power && lamps.strength == 0.0);
    let ids = street.plans.ids().to_vec();
    let silenced = ids.iter().map(|id| street.plans.today(*id).is_silenced());
    assert_eq!(silenced.collect::<Vec<_>>(), [true, true, false]);
    street.told.clear();
    look(&mut street, &mut power, false);
    assert!(power.has_power() && street.lights.is_powered() && street.told.is_empty());
}

#[test]
fn the_power_goes_no_sooner_than_512_px_from_the_station_and_the_flag_stands_in_for_the_deed() {
    let mut street = Street::new(dressed::nothing);
    let map = {
        let lattice = street.ground.map.lattice().clone();
        let line = ".".repeat(80);
        let drawn = [&*line, &*line, &*line, &*line, &*line];
        let mut draft = facts::CityDraft::drawn(&lattice, &drawn).expect("letters it knows");
        let door = segments(&street)[0].key();
        draft.record_power_station(CellRect::new(0, 0, 2, 1), door, CellRect::new(0, 0, 1, 1));
        draft.finish()
    };
    let today = facts::Today::new(&map);
    let city = CityNow {
        map: &map,
        today: &today,
    };
    let lot = city.tile_rect_to_world(map.lattice().blocks_rect(map.power_station_blocks()));
    let mut power = Blackout::of(city, &spec(14), true);
    let beside = Vec2::new(lot.end().x() + 511.0, lot.position.y() + 4.0);
    street.her_at(beside);
    look(&mut street, &mut power, false);
    assert!(power.has_power());
    street.her_at(beside + EAST);
    look(&mut street, &mut power, false);
    assert!(!power.has_power());
    // Walking back lights nothing.
    street.her_at(beside);
    look(&mut street, &mut power, false);
    assert!(!power.has_power());
    assert_eq!(
        street.told,
        [Told::CityWentDark],
        "there is no mast to fall silent"
    );
}

#[test]
fn a_mast_in_the_world_hears_that_it_is_silent() {
    let mut street = a_street_with_masts();
    let on = |street: &mut Street| {
        street.with(|manager, around| manager.living_mut().silence_every_mast(&mut around.on()))
    };
    assert_eq!(on(&mut street), 2);
    let living = street.manager.living();
    let ids = LiveEvents::ids(living).iter();
    let silent = ids.filter(|id| living.now(**id).expect("it lives").is.silenced);
    assert_eq!(silent.count(), 1);
}

/// The escape's city was dark before she came into it, and its city section holds none of the streets round home.
#[test]
fn the_escape_is_dark_from_its_first_step_and_holds_no_home_streets() {
    let escape = DaySpec::for_section(2, 60.0, "", rows::day_spec::DEFAULT_ESCAPE_BAG);
    let mut street = Street::new(dressed::nothing);
    let city = CityNow {
        map: &street.ground.map,
        today: &street.ground.today,
    };
    let mut power = Blackout::of(city, &escape, false);
    look(&mut street, &mut power, false);
    assert!(!power.has_power());
    let ground = &mut street.ground;
    hold_the_streets(
        &mut ground.today,
        &ground.map,
        &escape,
        &[],
        &RegionPlan::new(),
    );
    let home = ground.map.home_block_coordinate();
    let round = CellRect::new(home.x, home.y, 1, 1);
    let held = ground.today.held_streets();
    let network = ground.map.street_network();
    let mut beside = network.around_blocks(round).into_iter();
    assert!(beside.all(|street| !held.has(street.key())));
}

#[test]
fn the_power_station_is_as_far_as_its_nearest_point_from_every_side() {
    let mut street = Street::new(dressed::nothing);
    let map = {
        let lattice = street.ground.map.lattice().clone();
        let line = ".".repeat(80);
        let drawn = [&*line, &*line, &*line, &*line, &*line];
        let mut draft = facts::CityDraft::drawn(&lattice, &drawn).expect("letters it knows");
        let door = segments(&street)[0].key();
        draft.record_power_station(CellRect::new(0, 0, 2, 1), door, CellRect::new(0, 0, 1, 1));
        draft.finish()
    };
    let today = facts::Today::new(&map);
    let city = CityNow {
        map: &map,
        today: &today,
    };
    let lot = city.tile_rect_to_world(map.lattice().blocks_rect(map.power_station_blocks()));
    let middle = lot.position + lot.size * 0.5;
    let end = lot.end();
    for (near, out) in [
        (Vec2::new(middle.x(), end.y() + 511.0), Vec2::new(0.0, 1.0)),
        (
            Vec2::new(middle.x(), lot.position.y() - 511.0),
            Vec2::new(0.0, -1.0),
        ),
        (Vec2::new(end.x() + 511.0, middle.y()), EAST),
        (Vec2::new(lot.position.x() - 511.0, middle.y()), -EAST),
    ] {
        let mut power = Blackout::of(city, &spec(14), false);
        street.her_at(near);
        look(&mut street, &mut power, true);
        assert!(power.has_power(), "{near:?}");
        street.her_at(near + out * 1.5);
        look(&mut street, &mut power, true);
        assert!(!power.has_power(), "{near:?}");
    }
}

#[test]
fn the_roadblock_of_day_13_is_as_hot_as_the_run_and_the_days_gates_go_with_its_plan() {
    let mut street = Street::new(dressed::nothing);
    street.run.resistance_mut().set_progress(4);
    let mut regions = RegionPlan::new();
    regions.add_gate(facts::GateState::new(Vec2::new(64.0, 32.0), true));
    let city = CityNow {
        map: &street.ground.map,
        today: &street.ground.today,
    };
    let before = before_the_rows(city, &street.run, 13, &street.rows, Vec::new(), &regions);
    let row = street.row(rows::resistance_steps::guarded_row_on(13));
    let hot = street.rows.heated(&row, 4);
    assert!(!Rc::ptr_eq(&hot, &row), "the row has a hot copy");
    let roadblock = before.roadblock.clone().expect("the task of day 13");
    assert!(Rc::ptr_eq(&roadblock, &hot));
    let events = DayEvents::over(before.calm.clone(), before.standing.clone());
    let plan = before.with_the_rows(&events, &regions);
    assert_eq!(plan.gates().all(), regions.gates().all());
    assert_eq!(plan.gates().all().len(), 1);
}
