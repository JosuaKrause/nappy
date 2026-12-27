//! Which picture each hint shows and how its parts are laid, over sheets that hold what a case puts on them.

use super::*;
use crate::testing::Ground;
use base::{Cell, Color, Rect, Vec2, her_numbers, palette};
use rows::{barrier_kit::Force, event_def::Look, event_pictures};

/// The pram's picture seen from the side and from the front.
fn pram(way: usize) -> String {
    picture_names::stroller_region(i64::try_from(way).expect("one of sixteen"))
}

/// Sheets with the pictures named, each at its size.
fn sheets(pictures: &[(&str, (f32, f32))]) -> Ground {
    let mut ground = Ground::new();
    for &(name, (width, height)) in pictures {
        ground.picture(name, Vec2::new(f64::from(width), f64::from(height)));
    }
    ground
}

fn shown(
    ground: &Ground,
    kind: HintKind,
    subject: Option<Subject>,
    across: Cell,
) -> Option<Picture> {
    picture_of(&ground.around(), kind, subject, across)
}

fn names(picture: &Picture) -> Vec<&str> {
    picture.layers.iter().map(|layer| layer.0).collect()
}

fn at(x: f64, y: f64, width: f64, height: f64) -> Rect {
    Rect::new(x, y, width, height)
}

#[test]
fn the_park_tree_is_the_way_to_the_park_and_back_to_the_route() {
    let tree = tree_pictures::region(0);
    let ground = sheets(&[(tree, (32.0, 40.0))]);
    for kind in [HintKind::WayToPark, HintKind::BackToRoute] {
        let picture = shown(&ground, kind, None, Cell::ZERO).expect("the tree");
        assert_eq!(
            picture.layers,
            [(tree, at(0.0, 0.0, 32.0, 40.0), Color::WHITE)]
        );
        assert_eq!(picture.size, Vec2::new(32.0, 40.0));
    }
}

#[test]
fn a_hint_with_no_fixed_picture_and_no_subject_shows_none_and_nor_does_one_not_on_the_sheets() {
    let ground = sheets(&[]);
    for kind in [
        HintKind::WalkWide,
        HintKind::WalkThroughHut,
        HintKind::TurnHere,
    ] {
        assert_eq!(shown(&ground, kind, None, Cell::ZERO), None);
    }
    for kind in [
        HintKind::WayToPark,
        HintKind::UseZebra,
        HintKind::CrossStreet,
        HintKind::TurnBack,
        HintKind::ChalkMark,
        HintKind::HeadHome,
    ] {
        assert_eq!(shown(&ground, kind, None, Cell::ZERO), None, "{kind:?}");
    }
}

#[test]
fn a_subject_wins_and_a_badge_lays_its_parts_over_one_canvas_in_the_force_of_the_day() {
    let truck = badge(Look::ArmyTruck, Force::Police);
    assert_eq!(truck.len(), 2, "the body and its wheels");
    let tree = tree_pictures::region(0);
    let mut ground = sheets(&[(tree, (32.0, 40.0))]);
    ground.picture(&truck[0], Vec2::new(60.0, 40.0));
    ground.picture(&truck[1], Vec2::new(60.0, 40.0));
    for kind in [HintKind::TurnBack, HintKind::WayToPark] {
        let subject = Some(Subject::Badge(Look::ArmyTruck));
        let picture = shown(&ground, kind, subject, Cell::ZERO).expect("the badge");
        assert_eq!(names(&picture), [truck[0].as_str(), truck[1].as_str()]);
        assert_eq!(picture.size, Vec2::new(60.0, 40.0));
        assert_eq!(picture.layers[0].1, at(0.0, 0.0, 60.0, 40.0));
        assert_eq!(picture.layers[1].1, at(0.0, 0.0, 60.0, 40.0));
        assert_eq!(picture.layers[0].2, Color::WHITE);
    }
    let look = picture_sizes::LOOKS
        .into_iter()
        .find(|look| badge(*look, Force::Police) != badge(*look, Force::Army))
        .expect("a look that the army draws otherwise");
    for force in [Force::Police, Force::Army] {
        let mut ground = sheets(&[]);
        for name in badge(look, force) {
            ground.picture(name, Vec2::new(20.0, 20.0));
        }
        let mut around = ground.around();
        around.force = force;
        let picture = picture_of(
            &around,
            HintKind::TurnBack,
            Some(Subject::Badge(look)),
            Cell::ZERO,
        )
        .expect("drawn in the day's force");
        assert_eq!(names(&picture), badge(look, force));
    }
}

#[test]
fn a_subject_with_a_part_missing_from_the_sheets_shows_nothing() {
    let truck = badge(Look::ArmyTruck, Force::Police);
    let mut ground = sheets(&[]);
    ground.picture(&truck[0], Vec2::new(60.0, 40.0));
    let subject = Some(Subject::Badge(Look::ArmyTruck));
    assert_eq!(
        shown(&ground, HintKind::TurnBack, subject, Cell::ZERO),
        None
    );
}

#[test]
fn a_thought_of_a_dog_walker_shows_the_dog_and_of_the_schoolchildren_three_side_by_side() {
    let ground = sheets(&[(picture_names::WALKED_DOG, (24.0, 20.0))]);
    let dog = Some(Subject::Thought(Look::DogWalker));
    let picture = shown(&ground, HintKind::WalkWide, dog, Cell::ZERO).expect("the dog");
    assert_eq!(names(&picture), [picture_names::WALKED_DOG]);

    let one = event_pictures::SCHOOLCHILD_A;
    let other = event_pictures::SCHOOLCHILD_B_BY_VIEW
        .iter()
        .find(|(view, _)| *view == "side")
        .expect("seen from the side")
        .1;
    let mut ground = sheets(&[]);
    for name in [one, other] {
        ground.picture(name, Vec2::new(10.0, 30.0));
    }
    let children = Some(Subject::Thought(Look::Schoolchildren));
    let picture = shown(&ground, HintKind::WalkWide, children, Cell::ZERO).expect("the children");
    assert_eq!(names(&picture), [one, other, one]);
    let places: Vec<Rect> = picture.layers.iter().map(|layer| layer.1).collect();
    assert_eq!(
        places,
        [
            at(0.0, 0.0, 10.0, 30.0),
            at(10.0, 0.0, 10.0, 30.0),
            at(20.0, 0.0, 10.0, 30.0)
        ]
    );
    assert_eq!(picture.size, Vec2::new(30.0, 30.0));
}

#[test]
fn crossing_the_street_is_the_stripes_laid_the_way_its_street_runs() {
    let ground = sheets(&[
        (CROSSWALK_UPRIGHT, (40.0, 41.0)),
        (CROSSWALK_STACKED, (40.0, 41.0)),
    ]);
    for (across, glyph) in [
        (Cell::ZERO, CROSSWALK_UPRIGHT),
        (Cell::LEFT, CROSSWALK_UPRIGHT),
        (Cell::RIGHT, CROSSWALK_UPRIGHT),
        (Cell::UP, CROSSWALK_STACKED),
        (Cell::DOWN, CROSSWALK_STACKED),
    ] {
        let picture = shown(&ground, HintKind::CrossStreet, None, across).expect("stripes");
        assert_eq!(
            picture.layers,
            [(glyph, at(0.0, 0.0, 40.0, 41.0), Color::WHITE)],
            "{across:?}"
        );
        assert_eq!(picture.size, Vec2::new(40.0, 41.0));
    }
}

#[test]
fn using_the_crosswalk_stands_the_pram_on_its_band_from_the_side_or_the_front() {
    let side = pram(0);
    let front = pram(4);
    let mut ground = sheets(&[
        (CROSSWALK_BAND_UPRIGHT, (40.0, 41.0)),
        (CROSSWALK_BAND_STACKED, (40.0, 41.0)),
    ]);
    ground.picture(&side, Vec2::new(30.0, 34.0));
    ground.picture(&front, Vec2::new(20.0, 36.0));
    for (across, band, body, place) in [
        (
            Cell::LEFT,
            CROSSWALK_BAND_UPRIGHT,
            &side,
            at(5.0, 5.0, 30.0, 34.0),
        ),
        (
            Cell::ZERO,
            CROSSWALK_BAND_UPRIGHT,
            &side,
            at(5.0, 5.0, 30.0, 34.0),
        ),
        (
            Cell::UP,
            CROSSWALK_BAND_STACKED,
            &front,
            at(10.0, 4.0, 20.0, 36.0),
        ),
        (
            Cell::DOWN,
            CROSSWALK_BAND_STACKED,
            &front,
            at(10.0, 4.0, 20.0, 36.0),
        ),
    ] {
        let picture = shown(&ground, HintKind::UseZebra, None, across).expect("the pram");
        assert_eq!(names(&picture), [band, body.as_str()], "{across:?}");
        assert_eq!(picture.layers[0].1, at(0.0, 0.0, 40.0, 41.0));
        assert_eq!(picture.layers[1].1, place);
        assert_eq!(picture.size, Vec2::new(40.0, 41.0));
    }
}

#[test]
fn the_walk_home_is_the_pram_with_the_sleeping_mark_over_its_front() {
    let side = pram(0);
    let mut ground = sheets(&[(her_numbers::BABY_ZZZ, (12.0, 14.0))]);
    ground.picture(&side, Vec2::new(34.0, 30.0));
    let picture = shown(&ground, HintKind::HeadHome, None, Cell::ZERO).expect("asleep");
    assert_eq!(names(&picture), [side.as_str(), her_numbers::BABY_ZZZ]);
    assert_eq!(picture.layers[0].1, at(0.0, 4.0, 34.0, 30.0));
    assert_eq!(picture.layers[1].1, at(30.0, 0.0, 12.0, 14.0));
    assert_eq!(picture.size, Vec2::new(42.0, 34.0));
}

#[test]
fn turning_back_with_no_body_is_the_closed_streets_barriers_cut_to_the_road() {
    let barriers = street_filling::barrier(true, false).picture();
    let mut ground = sheets(&[]);
    ground.picture(&barriers, Vec2::new(290.0, 80.0));
    let picture = shown(&ground, HintKind::TurnBack, None, Cell::ZERO).expect("barriers");
    assert_eq!(names(&picture), [barriers.as_str()]);
    let whole = picture.layers[0].1;
    assert_eq!(whole.size, Vec2::new(290.0, 80.0));
    assert!(
        whole.position.x() < -80.0,
        "what lies beside the road is cut away"
    );
    assert_eq!(picture.size, Vec2::new(126.0, 78.0));
}

#[test]
fn a_shut_parks_fence_is_three_panels_with_the_sign_before_the_middle() {
    let ground = sheets(&[
        (picture_names::FENCE_ACROSS, (20.0, 30.0)),
        (picture_names::MOUNTED_SIGN, (10.0, 12.0)),
    ]);
    let fence = Some(Subject::ParksFence);
    let picture = shown(&ground, HintKind::TurnBack, fence, Cell::ZERO).expect("the fence");
    let places: Vec<(&str, Rect)> = picture.layers.iter().map(|l| (l.0, l.1)).collect();
    let panel = picture_names::FENCE_ACROSS;
    assert_eq!(
        places,
        [
            (panel, at(0.0, 0.0, 20.0, 30.0)),
            (panel, at(20.0, 0.0, 20.0, 30.0)),
            (panel, at(40.0, 0.0, 20.0, 30.0)),
            (picture_names::MOUNTED_SIGN, at(25.0, 18.0, 10.0, 12.0)),
        ]
    );
    assert_eq!(picture.size, Vec2::new(60.0, 30.0));
}

#[test]
fn the_chalk_mark_is_its_drawing_alone_laid_twice_in_the_outlines_ink() {
    let ground = sheets(&[(picture_names::MARK, (32.0, 32.0))]);
    let picture = shown(&ground, HintKind::ChalkMark, None, Cell::ZERO).expect("the mark");
    let layer = (
        picture_names::MARK,
        at(-3.0, -3.0, 32.0, 32.0),
        palette::OUTLINE,
    );
    assert_eq!(picture.layers, [layer, layer]);
    assert_eq!(picture.size, Vec2::new(26.0, 21.0));
    assert_ne!(palette::OUTLINE, Color::WHITE);
}
