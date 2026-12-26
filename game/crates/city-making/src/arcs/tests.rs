use super::*;
use crate::tests::stand_ins::sizes_named;

fn planned(purposes: &Purposes, seed: i64) -> CityDraft {
    let lattice = sizes_named("even");
    let mut city = CityDraft::new(&lattice, lattice.ground_rule());
    plan(&mut city, purposes, &mut Random::new(seed));
    city
}

fn blocks_of(purpose: BlockPurpose, many: i32) -> Purposes {
    (0..many).map(|x| (Cell::new(x, 0), purpose)).collect()
}

/// The second step of every block, over many seeds: what it becomes, the first and the last day, and how often.
fn second_steps(purpose: BlockPurpose) -> Vec<(BlockPurpose, i64, BlockCause)> {
    let purposes = blocks_of(purpose, 11);
    let mut found = Vec::new();
    for seed in 0..200 {
        let city = planned(&purposes, seed);
        for plan in city.laid().plans_by_block().values() {
            let steps = plan.steps_in_order();
            assert_eq!(steps[0].becomes(), purpose);
            found.extend(
                steps[1..]
                    .iter()
                    .map(|step| (step.becomes(), step.earliest_day(), step.needs())),
            );
        }
    }
    found
}

fn share(steps: &[(BlockPurpose, i64, BlockCause)], of: BlockPurpose) -> f64 {
    steps.iter().filter(|step| step.0 == of).count() as f64 / 2200.0
}

#[test]
fn two_calm_blocks_are_never_taken() {
    let purposes = blocks_of(BlockPurpose::Park, 6);
    let mut most = 0;
    for seed in 0..100 {
        let city = planned(&purposes, seed);
        let lasting = city
            .laid()
            .plans_by_block()
            .values()
            .filter(|plan| plan.stays_calm());
        most = most.max(6 - lasting.count());
    }
    assert_eq!(most, 4, "every other one is taken for some seed");
}

#[test]
fn a_park_is_taken_from_the_eighth_day_to_the_last_but_one() {
    let steps = second_steps(BlockPurpose::Park);
    let days: Vec<i64> = steps.iter().map(|step| step.1).collect();
    assert_eq!(
        (days.iter().min(), days.iter().max()),
        (Some(&8), Some(&13))
    );
    assert!(
        steps
            .iter()
            .all(|step| step.0 == BlockPurpose::Requisitioned && step.2 == BlockCause::Scheduled)
    );
    // Nine of the eleven may be, and each is at 0.55.
    assert!((share(&steps, BlockPurpose::Requisitioned) - 0.45).abs() < 0.04);
}

#[test]
fn a_shop_goes_dark_before_it_burns_and_a_home_only_burns() {
    let shops = second_steps(BlockPurpose::Commercial);
    assert!((share(&shops, BlockPurpose::BoardedUp) - 0.5).abs() < 0.04);
    assert!((share(&shops, BlockPurpose::BurntOut) - 0.45).abs() < 0.04);
    let dark = shops
        .iter()
        .filter(|step| step.0 == BlockPurpose::BoardedUp);
    let days: Vec<i64> = dark.map(|step| step.1).collect();
    assert_eq!(
        (days.iter().min(), days.iter().max()),
        (Some(&8), Some(&13))
    );
    let homes = second_steps(BlockPurpose::Residential);
    assert!((share(&homes, BlockPurpose::BurntOut) - 0.45).abs() < 0.04);
    assert!(
        homes
            .iter()
            .all(|step| *step == (BlockPurpose::BurntOut, 3, BlockCause::Fire))
    );
}

fn with_parks(plans: &[(i32, bool, bool)]) -> CityDraft {
    let lattice = sizes_named("even");
    let mut city = CityDraft::new(&lattice, lattice.ground_rule());
    city.generated_from(77);
    for (x, has_a_playground, is_taken) in plans {
        let block = Cell::new(*x, 2);
        let mut plan = BlockPlan::of(BlockPurpose::Park);
        if *is_taken {
            plan = plan.then(BlockPurpose::Requisitioned, 9, BlockCause::Scheduled);
        }
        let mut layout = facts::BlockLayout::new();
        layout.carve_open_ground(lattice.block_rect(block));
        if *has_a_playground {
            layout.carve_playground(CellRect::new(1, 1, 3, 3));
        }
        city.plan_block(block, plan);
        city.carve_block(block, layout);
    }
    plan_the_swing_park(&mut city);
    city
}

#[test]
fn the_swing_is_in_a_park_that_is_taken_anyway_where_there_is_one() {
    let city = with_parks(&[
        (1, true, false),
        (3, true, true),
        (5, false, true),
        (7, true, false),
    ]);
    assert_eq!(city.laid().swing_park(), Some(Cell::new(3, 2)));
    let plan = city.laid().plan_of(Cell::new(3, 2)).unwrap();
    assert_eq!((plan.forced_open_day(), plan.step_count()), (12, 2));
}

#[test]
fn else_the_chosen_park_waits_to_be_taken_by_her() {
    let city = with_parks(&[(1, true, false), (3, false, false)]);
    let plan = city.laid().plan_of(Cell::new(1, 2)).unwrap();
    assert!(plan.is_swing_park());
    let last = plan.step_at(1);
    assert_eq!(
        (last.becomes(), last.earliest_day(), last.needs()),
        (BlockPurpose::Requisitioned, 12, BlockCause::Taken)
    );
    assert_eq!(with_parks(&[(3, false, false)]).laid().swing_park(), None);
}

/// Which calm blocks may be taken is drawn first: they are listed by column and then row, whatever order they were
/// decided in, shuffled, and two fewer of them kept. Then each block draws in the order it was decided, and only one
/// that may be taken draws for it.
#[test]
fn the_blocks_that_may_be_taken_are_drawn_before_any_arc() {
    let blocks = [(4, 1), (1, 3), (3, 2), (1, 1), (2, 4), (5, 1)].map(|(x, y)| Cell::new(x, y));
    let purposes: Purposes = blocks
        .map(|at| (at, BlockPurpose::Park))
        .into_iter()
        .collect();
    let by_place = [(1, 1), (1, 3), (2, 4), (3, 2), (4, 1), (5, 1)].map(|(x, y)| Cell::new(x, y));
    for seed in 0..20 {
        let mut draws = Random::new(seed);
        let mut may_go = by_place.to_vec();
        shuffle(&mut may_go, &mut draws);
        may_go.truncate(4);
        let city = planned(&purposes, seed);
        for block in blocks {
            let taken =
                (may_go.contains(&block) && draws.randf() < 0.55).then(|| draws.randi_range(8, 13));
            let plan = city.laid().plan_of(block).unwrap();
            let steps = plan.steps_in_order();
            let planned = steps.get(1).map(|step| step.earliest_day());
            assert_eq!(planned, taken, "{seed}: {block:?}");
        }
    }
}

/// Picked by the seed's hash among the parks there are, so that it draws nothing.
#[test]
fn the_park_of_the_swing_is_picked_by_the_seeds_hash() {
    let parks = [1, 2, 3, 4, 5].map(|x| (x, true, false));
    let number = hash_text("swing park:77");
    let chosen = parks[posmod(number, 5) as usize].0;
    assert_eq!(
        with_parks(&parks).laid().swing_park(),
        Some(Cell::new(chosen, 2))
    );
}
