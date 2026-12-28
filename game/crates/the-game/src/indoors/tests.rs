//! What the root keeps of the building: whether she is in it, and what is left of it once she is out. Its walls, doors and
//! pictures are `escape-building`'s own suites'; it is a value that needs nothing, so it is built as it is.

use super::*;
use crate::words::run_config;
use facts::WorldMap as _;
use paint::{FakePictures, PictureNow};
use ports::HoldsGround as _;

const PICTURE: f64 = 1.0 / 60.0;

fn indoors() -> Indoors {
    let mut here = Indoors::new(&run_config(""), &FakePictures::default(), 7);
    here.she_goes_in();
    here
}

/// Where the building lets her out.
fn the_exit(here: &Building) -> Vec2 {
    let legs = here.way_out(here.world_to_tile(here.start()), &base::OrderedSet::new());
    let last = legs.last().and_then(|leg| leg.last());
    here.tile_to_world(*last.expect("there is a way out"))
}

fn has_a_black(here: &Indoors) -> bool {
    let mut list = DrawList::default();
    list.begin(PictureNow::default());
    here.draw_the_black(base::Rect::new(0.0, 0.0, 10.0, 10.0), &mut list);
    !list.drawn().is_empty()
}

/// The black goes back to the picture within a second, and takes her nowhere.
fn fades(here: &mut Indoors, her: Vec2) {
    let mut told = Vec::new();
    for _ in 0..60 {
        here.picture(PICTURE, her, false, &mut told);
    }
    assert!(!has_a_black(here) && told.is_empty());
}

/// Out of it she is lent nothing of it, and its exit's black stands until the city does.
#[test]
fn nothing_of_the_building_is_left_but_the_black_of_its_exit() {
    let mut here = indoors();
    assert!(here.walked().is_some() && !has_a_black(&here));
    let (exit, mut told) = (the_exit(here.building()), Vec::new());
    for _ in 0..120 {
        here.picture(PICTURE, exit, false, &mut told);
    }
    assert_eq!(told, [Told::ReachedTheExit]);
    here.she_goes_out();
    assert!(here.walked().is_none() && here.walked_mut().is_none());
    here.picture(PICTURE, exit, false, &mut told);
    assert!(has_a_black(&here));
    here.the_city_stands();
    fades(&mut here, exit);
}

/// A try that was lost on the way through a door does not go through it any more, and the black goes.
#[test]
fn a_try_goes_through_no_door_of_the_last_one() {
    let mut here = indoors();
    let exit = the_exit(here.building());
    for _ in 0..12 {
        here.picture(PICTURE, exit, false, &mut Vec::new());
    }
    assert!(has_a_black(&here));
    here.she_goes_in();
    let start = here.building().start();
    fades(&mut here, start);
}

/// What a lost try left standing in the way is gone from the next one.
#[test]
fn a_try_finds_the_ground_free() {
    let mut here = indoors();
    let start = here.building().start();
    let tile = here.building().world_to_tile(start);
    let owner = facts::BodyOwner::Plan(facts::PlanId(0));
    let building = here.walked_mut().expect("she is in it");
    building.obstruct(owner, &[tile], None);
    assert!(here.building().is_obstructed(tile));
    here.she_goes_in();
    assert!(!here.building().is_obstructed(tile));
}

/// A bang outside lights the windows of the part she is in, and nothing else that is told does.
#[test]
fn a_bang_outside_lights_the_windows() {
    let mut here = indoors();
    here.picture(PICTURE, here.building().start(), false, &mut Vec::new());
    let dark = here.light();
    here.hear(&[Told::DayStarted]);
    assert_eq!(here.light(), dark);
    here.hear(&[Told::BangOutside]);
    assert_ne!(here.light(), dark);
}
