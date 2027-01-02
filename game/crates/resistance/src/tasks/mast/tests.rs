//! Which mast the task is at, where none is near, and what silencing one leaves.

use super::*;
use crate::tasks::lending::Bench;
use crate::testing::{Stage, across_start, lattice, town, up_start};
use base::TileType;
use facts::PlanToday;
use ports::{DaysPlans, EventNow};
use rows::resistance_steps;

fn the_mast() -> Step {
    let steps = resistance_steps::all();
    let mast = |step: &Step| step.day == 11 && !step.is_pickup;
    steps.into_iter().find(mast).expect("day 11 has a task")
}

/// A tile of the top sidewalk of the third street across, `east` tiles from its first.
fn sidewalk(east: i32) -> Cell {
    let lattice = lattice();
    Cell::new(up_start(&lattice, 2) + east, across_start(&lattice, 2))
}

fn a_mast(stage: &mut Stage, name: &str, tile: Cell) -> PlanId {
    let row = stage.rows.mast().expect("the masts' row");
    let mut plan = EventPlan::new(&row, stage.city.tile_to_world(tile), &[]);
    plan.stand_as_a_mast(name);
    stage.plans.add(plan)
}

/// Her on that street, and a mast `near` and one `far` tiles east of her.
fn placed(near: i32, far: i32, a_way: bool) -> (Stage, Bench, Mast, Option<OnOffer>) {
    let mut stage = Stage::on(town());
    stage.her.place = stage.city.tile_to_world(sidewalk(0));
    let mark = stage.her.place;
    a_mast(&mut stage, "mast_0", sidewalk(near));
    a_mast(&mut stage, "mast_1", sidewalk(far));
    let mut bench = Bench::where_a_way(a_way);
    let mut task = Mast::default();
    let offer = bench.lend(&mut stage, |lent| task.place(&the_mast(), mark, lent));
    (stage, bench, task, offer)
}

#[test]
fn one_of_the_masts_her_paths_reach_is_drawn_and_she_is_sent_beside_it() {
    let (stage, _, _, offer) = placed(12, 200, true);
    let offer = offer.expect("a mast is near");
    assert_eq!(offer.at, stage.city.tile_to_world(sidewalk(12)));
    assert_eq!(offer.ground, sidewalk(11));
    assert!(offer.reach > stage.rows.mast().expect("a row").solid_reach());
}

#[test]
fn a_mast_no_way_leads_to_is_no_task() {
    let (mut stage, _, _, offer) = placed(12, 200, false);
    assert!(offer.is_none());
    let said = stage.said();
    let last = said.last().expect("a line");
    assert!(last.contains("no way stands to"), "{last}");
}

#[test]
fn where_none_is_near_one_is_asked_for_out_of_her_view_and_else_the_nearest_stands_in() {
    let (mut stage, _, _, offer) = placed(120, 90, true);
    let offer = offer.expect("one stands somewhere");
    assert_eq!(offer.at, stage.city.tile_to_world(sidewalk(90)));
    let said = stage.said();
    assert!(said[0].contains("can take a mast"), "{said:?}");
    assert!(said[1].contains("the nearest live one a way is confirmed to is"));
}

#[test]
fn the_mast_that_is_put_up_is_the_task() {
    let mut stage = Stage::on(town());
    stage.her.place = stage.city.tile_to_world(sidewalk(0));
    let row = stage.rows.mast().expect("the masts' row");
    let at = stage.city.tile_to_world(sidewalk(20));
    let mut plan = EventPlan::new(&row, at, &[]);
    plan.stand_as_a_mast("added-1-1");
    stage.sender.lays = Some(plan);
    let mark = stage.her.place;
    let mut task = Mast::default();
    let offer =
        Bench::where_a_way(true).lend(&mut stage, |lent| task.place(&the_mast(), mark, lent));
    let tiles = stage.sender.asked.iter().find_map(|ask| match ask {
        SendAsk::AMast(tiles) => Some(tiles.clone()),
        _ => None,
    });
    let tiles = tiles.expect("ground was offered");
    let radius = mark_reach(&lattice());
    for tile in &tiles {
        let far = stage.city.tile_to_world(*tile).distance_to(mark);
        assert!(
            far >= radius && far < radius + 64.0,
            "{tile:?} is on the circle"
        );
    }
    assert_eq!(offer.expect("the new one").at, at);
}

#[test]
fn the_mast_she_stands_at_is_the_one_she_silences_for_good() {
    let (mut stage, mut bench, mut task, offer) = placed(12, 30, true);
    let mut offer = offer.expect("a mast");
    let other = if offer.at == stage.city.tile_to_world(sidewalk(12)) {
        30
    } else {
        12
    };
    let foot = stage.city.tile_to_world(sidewalk(other));
    stage.her.place = stage.city.tile_to_world(sidewalk(other + 1));
    let id = stage.plans.ids()[usize::from(other == 30)];
    let row = stage.rows.mast().expect("a row");
    let speaks = stage.events.stand(EventNow::standing(&row, foot));
    stage.events.of_plans.push((id, speaks));
    bench.lend(&mut stage, |lent| task.step(0.01, &mut offer, lent));
    assert_eq!(offer.at, foot);
    bench.lend(&mut stage, |lent| task.done(&offer, lent));
    let silent: Vec<bool> = stage
        .plans
        .ids()
        .iter()
        .map(|&id| PlanToday::is_silenced(stage.plans.today(id)))
        .collect();
    assert_eq!(silent, [other == 12, other == 30]);
    assert_eq!(
        stage.run.attempt_spend().scar_position(SILENCED_MAST),
        Some(foot)
    );
    assert!(matches!(stage.events.told[..], [(_, EventWord::Silence)]));
}

#[test]
fn the_nearer_of_two_masts_is_drawn_the_oftener() {
    let mut stage = Stage::on(town());
    stage.her.place = stage.city.tile_to_world(sidewalk(0));
    let near = a_mast(&mut stage, "mast_0", sidewalk(4));
    let far = a_mast(&mut stage, "mast_1", sidewalk(12));
    let masts = [(far, sidewalk(11)), (near, sidewalk(3))];
    let mut chance = Random::new(5);
    let drawn = (0..200)
        .filter(|_| {
            stage
                .lend(|around, _| drawn_by_nearness(&masts, &mut chance, around))
                .0
                == near
        })
        .count();
    // Sixteen ninths of the other's weight would be a coin's; the square of the distance is far from one.
    assert!(drawn > 170, "{drawn}");
}

#[test]
fn a_mast_on_a_closed_street_or_on_her_home_block_answers_nothing() {
    let mut stage = Stage::on(town());
    let open = a_mast(&mut stage, "mast_0", sidewalk(4));
    assert!(stage.lend(|around, _| offered(open, WayOnFoot::AlongARoad, around).is_some()));
    let shut = [sidewalk(4)].into_iter().collect();
    stage.city.today.shut_as_recorded(shut, Default::default());
    assert!(stage.lend(|around, _| offered(open, WayOnFoot::AlongARoad, around).is_none()));
    let home = stage.city.map.home_block_coordinate();
    let at_home = stage.city.map.lot_rect(home).position;
    let mine = a_mast(&mut stage, "mast_1", at_home);
    assert!(stage.lend(|around, _| offered(mine, WayOnFoot::AlongARoad, around).is_none()));
}

#[test]
fn only_a_mast_that_speaks_answers_the_task() {
    let mut stage = Stage::on(town());
    let row = stage.rows.by_id("roadblock").expect("a row");
    let at = stage.city.tile_to_world(sidewalk(4));
    let plan = stage.plans.add(EventPlan::new(&row, at, &[]));
    assert!(stage.lend(|around, _| offered(plan, WayOnFoot::AlongARoad, around).is_none()));
}

/// The feet one more mast may be put up on, with her on the street and a picture somewhere.
fn feet(stage: &mut Stage) -> Vec<Cell> {
    stage.lend(|around, _| {
        let circle = Circle::round_her(around);
        let feet = feet_for_one_more(&circle, WayOnFoot::AlongARoad, around);
        feet.into_iter().map(|(foot, _)| foot).collect()
    })
}

#[test]
fn a_mast_is_put_up_out_of_her_picture_and_only_where_one_may_stand_clear_of_the_doors() {
    let mut stage = Stage::on(town());
    stage.her.place = stage.city.tile_to_world(sidewalk(0));
    let mut siting = crate::testing::Siting::that_allows(StartRule::LegalGround);
    siting.by_the_view = true;
    stage.siting = Some(siting);
    stage.view.picture = base::Rect::at(Vec2::new(-900.0, -900.0), Vec2::new(1.0, 1.0));
    let all = feet(&mut stage);
    assert!(!all.is_empty());
    let mast = stage.rows.mast().expect("the masts' row");
    let doors = stage.city.map.possible_door_points();
    let city = CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    };
    let may = |tile: &Cell| facts::a_mast_may_stand(&mast, city.tile_to_world(*tile), city, &doors);
    assert!(all.iter().all(may));
    let circle = stage.lend(|around, _| Circle::round_her(around));
    let near_a_door = edge_tiles_in_order(
        &circle,
        CityNow {
            map: &stage.city.map,
            today: &stage.city.today,
        },
    );
    assert!(
        near_a_door.len() > all.len(),
        "some of the edge is near a door"
    );
    let at = stage.city.tile_to_world(all[0]);
    stage.view.picture = base::Rect::at(at, Vec2::new(1.0, 1.0));
    assert!(!feet(&mut stage).contains(&all[0]), "in her picture");
}

#[test]
fn a_stand_in_is_a_mast_a_way_was_confirmed_to() {
    let (mut stage, _, _, _) = placed(20, 40, true);
    let mark = stage.her.place;
    let masts = stage.lend(|around, _| all_offered(WayOnFoot::AlongARoad, around));
    assert_eq!(masts.len(), 2);
    let near = Bench::where_a_way(true).lend(&mut stage, |lent| {
        nearest_confirmed(&masts, mark, WayOnFoot::AlongARoad, lent)
    });
    assert_eq!(near.map(|(plan, _)| plan), Some(stage.plans.ids()[0]));
    let none = Bench::where_a_way(false).lend(&mut stage, |lent| {
        nearest_confirmed(&masts, mark, WayOnFoot::AlongARoad, lent)
    });
    assert_eq!(none, None);
}

#[test]
fn she_may_be_sent_to_each_of_the_four_tiles_beside_a_mast_that_her_paths_reach() {
    let tile = sidewalk(4);
    let mut stage = Stage::on(town());
    let plan = a_mast(&mut stage, "mast_0", tile);
    for side in SIDES {
        let others = SIDES.into_iter().filter(|other| *other != side);
        stage.reach.shut = others.map(|other| tile + other).collect();
        let found = stage
            .lend(|around, _| offered(plan, WayOnFoot::AlongARoad, around).map(|mast| mast.beside));
        assert_eq!(found, Some(vec![tile + side]), "{side:?}");
    }
}

#[test]
fn one_more_mast_goes_up_on_open_ground_she_reaches_a_square_after_the_sidewalks() {
    let square = base::CellRect::new(2, 2, 2, 2);
    let stage = Stage::on(crate::testing::town_with(|draft, _| {
        draft.set_tile(Cell::new(2, 2), TileType::Square);
        draft.add_square(square);
    }));
    let city = CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    };
    let mut circle = Circle {
        edge: base::OrderedSet::new(),
        inside: base::OrderedSet::new(),
    };
    circle.edge.insert(Cell::new(2, 2));
    let pavement = city.tiles_of_type(TileType::Sidewalk)[0];
    circle.edge.insert(pavement);
    assert_eq!(
        edge_tiles_in_order(&circle, city),
        [pavement, Cell::new(2, 2)]
    );

    let mut stage = Stage::on(town());
    stage.her.place = stage.city.tile_to_world(sidewalk(0));
    let mut siting = crate::testing::Siting::that_allows(StartRule::LegalGround);
    siting.by_the_view = true;
    stage.siting = Some(siting.clone());
    let all = feet(&mut stage);
    let first = stage.city.tile_to_world(all[0]);
    siting.refused = vec![(StartRule::OpenToIt, first)];
    stage.siting = Some(siting);
    assert!(!feet(&mut stage).contains(&all[0]), "held ground");
    stage.siting.as_mut().expect("set").refused.clear();
    stage.reach.shut = vec![all[0]];
    assert!(
        !feet(&mut stage).contains(&all[0]),
        "ground she does not reach"
    );
}

/// A mast's voice stops with every speaker of it, and each of them that stands in the street is told.
#[test]
fn silencing_a_mast_silences_every_speaker_of_it() {
    let mut stage = Stage::on(town());
    stage.run.start_run(7);
    let one = a_mast(&mut stage, "mast_0", sidewalk(4));
    let two = a_mast(&mut stage, "mast_0", sidewalk(8));
    let other = a_mast(&mut stage, "mast_1", sidewalk(12));
    let row = stage.rows.mast().expect("a row");
    let speaks = stage.events.stand(EventNow::standing(&row, Vec2::ZERO));
    stage.events.of_plans.push((two, speaks));
    stage.lend(|around, _| silence(one, around));
    let silent = [one, two, other].map(|id| stage.plans.today(id).is_silenced());
    assert_eq!(silent, [true, true, false]);
    assert!(matches!(stage.events.told[..], [(id, EventWord::Silence)] if id == speaks));
}

#[test]
fn a_mast_reached_along_a_road_alone_is_the_task_only_where_no_other_is() {
    let sent_to = |along_a_road: &[i32]| {
        let mut stage = Stage::on(town());
        stage.her.place = stage.city.tile_to_world(sidewalk(0));
        let mark = stage.her.place;
        a_mast(&mut stage, "mast_0", sidewalk(12));
        a_mast(&mut stage, "mast_1", sidewalk(200));
        for east in along_a_road {
            let foot = sidewalk(*east);
            let beside = SIDES.map(|side| foot + side);
            stage.reach.along_a_road.extend(beside);
        }
        let mut task = Mast::default();
        let offer =
            Bench::where_a_way(true).lend(&mut stage, |lent| task.place(&the_mast(), mark, lent));
        offer.map(|offer| stage.city.world_to_tile(offer.at))
    };
    assert_eq!(sent_to(&[]), Some(sidewalk(12)));
    assert_eq!(sent_to(&[12]), Some(sidewalk(200)));
    assert_eq!(sent_to(&[12, 200]), Some(sidewalk(12)));
}
