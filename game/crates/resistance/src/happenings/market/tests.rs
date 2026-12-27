use super::{Market, Way};
use crate::testing::{
    Stage, across_start, frontage, lattice, moved_on, route_along, shops, town_with, up_start,
};
use base::{BlockCause, BlockPurpose, Cell, Vec2};
use facts::{BlockPlan, BodyOwner, EventPlan, PlanId, WorldMap};
use ports::{DaysPlans, EventNow, EventWord, FrontOrder, SendAsk};

const DAY: i64 = 11;
/// Two commercial blocks waiting to board up, a shop that stays and a commercial block already boarded.
const NEAR: Cell = Cell::new(1, 2);
const FAR: Cell = Cell::new(4, 0);

fn shop() -> BlockPlan {
    BlockPlan::of(BlockPurpose::Commercial).then(
        BlockPurpose::BoardedUp,
        DAY + 2,
        BlockCause::Scheduled,
    )
}

fn stage(blocks: &[(Cell, BlockPlan)]) -> Stage {
    let map = town_with(|draft, _| {
        for (block, plan) in blocks {
            draft.plan_block(*block, plan.clone());
        }
    });
    let mut stage = Stage::on(map);
    // Far from every block.
    stage.her.place = Vec2::new(-5000.0, -5000.0);
    stage
}

fn step(stage: &mut Stage, market: &mut Market, delta: f64, walked: f64, elapsed: f64) {
    let way = Way {
        walked,
        elapsed,
        heading: Vec2::new(1.0, 0.0),
    };
    stage.lend(|around, beside| market.step(delta, DAY, way, around, beside.sender));
}

fn purpose(stage: &Stage, block: Cell) -> BlockPurpose {
    let arcs = stage.run.attempt_spend().block_arcs();
    arcs.purpose_of(stage.city.map.plans_by_block(), block)
}

fn boarded(stage: &Stage) -> Vec<FrontOrder> {
    stage.fronts_do.clone()
}

#[test]
fn it_waits_until_she_has_chosen_a_way_or_the_day_is_far_in() {
    let mut stage = stage(&[(NEAR, shop())]);
    let mut market = Market::of(true);
    for (walked, elapsed) in [(17.9, 89.9), (0.0, 0.0)] {
        step(&mut stage, &mut market, 2.0, walked, elapsed);
        assert!(boarded(&stage).is_empty());
    }
    step(&mut stage, &mut market, 0.1, 0.0, 90.0);
    assert_eq!(boarded(&stage), [FrontOrder::PresentBlock(NEAR)]);
    assert_eq!(purpose(&stage, NEAR), BlockPurpose::BoardedUp);
    assert_eq!(
        stage.said().last().expect("a line"),
        "the market at block (1, 2) is gone: boarded up, 0 stall(s) taken away"
    );
}

#[test]
fn it_is_looked_for_once_a_second() {
    let mut stage = stage(&[(NEAR, shop())]);
    // Within sight of it, so that nothing can be boarded while she is there.
    stage.her.place = frontage(&stage, NEAR).center();
    let mut market = Market::of(true);
    step(&mut stage, &mut market, 0.1, 18.0, 18.0);
    stage.her.place = Vec2::new(-5000.0, -5000.0);
    for _ in 0..3 {
        step(&mut stage, &mut market, 0.3, 18.0, 95.0);
        assert!(boarded(&stage).is_empty(), "no second look yet");
    }
    step(&mut stage, &mut market, 0.3, 18.0, 95.0);
    assert_eq!(boarded(&stage).len(), 1);
    step(&mut stage, &mut market, 5.0, 18.0, 95.0);
    assert_eq!(boarded(&stage).len(), 1, "no more owed");
}

#[test]
fn a_day_that_owes_none_and_a_city_with_nothing_waiting() {
    let mut stage_none = stage(&[(NEAR, shop())]);
    let mut market = Market::of(false);
    step(&mut stage_none, &mut market, 1.0, 100.0, 100.0);
    assert!(boarded(&stage_none).is_empty());
    let mut stage = stage(&[(NEAR, BlockPlan::of(BlockPurpose::Commercial))]);
    let mut market = Market::of(true);
    step(&mut stage, &mut market, 1.0, 100.0, 100.0);
    step(&mut stage, &mut market, 5.0, 100.0, 100.0);
    assert_eq!(
        stage.said(),
        ["no block is waiting to board up, so there is no market to lose"]
    );
}

#[test]
fn the_block_she_reaches_first_along_her_route_goes_before_a_nearer_one_behind_her() {
    let behind = NEAR;
    let ahead = Cell::new(4, 2);
    let mut stage = stage(&[(behind, shop()), (ahead, shop())]);
    let lattice = lattice();
    // Her route: the sidewalk along the top of both blocks, eastward; a route is listed from its far end home.
    let street = lattice.across();
    let row = across_start(&lattice, 2) + i32::try_from(street.width()).expect("tiles") - 1;
    let tiles: Vec<Cell> = (0..up_start(&lattice, 6))
        .rev()
        .map(|x| Cell::new(x, row))
        .collect();
    let routes = route_along(&stage.city.map, &stage.city.today, &tiles);
    stage.routes = routes;
    let near = frontage(&stage, behind).end().x();
    let far = frontage(&stage, ahead).position.x();
    let her_row = stage.city.tile_to_world(Cell::new(0, row)).y();
    stage.her.place = Vec2::new(near + (far - near) * 0.45, her_row);
    assert!(stage.her.place.x() - near >= tuning_out_of_sight());
    assert!(
        stage.her.place.x() - near < far - stage.her.place.x(),
        "the one behind is nearer"
    );
    let mut market = Market::of(true);
    step(&mut stage, &mut market, 1.0, 20.0, 20.0);
    assert_eq!(boarded(&stage), [FrontOrder::PresentBlock(ahead)]);
}

#[test]
fn nothing_goes_where_she_can_see_it_however_late() {
    let mut stage = stage(&[(NEAR, shop())]);
    let lot = frontage(&stage, NEAR);
    stage.her.place = Vec2::new(
        lot.position.x() - tuning_out_of_sight() + 1.0,
        lot.center().y(),
    );
    let mut market = Market::of(true);
    step(&mut stage, &mut market, 1.0, 100.0, 100.0);
    assert!(boarded(&stage).is_empty());
    stage.her.place = Vec2::new(lot.position.x() - tuning_out_of_sight(), lot.center().y());
    step(&mut stage, &mut market, 1.0, 100.0, 100.0);
    assert_eq!(boarded(&stage).len(), 1);
}

fn tuning_out_of_sight() -> f64 {
    base::tuning::OUT_OF_SIGHT
}

#[test]
fn late_in_the_day_the_nearest_block_out_of_her_sight_goes() {
    let mut stage = stage(&[(FAR, shop()), (NEAR, shop())]);
    let near = frontage(&stage, NEAR);
    stage.her.place = near.center() + Vec2::new(-1000.0, 0.0);
    let mut market = Market::of(true);
    step(&mut stage, &mut market, 1.0, 0.0, 90.0);
    assert_eq!(boarded(&stage), [FrontOrder::PresentBlock(NEAR)]);
}

#[test]
fn a_block_that_waits_for_nothing_stays() {
    let mut stage = stage(&[(NEAR, BlockPlan::of(BlockPurpose::Residential))]);
    let moved = stage.lend(|around, beside| {
        let mut market = Market::of(true);
        market.board_up(DAY, NEAR, around, beside.sender)
    });
    assert!(!moved && boarded(&stage).is_empty());
}

#[test]
fn the_stalls_at_its_frontage_are_taken_out_of_the_day() {
    let mut stage = stage(&[(NEAR, shop())]);
    let lot = frontage(&stage, NEAR);
    let stall = stage.rows.by_id("market_stall").expect("a stall");
    let bin = stage.rows.by_id("busker").expect("another row");
    // A sidewalk tile of the frontage.
    let inside = lot.position + Vec2::new(20.0, 20.0);
    let outside = lot.end() + Vec2::new(40.0, 40.0);
    let add =
        |stage: &mut Stage, row, at| -> PlanId { stage.plans.add(EventPlan::new(row, at, &[])) };
    let in_the_world = add(&mut stage, &stall, inside);
    let elsewhere = add(&mut stage, &stall, inside + Vec2::new(10.0, 0.0));
    let spent = add(&mut stage, &stall, inside);
    stage.plans.today_mut(spent).spend();
    let other = add(&mut stage, &bin, inside);
    let out = add(&mut stage, &stall, outside);
    let live = stage.events.stand(EventNow::standing(&stall, inside));
    stage.events.of_plans.push((in_the_world, live));
    stage.city.today.obstruct_tiles(
        BodyOwner::Plan(elsewhere),
        &[stage.city.world_to_tile(inside)],
        false,
    );
    let moved = stage.lend(|around, beside| {
        let mut market = Market::of(true);
        market.board_up(DAY, NEAR, around, beside.sender)
    });
    assert!(moved);
    let told: Vec<_> = stage
        .events
        .told
        .iter()
        .map(|(who, word)| (*who, matches!(word, EventWord::TakeAway)))
        .collect();
    assert_eq!(told, [(live, true)]);
    let spent_now =
        [in_the_world, elsewhere, other, out].map(|id| stage.plans.today(id).is_spent());
    // One in the world goes by its event, which the manager spends once it is gone.
    assert_eq!(spent_now, [false, true, false, false]);
    assert!(
        stage
            .city
            .passable(stage.city.world_to_tile(inside), ports::mover_for(&stall)),
        "the ground its body shut is open again"
    );
    let drawn = stage.sender.asked.iter().map(|ask| match ask {
        SendAsk::TheGroundRound(at, reach) => (*at, *reach),
        other => panic!("only the ground is asked: {other:?}"),
    });
    assert_eq!(
        drawn.collect::<Vec<_>>(),
        [(lot.center(), lot.size.length() * 0.5)]
    );
    assert!(
        stage
            .said()
            .last()
            .expect("a line")
            .ends_with("2 stall(s) taken away")
    );
}

#[test]
fn before_the_day_is_far_in_nothing_goes_that_is_not_ahead_of_her() {
    let mut stage = stage(&[(NEAR, shop())]);
    let mut market = Market::of(true);
    step(&mut stage, &mut market, 1.0, 20.0, 89.0);
    assert!(boarded(&stage).is_empty(), "her route leads past no market");
    step(&mut stage, &mut market, 1.0, 20.0, 90.0);
    assert_eq!(boarded(&stage).len(), 1);
}

#[test]
fn only_a_shop_is_a_market_whatever_else_waits_to_board_up() {
    let homes = BlockPlan::of(BlockPurpose::Residential).then(
        BlockPurpose::BoardedUp,
        DAY + 2,
        BlockCause::Scheduled,
    );
    let mut stage = stage(&[(NEAR, homes)]);
    let mut market = Market::of(true);
    step(&mut stage, &mut market, 1.0, 100.0, 100.0);
    assert!(boarded(&stage).is_empty());
}

#[test]
fn of_the_blocks_ahead_of_her_the_first_along_her_route_goes_however_far_it_is() {
    let (first, second) = (Cell::new(2, 2), Cell::new(4, 2));
    let mut stage = shops(&[first, second]);
    let walk = frontage(&stage, first).position.x() - stage.her.place.x();
    assert!(walk > 1000.0, "far down her route: {walk}");
    let mut market = Market::of(true);
    step(&mut stage, &mut market, 1.0, 20.0, 20.0);
    assert_eq!(boarded(&stage), [FrontOrder::PresentBlock(first)]);
    assert_eq!(moved_on(&stage, first), Some(DAY));
    assert_eq!(moved_on(&stage, second), None);
    let said = stage.said();
    assert!(
        said.iter().any(|line| line.ends_with("(scheduled)")),
        "the arc's own step: {said:?}"
    );
}

#[test]
fn a_block_on_her_way_that_she_can_see_is_passed_over_for_one_she_cannot() {
    let (seen, unseen) = (Cell::new(2, 2), Cell::new(4, 2));
    for (blocks, goes) in [(&[seen, unseen][..], Some(unseen)), (&[seen][..], None)] {
        let mut stage = shops(blocks);
        let x = frontage(&stage, seen).position.x() - tuning_out_of_sight() + 1.0;
        stage.her.place = Vec2::new(x, stage.her.place.y());
        let mut market = Market::of(true);
        step(&mut stage, &mut market, 1.0, 20.0, 20.0);
        let want: Vec<FrontOrder> = goes.map(FrontOrder::PresentBlock).into_iter().collect();
        assert_eq!(boarded(&stage), want);
    }
}

#[test]
fn a_block_boarded_up_stays_boarded_the_next_morning() {
    let mut stage = shops(&[NEAR]);
    stage.her.place = Vec2::new(-5000.0, -5000.0);
    let mut market = Market::of(true);
    step(&mut stage, &mut market, 1.0, 100.0, 100.0);
    let plans = stage.city.map.plans_by_block().clone();
    let arcs = stage.run.attempt_spend_mut().block_arcs_mut();
    arcs.begin_day(&plans, DAY + 1, &mut base::RunTrace::new());
    assert_eq!(purpose(&stage, NEAR), BlockPurpose::BoardedUp);
}

#[test]
fn one_market_is_lost_and_no_second_one_after_it() {
    let mut stage = stage(&[(NEAR, shop()), (FAR, shop())]);
    let mut market = Market::of(true);
    for _ in 0..3 {
        step(&mut stage, &mut market, 5.0, 100.0, 100.0);
    }
    assert_eq!(boarded(&stage).len(), 1);
}

#[test]
fn the_nearest_goes_whichever_of_the_two_the_city_lists_first() {
    let mut stage = stage(&[(FAR, shop()), (NEAR, shop())]);
    let far = frontage(&stage, FAR);
    stage.her.place = far.center() + Vec2::new(1000.0, 0.0);
    let mut market = Market::of(true);
    step(&mut stage, &mut market, 1.0, 0.0, 90.0);
    assert_eq!(boarded(&stage), [FrontOrder::PresentBlock(FAR)]);
}
