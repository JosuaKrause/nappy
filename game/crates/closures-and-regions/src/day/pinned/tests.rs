use super::*;
use crate::drawn::{City, city, city_with, key, tree_along};
use base::tuning::DAY_LENGTH_SECONDS;
use facts::CityFixtures;
use rows::DaySpec;

/// The streets of `pins` closed on the first day that closes `room` streets.
fn pinned(city: &City, room: i64, pins: &[(StreetId, ClosureKind)]) -> PinnedClosures {
    let number = (1..=14)
        .find(|day| counts::count_on(*day, city.map.city_seed()) >= room)
        .expect("a day closes that many");
    let spec = DaySpec::for_day(number, DAY_LENGTH_SECONDS);
    let tree = tree_along(city, &[key(2, 5, false), key(3, 5, false), key(4, 2, true)]);
    let day = DayToPlan {
        spec: &spec,
        tree: &tree,
    };
    pin(day, city.now(), &RegionPlan::new(), pins)
}

#[test]
fn a_street_the_day_may_close_is_closed_with_its_cause() {
    let city = city();
    let street = key(7, 3, false);
    let found = pinned(&city, 1, &[(street, ClosureKind::Roadworks)]);
    assert_eq!(found.refused, []);
    assert_eq!(found.closed.len(), 1);
    assert_eq!(found.closed[0].street_key(), Some(street));
    assert_eq!(found.closed[0].kind(), ClosureKind::Roadworks);
    assert!(found.emptied.is_empty());
}

#[test]
fn each_rule_of_the_day_refuses_what_breaks_it() {
    let city = city_with(&[], |draft| draft.lay_fixtures(CityFixtures::none()));
    let on_her_way = key(3, 5, false);
    let free = key(7, 3, false);
    let one = |street, kind| pinned(&city, 1, &[(street, kind)]).refused;
    let works = ClosureKind::Roadworks;
    let many = [(free, works); 9];
    let found = pinned(&city, 1, &many);
    assert_eq!(
        (found.refused, found.closed.len()),
        (vec![NotClosed::TooMany], 0)
    );
    assert_eq!(one(on_her_way, works), [NotClosed::NotOffered(on_her_way)]);
    assert_eq!(
        one(free, ClosureKind::Rubble),
        [NotClosed::NotYet(ClosureKind::Rubble)]
    );
    assert_eq!(one(free, ClosureKind::FallenTree), [NotClosed::NoTree]);
    let upright = key(9, 3, true);
    assert_eq!(
        one(upright, ClosureKind::Crane),
        [NotClosed::NoRoomForACrane(upright)]
    );
    assert_eq!(
        one(free, works),
        [NotClosed::CutsHerOff(free)],
        "no park is left to reach"
    );
}
