//! The door is touched from the shell of the fire the run had: the day's own shell where it stands there.

use super::*;
use crate::ResistanceHappenings;
use crate::tasks::pursuers::Pursuers;
use crate::tasks::{ForTheTask, Ways};
use crate::testing::{Stage, town};
use base::Random;
use base::frontage;
use facts::EventPlan;
use facts::WorldMap;
use ports::{DaysPlans, FakeConfirms, FakePark, FakeSweep, LiveEvents};

fn place(stage: &mut Stage) -> Option<OnOffer> {
    let steps = rows::resistance_steps::all();
    let step = steps.iter().find(|step| step.day == 8 && !step.is_pickup);
    stage.lend(|around, beside| {
        let mut lent = Lent {
            around,
            task: &mut ForTheTask {
                confirms: &mut FakeConfirms(true),
                sender: &mut *beside.sender,
                happenings: &mut ResistanceHappenings::new(),
                cordon: &mut *beside.cordon,
                neighbors_walks: [&mut FakePark::default(), &mut FakePark::default()],
                sweeps: [
                    [&mut FakeSweep::default(), &mut FakeSweep::default()],
                    [&mut FakeSweep::default(), &mut FakeSweep::default()],
                ],
                districts: None,
            },
            chance: &mut Random::new(7),
            ways: &mut Ways::default(),
            pursuers: &mut Pursuers::default(),
            scene: &mut crate::tasks::pinned::OfAScene::default(),
            day: 8,
        };
        BurntDoor.place(step.expect("day 8 has a task"), Vec2::ZERO, &mut lent)
    })
}

#[test]
fn the_task_rides_on_the_days_own_shell_and_stands_on_the_door_behind_it() {
    let mut stage = Stage::on(town());
    stage.run.start_run(7);
    let shell_at = stage.her.place;
    stage.run.add_scar("burnt_shell", shell_at);
    let row = stage.rows.by_id("burnt_shell").expect("a row");
    let plan = stage.plans.add(EventPlan::new(&row, shell_at, &[]));
    let door = shell_at + Vec2::new(0.0, -30.0);
    stage.fronts.way_in = Some(door);
    let offer = place(&mut stage).expect("a task");
    assert_eq!(offer.at, door);
    assert_eq!(offer.off_the_rider, door - shell_at);
    assert!(offer.rider.is_some(), "the door goes with the shell");
    assert_eq!(stage.events.ids().len(), 1, "no second shell");
    assert_eq!(
        stage.events.streamed,
        [(plan, true)],
        "the day's own, streamed"
    );
    assert!(stage.events.spawned.is_empty(), "and none made beside it");
    assert!(stage.fronts_do.is_empty(), "nothing burns anew");
}

#[test]
fn a_door_with_no_way_in_behind_the_shell_is_the_facade_above_it() {
    let mut stage = Stage::on(town());
    stage.run.start_run(7);
    let shell_at = stage.her.place;
    stage.run.add_scar("burnt_shell", shell_at);
    let offer = place(&mut stage).expect("a task");
    let up = frontage::door_over_frontage(&crate::testing::lattice());
    assert_eq!(offer.at, shell_at + Vec2::UP * up);
    assert_eq!(
        offer.reach,
        frontage::door_reach(&crate::testing::lattice())
    );
}

/// The fronts are asked for by the fire's row: the streets name its ground, and none for the shell's.
#[test]
fn a_run_whose_fire_left_no_shell_burns_a_front_for_it() {
    let mut stage = Stage::on(town());
    stage.run.start_run(7);
    stage.offered_to = Some("burning_building");
    let her = stage.city.world_to_tile(stage.her.place);
    let front = her + Cell::new(3, 0);
    stage.dawn.offers.push((front, 1.0));
    let offer = place(&mut stage);
    assert!(offer.is_some());
    assert_eq!(stage.fronts_do, [FrontOrder::ShowTheBurnt]);
    let (_, spawn) = &stage.events.spawned[0];
    let city = facts::CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    };
    let faces = facts::unplanned_heading(&city, &spawn.row, spawn.at);
    assert_eq!(spawn.facing, faces);
    assert_ne!(faces, Vec2::ZERO);
    assert!(
        stage
            .run
            .attempt_spend()
            .scar_position("burnt_shell")
            .is_some()
    );
}

/// The tile she is sent to for a door over the sidewalk she stands on, with these tiles refused by a rule of the ground.
fn sent_before_the_door(refused: &[(StartRule, i32)]) -> (Option<i32>, Vec<Vec<StartRule>>) {
    let mut stage = Stage::on(town());
    let below = stage.city.world_to_tile(stage.her.place);
    let door = stage.city.tile_to_world(below) + Vec2::new(0.0, -32.0);
    let mut siting = crate::testing::Siting::that_allows(StartRule::LegalGround);
    siting.by_the_view = true;
    let at = |across: i32| stage.city.tile_to_world(below + Cell::new(across, 0));
    siting.refused = refused
        .iter()
        .map(|&(rule, across)| (rule, at(across)))
        .collect();
    stage.siting = Some(siting);
    let mut bench = crate::tasks::lending::Bench::where_a_way(true);
    let ground = bench.lend(&mut stage, |lent| {
        sidewalk_before(door, WayOnFoot::Open, lent)
    });
    let asked = stage.siting.as_ref().expect("set").asked.borrow();
    let rules = asked.iter().map(|(rules, _, _)| rules.clone()).collect();
    (ground.map(|tile| tile.x - below.x), rules)
}

#[test]
fn a_door_is_touched_from_below_it_else_from_beside_that_and_held_ground_will_do() {
    let (ground, rules) = sent_before_the_door(&[]);
    assert_eq!(ground, Some(0));
    assert!(
        rules
            .iter()
            .all(|asked| asked[..] == StartRule::HELD_CONTACT_GROUND)
    );
    let shut = StartRule::OpenToIt;
    assert_eq!(sent_before_the_door(&[(shut, 0)]).0, Some(-1));
    assert_eq!(sent_before_the_door(&[(shut, 0), (shut, -1)]).0, Some(1));
    let all = [(shut, 0), (shut, -1), (shut, 1)];
    assert_eq!(sent_before_the_door(&all).0, None);
}

#[test]
fn a_door_with_no_ground_within_reach_gives_way_to_the_facade_behind_the_shell() {
    let mut stage = Stage::on(town());
    stage.run.start_run(7);
    let shell_at = stage.her.place;
    stage.run.add_scar("burnt_shell", shell_at);
    let row = stage.rows.by_id("burnt_shell").expect("a row");
    stage.plans.add(EventPlan::new(&row, shell_at, &[]));
    // A way in whose own sidewalk is shut, three tiles of it.
    let door = shell_at + Vec2::new(320.0, -32.0);
    stage.fronts.way_in = Some(door);
    let below = stage.city.world_to_tile(door) + Cell::DOWN;
    stage.reach.shut = [0, -1, 1]
        .map(|across| below + Cell::new(across, 0))
        .to_vec();
    let offer = place(&mut stage).expect("a task");
    let up = frontage::door_over_frontage(&crate::testing::lattice());
    assert_eq!(offer.at, shell_at + Vec2::UP * up);
    let said = stage.said();
    assert!(
        said.iter()
            .any(|line| line.contains("has no ground within reach today")),
        "{said:?}"
    );
}

/// A run whose fire left a shell where she stands, with a front three tiles on that could burn for the task, and the
/// ground before the shell's door and before that front.
fn with_a_shell_and_a_front() -> (Stage, [Vec<Cell>; 2]) {
    let mut stage = Stage::on(town());
    stage.run.start_run(7);
    stage.offered_to = Some("burning_building");
    let her = stage.city.world_to_tile(stage.her.place);
    let front = her + Cell::new(6, 0);
    stage.dawn.offers.push((front, 1.0));
    stage.run.add_scar("burnt_shell", stage.her.place);
    let before = |tile: Cell| {
        [-1, 0, 1]
            .map(|across| tile + Cell::new(across, 0))
            .to_vec()
    };
    (stage, [before(her), before(front)])
}

#[test]
fn a_shell_no_open_way_leads_to_gives_way_to_a_front_near_the_mark() {
    let burned_at = |stage: &mut Stage| {
        let offer = place(stage);
        let scars = stage.run.attempt_spend().scar_positions("burnt_shell");
        (offer.map(|offer| offer.ground), scars.len())
    };
    let (mut stage, [shell, _]) = with_a_shell_and_a_front();
    assert_eq!(burned_at(&mut stage), (Some(shell[1]), 1));
    let (mut stage, [shell, front]) = with_a_shell_and_a_front();
    stage.reach.along_a_road = shell;
    assert_eq!(burned_at(&mut stage), (Some(front[1]), 2));
    assert_eq!(stage.fronts_do, [FrontOrder::ShowTheBurnt]);
    // Neither has one: the run's own, along the road.
    let (mut stage, [shell, front]) = with_a_shell_and_a_front();
    stage.reach.along_a_road = [shell.clone(), front].concat();
    assert_eq!(burned_at(&mut stage), (Some(shell[1]), 1));
    assert!(stage.fronts_do.is_empty());
}

/// She is sent to no door that nothing leads to, and nothing is brought for it.
#[test]
fn where_no_way_leads_to_a_burnt_house_there_is_no_task() {
    let (mut stage, grounds) = with_a_shell_and_a_front();
    stage.reach.shut = grounds.concat();
    assert!(place(&mut stage).is_none());
    assert!(stage.events.ids().is_empty());
}
