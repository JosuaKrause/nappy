//! Nothing else happens inside the field of what ends the day, asked of the judge a real day is made with. **Put there by
//! hand**: the days lay no such field of their own today, since every lethal row they place is a wall of her routes,
//! which keeps none, so no walk of planned days has one to look inside.

use super::super::*;
use super::made;
use crate::events::judge_of_the_walk;
use base::BlockerRole;
use rows::event_rules::EVENT_SPACING_ANY;

#[test]
fn a_mast_that_waits_is_offered_no_tile_inside_a_lethal_events_field() {
    let made = made();
    let (city, run, mut today) = planned(&made, 11, BASE);
    let (_, book, for_rows, _) = today.planned.parts.take().expect("nothing lives yet");
    let mut judge = judge_of_the_walk(city.now(), &today, &run, &for_rows, &made);
    let mast = city.rows.mast().expect("a mast row");
    let lorry = city.rows.by_id("reversing_lorry").expect("a row");
    let ground = city.now();
    let offer = |judge: &mut dyn ports::PlaceJudge, tile: Cell, among: &[&EventPlan]| {
        let location = book.get(book.holding(tile, ground.tile_at(tile))?)?;
        judge.prepare();
        judge.offer_on(ground, &mast, location, &[tile], among)
    };
    // The lorry stands by the first tile of a sidewalk a mast may take, away from the edge of the map.
    let sidewalks = ground.tiles_of_type(TileType::Sidewalk);
    let by = sidewalks[sidewalks.len() / 2..]
        .iter()
        .copied()
        .find(|&tile| offer(judge.as_mut(), tile, &[]).is_some())
        .expect("a mast may stand somewhere");
    let mut deadly = EventPlan::new(&lorry, ground.tile_to_world(by), &[]);
    deadly.give_role(BlockerRole::Friction);
    assert!(deadly.keeps_its_field_clear() && deadly.field_reach() > 100.0);
    let (mut refused, mut taken) = (0, 0);
    for &tile in sidewalks {
        let Some(alone) = offer(judge.as_mut(), tile, &[]) else {
            continue;
        };
        let gap = alone.gap_to(&deadly);
        if gap < EVENT_SPACING_ANY || gap > deadly.field_reach() + 200.0 {
            continue;
        }
        match offer(judge.as_mut(), tile, &[&deadly]) {
            Some(plan) => {
                assert!(
                    plan.gap_to(&deadly) >= deadly.field_reach(),
                    "offered {} px from the lorry, inside its field",
                    plan.gap_to(&deadly)
                );
                taken += 1;
            }
            None if gap < deadly.field_reach() => refused += 1,
            None => {}
        }
    }
    assert!(
        refused > 0,
        "the lorry's field had ground a mast would take"
    );
    assert!(taken > 0, "and clear of it there is room");
}
