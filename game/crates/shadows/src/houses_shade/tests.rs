//! What one roof throws on another and on the ground, with roofs that have nothing on them.

use super::HousesShade;
use base::{Cell, CellRect, CitySizes, Rect, StreetLattice};
use paint::{FakeShades, Roof, Shades};

fn lattice() -> StreetLattice {
    StreetLattice::new(&CitySizes::of_the_game(), None)
}

/// Two lots wall to wall on one block, whose tiles are as wide as a roof's columns.
fn lots() -> [CellRect; 2] {
    let corner = lattice().block_rect(Cell::new(1, 1)).position;
    [0, 4].map(|east| CellRect::new(corner.x + east, corner.y, 4, 8))
}

/// Two houses wall to wall, with walls of so many rows; both pieces of one house where that is said.
fn side_by_side(west: i32, east: i32, piece_of: Option<u32>) -> HousesShade {
    let roof = |lot, wall_rows| Roof {
        lot,
        wall_rows,
        goes_on: vec![0; 4],
        reaches_out: vec![0.0; 4],
        hall: (0, 4),
        piece_of,
        things: Vec::new(),
    };
    let [first, second] = lots();
    let roofs = [roof(first, west), roof(second, east)];
    let nothing = FakeShades::default();
    HousesShade::of(&lots(), &roofs, &nothing, lattice().grid(), |_| true)
}

#[test]
fn a_higher_roof_shades_the_lower_one_to_its_west() {
    let shade = side_by_side(2, 5, None);
    assert!(!shade.on_roof(lots()[0]).is_empty());
    assert!(
        shade.on_roof(lots()[1]).is_empty(),
        "nothing is higher than it"
    );
    let other_way = side_by_side(5, 2, None);
    assert!(other_way.on_roof(lots()[0]).is_empty());
}

#[test]
fn roofs_of_one_height_or_of_one_house_shade_each_other_not_at_all() {
    for shade in [side_by_side(3, 3, None), side_by_side(2, 5, Some(1))] {
        assert!(shade.on_roof(lots()[0]).is_empty());
        assert!(shade.on_roof(lots()[1]).is_empty());
    }
}

/// `work_ahead` counts only what was not worked out before.
#[test]
fn a_piece_of_shade_is_worked_out_once() {
    let shade = side_by_side(2, 5, None);
    let all = Rect::new(-1e4, -1e4, 2e4, 2e4);
    let pieces = shade.work_ahead(all, usize::MAX);
    assert!(pieces > 2, "both roofs and the ground round them: {pieces}");
    assert_eq!(shade.work_ahead(all, usize::MAX), 0);
}

#[test]
fn ground_that_is_not_there_is_not_shaded() {
    let nothing = FakeShades::default();
    let nowhere = HousesShade::of(&lots(), &[], &nothing, lattice().grid(), |_| false);
    let all = Rect::new(-1e4, -1e4, 2e4, 2e4);
    assert!(nowhere.on_the_ground(all).is_empty());
    let there = HousesShade::of(&lots(), &[], &nothing, lattice().grid(), |_| true);
    assert!(!there.on_the_ground(all).is_empty());
}
