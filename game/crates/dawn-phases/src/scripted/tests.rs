use super::stand_the_scripted_rows;
use crate::hand::{Day, location};
use crate::{Given, Made};
use base::{Cell, CellRect, EventKind, TileType};
use facts::{LocationKind, WorldMap};
use rows::PlacementView;
use rows::event_def::SpawnMode;

const PHASE: [fn(&Given<'_>, &mut Made); 1] = [stand_the_scripted_rows];

/// Two tiles of sidewalk, far apart.
const WEST: Cell = Cell::new(40, 16);
const EAST: Cell = Cell::new(40, 40);

/// The first day with a row of its own, which the catalogue places on the map, with two places of one tile, both
/// offered.
fn two_places() -> Day {
    let mut day = (1..=14)
        .map(Day::new)
        .find(|day| {
            let number = day.spec.day_number();
            let rows = day.rows.of_kind(EventKind::Scripted, number, 0);
            rows.iter()
                .any(|row| row.spawn_mode_on(number) == SpawnMode::Map)
        })
        .expect("the catalogue scripts such a row");
    for tile in [WEST, EAST] {
        assert_eq!(day.now().tile_at(tile), TileType::Sidewalk);
    }
    day.offer([WEST, EAST]);
    day.book([WEST, EAST].map(|tile| {
        location(
            None,
            LocationKind::Junction,
            PlacementView::OnTheRoute,
            CellRect::at(tile, Cell::new(1, 1)),
        )
    }));
    day
}

#[test]
fn a_scripted_row_takes_one_open_place_and_holds_it() {
    let day = two_places();
    let made = day.after(&PHASE);
    let placed: Vec<_> = made
        .events()
        .placements()
        .iter()
        .filter(|plan| plan.is_placed())
        .collect();
    let rows = day
        .rows
        .of_kind(EventKind::Scripted, day.spec.day_number(), 0);
    assert_eq!(
        placed.len(),
        rows.len(),
        "each row takes one place and no more"
    );
    let held = made.book().all().into_iter();
    let held = held.filter(|id| made.book().held_by(*id).is_some());
    assert_eq!(held.count(), placed.len());
}

#[test]
fn a_place_that_refuses_is_passed_over_and_where_all_do_the_row_does_not_happen() {
    let mut day = two_places();
    day.makes.refused = vec![WEST];
    for seed in 0..8 {
        day.seed = seed;
        let made = day.after(&PHASE);
        let placed = made
            .events()
            .placements()
            .iter()
            .find(|plan| plan.is_placed());
        let at = placed.expect("one place takes it").placed_at();
        assert_eq!(at, day.middle_of(EAST), "seed {seed}");
    }
    day.makes.refused.push(EAST);
    let made = day.after(&PHASE);
    assert!(
        made.events()
            .placements()
            .iter()
            .all(|plan| !plan.is_placed())
    );
}

#[test]
fn a_place_is_drawn_as_often_as_the_ground_offers_the_row_on_it() {
    let mut day = two_places();
    day.makes.fakes.street.offers = vec![(WEST, 1.0), (EAST, 9.0)];
    let far = (0..200)
        .filter(|&seed| {
            day.seed = seed;
            let made = day.after(&PHASE);
            let placed = made
                .events()
                .placements()
                .iter()
                .find(|plan| plan.is_placed());
            placed.expect("placed").placed_at() == day.middle_of(EAST)
        })
        .count();
    assert!((160..196).contains(&far), "{far} of 200");
}

#[test]
fn the_judge_takes_the_roomiest_and_stands_nothing_near_where_she_steps_out() {
    let day = two_places();
    day.after(&PHASE);
    let heard = day.makes.heard.borrow();
    assert!(heard.judges[0].takes_the_roomiest);
    assert_eq!(
        heard.judges[0].she_starts_at,
        Some(day.map.stepping_out_position())
    );
}

#[test]
fn a_place_the_ground_offers_the_row_nowhere_on_is_never_drawn_even_when_the_rest_refuse() {
    let mut day = two_places();
    day.offer([WEST]);
    day.makes.refused = vec![WEST];
    let made = day.after(&PHASE);
    assert!(
        made.events()
            .placements()
            .iter()
            .all(|plan| !plan.is_placed())
    );
    day.makes.refused.clear();
    for seed in 0..8 {
        day.seed = seed;
        let made = day.after(&PHASE);
        let placed = made
            .events()
            .placements()
            .iter()
            .find(|plan| plan.is_placed());
        assert_eq!(placed.expect("placed").placed_at(), day.middle_of(WEST));
    }
}

/// A place draws a row only for the offered tiles its own kind of ground takes: a section takes its carriageway, so
/// one that lies over a sidewalk tile weighs nothing.
#[test]
fn a_place_weighs_only_the_offered_tiles_it_takes() {
    let mut day = two_places();
    day.book(
        [
            (WEST, LocationKind::Section),
            (EAST, LocationKind::Junction),
        ]
        .map(|(tile, kind)| {
            location(
                None,
                kind,
                PlacementView::OnTheRoute,
                CellRect::at(tile, Cell::new(1, 1)),
            )
        }),
    );
    for seed in 0..16 {
        day.seed = seed;
        let made = day.after(&PHASE);
        let plans = made.events().placements().iter();
        let stood: Vec<Cell> = plans
            .filter(|plan| plan.is_placed())
            .map(|plan| day.now().world_to_tile(plan.placed_at()))
            .collect();
        assert!(!stood.contains(&WEST), "seed {seed}: {stood:?}");
    }
}

/// The judge is told what was placed before, so that a row keeps its room from it.
#[test]
fn a_scripted_row_is_judged_among_what_was_placed_before_it() {
    let mut day = two_places();
    day.scars = vec![facts::Scar {
        id: "busker".to_owned(),
        position: day.middle_of(Cell::new(100, 16)),
        since_day: 0,
    }];
    day.after(&[crate::scars::stand_the_scars, stand_the_scripted_rows]);
    let heard = day.makes.heard.borrow();
    assert_eq!(
        heard.told.offered_among.first(),
        Some(&vec!["busker".to_owned()])
    );
}
