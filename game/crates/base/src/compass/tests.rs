use super::*;

#[test]
fn the_greater_part_of_a_heading_names_it() {
    assert_eq!(heading_name(Vec2::new(0.8, 0.6)), "east");
    assert_eq!(heading_name(Vec2::new(-0.8, 0.6)), "west");
    assert_eq!(heading_name(Vec2::new(0.6, -0.8)), "north");
    assert_eq!(heading_name(Vec2::new(1.0, 1.0)), "south");
}
