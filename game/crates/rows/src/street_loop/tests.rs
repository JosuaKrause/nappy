//! Carried over from `tests/test_street_loop.gd`: the round, where the rows stand and how they are cut, with what
//! the pixels of the fence and of the trestles' legs say of the cuts.

use super::*;
use crate::city_kit::drawn_art::{self, Picture};
use crate::event_pictures;
use crate::test_art;
use base::{CitySizes, Json, StreetLattice, tuning};
use std::collections::BTreeMap;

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

/// Whether anything is drawn on `line` within 3 px of the column `outer`, where a foot's end is and the mesh is not.
fn is_drawn_near(art: &Picture, outer: i64, line: i64) -> bool {
    (outer - 3..outer + 4).any(|column| art.shows(column, line, 1))
}

/// A part of a row ends on the line its trestle's outermost leg ends on: the picture's first drawn column is drawn on
/// the last line of it and not on the line under that; and the parts of a row show all of it.
#[test]
fn a_row_that_goes_away_is_cut_where_its_trestles_legs_end() {
    for is_paved in [false, true] {
        let a_loop = StreetLoop::of("burst_water_main").on_a_street(false, is_paved);
        let mut lowest: BTreeMap<&str, i64> = BTreeMap::new();
        for part in a_loop.parts() {
            let shown = part.piece().parts()[0];
            if !shown.has_area() {
                continue;
            }
            let row = part.pictures()[0].as_str();
            let art = drawn_art::picture(row);
            let used = art.drawn_rect().expect("a row of trestles");
            let first = used.position.x() as i64;
            let under = shown.end().y() as i64;
            assert!(
                art.shows(first, under - 1, 1) && !art.shows(first, under, 1),
                "{row}: a part ends on line {under}, where no leg of a trestle ends"
            );
            let end = lowest.entry(row).or_default();
            *end = (*end).max(under);
        }
        for (row, under) in lowest {
            let used = drawn_art::picture(row).drawn_rect().expect("a row");
            assert!(
                under as f64 >= used.end().y(),
                "{row}: its parts show {under} of {} lines",
                used.end().y()
            );
        }
    }
}

fn the_fence(runs_up: bool) -> Vec<Part> {
    StreetLoop::of("works_fence")
        .on_a_street(runs_up, true)
        .parts()
        .to_vec()
}

/// The parts of a canvas a part of the fence shows, all of it where it is in one piece.
fn shown_by(part: &Part, art: &Picture) -> Vec<Rect> {
    let parts = part.piece().parts().to_vec();
    if parts[0].has_area() {
        parts
    } else {
        vec![Rect::new(0.0, 0.0, art.width() as f64, art.height() as f64)]
    }
}

#[test]
fn the_fence_shows_every_point_of_its_picture_once() {
    for runs_up in [false, true] {
        let parts = the_fence(runs_up);
        let art = drawn_art::picture(&parts[0].pictures()[0]);
        let mut wrong = Vec::new();
        for y in 0..art.height() {
            for x in 0..art.width() {
                if !art.shows(x, y, 1) {
                    continue;
                }
                let at = Vec2::new(x as f64, y as f64);
                let times = parts
                    .iter()
                    .flat_map(|part| shown_by(part, &art))
                    .filter(|shown| shown.has_point(at))
                    .count();
                if times != 1 {
                    wrong.push((x, y, times));
                }
            }
        }
        assert!(
            wrong.is_empty(),
            "runs up {runs_up}: points not in just one part: {wrong:?}"
        );
    }
}

/// **On a street running across the fence goes away from the camera.** Each of its ten feet ends a part, on the line
/// the foot's outer end ends on: something is drawn there on that line and nothing on the one under it. A sign is one
/// part, sorted on its last line. What lies on the ground between the two rows is under her from the far wall to the
/// near one.
#[test]
fn the_fences_posts_are_cut_where_they_stand() {
    let parts = the_fence(false);
    let art = drawn_art::picture(&parts[0].pictures()[0]);
    let used = art.drawn_rect().expect("the fence");
    let (left, right) = (used.position.x() as i64, used.end().x() as i64 - 1);
    let mut feet = BTreeMap::from([(left, 0), (right, 0)]);
    let mut signs = 0;
    for part in &parts {
        let stands_on = (part.middle().y() + part.piece().foot()) as i64;
        let bands = shown_by(part, &art);
        let shown = bands[0];
        let last = bands
            .iter()
            .map(|band| band.end().y())
            .fold(0.0, base::floats::maxf);
        if shown.size.x() > art.width() as f64 * 0.5 {
            assert!(
                (stands_on as f64) < used.center().y() && last >= used.end().y(),
                "what lies on the ground is sorted at its far end (line {stands_on})"
            );
            continue;
        }
        assert_eq!(
            stands_on, last as i64,
            "a post or a sign is sorted on its last line"
        );
        let (from, to) = (shown.position.x() as i64, shown.end().x() as i64);
        let outer = feet
            .keys()
            .copied()
            .find(|&column| column >= from && column < to);
        match outer {
            None => signs += 1,
            Some(outer) => {
                *feet.entry(outer).or_default() += 1;
                assert!(
                    is_drawn_near(&art, outer, stands_on - 1)
                        && !is_drawn_near(&art, outer, stands_on),
                    "a post ends where its foot does (line {stands_on})"
                );
            }
        }
    }
    assert_eq!(signs, 2, "two signs");
    assert_eq!(
        feet.values().copied().collect::<Vec<_>>(),
        [5, 5],
        "a row of five feet at either end"
    );
}

/// Water that moves is held as numbers of its colors, which is what keeps a round of 48 pictures small; what stands
/// still is held in its colors.
#[test]
fn only_what_moves_is_on_a_page_of_numbers() {
    let file = test_art::json("assets/atlases/membership.json");
    let groups = file
        .get("groups")
        .and_then(Json::as_record)
        .expect("groups");
    let is_by_number = |picture: &str| {
        let source = format!("art/{picture}.png");
        let group = groups.values().find(|group| {
            let members = group.get("members").and_then(Json::as_list).unwrap_or(&[]);
            members
                .iter()
                .any(|member| member.as_str() == Some(&source))
        });
        let group = group.unwrap_or_else(|| panic!("{picture} is on no page"));
        group.get("by_number").and_then(Json::as_bool) == Some(true)
    };
    for thing in THINGS {
        for part in loops_of(thing).iter().flat_map(Loop::parts) {
            for picture in part.pictures() {
                assert_eq!(is_by_number(picture), part.moves(), "{picture}");
            }
        }
    }
}
