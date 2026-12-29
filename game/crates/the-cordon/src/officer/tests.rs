//! One officer's walk and what is seen of him. Carried from `test_cordon_officer.gd` and `test_carried_poles.gd`'s
//! ways; their pictures are the look's.

use super::*;
use crate::rig::{Closing, PARK};
use base::Rect;
use ports::SeenGround;

struct Ground {
    park: Closing,
    view: SeenGround,
}

impl Ground {
    fn new() -> Self {
        Self {
            park: Closing::new(),
            view: SeenGround {
                picture: Rect::default(),
                margin: 0.0,
                covered: None,
            },
        }
    }
    fn read(&self) -> Read<'_> {
        Read {
            world: &self.park.city,
            city: facts::CityNow {
                map: &self.park.city.map,
                today: &self.park.city.today,
            },
            ways: &self.park.ways,
            starts: &self.park.starts,
            view: &self.view,
            drawing: Rect::default(),
            block: PARK,
        }
    }
}

/// A point on the sidewalk north of the park, `x` px along it.
fn sidewalk(ground: &Ground, x: f64) -> Vec2 {
    let area = ground.park.area();
    Vec2::new(area.position.x() + x, area.position.y() - 16.0)
}

fn officer_at(at: Vec2, to: Vec2) -> Officer {
    let mut officer = Officer::new(Job::Tape, at, true);
    officer.set_path(vec![to]);
    officer
}

#[test]
fn he_walks_his_path_and_what_is_left_of_the_step_is_given_back_at_its_end() {
    let ground = Ground::new();
    let mut notes = Vec::new();
    let from = sidewalk(&ground, 16.0);
    let to = sidewalk(&ground, 26.0);
    let mut officer = officer_at(from, to);
    assert_eq!(officer.walk_path(6.0, &ground.read(), &mut notes), None);
    assert_eq!(officer.at, from + Vec2::new(6.0, 0.0));
    assert_eq!(officer.left_to_walk(), 4.0);
    assert_eq!(
        officer.walk_path(6.0, &ground.read(), &mut notes),
        Some(2.0)
    );
    assert_eq!(officer.at, to);
    assert!(notes.is_empty());
}

#[test]
fn he_stops_at_what_stands_in_his_way_and_walks_through_it_only_after_thirty_steps_saying_so() {
    let mut ground = Ground::new();
    let area = ground.park.city.map.calm_area_rect(PARK);
    ground
        .park
        .shut(Cell::new(area.position.x + 2, area.position.y - 1));
    let mut notes = Vec::new();
    let (from, to) = (sidewalk(&ground, 16.0), sidewalk(&ground, 150.0));
    let mut officer = officer_at(from, to);
    // His way up to it is cut by nothing, so the thirty count from the first step that is.
    while officer.stuck == 0 {
        officer.walk_path(5.0, &ground.read(), &mut notes);
    }
    for _ in 0..28 {
        officer.walk_path(5.0, &ground.read(), &mut notes);
        assert!(
            officer.at.x() < sidewalk(&ground, 64.0).x(),
            "{:?}",
            officer.at
        );
    }
    assert!(notes.is_empty());
    for _ in 0..30 {
        officer.walk_path(5.0, &ground.read(), &mut notes);
    }
    assert!(officer.at.x() > sidewalk(&ground, 96.0).x());
    assert_eq!(notes.len(), 1);
    assert!(notes[0].contains("finds no way on"), "{notes:?}");
    // A new walk says nothing about the old one.
    officer.set_path(vec![to]);
    assert!(!officer.straight && officer.stuck == 0);
}

#[test]
fn he_walks_while_he_covers_ground_stands_while_he_does_not_and_moves_a_little_as_he_stands() {
    let mut figure = Figure::new(Vec2::ZERO, false);
    figure.walk(Vec2::new(5.0, 0.0), Vec2::RIGHT, STEP);
    assert!(figure.moving);
    assert_eq!(figure.step.at_the_tick(), 5.0);
    assert_eq!(figure.sector, eight_direction::nearest(Vec2::RIGHT));
    figure.walk(Vec2::new(5.0, 0.0), Vec2::DOWN, STEP);
    assert!(!figure.moving, "he covered no ground");
    assert_eq!(figure.sector, eight_direction::nearest(Vec2::RIGHT));
    assert_eq!(
        (figure.stood_at, figure.stands_at),
        (Vec2::new(5.0, 0.0), Vec2::new(5.0, 0.0))
    );
    let mut stands = Vec::new();
    for _ in 0..600 {
        figure.walk(figure.stands_at, Vec2::DOWN, STEP);
        stands.push(figure.motion.now());
    }
    assert!(stands.windows(2).any(|w| w[0] != w[1]), "he is no statue");
    assert_eq!(figure.hand(true), None, "one with free hands");
}

const STEP: f64 = 1.0 / 60.0;

#[test]
fn one_who_carries_the_poles_turns_by_the_four_sides_and_his_hand_is_on_the_line_s_side() {
    let mut figure = Figure::new(Vec2::ZERO, true);
    let mut at = Vec2::ZERO;
    let slanting = Vec2::new(0.9, 0.5).normalized();
    for heading in [Vec2::RIGHT, slanting, Vec2::DOWN, Vec2::LEFT, Vec2::UP] {
        at += heading * 5.0;
        figure.walk(at, heading, STEP);
        assert_eq!(figure.sector % 2, 0, "{heading:?}");
    }
    let hand = figure.hand(true).expect("he has a bundle");
    assert!(hand.carries.is_right && hand.walked == Some(figure.step.at_the_tick()));
    assert_eq!(hand.place, at);
    assert!(!figure.hand(false).expect("one").carries.is_right);
    figure.walk(at, Vec2::UP, STEP);
    assert_eq!(figure.hand(true).expect("one").walked, None);
}
