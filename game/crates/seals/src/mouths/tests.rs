//! What the run's log is told of a mouth the first walk names a picture for where the picture does not stand.

use super::*;
use crate::drawn::{City, city, key, rows};
use crate::sites::seal_street;
use base::{CellRect, OrderedMap, OrderedSet, StreetId};
use facts::LaidLessonWalk;

fn naming(city: &City, streets: &[StreetId]) -> TutorialRoute {
    TutorialRoute::laid(
        LaidLessonWalk {
            doorstep_street: city.map().home_street().key(),
            junctions: Vec::new(),
            lesson_streets: Vec::new(),
            lessons: OrderedMap::new(),
            sides: Vec::new(),
            also_open: Vec::new(),
            left_open: Vec::new(),
            park_block: Cell::default(),
            park_rect: CellRect::default(),
            park_street: None,
            remembered_park: CellRect::default(),
            units: Vec::new(),
            slots: Vec::new(),
            bend: None,
            side_street_mouths: Vec::new(),
            alley_mouths: Vec::new(),
            named_mouths: streets
                .iter()
                .map(|&street| ((street, true), "car_accident_seal".to_owned()))
                .collect(),
            kept_ground: OrderedSet::new(),
            shut_across: Default::default(),
            roads_out: Default::default(),
        },
        city.map(),
    )
}

#[test]
fn the_log_is_told_of_each_named_mouth_whose_picture_does_not_stand_and_of_no_other() {
    let city = city();
    let [standing, bare] = [key(8, 2, false), key(8, 3, false)];
    let lesson = naming(&city, &[standing, bare]);
    let rows = rows();
    let walk = city.walk(&[]);
    let ground = SealGround {
        rows: &rows,
        city: city.now(),
        walk: &walk,
        trees: city.map().fixtures().refused_tiles(),
    };
    let crash = candidate_named("car_accident_seal").expect("a picture");
    let (seal, _) = seal_street(ground, &city.street(8, 2, false), &crash, true, &[]);
    let notes = named_mouth_notes(city.map(), seal.bodies(), Some(&lesson), 1);
    assert_eq!(notes.len(), 1, "{notes:?}");
    assert!(
        notes[0].contains("car_accident_seal") && notes[0].contains(&words::street(bare)),
        "{notes:?}"
    );
    assert_eq!(
        named_mouth_notes(city.map(), &[], Some(&lesson), 1).len(),
        2
    );
    assert!(named_mouth_notes(city.map(), &[], None, 1).is_empty());
}
