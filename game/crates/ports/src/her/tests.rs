use super::*;
use base::Vec2;

const PUSHING: HerFigure = HerFigure {
    is_the_father: false,
    is_carrying: false,
};
const CARRYING: HerFigure = HerFigure {
    is_the_father: true,
    is_carrying: true,
};

/// A heading so many degrees clockwise of east.
fn turned(degrees: f64) -> Vec2 {
    Vec2::from_angle(base::floats::deg_to_rad(degrees))
}

#[test]
fn pushing_she_is_drawn_in_sixteen_ways_and_carrying_in_eight() {
    let off_east = turned(20.0);
    assert_eq!(PUSHING.way_after(None, off_east), 1);
    assert_eq!(CARRYING.way_after(None, off_east), 0);
    assert_eq!(PUSHING.way_after(None, turned(180.0)), 8);
    assert_eq!(CARRYING.way_after(None, turned(180.0)), 4);
}

#[test]
fn a_way_is_kept_until_she_has_turned_well_past_its_boundary() {
    // Of sixteen the boundary lies 11.25 degrees off the middle and the hold is 5 more.
    assert_eq!(PUSHING.way_after(Some(0), turned(15.0)), 0);
    assert_eq!(PUSHING.way_after(Some(0), turned(18.0)), 1);
    // Of eight it lies 22.5 off.
    assert_eq!(CARRYING.way_after(Some(0), turned(26.0)), 0);
    assert_eq!(CARRYING.way_after(Some(0), turned(29.0)), 1);
}

#[test]
fn one_who_carries_keeps_her_way_for_no_heading_at_all() {
    assert_eq!(CARRYING.way_after(Some(6), Vec2::ZERO), 6);
}
