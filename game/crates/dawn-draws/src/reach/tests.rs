//! Rules of the reach from home, on squares of sidewalk with houses drawn into them.

use super::*;
use crate::tests::{city, rows};
use base::CellRect;
use facts::map::city_draft::CityDraft;
use facts::{BlockLayout, CityNow, Monument};

/// Twelve tiles square, a row of houses across it but for a gap at x 5 and, where told, another at x 10.
fn walled(second_gap: bool) -> CityDraft {
    let walls: Vec<(i32, i32)> = (0..12)
        .filter(|x| *x != 5 && !(second_gap && *x == 10))
        .map(|x| (x, 6))
        .collect();
    city(12, &walls)
}

const GAP: Cell = Cell { x: 5, y: 6 };
const FAR: Cell = Cell { x: 5, y: 10 };

fn body(city: CityNow<'_>, tile: Cell) -> EventPlan {
    let row = rows().by_id("market_stall").expect("a row with a body");
    EventPlan::new(&row, city.tile_to_world(tile), &[])
}

/// What every tile of the ground answers.
fn all_reached(reach: &Reach) -> Vec<bool> {
    let tiles = (0..12).flat_map(|y| (0..12).map(move |x| Cell::new(x, y)));
    tiles.map(|tile| reach.reaches(tile)).collect()
}

/// Says that so many steps are left, and then that the time is over.
fn steps(mut left: u32) -> impl FnMut() -> bool {
    move || {
        let is_over = left == 0;
        left = left.saturating_sub(1);
        is_over
    }
}

#[test]
fn a_body_in_the_one_gap_takes_the_far_side_away_however_it_is_asked() {
    let draft = walled(false);
    let city = draft.so_far();
    let plan = body(city, GAP);
    let mut searched = Reach::of(city, &[]);
    assert!(searched.reaches(FAR) && searched.would_reach(city, FAR, &[]));
    assert!(!searched.would_reach(city, FAR, &[&plan]));
    assert!(searched.reaches(FAR), "asked what if, and nothing is shut");
    searched.shut_more(city, &[&plan]);
    let at_once = Reach::of(city, &[&plan]);
    assert!(!searched.reaches(FAR) && !at_once.reaches(FAR));
    assert!(at_once.is_shut(GAP) && searched.is_shut(GAP));
    assert_eq!(searched.shut(), at_once.shut());
    assert!(searched.way_from_home(FAR).is_empty());
    assert!(!searched.way_from_home(Cell::new(9, 3)).is_empty());
    assert_eq!(all_reached(&searched), all_reached(&at_once));
}

/// A statue stops a walk as a precinct's posts do, so in the one gap it takes the far side away with nothing placed.
#[test]
fn a_statue_in_the_one_gap_takes_the_far_side_away() {
    let mut draft = walled(false);
    let mut layout = BlockLayout::new();
    layout.carve_monument(CellRect::at(GAP, Cell::new(1, 1)), Monument::Statue);
    draft.carve_block(Cell::ZERO, layout);
    draft.index_posts();
    let city = draft.so_far();
    let reach = Reach::of(city, &[]);
    assert!(!reach.reaches(FAR) && reach.reaches(Cell::new(5, 5)));
}

#[test]
fn a_plan_with_no_place_and_a_doors_body_shut_nothing() {
    let draft = walled(false);
    let city = draft.so_far();
    let unplaced = EventPlan::new(body(city, GAP).row(), Vec2::INF, &[]);
    let mut door = body(city, GAP);
    door.stand_as_a_door();
    let mut reach = Reach::of(city, &[&unplaced, &door]);
    assert!(reach.reaches(FAR) && reach.shut().is_empty());
    reach.shut_more(city, &[&unplaced]);
    assert!(reach.reaches(FAR));
    assert_eq!(reach.times_shut_more(), 0, "no ground was shut");
    let first = body(city, GAP);
    let again = body(city, Cell::new(5, 7));
    reach.shut_more(city, &[&first]);
    let before = reach.shut().to_vec();
    assert!(before.contains(&GAP), "the list holds what a body shut");
    reach.shut_more(city, &[&first, &again]);
    assert_eq!(reach.times_shut_more(), 2);
    assert_eq!(
        reach.shut()[..before.len()],
        before,
        "each tile once, in the order shut"
    );
    let mut each = reach.shut().to_vec();
    each.sort_unstable();
    each.dedup();
    assert_eq!(each.len(), reach.shut().len());
}

#[test]
fn a_soft_seal_shuts_its_ground() {
    let draft = walled(false);
    let mut today = facts::Today::new(draft.laid());
    today.seal_soft_tile(GAP);
    let city = CityNow {
        map: draft.laid(),
        today: &today,
    };
    let reach = Reach::of(city, &[]);
    assert!(!reach.reaches(FAR) && reach.is_shut(GAP));
}

#[test]
fn a_way_from_home_is_a_tile_a_step_and_as_short_as_a_walk_can_be() {
    let draft = walled(true);
    let city = draft.so_far();
    let through = |reach: &Reach, gap: Cell, tile: Cell| {
        let way = reach.way_from_home(tile);
        assert_eq!((way.first(), way.last()), (Some(&reach.home), Some(&tile)));
        let mut steps = way.windows(2).map(|pair| steps_between(pair[0], pair[1]));
        assert!(steps.all(|step| step == 1), "{way:?}");
        assert!(way.contains(&gap) && way.iter().all(|at| !reach.is_shut(*at)));
        let shortest = steps_between(reach.home, gap) + steps_between(gap, tile);
        assert_eq!(way.len() as i32 - 1, shortest);
    };
    let mut reach = Reach::of(city, &[]);
    through(&reach, GAP, FAR);
    // With the near gap shut it goes round by the other.
    reach.shut_more(city, &[&body(city, GAP)]);
    through(&reach, Cell::new(10, 6), FAR);
    assert_eq!(reach.way_from_home(reach.home), [reach.home]);
}

/// A tile first come to by a long way round is walked to by the short one once that is found.
#[test]
fn a_way_that_was_found_long_is_put_right() {
    let mut worst = 0;
    for walls in 0..64_i32 {
        let blocks: Vec<(i32, i32)> = (0..12)
            .map(|at| (1 + (at * 7 + walls) % 10, 1 + (at * 5 + walls * 3) % 10))
            .collect();
        let draft = city(12, &blocks);
        let reach = Reach::of(draft.so_far(), &[]);
        // A flood by hand from home, a step at a time.
        let mut far = base::OrderedMap::new();
        far.insert(reach.home, 0);
        let mut front = vec![reach.home];
        while !front.is_empty() {
            let mut next = Vec::new();
            for at in front {
                let steps = *far.get(&at).expect("walked to");
                for step in STEPS {
                    let to = at + step;
                    if draft.so_far().is_walkable(to) && !far.has(&to) {
                        far.insert(to, steps + 1);
                        next.push(to);
                    }
                }
            }
            front = next;
        }
        for (tile, steps) in far.iter() {
            assert_eq!(
                reach.way_from_home(*tile).len(),
                steps + 1,
                "{tile:?} of {walls}"
            );
            worst = worst.max(*steps);
        }
    }
    assert!(worst > 11);
}

/// Whatever was shut in between and however far a flood ahead had come, every tile is answered as by a fresh flood.
#[test]
fn a_reach_told_of_more_answers_as_a_fresh_one_does() {
    let draft = walled(true);
    let city = draft.so_far();
    let at = [(5, 6), (3, 3), (10, 6), (8, 2)];
    let bodies: Vec<EventPlan> = at
        .iter()
        .map(|(x, y)| body(city, Cell::new(*x, *y)))
        .collect();
    for ahead in [None, Some(0), Some(1), Some(3), Some(1000)] {
        let mut told = Reach::of(city, &[]);
        if ahead.is_some() {
            told.keep_flooded_ahead();
        }
        for count in 1..=bodies.len() {
            told.shut_more(city, &[&bodies[count - 1]]);
            if let Some(time) = ahead {
                let is_done = told.work_ahead(city, &mut steps(time));
                assert!(is_done || time < 1000);
                assert!(!is_done || time > 0);
            }
            let standing: Vec<&EventPlan> = bodies[..count].iter().collect();
            let fresh = Reach::of(city, &standing);
            // The first question alone, and then every tile.
            assert_eq!(told.reaches(FAR), fresh.reaches(FAR));
            assert_eq!(all_reached(&told), all_reached(&fresh), "{ahead:?} {count}");
        }
        assert!(!told.reaches(FAR));
    }
}

#[test]
fn a_flood_begun_ahead_is_dropped_when_more_is_shut() {
    let draft = walled(false);
    let city = draft.so_far();
    let mut reach = Reach::of(city, &[]);
    reach.keep_flooded_ahead();
    reach.shut_more(city, &[&body(city, Cell::new(3, 3))]);
    assert!(!reach.work_ahead(city, &mut steps(1)));
    reach.shut_more(city, &[&body(city, GAP)]);
    assert!(!reach.reaches(FAR));
}

/// A near tile is answered by a search, and the flood is made only once the searches cost as much as it does.
#[test]
fn a_near_question_after_a_draw_makes_no_flood_and_many_far_ones_make_one() {
    let draft = walled(true);
    let city = draft.so_far();
    let mut reach = Reach::of(city, &[]);
    let flood = reach.flooded.borrow().reached.size();
    reach.shut_more(city, &[&body(city, GAP)]);
    let allowed = reach.flooded.borrow().search_left;
    assert_eq!(allowed, flood, "what the last flood came to");
    let left = reach.flooded.borrow().search_left;
    assert!(!reach.reaches(GAP), "shut ground is never searched for");
    assert_eq!(reach.flooded.borrow().search_left, left);
    assert!(reach.reaches(reach.home + Cell::RIGHT));
    assert!(reach.reaches(reach.home));
    assert!(reach.flooded.borrow().is_stale);
    assert!(reach.flooded.borrow().search_left >= allowed - 2);
    for _ in 0..allowed {
        assert!(reach.reaches(FAR));
    }
    assert!(!reach.flooded.borrow().is_stale);
    // A flood under way is finished by a question and not searched round.
    reach.keep_flooded_ahead();
    reach.shut_more(city, &[&body(city, Cell::new(3, 3))]);
    assert!(!reach.work_ahead(city, &mut steps(1)));
    assert!(reach.flooded.borrow().under_way.is_some());
    reach.reaches(FAR);
    assert!(!reach.flooded.borrow().is_stale && reach.flooded.borrow().under_way.is_none());
    // One nobody will ask is not flooded ahead.
    let mut unasked = Reach::of(city, &[]);
    unasked.shut_more(city, &[&body(city, GAP)]);
    assert!(unasked.work_ahead(city, &mut || false));
    assert!(unasked.flooded.borrow().is_stale);
}

#[test]
fn a_way_kept_ahead_is_the_way_from_home_over_the_ground_as_it_stands() {
    let draft = walled(true);
    let city = draft.so_far();
    let mut reach = Reach::of(city, &[]);
    assert!(reach.work_ahead(city, &mut || false) && reach.way_kept().is_none());
    reach.keep_a_way_to(Some(FAR));
    assert!(!reach.work_ahead(city, &mut || true), "no time was given");
    assert!(reach.way_kept().is_none());
    assert!(reach.work_ahead(city, &mut || false));
    let kept = reach.way_kept().expect("a way").to_vec();
    assert_eq!(kept, Reach::of(city, &[]).way_from_home(FAR));
    assert_eq!(reach.way_from_home(FAR), kept);
    let plan = body(city, GAP);
    reach.shut_more(city, &[&plan]);
    assert!(reach.way_kept().is_none(), "none while a flood is owed");
    assert!(
        !reach.work_ahead(city, &mut || false),
        "and nobody asked for one"
    );
    assert_eq!(
        reach.way_from_home(FAR),
        Reach::of(city, &[&plan]).way_from_home(FAR),
        "the kept way, which the body has closed, is not given out"
    );
    reach.keep_flooded_ahead();
    assert!(reach.work_ahead(city, &mut || false));
    let round = Reach::of(city, &[&plan]).way_from_home(FAR);
    assert_eq!(reach.way_kept(), Some(round.as_slice()));
    assert_ne!(kept, round);
    reach.keep_a_way_to(Some(Cell::new(9, 3)));
    assert!(reach.way_kept().is_none(), "the way to FAR is no way there");
    reach.keep_a_way_to(None);
    assert!(reach.way_kept().is_none());
    assert_eq!(reach.way_from_home(FAR), round);
}

/// Her paths end at the circle and at what is shut; a place she stands in already is walked out of.
#[test]
fn her_paths_stop_at_the_circle_and_at_what_is_shut() {
    let draft = walled(false);
    let city = draft.so_far();
    let from = Cell::new(5, 2);
    let center = city.tile_to_world(from);
    let radius = city.tile_to_world(Cell::new(8, 2)).distance_to(center);
    let mut reach = Reach::of(city, &[]);
    let found = reach.paths_within(city, &[from], center, radius);
    assert_eq!(found[0], (from, 0.0));
    let has = |found: &[(Cell, f64)], x, y| found.iter().any(|(at, _)| *at == Cell::new(x, y));
    assert!(
        has(&found, 7, 2) && !has(&found, 8, 2),
        "short of the circle itself"
    );
    for (x, y) in (0..5).flat_map(|y| (0..12).map(move |x| (x, y))) {
        let far = city.tile_to_world(Cell::new(x, y)).distance_to(center);
        let held = found.iter().find(|(at, _)| *at == Cell::new(x, y));
        assert_eq!(
            held.map(|(_, far)| *far),
            (far < radius).then_some(far),
            "{x} {y}"
        );
    }
    let farther: Vec<(Cell, f64)> = reach.paths_within(city, &[from], center, 1000.0);
    assert!(has(&farther, 5, 10) && !has(&farther, 2, 6));
    // Kept until more is shut.
    assert_eq!(reach.paths_within(city, &[from], center, 1000.0), farther);
    // Round another middle the same walk is another answer, its distances from there.
    let aside = city.tile_to_world(Cell::new(2, 2));
    let around = reach.paths_within(city, &[from], aside, 1000.0);
    assert_eq!(
        around,
        Reach::of(city, &[]).paths_within(city, &[from], aside, 1000.0)
    );
    assert_ne!(around, farther);
    assert!(reach.path_reaches_within(city, &[from], center, 1000.0, FAR));
    reach.shut_more(city, &[&body(city, GAP)]);
    let cut = reach.paths_within(city, &[from], center, 1000.0);
    assert!(!has(&cut, 5, 10) && has(&cut, 9, 3));
    let out = reach.paths_within(city, &[GAP], center, 1000.0);
    assert!(
        has(&out, 5, 10) && has(&out, 5, 2),
        "out of the shut ground on both sides"
    );
    assert!(
        reach
            .paths_within(city, &[Cell::new(2, 6)], center, 1000.0)
            .is_empty()
    );
}

#[test]
fn a_path_asked_to_one_tile_answers_as_the_whole_walk_does() {
    let draft = walled(true);
    let city = draft.so_far();
    let (from, shut) = (Cell::new(5, 3), body(city, GAP));
    let center = city.tile_to_world(from);
    for radius in [80.0, 150.0, 260.0, 1000.0] {
        for seeds in [vec![from], vec![GAP, from], vec![Cell::new(2, 6)]] {
            let mut whole = Reach::of(city, &[&shut]);
            let found = whole.paths_within(city, &seeds, center, radius);
            for tile in (0..12).flat_map(|y| (0..12).map(move |x| Cell::new(x, y))) {
                let mut one = Reach::of(city, &[&shut]);
                let is_found = found.iter().any(|(at, _)| *at == tile);
                for _ in 0..2 {
                    let asked = one.path_reaches_within(city, &seeds, center, radius, tile);
                    assert_eq!(asked, is_found, "{tile:?} from {seeds:?} in {radius}");
                    let is_kept = one.circle(&seeds, center, radius).is_some();
                    assert!(is_found || is_kept, "a walk that found nothing is kept");
                }
                assert_eq!(
                    whole.path_reaches_within(city, &seeds, center, radius, tile),
                    is_found
                );
            }
        }
    }
    // Only so many circles are kept.
    let mut many = Reach::of(city, &[]);
    for radius in 1..20 {
        many.paths_within(city, &[from], center, f64::from(radius) * 10.0);
        assert!(many.circles.len() <= KEPT_CIRCLES);
    }
}
