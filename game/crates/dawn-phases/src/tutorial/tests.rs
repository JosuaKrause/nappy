use super::stand_the_lessons;
use crate::hand::{Day, PARK, lesson_streets, lesson_walk, location, tiles_of};
use crate::{Given, Made};
use base::{Cell, CellRect};
use facts::{LocationKind, Segment, TutorialRoute, WorldMap};
use rows::PlacementView;
use rows::tutorial_lessons::{Sidewalk, Slot};

const PHASE: [fn(&Given<'_>, &mut Made); 1] = [stand_the_lessons];

fn route(day: &Day) -> &TutorialRoute {
    day.tutorial.as_ref().expect("the day walks one")
}

/// The sidewalk a lesson's slot names.
fn band(day: &Day, slot: &Slot) -> CellRect {
    let street = lesson_streets()[slot.street() as usize];
    match slot.sidewalk() {
        Sidewalk::Line => route(day).line_sidewalk(&street),
        Sidewalk::Far => route(day).far_sidewalk(&street),
    }
}

fn place(street: Segment, tiles: CellRect) -> facts::Location {
    location(
        Some(street),
        LocationKind::Sidewalk,
        PlacementView::OnTheRoute,
        tiles,
    )
}

/// Day 1 with a place on the sidewalk of each lesson, all of it offered, and one more past the first block.
fn lesson_day() -> Day {
    let mut day = Day::new(1);
    day.tutorial = Some(lesson_walk(&day.map, PARK, None));
    let streets = lesson_streets();
    let slots = route(&day).lesson_slots().to_vec();
    let mut places: Vec<_> = slots
        .iter()
        .map(|slot| place(streets[slot.street() as usize], band(&day, slot)))
        .collect();
    places.push(place(streets[1], route(&day).line_sidewalk(&streets[1])));
    let offered: Vec<Cell> = slots
        .iter()
        .flat_map(|slot| day.map.rect_tiles(band(&day, slot)))
        .collect();
    day.offer(offered);
    day.book(places);
    day
}

/// The tile each of the day's three lessons stands on.
fn stood(day: &Day) -> Vec<Vec<Cell>> {
    let made = day.after(&PHASE);
    let slots = route(day).lesson_slots().iter();
    slots
        .map(|slot| tiles_of(day, &made, slot.row_id()))
        .collect()
}

#[test]
fn each_lesson_stands_on_the_sidewalk_of_its_street_and_takes_its_place() {
    let day = lesson_day();
    let made = day.after(&PHASE);
    let slots = route(&day).lesson_slots().to_vec();
    let judge = day.makes.heard.borrow().judges[0].clone();
    assert!(judge.takes_the_roomiest && judge.keeps_routes_on_the_run);
    assert_eq!(made.events().placements().len(), slots.len());
    for (slot, tiles) in slots.iter().zip(stood(&day)) {
        assert!(band(&day, slot).has_cell(tiles[0]), "{}", slot.row_id());
    }
    let ids = made.book().all();
    for id in &ids[..slots.len()] {
        assert!(made.book().held_by(*id).is_some());
    }
    assert_eq!(made.notes().len(), slots.len());
    assert_eq!(made.notes()[0].kind, "plan");
    assert!(
        made.notes()[0]
            .text
            .starts_with("day 1's tutorial: moving_van at ")
    );
}

#[test]
fn every_other_place_past_the_first_block_is_drawn_with_nothing() {
    let day = lesson_day();
    let made = day.after(&PHASE);
    let last = *made.book().all().last().expect("places");
    let place = made.book().get(last).expect("the book named it");
    assert!(place.is_drawn() && made.book().held_by(last).is_none());
}

#[test]
fn the_first_lesson_takes_the_middle_of_its_sidewalk_and_the_others_the_end_she_comes_by() {
    let day = lesson_day();
    let slots = route(&day).lesson_slots().to_vec();
    let found = stood(&day);
    let middle = band(&day, &slots[0]).center().to_vec2();
    for tile in band(&day, &slots[0]).cells() {
        assert!((found[0][0].to_vec2() - middle).length() <= (tile.to_vec2() - middle).length());
    }
    for line in 1..slots.len() {
        let ground = band(&day, &slots[line]);
        assert_eq!(
            found[line][0].x, ground.position.x,
            "from the junction behind it"
        );
    }
}

#[test]
fn a_lesson_no_tile_of_its_sidewalk_takes_is_left_out_and_noted() {
    let mut day = lesson_day();
    let slot = route(&day).lesson_slots()[0].clone();
    day.makes.refused = day.map.rect_tiles(band(&day, &slot));
    let made = day.after(&PHASE);
    assert!(tiles_of(&day, &made, slot.row_id()).is_empty());
    assert_eq!(
        made.notes()[0].text,
        "day 1's tutorial: moving_van has no tile of its slot the day's rules allow"
    );
}

#[test]
fn a_tile_that_is_not_the_rows_ground_is_not_offered() {
    let mut day = lesson_day();
    day.offer([Cell::new(1, 1)]);
    assert!(day.after(&PHASE).events().placements().is_empty());
}

#[test]
fn nothing_made_after_the_lessons_may_be_loud_on_the_quiet_ground() {
    let day = lesson_day();
    day.lend(|given| {
        let mut made = Made::new(given);
        stand_the_lessons(given, &mut made);
        made.rules(given);
    });
    let quiet = route(&day).quiet_ground();
    assert_eq!(quiet.len(), 3);
    let wanted: Vec<_> = quiet
        .into_iter()
        .map(|unit| day.now().tile_rect_to_world(unit))
        .collect();
    assert_eq!(day.makes.heard.borrow().quiet.last(), Some(&wanted));
}

#[test]
fn a_day_with_no_lesson_walk_has_no_lessons() {
    let mut day = lesson_day();
    day.tutorial = None;
    let made = day.after(&PHASE);
    assert!(made.events().placements().is_empty() && made.notes().is_empty());
}

#[test]
fn the_ground_the_walk_leaves_open_beside_it_is_drawn_with_nothing() {
    let mut day = lesson_day();
    let open = route(&day).left_open_units()[0];
    let beside = facts::Location::new(
        None,
        0,
        open,
        day.now().tile_rect_to_world(open).center(),
        PlacementView::OffTheRoute,
        true,
        LocationKind::Junction,
        open,
    );
    day.makes.fakes.places.places.push((beside, None));
    let made = day.after(&PHASE);
    let last = *made.book().all().last().expect("places");
    assert!(made.book().get(last).expect("a place").is_drawn());
}

/// The judge is told what was placed before the lessons, so that a lesson keeps its room from it.
#[test]
fn a_lesson_is_judged_among_what_was_placed_before_it() {
    let mut day = lesson_day();
    day.scars = vec![facts::Scar {
        id: "busker".to_owned(),
        position: day.middle_of(Cell::new(100, 16)),
        since_day: 0,
    }];
    day.after(&[crate::scars::stand_the_scars, stand_the_lessons]);
    let heard = day.makes.heard.borrow();
    assert_eq!(
        heard.told.offered_among.first(),
        Some(&vec!["busker".to_owned()])
    );
}

/// A place already filled takes no lesson.
#[test]
fn a_lesson_stands_on_no_filled_place() {
    let mut day = lesson_day();
    let before = stood(&day);
    assert!(!before[0].is_empty());
    day.makes.fakes.places.places[0].0.record(None);
    let after = stood(&day);
    assert!(after[0].is_empty(), "{after:?}");
    assert_eq!(after[1..], before[1..]);
}
