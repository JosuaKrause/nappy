use super::super::tests::with_an_alley;
use super::*;
use crate::testing::{Stage, town, town_with_a_lamp_under};
use ports::{DaysPlans, FakeConfirms};

const TILES: [Cell; 3] = [Cell::new(2, 0), Cell::new(9, 0), Cell::new(5, 0)];

fn picked(stage: &mut crate::testing::Stage, tiles: &[Cell]) -> Option<Cell> {
    let mut chance = Random::new(3);
    stage.lend(|around, _| {
        pick_reachable(
            tiles,
            Wanted::at_dawn(StartRule::LegalGround, WayOnFoot::Open),
            &mut chance,
            &mut Ways::default(),
            around,
            &mut FakeConfirms(true),
        )
    })
}

#[test]
fn an_alley_an_earlier_task_used_is_drawn_only_when_none_is_left() {
    let mut stage = with_an_alley();
    stage.run.facts_mut().record_completed_alley_tile(TILES[0]);
    stage.run.facts_mut().record_completed_alley_tile(TILES[2]);
    assert_eq!(picked(&mut stage, &TILES), Some(TILES[1]));
    assert_eq!(picked(&mut stage, &TILES[..1]), Some(TILES[0]));
}

#[test]
fn a_tile_she_cannot_reach_is_never_the_one_and_where_none_is_left_there_is_no_place() {
    let mut stage = with_an_alley();
    stage.reach.shut = vec![TILES[0], TILES[2]];
    assert_eq!(picked(&mut stage, &TILES), Some(TILES[1]));
    stage.reach.shut = TILES.to_vec();
    assert_eq!(picked(&mut stage, &TILES), None);
}

#[test]
fn of_the_open_tiles_the_nearest_to_the_last_draw_stands_in_and_of_two_the_first() {
    let mut open = |tile: Cell| tile != TILES[2];
    assert_eq!(
        nearest_open(&TILES, Cell::new(5, 0), &mut open),
        Some(TILES[0])
    );
    let equal = [Cell::new(3, 0), Cell::new(7, 0)];
    assert_eq!(
        nearest_open(&equal, Cell::new(5, 0), &mut |_| true),
        Some(equal[0])
    );
}

#[test]
fn what_brings_a_thing_of_its_own_may_stand_in_no_other_plan_of_the_day() {
    let mut stage = with_an_alley();
    let tile = TILES[1];
    let row = stage.rows.by_id("delivery_van").expect("a row");
    let mut there = EventPlan::new(&row, stage.city.tile_to_world(tile), &[]);
    there.face(Vec2::RIGHT);
    let free = stage.lend(|around, _| stands_in_something(around, &row, tile));
    stage.plans.add(there);
    let taken = stage.lend(|around, _| stands_in_something(around, &row, tile));
    let far = stage.lend(|around, _| stands_in_something(around, &row, TILES[2] + Cell::new(9, 0)));
    assert_eq!((free, taken, far), (false, true, false));
    // One that is over holds its ground no longer.
    let id = ports::DaysPlans::ids(&stage.plans)[0];
    stage.plans.today_mut(id).spend();
    assert!(!stage.lend(|around, _| stands_in_something(around, &row, tile)));
}

#[test]
fn a_tile_something_stands_on_today_is_never_the_one() {
    let mut stage = with_an_alley();
    let mut siting = crate::testing::Siting::that_allows(StartRule::LegalGround);
    siting.by_the_view = true;
    siting.refused = vec![(StartRule::OpenToIt, stage.city.tile_to_world(TILES[0]))];
    stage.siting = Some(siting);
    assert_eq!(picked(&mut stage, &TILES[..1]), None);
    assert_eq!(picked(&mut stage, &TILES[..2]), Some(TILES[1]));
}

#[test]
fn a_tile_with_something_on_it_is_left_however_its_way_was_confirmed_before() {
    let mut stage = with_an_alley();
    let mut siting = crate::testing::Siting::that_allows(StartRule::LegalGround);
    siting.by_the_view = true;
    siting.refused = vec![(StartRule::OpenToIt, stage.city.tile_to_world(TILES[0]))];
    stage.siting = Some(siting);
    let mut chance = Random::new(3);
    let mut ways = Ways::default();
    let chosen = stage.lend(|around, _| {
        let mut confirms = FakeConfirms(true);
        assert!(ways.lead_to(
            TILES[0],
            WayOnFoot::Open,
            &mut |_| true,
            around,
            &mut confirms
        ));
        let wanted = Wanted::at_dawn(StartRule::LegalGround, WayOnFoot::Open);
        pick_reachable(
            &TILES[..1],
            wanted,
            &mut chance,
            &mut ways,
            around,
            &mut confirms,
        )
    });
    assert_eq!(chosen, None);
}

/// How often it is drawn says where the day's stream stands for all that is drawn after it.
#[test]
fn where_every_tile_is_refused_it_is_drawn_twenty_five_times() {
    let mut stage = with_an_alley();
    stage.reach.shut = TILES.to_vec();
    let mut chance = Random::new(3);
    let found = stage.lend(|around, _| {
        let wanted = Wanted::at_dawn(StartRule::LegalGround, WayOnFoot::Open);
        let confirms = &mut FakeConfirms(true);
        pick_reachable(
            &TILES,
            wanted,
            &mut chance,
            &mut Ways::default(),
            around,
            confirms,
        )
    });
    assert_eq!(found, None);
    let mut drawn = Random::new(3);
    for _ in 0..25 {
        drawn.randi_range(0, i64::try_from(TILES.len()).expect("few") - 1);
    }
    assert_eq!(chance.state(), drawn.state());
}

#[test]
fn a_thing_of_a_task_is_never_put_down_on_the_foot_of_a_tree_or_a_lamp() {
    let beside = Stage::on(town()).her.place;
    let her = Stage::on(town()).city.world_to_tile(beside);
    let under = her + Cell::new(3, 0);
    let mut stage = Stage::on(town_with_a_lamp_under("delivery_van", under));
    let row = stage.rows.by_id("delivery_van").expect("a row");
    let on_it = stage.lend(|around, _| stands_in_something(around, &row, under));
    let clear = stage.lend(|around, _| stands_in_something(around, &row, her + Cell::new(9, 0)));
    assert_eq!((on_it, clear), (true, false));
}

#[test]
fn a_tile_no_open_way_leads_to_is_drawn_only_by_who_goes_along_a_road() {
    let mut stage = with_an_alley();
    stage.reach.along_a_road = vec![TILES[0], TILES[2]];
    assert_eq!(picked(&mut stage, &TILES), Some(TILES[1]));
    assert_eq!(picked(&mut stage, &TILES[..1]), None);
    let drawn = stage.lend(|around, _| {
        pick_reachable(
            &TILES[..1],
            Wanted::at_dawn(StartRule::LegalGround, WayOnFoot::AlongARoad),
            &mut Random::new(3),
            &mut Ways::default(),
            around,
            &mut FakeConfirms(true),
        )
    });
    assert_eq!(drawn, Some(TILES[0]));
}
