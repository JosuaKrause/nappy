//! No row on ground a seal or a wall's body takes.

use super::SharedGround;
use crate::drawn::{Street, a_street, allows, far_off};
use base::Vec2;
use facts::{EventPlan, WorldMap};
use rows::event_rules::EVENT_SPACING_ANY;

/// `id` with its body's middle at `at`.
fn standing(street: &Street, id: &str, at: Vec2) -> EventPlan {
    let row = street.row(id);
    let off = EventPlan::new(&row, at, &[]).body_at() - at;
    EventPlan::new(&row, at - off, &[])
}

fn seal(street: &Street, id: &str, at: Vec2) -> EventPlan {
    let mut plan = standing(street, id, at);
    plan.stand_as_a_seal();
    plan
}

#[test]
fn no_row_is_put_down_within_the_spacing_of_a_seal_or_in_the_end_of_a_parked_one() {
    let street = a_street();
    let at = street.city().tile_to_world(street.tile(far_off(), 5, 1));
    let van = seal(&street, "moving_van", at);
    let at = van.body_at();
    let said = |plan: &EventPlan, standing: &[&EventPlan]| {
        allows(&mut SharedGround::default(), street.city(), plan, standing)
    };
    let cafe = |off: f64| standing(&street, "cafe_tables", at + Vec2::new(off, 0.0));
    assert!(!said(&cafe(0.0), &[&van]));
    assert!(!said(&cafe(EVENT_SPACING_ANY - 1.0), &[&van]));
    let past_the_spacing = cafe(EVENT_SPACING_ANY + 10.0);
    assert!(van.keeps_her_off(past_the_spacing.body_at()), "a long van");
    assert!(!said(&past_the_spacing, &[&van]));
    assert!(said(&cafe(400.0), &[&van]));
    assert!(said(&cafe(0.0), &[]), "and with nothing standing");
    let placed = EventPlan::new(van.row(), van.placed_at(), &[]);
    assert!(
        said(&cafe(0.0), &[&placed]),
        "what the day placed is the room's to ask"
    );
}

#[test]
fn a_walker_is_refused_only_where_he_sets_out_inside_a_seal() {
    let street = a_street();
    let at = street.city().tile_to_world(street.tile(far_off(), 5, 1));
    let van = seal(&street, "delivery_van", at);
    let body = van.body_at();
    let stops_her = van
        .shut_ground()
        .bounds(base::tuning::PLAYER_BODY_RADIUS)
        .end()
        .x()
        - body.x();
    let yeller = street.row("homeless_yeller");
    let walks = |from: f64, to: f64| {
        let (from, to) = (body + Vec2::new(from, 0.0), body + Vec2::new(to, 0.0));
        let plan = EventPlan::new(&yeller, from, &[from, to]);
        allows(&mut SharedGround::default(), street.city(), &plan, &[&van])
    };
    assert!(!walks(stops_her - 1.0, 256.0));
    assert!(walks(stops_her + 1.0, 256.0), "beside it he is a passer-by");
    assert!(
        walks(256.0, stops_her - 1.0),
        "and so is one whose walk ends at it"
    );
}

#[test]
fn another_list_of_what_stands_is_read_afresh() {
    let street = a_street();
    let tile = |along: i32| {
        street
            .city()
            .tile_to_world(street.tile(far_off(), along, 1))
    };
    let first = seal(&street, "delivery_van", tile(2));
    let second = seal(&street, "delivery_van", tile(11));
    let mut rule = SharedGround::default();
    let mut reads = crate::reads::Reads::default();
    let mut said = |at: Vec2, standing: &EventPlan| {
        let cafe = self::standing(&street, "cafe_tables", at);
        reads.ask_among(None, &[standing]);
        let candidate = reads.read_anew(&cafe);
        let mut lines = crate::line_ground::LineGround::new(None);
        let mut asked = crate::rules::Asked {
            city: street.city(),
            tile: street.city().world_to_tile(at),
            candidate: &candidate,
            among: reads.among(),
            lines: &mut lines,
        };
        crate::rules::Rule::allows(&mut rule, &mut asked)
    };
    assert!(!said(first.body_at(), &first));
    assert!(said(first.body_at(), &second));
    assert!(!said(second.body_at(), &second));
}
