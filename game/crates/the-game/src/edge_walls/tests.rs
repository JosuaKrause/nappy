use super::*;

fn near(at: Vec2) -> SolidNearHer {
    let mut solid = Vec::new();
    let walls = EdgeWalls::round_ground(Vec2::new(1000.0, 600.0));
    walls.solid_within(Rect::at(at, Vec2::ZERO).grow(20.0), &mut solid);
    solid
}

#[test]
fn a_wall_stands_past_each_edge_and_two_meet_in_a_corner() {
    assert!(near(Vec2::new(500.0, 300.0)).is_empty());
    for at in [(10.0, 300.0), (990.0, 300.0), (500.0, 10.0), (500.0, 590.0)] {
        assert_eq!(near(Vec2::new(at.0, at.1)).len(), 1, "{at:?}");
    }
    assert_eq!(near(Vec2::new(5.0, 5.0)).len(), 2);
}

#[test]
fn a_wall_begins_where_the_ground_ends() {
    let east = &near(Vec2::new(990.0, 300.0))[0];
    let SolidShape::Rectangle(half) = east.shape else {
        panic!("a wall is a rectangle");
    };
    assert_eq!(east.at.x() - half.x(), 1000.0);
}

/// A stretch drawn as rows of `#`, its houses as `h`, and what is neither as `.`.
fn strips(rows: &[&str]) -> Vec<CellRect> {
    let of = |sign: u8, tile: Cell| {
        let row = usize::try_from(tile.y).ok().and_then(|y| rows.get(y));
        let x = usize::try_from(tile.x).ok();
        row.zip(x).and_then(|(row, x)| row.as_bytes().get(x)) == Some(&sign)
    };
    let size = Cell::new(rows[0].len() as i32, rows.len() as i32);
    let houses = CellRect::at(Cell::ZERO, size).cells();
    let built = houses.filter(|tile| of(b'h', *tile)).collect();
    round_a_stretch(size, &|tile| of(b'#', tile), &built)
}

#[test]
fn the_ground_a_scene_leaves_out_is_a_wall_round_what_it_shows_at_the_corners_too() {
    let strips = strips(&["......", "..##..", "......"]);
    let row = |x, y, wide| CellRect::new(x, y, wide, 1);
    assert_eq!(
        strips,
        [row(1, 0, 4), row(1, 1, 1), row(4, 1, 1), row(1, 2, 4)]
    );
}

#[test]
fn a_scenes_own_house_is_no_edge_and_the_end_of_the_city_is_one() {
    let strips = strips(&["##h", "##h"]);
    let row = |x, y, wide| CellRect::new(x, y, wide, 1);
    let ends = [row(-1, -1, 4), row(-1, 0, 1), row(-1, 1, 1), row(-1, 2, 4)];
    assert_eq!(strips, ends);
}
