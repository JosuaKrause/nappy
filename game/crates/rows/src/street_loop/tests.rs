//! Carried over from `tests/test_street_loop.gd`: the round, where the rows stand and how they are cut. What it
//! reads off the pixels of the fence and of the trestles' legs waits for a part that reads pictures.

use super::*;
use crate::event_pictures;
use crate::test_art;
use base::{CitySizes, Json, StreetLattice, tuning};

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
        let is_in_the_street = loops_of(thing)
            .iter()
            .any(|a_loop| a_loop.pictures().contains(&row.icon().to_owned()));
        assert!(!is_in_the_street, "{thing}");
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
fn the_fence_and_a_heap_have_a_shadow() {
    for a_loop in loops_of("burst_water_main") {
        assert!(a_loop.shadow().is_empty(), "ground torn open casts none");
    }
    let has_its_shadow = |thing: &str, runs_up: bool| {
        let a_loop = StreetLoop::of(thing).on_a_street(runs_up, true);
        let on_it = test_art::lies_on(a_loop.middle_of_the_shadow(), a_loop.shadow());
        assert!(on_it, "{thing}: {}", a_loop.shadow());
    };
    for runs_up in [false, true] {
        has_its_shadow("works_fence", runs_up);
    }
    // A wall's heap lies on the street before it: north and south on one running across, west and east on one running up.
    for wall in Wall::ALL {
        has_its_shadow(
            wall_fall::heap_of(wall, 0),
            matches!(wall, Wall::West | Wall::East),
        );
    }
}

/// What is no brick (plaster, glass, a curtain) keeps its own colors over the bricks.
#[test]
fn a_heap_is_its_bricks_in_the_color_of_its_house_and_the_rest_over_them() {
    for wall in Wall::ALL {
        for bricks in 0..palette::colors_of_brick() {
            for a_loop in loops_of(wall_fall::heap_of(wall, bricks)) {
                let parts = a_loop.parts();
                assert_eq!(parts.len(), 2);
                assert!(parts[0].pictures()[0].ends_with("_bricks"));
                assert_eq!(parts[0].color(), palette::building_wall(bricks));
                assert!(parts[1].pictures()[0].ends_with("_rest"));
                assert_eq!(parts[1].color(), Color::WHITE);
                assert_eq!(parts[0].middle(), parts[1].middle());
                assert_eq!(parts[0].piece().foot(), parts[1].piece().foot());
                assert!(parts.iter().all(|part| !part.moves()));
            }
        }
    }
    for a_loop in THINGS.into_iter().flat_map(loops_of) {
        assert!(
            a_loop
                .parts()
                .iter()
                .all(|part| part.color() == Color::WHITE)
        );
    }
}

/// She comes to a heap from below and stands before it, so it is sorted below its middle and never lower than the ground
/// it shuts.
#[test]
fn a_heap_is_sorted_on_the_ground_it_shuts() {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    for wall in Wall::ALL {
        let row = StreetLoop::of(wall_fall::heap_of(wall, 0));
        for runs_up in [false, true] {
            let street = lattice.streets(runs_up).width_px();
            let half = row.half_extents(runs_up, street);
            let down = if runs_up { half.x() } else { half.y() };
            for part in row.on_a_street(runs_up, false).parts() {
                let foot = part.piece().foot();
                assert!(foot > 0.0 && foot <= down, "{wall:?}: {foot} of {down}");
            }
        }
    }
}

/// Nobody walks round a heap: it lies from house to house, and its loose bricks over the ends of the ground it shuts. Its
/// shadow does as much, and ends where the heap does on the side of the house to the east.
#[test]
fn a_heap_and_its_shadow_reach_from_house_to_house() {
    let lattice = StreetLattice::new(&CitySizes::of_the_game(), None);
    for wall in Wall::ALL {
        let runs_up = matches!(wall, Wall::West | Wall::East);
        let row = StreetLoop::of(wall_fall::heap_of(wall, 0));
        let half = row.half_extents(runs_up, lattice.streets(runs_up).width_px());
        let a_loop = row.on_a_street(runs_up, false);
        // How far a picture reaches from the middle of the street to either side, across the street and along it.
        let reaches = |picture: &str, middle: Vec2| {
            let size = test_art::size(picture);
            let (left, right) = (middle.x(), size.x() - middle.x());
            let (up, down) = (middle.y(), size.y() - middle.y());
            if runs_up {
                ([left, right], [up, down])
            } else {
                ([up, down], [left, right])
            }
        };
        for part in a_loop.parts() {
            let (across, along) = reaches(&part.pictures()[0], part.middle());
            assert!(across.iter().all(|&px| px >= half.y()), "{across:?}");
            assert!(along.iter().all(|&px| px >= half.x()), "{along:?}");
            // What she steps over is a rim of single bricks, narrower than a tile.
            let rim = tuning::TILE_SIZE as f64;
            assert!(along.iter().all(|&px| px <= half.x() + rim), "{along:?}");
            // The far wall stands right behind it.
            assert!(across[1] <= half.y() + 3.0, "{wall:?}: {across:?}");
        }
        let (across, _) = reaches(a_loop.shadow(), a_loop.middle_of_the_shadow());
        assert!(across.iter().all(|&px| px >= half.y()), "{across:?}");
        if runs_up {
            let heap = &a_loop.parts()[0];
            let (heap, _) = reaches(&heap.pictures()[0], heap.middle());
            assert_eq!(across[1], heap[1], "{wall:?}");
        }
    }
}

/// Any day may have a wall in the street, and what is drawn from a page that is not held draws nothing.
#[test]
fn every_picture_of_a_heap_is_on_the_page_the_events_hold() {
    let membership = test_art::json("assets/atlases/membership.json");
    let page = membership
        .get("groups")
        .and_then(|groups| groups.get(FALLS_PAGE))
        .and_then(|group| group.get("members"))
        .and_then(Json::as_list)
        .expect("the page and its members");
    let members: Vec<&str> = page.iter().filter_map(Json::as_str).collect();
    for wall in Wall::ALL {
        for a_loop in loops_of(wall_fall::heap_of(wall, 0)) {
            for named in a_loop.pictures() {
                let file = format!("art/{named}.png");
                assert!(members.contains(&file.as_str()), "{named}");
            }
        }
    }
    assert!(event_pictures::VEHICLE_PAGES.contains(&FALLS_PAGE));
}

/// The heap under the gap of a side wall is what fell out of it, so it covers the gap and little more.
#[test]
fn a_side_walls_heap_is_as_long_as_the_gap_over_it() {
    for wall in [Wall::West, Wall::East] {
        let a_loop = StreetLoop::of(wall_fall::heap_of(wall, 0)).on_a_street(true, false);
        let long = test_art::size(&a_loop.parts()[0].pictures()[0]).y();
        let gap = 2.0 * wall_fall::HALF_A_GAP;
        assert!(gap <= long && long <= gap + 16.0, "{gap} under {long}");
    }
}

/// A street runs before the wall that fell; the row nobody has a house for still shuts a street of the other kind.
#[test]
fn a_heap_is_the_fallen_walls_own_on_its_street_and_shuts_the_other_kind_too() {
    for wall in Wall::ALL {
        let runs_up = matches!(wall, Wall::West | Wall::East);
        let row = StreetLoop::of(wall_fall::heap_of(wall, 3));
        for is_paved in [false, true] {
            let shown = row.on_a_street(runs_up, is_paved).pictures();
            assert!(
                shown[0].contains(&format!("_{}_", wall.word())),
                "{shown:?}"
            );
            let on_the_other = row.on_a_street(!runs_up, is_paved).pictures();
            let facing = if runs_up { "_north_" } else { "_west_" };
            assert!(on_the_other[0].contains(facing), "{on_the_other:?}");
        }
        for named in StreetLoop::pictures_of(event_def::Look::CollapsedFrontage) {
            assert!(test_art::exists(&named), "{named}");
        }
        assert!(test_art::exists(row.icon()));
    }
}

/// A page holds every heap that may lie in a street, whichever wall of whichever house fell.
#[test]
fn a_look_of_several_rows_has_the_pictures_of_them_all_once() {
    let all = StreetLoop::pictures_of(event_def::Look::CollapsedFrontage);
    for wall in Wall::ALL {
        for named in loops_of(wall_fall::heap_of(wall, 0))
            .iter()
            .flat_map(Loop::pictures)
        {
            let times = all.iter().filter(|one| **one == named).count();
            assert_eq!(times, 1, "{named}");
        }
    }
    assert!(StreetLoop::pictures_of(event_def::Look::Cat).is_empty());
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
