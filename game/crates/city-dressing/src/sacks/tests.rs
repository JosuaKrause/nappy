//! The kit of the garbage. Carries `test_trash_kit.gd`'s rule that each thing stands on its ground point.

use super::*;

#[test]
fn every_thing_stands_on_its_ground_point_and_is_solid_only_where_it_lies() {
    for thing in &THINGS {
        let at = trash_kit::ground_point(thing.name);
        let inside =
            (0.0..=thing.size.0).contains(&at.x()) && (0.0..=thing.size.1).contains(&at.y());
        assert!(inside, "{}", thing.name);
        let covered = trash_kit::covers(thing.name);
        for &(x, y, w, h) in thing.solid {
            assert!(covered.encloses(Rect::new(x, y, w, h)), "{}", thing.name);
        }
    }
}
