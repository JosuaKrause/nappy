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
