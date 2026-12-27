//! What of the live events her slide is handed.

use super::{EAST, Street, dressed};
use base::{Rect, Vec2};
use ports::{Solid, SolidOf, SolidShape, SolidThings};

fn solid_round(street: &Street, at: Vec2) -> Vec<Solid> {
    let mut out = Vec::new();
    let within = Rect::at(at - Vec2::new(40.0, 40.0), Vec2::new(80.0, 80.0));
    street.manager.living().solid_within(within, &mut out);
    out
}

/// A body that stands is every piece of it, and only where its box reaches what was asked for.
#[test]
fn a_standing_body_is_handed_to_her_slide_piece_by_piece() {
    let mut street = Street::new(dressed::a_body_that_stands);
    let at = Vec2::new(1000.0, 48.0);
    let id = street.spawn("market_stall", at);
    let found = solid_round(&street, at);
    let living = street.manager.living();
    let stance = ports::LiveEvents::stance(living, id).expect("it was given one");
    let pieces = stance.pieces();
    let expected: Vec<Solid> = pieces
        .iter()
        .map(|piece| Solid {
            at: piece.center(),
            axis: piece.axis(),
            shape: SolidShape::Ground(*piece.ground_shape()),
            of: SolidOf::Event(id),
        })
        .collect();
    assert!(!expected.is_empty());
    assert_eq!(found, expected);
    assert!(solid_round(&street, Vec2::new(100.0, 48.0)).is_empty());
}

/// A car that drives has one body, turned as it goes, looked for by its middle: its box is empty.
#[test]
fn a_car_that_drives_is_handed_to_her_slide_by_its_middle() {
    let mut street = Street::new(dressed::a_car_that_drives);
    let at = Vec2::new(1000.0, 48.0);
    let id = street.spawn("dog_walker", at);
    // The box asked for is 80 px wide: the car's middle is 150 px east of it, then 240 px.
    let found = solid_round(&street, at - Vec2::new(190.0, 0.0));
    assert_eq!(
        found,
        [Solid {
            at,
            axis: EAST,
            shape: SolidShape::Ground(dressed::the_cars_ground()),
            of: SolidOf::Event(id),
        }]
    );
    assert!(solid_round(&street, at - Vec2::new(280.0, 0.0)).is_empty());
}

/// Hidden, up, on its way out or not down yet: no box, and nothing stops her.
#[test]
fn what_has_no_solid_box_stops_nobody() {
    let mut street = Street::new(dressed::a_body_that_is_up);
    let at = Vec2::new(1000.0, 48.0);
    street.spawn("market_stall", at);
    assert!(solid_round(&street, at).is_empty());
}
