//! Rules of what a bag holds.

use super::*;
use crate::tests::{row_taking, rows};
use ports::{FakeMakers, FakeStreet, GroundWeights};

fn fills(rows: &[Rc<EventDef>], ground: FakeStreet, wall_share: f64) -> Fills {
    Fills::new(
        rows,
        1,
        wall_share,
        Rc::new(ground),
        Rc::new(FakeMakers::default()),
    )
}

#[test]
fn a_fill_is_the_cells_events_in_a_hundred_and_empty_for_the_rest() {
    let row = row_taking(StreetShare::ALocation);
    let filled = fills(&[Rc::clone(&row)], FakeStreet::default(), 1.0)
        .work_out(PlacementView::RouteAdjacent, Kind::Street);
    let per_hundred = events_per_hundred(&PlacementView::RouteAdjacent, Kind::Street, 1);
    let held = (per_hundred * 1000.0) as u32;
    assert_eq!(filled, vec![(Some(row.id()), held), (None, 100_000 - held)]);
    let none =
        fills(&[], FakeStreet::default(), 1.0).work_out(PlacementView::OnTheRoute, Kind::Open);
    assert_eq!(none, vec![(None, 1)]);
}

#[test]
fn a_wall_share_takes_walls_away_and_gives_their_place_to_empty() {
    let rows = rows();
    let wall = rows
        .all()
        .iter()
        .find(|row| role_for(row, 1) == BlockerRole::Wall && !row.ends_the_day())
        .map(Rc::clone)
        .expect("a wall of day 1");
    let ground = FakeStreet {
        walls: vec![wall.id()],
        weights: GroundWeights {
            rim: 3,
            ..GroundWeights::default()
        },
        ..FakeStreet::default()
    };
    let view = PlacementView::RouteAdjacent;
    let kind = if wall.weight_on(Kind::Street) > 0.0 {
        Kind::Street
    } else {
        Kind::Junction
    };
    let whole = fills(&[Rc::clone(&wall)], ground.clone(), 1.0).work_out(view, kind);
    let halved = fills(&[wall], ground, 0.5).work_out(view, kind);
    assert_eq!(halved[0].1, whole[0].1.div_ceil(2));
}
