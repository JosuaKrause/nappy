//! Where her door stands and what of it one goes through.

use super::HomeDoor;
use crate::a_city::ACity;
use crate::put_up::her_door_span;
use rows::city_kit;

#[test]
fn the_way_through_is_the_opening_without_the_light_over_it() {
    let map = ACity::new(1).map();
    let door = HomeDoor::of(&map).expect("a city shows her door");
    let steps = map.grid().rect_of(map.home_tile_rect());
    let opening = city_kit::her_door(true, false, false).openings()[0];
    let way = door.doorway();
    assert_eq!(way.center().x(), steps.center().x());
    assert_eq!(way.end().y(), steps.position.y() + opening.end().y());
    assert_eq!(way.size.y(), opening.size.y() - 7.0);
    let span = her_door_span(&map);
    assert_eq!((way.position.x(), way.end().x()), (span.x(), span.y()));
}

#[test]
fn a_scene_that_does_not_reach_her_steps_has_no_door() {
    let mut city = ACity::new(1);
    let lot = city.lot(crate::a_city::BLOCK, (0, 0), (6, 6));
    city.show_alone(lot, lot, "{}");
    assert!(HomeDoor::of(&city.map()).is_none());
    let mut city = ACity::new(1);
    let lot = city.lot(crate::a_city::HOME, (0, 0), (6, 6));
    let ground = city.block(crate::a_city::HOME).grow(3);
    city.show_alone(ground, lot, "{}");
    assert!(HomeDoor::of(&city.map()).is_some());
}
