//! What a location on no street takes, and who holds it.

use crate::below::*;

const BEAT: PlanId = PlanId(1);
const OTHER: PlanId = PlanId(2);

fn alley() -> Location {
    let tiles = CellRect::new(4, 4, 2, 3);
    Location::new(
        None,
        0,
        tiles,
        Vec2::ZERO,
        View::OffTheRoute,
        true,
        LocationKind::Alley,
        CellRect::new(4, 4, 2, 9),
    )
}

#[test]
fn a_beat_given_back_opens_the_place_again() {
    let mut place = alley();
    place.take_for_her_walk(BEAT);
    assert_eq!(place.beat(), Some(BEAT));
    assert!(!place.is_open());
    place.give_back(OTHER);
    assert!(place.is_taken(), "another's giving back changes nothing");
    place.give_back(BEAT);
    assert!(place.is_open() && place.beat().is_none());
}

#[test]
fn what_is_put_over_a_beat_ends_it() {
    let mut place = alley();
    place.take_for_her_walk(BEAT);
    place.take(OTHER);
    assert_eq!(place.beat(), None);
    place.give_back(BEAT);
    assert!(place.is_taken());
}

#[test]
fn a_place_drawn_empty_is_not_drawn_again() {
    let mut place = alley();
    place.record(None);
    assert!(place.is_drawn() && !place.is_taken() && !place.is_open());
}

#[test]
fn a_place_on_no_street_is_part_of_the_whole_it_was_told() {
    let place = alley();
    assert_eq!(place.part_of(), CellRect::new(4, 4, 2, 9));
    assert_eq!(place.run(), place.part_of());
    assert!(place.takes(TileType::Alley) && !place.takes(TileType::Sidewalk));
}
