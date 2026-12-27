//! Her line past a box, and a way across the street at it.

use super::{RouteLine, WayAcross};
use crate::drawn::a_street;
use crate::line_ground::LineGround;
use crate::reads::Reads;
use crate::rules::{Asked, Rule};
use base::{BlockerRole, Cell};
use facts::{EventPlan, WorldMap};
use ports::MakesTheRules;
use std::rc::Rc;

/// A busker across the road from her route's box takes the last place to cross to, and leaves her line whole.
#[test]
fn a_way_across_is_kept_by_itself_where_her_line_survives() {
    let street = a_street();
    let city = street.city();
    let corner = street.map.lattice().box_rect(Cell::new(3, 3)).position;
    let at = city.tile_to_world(corner + Cell::new(3, 3));
    let mut plan = EventPlan::new(&street.row("busker"), at, &[]);
    plan.give_role(BlockerRole::Friction);
    let mut reads = Reads::default();
    let candidate = reads.read_anew(&plan);
    let mut lines = LineGround::new(Some(Rc::new(street.corridor.clone())));
    let mut asked = Asked {
        city,
        tile: city.world_to_tile(at),
        candidate: &candidate,
        among: reads.among(),
        lines: &mut lines,
    };
    assert!(RouteLine.allows(&mut asked));
    assert!(!WayAcross.allows(&mut asked));
    let mut judge = street.rules().room(city, &street.routes());
    assert!(!judge.keeps_her_lines(city, &plan, &[]), "both are asked");
}
