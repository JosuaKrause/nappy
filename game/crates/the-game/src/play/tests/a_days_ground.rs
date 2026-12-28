//! What a day lays on the city, taken whole: what shuts its streets, its bodies, its garbage and its sheets, each laid
//! by its own part and handed on by the root, so only the root can ask whether they fit.
//!
//! Carries over the case of `tests/test_regions.gd` and of `tests/test_seals.gd` that calm is reached with walls,
//! closures and seals together, and `tests/test_heaps_in_the_city.gd` and `tests/test_closed_street_garbage.gd` where
//! they asked the whole city. Every day of the run only under `OLD_SWEEPS=all`; else one day of each act and the last.

use super::whole_days::dawns_again;
use super::*;
use base::Cell;
use facts::map::tiles::Tile;
use facts::{BodyOwner, CityNow, Mover, PlanId, Today, WorldMap as _};

fn days() -> Vec<i64> {
    let asks_all = std::env::var("OLD_SWEEPS").is_ok_and(|word| word == "all");
    if asks_all {
        (1..=14).collect()
    } else {
        vec![3, 7, 11, 14]
    }
}

/// The city on each of the days, dawned one after the other.
fn on_each_day(mut ask: impl FnMut(&mut Play, i64)) {
    let mut play = play("day=1");
    for day in days() {
        dawns_again(&mut play, |run| run.header_mut().set_day(day));
        ask(&mut play, day);
    }
}

/// Every tile her own walk from the doorstep can reach, over ground nothing of `today` shuts.
fn reached_from_home(play: &Play, today: &Today) -> Vec<Cell> {
    let city = CityNow {
        map: play.city().now().map,
        today,
    };
    let on_foot = Mover::on_foot(0.0);
    let start = city.map.home_tile();
    let mut reached = vec![start];
    let mut seen = std::collections::BTreeSet::from([(start.x, start.y)]);
    let mut next = 0;
    while let Some(&tile) = reached.get(next) {
        next += 1;
        for (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)] {
            let beside = Cell::new(tile.x + dx, tile.y + dy);
            if seen.insert((beside.x, beside.y)) && city.passable(beside, on_foot) {
                reached.push(beside);
            }
        }
    }
    reached
}

/// The day's bodies of the region wall and those of its seals.
fn walls_and_seals(play: &Play) -> [Vec<PlanId>; 2] {
    let plans = play.day().planned().plan().plans();
    let ids = (0..).map(PlanId).zip(plans);
    let of = |is_one: fn(&facts::EventPlan) -> bool| {
        let found = ids.clone().filter(|(_, plan)| is_one(plan));
        found.map(|(id, _)| id).collect()
    };
    [
        of(|plan| plan.is_in_the_wall()),
        // What is left of the city's fixed parts.
        of(|plan| {
            plan.is_a_fixed_part()
                && !plan.is_in_the_wall()
                && !plan.is_door()
                && plan.mast_id().is_empty()
                && !plan.row().is_ambient()
        }),
    ]
}

/// The day's ground with those bodies taken off it.
fn without(today: &Today, bodies: &[PlanId]) -> Today {
    let mut left = today.clone();
    for &id in bodies {
        left.release_obstruction(BodyOwner::Plan(id));
    }
    left
}

/// Each of the four also has to shut her out of some ground on one of the days, or the rule would pass with it gone: her
/// walk goes farther when it is taken off a copy of the day's ground. A soft seal's tiles lie behind its bodies, so they
/// are asked with the seals' bodies gone.
#[test]
fn some_calm_ground_is_reached_past_the_walls_closures_and_seals_of_a_day() {
    let mut shuts = [0; 4];
    on_each_day(|play, day| {
        let city = play.city().now();
        let reached = reached_from_home(play, city.today);
        let calm =
            |tile: &Cell| Tile::is_calm(city.tile_type_at_world(city.map.grid().middle_of(*tile)));
        assert!(reached.iter().any(calm), "day {day}");

        let [walls, seals] = walls_and_seals(play);
        let farther = |today: &Today| reached_from_home(play, today).len();
        let mut no_closures = city.today.clone();
        no_closures.close_streets(city.map, &[], &[]);
        let no_seal_bodies = without(city.today, &seals);
        let mut no_seals = no_seal_bodies.clone();
        no_seals.clear_day_soft_seals();

        let as_it_is = reached.len();
        let past_the_bodies = farther(&no_seal_bodies);
        let adds = [
            farther(&no_closures) > as_it_is,
            farther(&without(city.today, &walls)) > as_it_is,
            past_the_bodies > as_it_is,
            farther(&no_seals) > past_the_bodies,
        ];
        for (days, adds) in shuts.iter_mut().zip(adds) {
            *days += usize::from(adds);
        }
    });
    let names = ["closures", "walls", "the seals' bodies", "soft seals"];
    for (name, days) in names.into_iter().zip(shuts) {
        assert!(days > 0, "{name} shut her out of no ground on any day");
    }
}

/// The sacks and heaps of the day, each by where it lies.
fn garbage(play: &Play) -> Vec<Vec2> {
    let laid = play.city.dressing.laid().iter();
    laid.filter(|(name, _)| {
        name.starts_with("illustrated/garbage/sack") || name.starts_with("illustrated/garbage/heap")
    })
    .map(|(_, at)| *at)
    .collect()
}

#[test]
fn no_sack_or_heap_lies_under_a_barrier_a_crane_or_a_dug_up_road() {
    let (mut barriers, mut sacks) = (0, 0);
    on_each_day(|play, day| {
        let shut = play.city.things.ground_shut_off();
        let lie = garbage(play);
        (barriers, sacks) = (barriers + shut.len(), sacks + lie.len());
        for at in lie {
            let lies_on = Rect::at(at - Vec2::new(8.0, 4.0), Vec2::new(16.0, 4.0));
            let is_under = shut.iter().any(|body| body.intersects(lies_on));
            assert!(!is_under, "day {day}: at {at:?}");
        }
    });
    assert!(barriers > 0 && sacks > 0, "{barriers} shut, {sacks} sacks");
}

/// The tiles the day's garbage shuts, read by taking the garbage away again.
fn tiles_of_the_heaps(play: &mut Play) -> Vec<Cell> {
    let shut = |play: &Play| play.city().now().blocked().todays_body_tiles().clone();
    let before = shut(play);
    play.city.dressing.begin_the_day(&mut play.city.today);
    let after = shut(play);
    let gone = before
        .iter()
        .filter(|(tile, bodies)| after.get(*tile) != Some(*bodies));
    gone.map(|(tile, _)| *tile).collect()
}

#[test]
fn no_heap_keeps_her_from_a_sheet_that_hangs() {
    let (mut sheets, mut heaps) = (0, 0);
    on_each_day(|play, day| {
        let hung = play.city().papered.tiles().into_iter();
        let hung: Vec<Cell> = hung
            .filter(|tile| play.run().posters().has_intact_sheet(*tile))
            .collect();
        let shut = tiles_of_the_heaps(play);
        (sheets, heaps) = (sheets + hung.len(), heaps + shut.len());
        let behind: Vec<&Cell> = hung.iter().filter(|tile| shut.contains(tile)).collect();
        assert!(behind.is_empty(), "day {day}: {behind:?}");
    });
    assert!(
        sheets > 0 && heaps > 0,
        "{sheets} sheets, {heaps} tiles of heaps"
    );
}
