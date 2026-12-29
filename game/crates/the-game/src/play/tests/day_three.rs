//! **The house of day 3 burns where she goes**, in a real city as the page plays it: it is never lit before her eyes, its
//! engine comes, and a day that is lost and begun again owes it once more.

use super::real_day::{her, picture, play, step};
use super::whole_days::dawns_again;
use super::*;

const FIRE: &str = "burning_building";
/// Longer than she has to have walked before anything is laid for her.
const A_WHILE: f64 = 19.0;

fn fire(play: &Play) -> Option<Vec2> {
    let mut plans = play.events().plans().plans().iter();
    let fire = plans.find(|plan| plan.row_id() == FIRE)?;
    fire.is_placed().then(|| fire.placed_at())
}

fn is_there(play: &Play, row: &str) -> bool {
    let living = play.events().living();
    let mut here = living.ids().iter().filter_map(|id| living.now(*id));
    here.any(|event| event.row.id() == row)
}

/// She walks to and fro for a while, then down the street until she sees what burns there; what was told on the way.
fn walks_into_it(play: &mut Play) -> Vec<Told> {
    let street = base::Cell::new(142, 108);
    let there = play.city().now().tile_to_world(street);
    play.put_her(there);
    for nth in 0..(A_WHILE / STEP) as u32 {
        let way = if nth / 20 % 2 == 0 {
            Vec2::RIGHT
        } else {
            Vec2::LEFT
        };
        step(play, way, false);
    }
    assert_eq!(fire(play), None, "she has gone no way yet");
    play.put_her(there);
    let mut told = Vec::new();
    for _ in 0..(20.0 / STEP) as u32 {
        let was_lit = fire(play).is_some();
        step(play, Vec2::LEFT, false);
        told.extend(play.told().to_vec());
        let Some(place) = fire(play) else { continue };
        if !was_lit {
            let living = play.events().living();
            let mut here = living.ids().iter().filter_map(|id| living.now(*id));
            let lit = here.find(|event| event.row.id() == FIRE).expect("it burns");
            assert!(!lit.drawn.intersects(picture(play)), "before her eyes");
            assert!(place.x() < her(play).x(), "on her way");
        }
        if is_there(play, "fire_truck") {
            break;
        }
    }
    told
}

#[test]
fn it_burns_on_her_way_and_a_day_begun_again_owes_it_again() {
    let mut play = play(1, 1, "day=3&invincible");
    let told = walks_into_it(&mut play);
    let spent = |line: &&Told| matches!(line, Told::OneShotSpent(FIRE));
    assert_eq!(told.iter().filter(spent).count(), 1);
    assert!(told.contains(&Told::EventSighted(FIRE)));
    assert!(is_there(&play, "fire_truck"));

    let spec = play.day.spec.clone();
    dawns_again(&mut play, |run| {
        let (news, trace) = (&mut Vec::new(), &mut RunTrace::new());
        run.finish_day(base::DayResult::LostTimeout, Some(&spec), news, trace);
    });
    let told = walks_into_it(&mut play);
    assert_eq!(told.iter().filter(spent).count(), 1, "the day begun again");
}
