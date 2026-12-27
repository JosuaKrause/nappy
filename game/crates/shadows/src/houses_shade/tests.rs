//! What one roof throws on another and on the ground, with roofs that have nothing on them.

use super::HousesShade;
use base::{Cell, CellRect, CitySizes, Rect, StreetLattice, TileGrid, Vec2, polygons};
use paint::{DrawList, FakeShades, PictureNow, Roof, RoofThing, Shade, Shades, Shape, shade};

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

// The roofs below stand on tiles of 32 px, and every thing on them throws one slanted shadow: 20 px wide, 60 px to the west
// and 60 to the south of its foot.
const TILE: f64 = 32.0;
const WHOLE: f64 = 20.0 * 60.0;

fn thrown() -> FakeShades {
    let outline = [(-10.0, 0.0), (10.0, 0.0), (-50.0, 60.0), (-70.0, 60.0)];
    FakeShades(Shade(vec![outline.map(|(x, y)| Vec2::new(x, y)).to_vec()]))
}

/// A roof on this lot with a wall of so many rows and a thing at each of these feet.
fn roof((x, y, wide, deep): (i32, i32, i32, i32), wall: i32, feet: &[(f64, f64)]) -> Roof {
    let things = feet.iter().map(|(x, y)| RoofThing {
        picture: "a_thing",
        scale: 1.0,
        links: None,
        foot: Vec2::new(*x, *y),
    });
    Roof {
        lot: CellRect::new(x, y, wide, deep),
        wall_rows: wall,
        goes_on: vec![0; wide as usize],
        reaches_out: vec![0.0; wide as usize],
        hall: (0, wide),
        piece_of: None,
        things: things.collect(),
    }
}

fn over(roofs: &[Roof]) -> HousesShade {
    let lots: Vec<CellRect> = roofs.iter().map(|roof| roof.lot).collect();
    HousesShade::of(&lots, roofs, &thrown(), &TileGrid::even(), |_| true)
}

/// What falls from all the roofs onto the street.
fn street(roofs: &[Roof]) -> Shade {
    let shades = over(roofs);
    let mut all = Shade::default();
    for line in 0..roofs.len() {
        all.lay_all(&shades.fall(line).street);
    }
    all
}

fn on(roofs: &[Roof], line: usize) -> Shade {
    over(roofs).on_roof(roofs[line].lot).clone()
}

fn area(shade: &Shade) -> f64 {
    shade.0.iter().map(|outline| shade::size_of(outline)).sum()
}

fn times(shade: &Shade, x: f64, y: f64) -> usize {
    let at = Vec2::new(x, y);
    let these = shade.0.iter();
    these
        .filter(|outline| polygons::is_inside(at, outline))
        .count()
}

fn close(one: f64, other: f64) -> bool {
    (one - other).abs() < 1.0
}

#[test]
fn a_shadow_in_the_middle_of_a_roof_lies_whole_on_it() {
    let roofs = [roof((10, 10, 8, 10), 2, &[(450.0, 400.0)])];
    assert!(close(area(&on(&roofs, 0)), WHOLE));
    assert_eq!(times(&on(&roofs, 0), 420.3, 430.1), 1);
    assert!(street(&roofs).is_empty());
}

/// What passes an edge is cut there, nothing of it lost, and lies lower by the rows of the wall; past the south edge it
/// passes the wall and starts at its foot.
#[test]
fn the_part_past_an_edge_falls_by_the_walls_height() {
    for wall in [1, 3] {
        let lower = f64::from(wall) * TILE;
        let west = [roof((10, 10, 8, 10), wall, &[(350.0, 400.0)])];
        let (there, fell) = (on(&west, 0), street(&west));
        assert!(close(area(&there) + area(&fell), WHOLE));
        assert!(close(there.bounds().position.x(), 320.0));
        assert!(close(fell.bounds().end().x(), 320.0));
        assert_eq!(times(&fell, 300.3, 450.2 + lower), 1);
        assert_eq!(times(&fell, 300.3, 450.2), 0);
        let edge = 20.0 * TILE - lower;
        let south = [roof((10, 10, 8, 10), wall, &[(450.0, edge - 20.0)])];
        let fell = street(&south);
        assert!(close(on(&south, 0).bounds().end().y(), edge));
        assert!(close(fell.bounds().position.y(), 20.0 * TILE));
        assert!(close(fell.bounds().end().y(), 20.0 * TILE + 40.0));
    }
}

#[test]
fn two_things_darken_a_roof_and_the_street_once() {
    let feet = [
        (450.0, 400.0),
        (440.0, 410.0),
        (340.0, 400.0),
        (335.0, 405.0),
    ];
    let roofs = [roof((10, 10, 8, 10), 2, &feet)];
    assert_eq!(times(&on(&roofs, 0), 415.3, 435.2), 1);
    assert_eq!(times(&street(&roofs), 300.3, 442.2 + 64.0), 1);
}

#[test]
fn a_lower_roof_catches_the_fall_at_its_own_height() {
    let tall = roof((10, 10, 8, 10), 4, &[(350.0, 400.0)]);
    let low = roof((4, 12, 6, 8), 1, &[]);
    let roofs = [tall.clone(), low];
    assert_eq!(times(&on(&roofs, 1), 285.3, 455.2 + 3.0 * TILE), 1);
    assert!(street(&roofs).is_empty());
    let level = [tall, roof((4, 12, 6, 8), 4, &[])];
    assert_eq!(times(&on(&level, 1), 285.3, 455.2), 1);
}

#[test]
fn a_higher_house_stops_the_part_of_a_shadow_that_meets_it() {
    let low = |feet: &[(f64, f64)]| roof((10, 10, 8, 10), 1, feet);
    let one = [(350.0, 400.0)];
    let roofs = [low(&one), roof((4, 10, 6, 10), 3, &[])];
    assert!(!on(&roofs, 0).is_empty() && on(&roofs, 1).is_empty());
    assert!(street(&roofs).is_empty());
    // One beside the north half of the edge stops the part that meets it, and not the part south of it.
    let two = [(350.0, 400.0), (350.0, 480.0)];
    let fell = street(&[low(&two), roof((8, 10, 2, 5), 3, &[])]);
    assert_eq!(times(&fell, 300.3, 530.2 + TILE), 1);
    assert_eq!(times(&fell, 312.3, 437.2 + TILE), 0);
    // One a tile wide, narrower than the shadow is long: what lies past it along the light goes too.
    let near = [(330.0, 400.0)];
    let open = area(&street(&[low(&near)]));
    let fell = area(&street(&[low(&near), roof((9, 10, 1, 10), 3, &[])]));
    assert!(open > 2.0 * TILE * 10.0 && fell < 0.5, "{fell} of {open}");
}

/// The light stands to the north-east, so a higher house east or north of a thing stands behind it.
#[test]
fn a_higher_house_behind_the_thing_stops_nothing() {
    let low = roof((10, 10, 8, 5), 1, &[(500.0, 14.0 * TILE - 20.0)]);
    let open = area(&street(std::slice::from_ref(&low)));
    assert!(close(open, 20.0 * 40.0), "{open}");
    for lot in [
        (18, 10, 6, 10),
        (20, 10, 6, 10),
        (10, 4, 8, 6),
        (18, 4, 6, 6),
    ] {
        let fell = area(&street(&[low.clone(), roof(lot, 4, &[])]));
        assert!(close(fell, open), "{lot:?}: {fell}");
    }
    let west = roof((10, 10, 8, 10), 1, &[(350.0, 340.0)]);
    let north = roof((6, 2, 12, 8), 4, &[]);
    let alone = area(&street(std::slice::from_ref(&west)));
    assert!(alone > 0.0 && close(alone, area(&street(&[west, north]))));
    let catcher = roof((4, 12, 6, 8), 1, &[]);
    let thing = roof((10, 10, 8, 10), 2, &[(350.0, 400.0)]);
    let east = roof((18, 2, 6, 18), 5, &[]);
    let without = area(&on(&[thing.clone(), catcher.clone()], 1));
    assert!(without > 0.0 && close(without, area(&on(&[thing, catcher, east], 1))));
}

/// Where the next roof south covers the front, no wall shows between the two, and the shadow runs on across it.
#[test]
fn a_shadow_runs_on_over_a_covered_front() {
    for (behind, before, piece) in [(2, 2, None), (3, 2, Some(0)), (2, 1, Some(0))] {
        let edge = f64::from(20 - behind) * TILE;
        let mut north = roof((10, 10, 8, 10), behind, &[(450.0, edge - 20.0)]);
        let mut south = roof((10, 20, 8, 10), before, &[]);
        south.goes_on = vec![behind; 8];
        (north.piece_of, south.piece_of) = (piece, piece);
        let roofs = [north, south];
        assert_eq!(
            times(&on(&roofs, 1), 395.3, edge + 35.2),
            1,
            "{behind} {before}"
        );
        assert!(street(&roofs).is_empty());
        assert!(close(on(&roofs, 0).bounds().end().y(), edge));
    }
    let below = roof((10, 10, 8, 10), 2, &[(450.0, 18.0 * TILE - 20.0)]);
    let mut higher = roof((10, 20, 8, 10), 3, &[]);
    higher.goes_on = vec![2; 8];
    let roofs = [below, higher];
    assert!(on(&roofs, 1).is_empty() && street(&roofs).is_empty());
}

/// A lower house before a higher one covers its wall only up to its own height, so the shadow falls by the rows of wall
/// that show between the two roofs.
#[test]
fn a_shadow_falls_by_the_floors_that_show_over_a_lower_roof() {
    for low in [1, 2] {
        let edge = 16.0 * TILE;
        let high = roof((10, 10, 8, 10), 4, &[(450.0, edge - 20.0)]);
        let mut before = roof((10, 20, 8, 10), low, &[]);
        before.goes_on = vec![low; 8];
        let roofs = [high, before];
        let falls = f64::from(4 - low) * TILE;
        let there = on(&roofs, 1);
        assert_eq!(times(&there, 395.3, edge + falls + 35.2), 1, "{low}");
        assert!(close(there.bounds().end().y(), edge + falls + 40.0));
        assert!(street(&roofs).is_empty());
    }
}

#[test]
fn a_higher_house_shades_one_tile_of_a_lower_roof() {
    let low = roof((10, 10, 8, 10), 1, &[]);
    let east = roof((18, 12, 6, 12), 4, &[]);
    let there = on(&[low.clone(), east], 0);
    let column = Rect::new(17.0 * TILE, 13.0 * TILE, TILE, 6.0 * TILE);
    assert_eq!(there.bounds(), column, "from a row below its corner");
    // Against the north edge, over columns 10 to 13, where the low roof is drawn up over its front.
    let north = roof((10, 4, 4, 6), 4, &[]);
    let mut stepped = low.clone();
    stepped.goes_on = vec![1, 1, 1, 1, 0, 0, 0, 0];
    let there = on(&[stepped, north], 0);
    assert!(close(area(&there), 3.5 * TILE * TILE), "{}", area(&there));
    assert_eq!(times(&there, 13.0 * TILE + 5.3, 9.0 * TILE + 5.1), 1);
    assert_eq!(times(&there, 14.0 * TILE - 5.3, 10.0 * TILE - 5.1), 0);
    assert!(on(&[low, roof((18, 12, 6, 12), 1, &[])], 0).is_empty());
}

/// A roof that starts at the foot of a higher front, the front in view above it, is shaded by the whole of that front: the
/// two low roofs beside the home's steps stand so.
#[test]
fn a_roof_at_the_foot_of_a_higher_front_is_shaded() {
    let tall = roof((10, 4, 8, 6), 4, &[]);
    let west = roof((10, 10, 3, 2), 1, &[]);
    let east = roof((15, 10, 3, 2), 1, &[]);
    let roofs = [tall.clone(), west, east];
    let row = Rect::new(10.0 * TILE, 10.0 * TILE, 3.0 * TILE, TILE);
    assert_eq!(on(&roofs, 1).bounds(), row);
    assert!(close(area(&on(&roofs, 1)), 3.0 * TILE * TILE));
    assert!(close(area(&on(&roofs, 2)), 2.5 * TILE * TILE));
    assert_eq!(
        times(&on(&roofs, 2), 18.0 * TILE - 5.3, 11.0 * TILE - 5.1),
        0
    );
    // One beside the front's foot is shaded by the rule of a house to the east.
    let beside = on(&[tall.clone(), roof((6, 6, 4, 6), 1, &[])], 1);
    let column = Rect::new(9.0 * TILE, 6.0 * TILE, TILE, 4.0 * TILE);
    assert_eq!(beside.bounds(), column);
    assert!(on(&[tall, roof((7, 10, 3, 2), 1, &[])], 1).is_empty());
}

#[test]
fn a_higher_roofs_reach_starts_its_shadow_farther_up() {
    let mut low = roof((10, 10, 8, 10), 1, &[]);
    let mut tall = roof((18, 10, 6, 10), 4, &[]);
    let inside = on(&[low.clone(), tall.clone()], 0).bounds();
    low.reaches_out = vec![12.0; 8];
    tall.reaches_out = vec![12.0; 6];
    let reaching = on(&[low, tall], 0).bounds();
    assert_eq!(inside.position, Vec2::new(17.0 * TILE, 11.0 * TILE));
    assert_eq!(reaching.position, inside.position - Vec2::new(0.0, 12.0));
    assert_eq!(reaching.end(), inside.end());
}

/// A house across the sidewalk behind the roof's last two columns, which run up over its front; the columns west of them
/// reach over the sidewalk beside it, where what stands on that house throws its shadow.
#[test]
fn a_shadow_that_crosses_a_reach_lies_on_it() {
    let mut near = roof((10, 10, 8, 10), 1, &[]);
    near.goes_on = vec![0, 0, 0, 0, 0, 0, 1, 1];
    let behind = roof((16, 4, 2, 6), 1, &[(16.0 * TILE + 12.0, 9.0 * TILE - 30.0)]);
    let spot = (14.0 * TILE + 20.3, 10.0 * TILE - 6.0);
    let there = on(&[near.clone(), behind.clone()], 0);
    assert_eq!(times(&there, spot.0, spot.1), 0);
    near.reaches_out = vec![12.0, 12.0, 12.0, 12.0, 12.0, 12.0, 0.0, 0.0];
    let there = on(&[near, behind], 0);
    assert_eq!(times(&there, spot.0, spot.1), 1);
}

#[test]
fn pieces_of_one_roof_have_no_step_between_them() {
    let mut west = roof((4, 10, 6, 10), 1, &[]);
    let mut east = roof((10, 10, 8, 10), 3, &[(350.0, 400.0)]);
    (west.piece_of, east.piece_of) = (Some(5), Some(5));
    let there = on(&[west, east], 0);
    assert!(close(there.bounds().end().x(), 320.0));
    assert!(close(there.bounds().end().y(), 460.0));
    assert_eq!(times(&there, 305.3, 415.2), 0);
}

/// A front yard has a lot and no roof, and no shade is laid on it however high the house behind it stands.
#[test]
fn a_yard_takes_no_roofs_shade() {
    let house = roof((10, 4, 8, 6), 4, &[(350.0, 250.0)]);
    let yard = CellRect::new(10, 10, 2, 1);
    let lots = [house.lot, yard];
    let shades = HousesShade::of(&lots, &[house], &thrown(), &TileGrid::even(), |_| true);
    assert!(shades.on_roof(yard).is_empty());
}

/// On the ground no spot is darker than one house makes it: what falls from a roof adds only what no tile has darkened,
/// and lies only where there is ground, in whichever square of the ground it lies.
#[test]
fn what_falls_from_a_roof_darkens_no_ground_twice() {
    // The house's east edge is the line between two squares of ground, and its things throw over its south edge.
    for (x, y) in [(10, 10), (10, 24), (26, 10)] {
        let foot = |east: f64| {
            (
                f64::from(x) * TILE + east,
                f64::from(y + 6) * TILE - TILE - 20.0,
            )
        };
        let feet = [foot(60.0), foot(20.0), foot(200.0)];
        let house = [roof((x, y, 6, 6), 1, &feet)];
        let ground = over(&house).on_the_ground(Rect::new(-1e4, -1e4, 2e4, 2e4));
        let tiles =
            over(&[roof((x, y, 6, 6), 1, &[])]).on_the_ground(Rect::new(-1e4, -1e4, 2e4, 2e4));
        assert!(area(&ground) > area(&tiles) + 100.0);
        let fell = street(&house);
        assert!(area(&ground) < area(&tiles) + area(&fell) - 100.0);
        let bounds = ground.bounds();
        for step_x in 0..100 {
            for step_y in 0..100 {
                let at_x = bounds.position.x() + f64::from(step_x) * bounds.size.x() / 100.0 + 0.3;
                let at_y = bounds.position.y() + f64::from(step_y) * bounds.size.y() / 100.0 + 0.1;
                let dark = times(&ground, at_x, at_y);
                assert!(dark <= 1, "{at_x} {at_y}");
                let wanted = times(&tiles, at_x, at_y) + times(&fell, at_x, at_y) > 0;
                assert_eq!(dark == 1, wanted, "{at_x} {at_y}");
            }
        }
        // Where the ground ends nothing falls past it.
        let lots = [house[0].lot];
        let end = y + 7;
        let cut = HousesShade::of(&lots, &house, &thrown(), &TileGrid::even(), |tile| {
            tile.y < end
        });
        let kept = cut.on_the_ground(Rect::new(-1e4, -1e4, 2e4, 2e4));
        assert!(!kept.is_empty() && kept.bounds().end().y() <= f64::from(end) * TILE + 0.1);
    }
}

#[test]
fn the_shade_of_the_ground_is_drawn_on_the_ground_where_it_is_seen() {
    let shades = over(&[roof((10, 10, 4, 4), 1, &[])]);
    let drawn = |view| {
        let mut list = DrawList::default();
        list.begin(PictureNow {
            view,
            ..PictureNow::default()
        });
        shades.draw_on_the_ground(&mut list);
        list.drawn().to_vec()
    };
    let seen = drawn(Rect::new(0.0, 0.0, 800.0, 800.0));
    assert_eq!(
        seen.len(),
        4 + 3 + 1,
        "the west band, the south row, the corner"
    );
    assert!(seen.iter().all(|one| one.layer == paint::Layer::Ground));
    assert!(matches!(seen[0].what, Shape::Outline(_)));
    assert_eq!(seen[0].tint.a, shade::HOUSES_SHADE as f32);
    assert!(drawn(Rect::new(3000.0, 3000.0, 100.0, 100.0)).is_empty());
}

/// A roof of the power station is over its hall alone: its yard catches nothing and reaches nowhere.
#[test]
fn a_roof_over_part_of_its_lot_catches_there_alone() {
    let tall = roof((18, 10, 6, 10), 4, &[]);
    let mut low = roof((10, 10, 8, 10), 1, &[]);
    low.hall = (2, 6);
    low.reaches_out = vec![12.0; 8];
    let shade = over(&[low, tall]);
    let lit = shade.on_roof(CellRect::new(10, 10, 8, 10));
    assert!(
        lit.is_empty(),
        "the yard lies beside the higher house: {lit:?}"
    );
    let thing = roof(
        (18, 10, 6, 10),
        4,
        &[(18.0 * TILE + 8.0, 10.0 * TILE - 4.0)],
    );
    let mut yard = roof((10, 9, 8, 10), 1, &[]);
    yard.hall = (0, 4);
    yard.reaches_out = vec![12.0; 8];
    let there = on(&[yard, thing], 0);
    assert!(
        there.bounds().end().x() <= 14.0 * TILE + 0.1,
        "{:?}",
        there.bounds()
    );
}

/// Where a roof runs up the wall behind it, its columns of one depth are one stretch and another depth another, and it
/// has no edge to reach past but its lot's first row.
#[test]
fn a_roof_that_runs_up_a_wall_catches_on_all_of_it_and_no_more() {
    let mut low = roof((10, 10, 8, 10), 1, &[]);
    low.goes_on = vec![0, 0, 2, 2, 0, 0, 0, 0];
    low.reaches_out = vec![12.0; 8];
    let tall = roof((18, 6, 6, 14), 4, &[]);
    let beside = roof((4, 10, 6, 10), 4, &[]);
    let there = on(&[low.clone(), tall, beside], 0);
    assert_eq!(there.bounds().end().x(), 18.0 * TILE);
    assert!(there.bounds().position.y() >= 10.0 * TILE - 12.0);
    // The rows it runs up catch what a thing north of them throws.
    let thing = roof((12, 2, 2, 6), 2, &[(12.0 * TILE + 40.0, 8.0 * TILE - 20.0)]);
    let caught = on(&[low.clone(), thing.clone()], 0);
    assert_eq!(times(&caught, 12.0 * TILE + 5.0, 8.0 * TILE + 45.0), 1);
    low.goes_on = vec![0; 8];
    let flat = on(&[low, thing], 0);
    assert_eq!(times(&flat, 12.0 * TILE + 5.0, 8.0 * TILE + 45.0), 0);
}

#[test]
fn only_a_roof_right_at_the_foot_of_a_front_is_shaded_by_it() {
    let tall = roof((10, 4, 8, 6), 4, &[]);
    let farther = roof((10, 12, 3, 2), 1, &[]);
    assert!(on(&[tall.clone(), farther], 1).is_empty());
    let past_the_end = roof((18, 10, 3, 2), 1, &[]);
    assert!(on(&[tall, past_the_end], 1).is_empty());
}

#[test]
fn a_roof_some_way_off_still_catches_and_stops() {
    let tall = roof((10, 10, 8, 10), 4, &[(330.0, 400.0)]);
    let across = roof((2, 10, 6, 10), 4, &[]);
    let fell = street(&[tall, across]);
    assert!(area(&fell) < WHOLE - 1.0, "{}", area(&fell));
}

/// A thing's shadow runs on over a higher piece of its own roof, and over a covered front of another house.
#[test]
fn what_is_one_roof_or_covers_a_front_stops_no_shadow() {
    let west = roof((4, 10, 6, 10), 3, &[]);
    let east = roof((10, 10, 8, 10), 1, &[(350.0, 400.0)]);
    let (mut high, mut low) = (west, east);
    assert!(area(&on(&[low.clone(), high.clone()], 1)) == 0.0);
    (low.piece_of, high.piece_of) = (Some(1), Some(1));
    assert!(area(&on(&[low, high], 1)) > 100.0);
    let edge = 17.0 * TILE;
    let north = roof((10, 10, 8, 10), 3, &[(450.0, edge - 20.0)]);
    let mut south = roof((10, 20, 8, 10), 2, &[]);
    south.goes_on = vec![3; 8];
    let roofs = [north.clone(), south.clone()];
    assert_eq!(times(&on(&roofs, 1), 395.3, edge + 35.2), 1);
    assert!(street(&roofs).is_empty());
    // A roof that covers only a part of the front leaves the rest of it to be fallen down.
    assert_eq!(times(&on(&roofs, 1), 395.3, edge + 60.2), 0);
    south.goes_on = vec![2; 8];
    let roofs = [north, south];
    assert_eq!(times(&on(&roofs, 1), 395.3, edge + 60.2), 1);
}

/// Two things that fall onto one lower roof both lie on it.
#[test]
fn all_that_falls_on_a_lower_roof_lies_on_it() {
    let tall = roof((10, 10, 8, 10), 4, &[(350.0, 360.0), (350.0, 420.0)]);
    let low = roof((4, 10, 6, 10), 1, &[]);
    let there = on(&[tall, low], 1);
    for foot in [360.0, 420.0] {
        assert_eq!(times(&there, 285.3, foot + 55.2 + 3.0 * TILE), 1, "{foot}");
    }
}

/// A roof drawn up over the front behind it takes no shade from the tiles it covers itself.
#[test]
fn a_roof_is_not_shaded_by_the_wall_it_covers() {
    let mut low = roof((10, 10, 8, 10), 1, &[]);
    low.goes_on = vec![3; 8];
    let north = roof((10, 4, 8, 6), 4, &[]);
    let there = on(&[low, north], 0);
    assert!(there.bounds().position.y() >= 7.0 * TILE);
    assert_eq!(times(&there, 12.0 * TILE + 3.0, 8.0 * TILE + 3.0), 0);
}

/// `work_ahead` does no more than it is told, and only what lies near: a square or a roof that the area only touches the
/// edge of is left alone.
#[test]
fn work_ahead_does_what_it_is_told_and_what_is_near() {
    let roofs = [roof((10, 10, 4, 4), 1, &[]), roof((200, 10, 4, 4), 1, &[])];
    let all = Rect::new(-1e4, -1e4, 2e4, 2e4);
    let square = f64::from(16 * 32);
    let one = over(&roofs);
    assert_eq!(one.work_ahead(all, 1), 1);
    assert_eq!(one.work_ahead(all, 3), 3);
    let near = over(&roofs);
    let within = Rect::new(0.0, 0.0, square, square);
    assert_eq!(
        near.work_ahead(within, usize::MAX),
        2,
        "one square, one roof"
    );
    assert_eq!(
        near.work_ahead(Rect::new(0.0, 0.0, square + 1.0, square), usize::MAX),
        1
    );
    let one_tile = Rect::new(9.0 * TILE + 2.0, 11.0 * TILE + 2.0, 10.0, 10.0);
    assert_eq!(over(&roofs).on_the_ground(one_tile).0.len(), 1);
}

/// A yard's columns catch nothing, not on their tiles and not on what a roof beside them reaches over.
#[test]
fn a_yard_column_of_a_roof_catches_nothing() {
    let mut low = roof((10, 10, 8, 10), 1, &[]);
    low.hall = (0, 7);
    low.reaches_out = vec![12.0; 8];
    let feet = [(546.0, 300.0), (574.0, 300.0)];
    let there = on(&[low, roof((18, 9, 6, 11), 1, &feet)], 0);
    assert!(
        there.bounds().end().x() <= 17.0 * TILE + 0.1,
        "{:?}",
        there.bounds()
    );
    assert_eq!(times(&there, 532.0, 314.0), 1, "on the kept column's reach");
    assert_eq!(times(&there, 558.0, 314.0), 0, "on the yard's");
}

/// A column that runs up the wall behind it keeps all its own rows too.
#[test]
fn a_roof_that_runs_up_keeps_its_south_rows() {
    let mut roof_of = roof((10, 10, 8, 10), 1, &[(450.0, 18.0 * TILE)]);
    roof_of.goes_on = vec![3; 8];
    let there = on(&[roof_of], 0);
    assert_eq!(times(&there, 425.3, 18.0 * TILE + 20.0), 1);
}

/// The shade a higher roof's reach casts is as deep as the reach, on the lot's first row alone.
#[test]
fn a_reach_shades_as_deep_as_it_is_on_the_first_row_alone() {
    let mut low = roof((10, 10, 8, 10), 1, &[]);
    let mut tall = roof((18, 10, 6, 10), 4, &[]);
    let inside = area(&on(&[low.clone(), tall.clone()], 0));
    low.reaches_out = vec![12.0; 8];
    tall.reaches_out = vec![12.0; 6];
    assert!(close(area(&on(&[low, tall], 0)), inside + 12.0 * TILE));
}

/// A front covered only in its lower rows is fallen down, not run over; and where a lower roof takes a shadow both over
/// the front it covers and down beside it, both lie on it.
#[test]
fn a_shadow_runs_over_a_front_only_where_it_is_covered_to_its_head() {
    let edge = 17.0 * TILE;
    // What the thing on the northern roof lays on the southern one, apart from the step between them.
    let laid = |north: &Roof, south: &Roof| {
        let shades = over(&[north.clone(), south.clone()]);
        let mut all = Shade::default();
        for (on, dark) in &shades.fall(0).onto {
            assert_eq!(*on, 1);
            all.lay_all(dark);
        }
        all
    };
    let north = roof((10, 10, 8, 10), 3, &[(450.0, edge - 20.0)]);
    let mut south = roof((10, 20, 8, 10), 2, &[]);
    south.goes_on = vec![2; 8];
    assert_eq!(times(&laid(&north, &south), 395.3, edge + 35.2), 0);
    let north = roof((10, 10, 8, 10), 3, &[(350.0, edge - 20.0)]);
    let mut wide = roof((4, 20, 14, 10), 2, &[]);
    wide.goes_on = vec![1, 1, 1, 1, 1, 1, 3, 3, 3, 3, 3, 3, 3, 3];
    let there = laid(&north, &wide);
    assert_eq!(
        times(&there, 325.3, edge + 5.2),
        1,
        "over the covered front"
    );
    assert_eq!(times(&there, 294.3, edge + 68.2), 1, "down beside it");
}

/// The roofs are held to what `work_ahead` is told too.
#[test]
fn work_ahead_stops_among_the_roofs_too() {
    let roofs = [roof((10, 10, 4, 4), 1, &[]), roof((20, 10, 4, 4), 1, &[])];
    let all = Rect::new(-1e4, -1e4, 2e4, 2e4);
    let total = over(&roofs).work_ahead(all, usize::MAX);
    assert_eq!(over(&roofs).work_ahead(all, total - 1), total - 1);
}

/// Carried from `tests/test_ground_shadow.gd`, for the shade the houses throw: it lies under everything that stands, and
/// it is what is cast and nothing else, however often the picture is taken. A square of ground is worked out once and kept,
/// so the same view lays the same shade again, and a view that moved lays none of the one before.
#[test]
fn the_shade_on_the_ground_lies_under_what_stands_and_is_the_same_each_time_it_is_drawn() {
    let near = roof((10, 10, 4, 4), 1, &[]);
    let far = roof((90, 90, 2, 2), 1, &[]);
    let shades = over(&[near, far]);
    let drawn = |view| {
        let mut list = DrawList::default();
        list.begin(PictureNow {
            view,
            ..PictureNow::default()
        });
        shades.draw_on_the_ground(&mut list);
        list.drawn().to_vec()
    };
    let here = Rect::new(0.0, 0.0, 800.0, 800.0);
    let first = drawn(here);
    assert!(!first.is_empty());
    assert!(first.iter().all(|one| one.layer < paint::Layer::Entities));
    let left = shades.work_ahead(here, usize::MAX);
    assert_eq!(
        left, 1,
        "of what is here only the roof was not worked out yet"
    );
    assert_eq!(drawn(here), first);
    let there = drawn(Rect::new(2800.0, 2800.0, 300.0, 300.0));
    assert!(!there.is_empty() && there.iter().all(|one| !first.contains(one)));
    assert_eq!(drawn(here), first);
}
