//! Carried over from `tests/test_street_loop.gd`: the round, where the rows stand and how they are cut. What it
//! reads off the pixels of the fence and of the trestles' legs waits for a part that reads pictures.

use super::*;
use crate::test_art;
use base::tuning;

const THINGS: [&str; 2] = ["burst_water_main", "works_fence"];

fn loops_of(thing: &str) -> Vec<Loop> {
    let row = StreetLoop::of(thing);
    let mut loops = Vec::new();
    for runs_up in [false, true] {
        for is_paved in [false, true] {
            loops.push(row.on_a_street(runs_up, is_paved));
        }
    }
    loops
}

#[test]
fn every_picture_of_a_round_is_there_and_as_large_as_the_others() {
    for thing in THINGS {
        for a_loop in loops_of(thing) {
            let mut moving = 0;
            for part in a_loop.parts() {
                moving += i64::from(part.moves());
                let first = test_art::size(&part.pictures()[0]);
                for named in part.pictures() {
                    assert_eq!(test_art::size(named), first, "{named}");
                }
            }
            assert_eq!(moving, i64::from(thing == "burst_water_main"), "{thing}");
        }
    }
}

#[test]
fn a_round_shows_every_picture_and_begins_again() {
    for thing in THINGS {
        for a_loop in loops_of(thing) {
            for part in a_loop.parts() {
                let mut shown = Vec::new();
                for step in 0..part.pictures().len() {
                    let now = (step as f64 + 0.5) * SECONDS_A_PICTURE;
                    let picture = part.picture_at(now);
                    assert_eq!(picture, part.picture_at(now + a_loop.lasts()));
                    if !shown.contains(&picture) {
                        shown.push(picture);
                    }
                }
                assert_eq!(shown.len(), part.pictures().len());
            }
        }
    }
}

/// Nobody walks through a barricade, and none stands off the ground that is shut.
#[test]
fn what_is_drawn_ends_along_its_street_where_the_shut_ground_does() {
    for thing in THINGS {
        for runs_up in [false, true] {
            let row = StreetLoop::of(thing);
            let half = row.half_extents(runs_up, 0.0).x();
            let along = |part: &Part| {
                let size = test_art::size(&part.pictures()[0]);
                let (at, length) = if runs_up {
                    (part.middle().y(), size.y())
                } else {
                    (part.middle().x(), size.x())
                };
                (-at, -at + length)
            };
            let a_loop = row.on_a_street(runs_up, false);
            let low = a_loop
                .parts()
                .iter()
                .map(|part| along(part).0)
                .fold(0.0, base::floats::minf);
            let high = a_loop
                .parts()
                .iter()
                .map(|part| along(part).1)
                .fold(0.0, base::floats::maxf);
            // A canvas has 2 px to 3 px of margin.
            assert!((high - half).abs() <= 3.0, "{thing} {runs_up}: {high}");
            assert!(
                -low >= half && (runs_up || -low <= half + 3.0),
                "{thing} {runs_up}: {low} of {half}"
            );
        }
    }
}

#[test]
fn a_row_that_goes_away_is_cut_in_parts_wall_to_wall() {
    for is_paved in [false, true] {
        let a_loop = StreetLoop::of("burst_water_main").on_a_street(false, is_paved);
        let mut rows: Vec<&str> = Vec::new();
        for part in a_loop.parts() {
            let name = part.pictures()[0].as_str();
            if part.piece().parts()[0].has_area() && !rows.contains(&name) {
                rows.push(name);
            }
        }
        assert_eq!(rows.len(), 2, "a row at either end");
        for row in rows {
            let size = test_art::size(row);
            let mut under = 0.0;
            let mut feet: Vec<f64> = Vec::new();
            for part in a_loop
                .parts()
                .iter()
                .filter(|part| part.pictures()[0] == row)
            {
                let shown = part.piece().parts()[0];
                assert_eq!((shown.position.x(), shown.position.y()), (0.0, under));
                assert_eq!(shown.size.x(), size.x());
                under = shown.end().y();
                assert_eq!(part.piece().foot(), under - part.middle().y());
                feet.push(part.piece().foot());
            }
            let tile = tuning::TILE_SIZE as f64;
            assert!(
                feet.windows(2).all(|pair| pair[1] - pair[0] <= tile),
                "{row}"
            );
            assert!(feet[feet.len() - 1] - feet[0] > 6.0 * tile, "{row}");
        }
    }
}

#[test]
fn it_stands_for_itself_by_a_small_picture_of_its_own() {
    for thing in THINGS {
        let row = StreetLoop::of(thing);
        assert!(test_art::exists(row.icon()));
        assert!(!row.pictures().contains(&row.icon().to_owned()), "{thing}");
    }
}

#[test]
fn each_kind_of_street_has_a_hole_of_its_own() {
    let mut first: Vec<String> = Vec::new();
    for a_loop in loops_of("burst_water_main") {
        let hole = a_loop.pictures()[0].clone();
        assert!(!first.contains(&hole), "{hole}");
        first.push(hole);
    }
}

#[test]
fn the_fence_alone_has_a_shadow() {
    for a_loop in loops_of("burst_water_main") {
        assert!(a_loop.shadow().is_empty(), "ground torn open casts none");
    }
    for runs_up in [false, true] {
        let a_loop = StreetLoop::of("works_fence").on_a_street(runs_up, true);
        assert!(test_art::lies_on(
            a_loop.middle_of_the_shadow(),
            a_loop.shadow()
        ));
    }
}

#[test]
fn a_look_drawn_from_a_loop_finds_its_row() {
    let found = StreetLoop::drawn_as(event_def::Look::WorksFence);
    assert_eq!(
        found.map(|row| row.icon().to_owned()),
        Some(StreetLoop::of("works_fence").icon().to_owned())
    );
    assert!(StreetLoop::drawn_as(event_def::Look::Cat).is_none());
}

#[test]
fn an_ask_hands_out_the_tables_own_row() {
    let row = StreetLoop::of("works_fence");
    let drawn = StreetLoop::drawn_as(event_def::Look::WorksFence).expect("it is drawn so");
    assert!(std::ptr::eq(row, drawn));
}
