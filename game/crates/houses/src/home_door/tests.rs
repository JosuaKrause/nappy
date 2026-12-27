//! Where her door stands and what of it one goes through.

use super::HomeDoor;
use crate::a_city::{ACity, AllPictures};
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

/// The door is a picture of its own: dark without power, and sealed for as long as the run has the seal, so a lost day
/// gives the ordinary one back.
#[test]
fn her_door_shows_what_the_run_and_the_city_have_made_of_it() {
    let map = ACity::new(1).map();
    let mut door = HomeDoor::of(&map).expect("a door");
    let shows = |door: &HomeDoor, powered| door.part(powered).picture().to_owned();
    let part = |open, sealed, dark| city_kit::her_door(open, sealed, dark).picture().to_owned();
    assert_eq!(shows(&door, false), part(false, false, true));
    let mut run = facts::RunState::new();
    run.add_scar("sealed_door", base::Vec2::default());
    door.swing(true);
    door.begin_the_day(&run);
    assert_eq!(shows(&door, true), part(false, true, false));
    door.swing(true);
    assert_eq!(shows(&door, true), part(true, true, false));
    door.begin_the_day(&facts::RunState::new());
    assert_eq!(shows(&door, true), part(false, false, false));
}

/// The shadow of her gardens lies at their west end, on the ground, and the door sorts by its own foot.
#[test]
fn her_gardens_shadow_lies_west_of_her_steps_and_her_door_stands_on_its_foot() {
    let mut city = ACity::new(1);
    let notch = city.facts.home_rect;
    let west = base::CellRect::new(notch.position.x - 2, notch.position.y, 2, 1);
    city.facts.front_yards = vec![west];
    let map = city.map();
    let door = HomeDoor::of(&map).expect("a door");
    let pictures = AllPictures::default();
    let mut list = paint::DrawList::default();
    list.begin(paint::PictureNow {
        view: base::Rect::new(-1e4, -1e4, 2e4, 2e4),
        ..paint::PictureNow::default()
    });
    door.draw(&pictures, &mut list);
    let [shadow, front] = list.drawn() else {
        panic!("a shadow and a door: {:?}", list.drawn());
    };
    let steps = map.grid().rect_of(map.home_tile_rect());
    assert_eq!(shadow.layer, paint::Layer::GroundMarks);
    assert!(shadow.feet == steps.end().y() && front.feet == steps.position.y());
    let paint::Shape::Picture { on, .. } = shadow.what else {
        panic!("a picture");
    };
    let part = city_kit::her_gardens_shadow();
    assert_eq!(
        on.position.x() + part.ground_point().x(),
        steps.center().x() - 160.0
    );
}
