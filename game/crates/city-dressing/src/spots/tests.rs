//! What stands in the spots, on a recorded city. Carries `test_street_spots.gd`; the places themselves are held to
//! the old game's in `fixtures/tests.rs`.

use super::*;
use crate::fixtures::tests::recorded;

#[test]
fn a_side_has_one_spot_clear_of_openings_and_none_where_trees_stand() {
    let (map, draft) = recorded(4242, false);
    let city = CityNow {
        map: &map,
        today: draft.so_far().today,
    };
    let mut sides = Vec::new();
    for segment in map.street_segments() {
        for &lane in segment.section(map.lattice()).curb_lanes() {
            sides.push(StreetSide::new(map.lattice(), segment.key(), lane));
        }
    }
    let planted: BTreeSet<SideId> = sides.iter().step_by(3).map(StreetSide::identity).collect();
    let found = laid_on(city, &sides, &planted);
    let opened = openings(city);
    let mut mailboxes = 0;
    for thing in &found {
        let side = thing.side().expect("on a side");
        assert!(!planted.contains(&side.identity()));
        let ends = [false, true].map(|far| side.stretch(far, FIRST_TILE, TILES));
        let end = ends.iter().find(|end| end.encloses(thing.foot()));
        let end = *end.expect("within the third and fourth tile from an end");
        assert!(is_clear(side, end, 0.0, &opened), "{:?}", thing.place());
        mailboxes += i64::from(thing.kind() == Kind::Mailbox);
    }
    assert!(mailboxes > 0 && mailboxes <= row_of(Kind::Mailbox).how_many().max(16));
}
