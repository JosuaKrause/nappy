//! Which streets a day may seal at all, asked as a scene recipe asks it.

use super::*;
use crate::drawn::{MAIN_ROAD, city_with, key};
use base::tuning::DAY_LENGTH_SECONDS;
use base::{StreetId, TileType};

#[test]
fn a_day_may_seal_a_street_that_is_there_off_her_walk_and_not_the_main_road_unless_it_says_so() {
    let gone = key(8, 8, false);
    let city = city_with(|draft| {
        let network = draft.laid().street_network();
        let ground = network.by_key(gone).expect("a street").tile_rect();
        draft.mark_street_absent(gone);
        draft.fill_rect(ground, TileType::Park);
    });
    let walked = [key(3, 5, false), key(4, 2, true)];
    let walk = city.walk(&walked);
    let her_own: StreetId = city.map().home_street().key();
    // An ordinary day leaves the main road, and the last night's city shuts it.
    let ordinary = DaySpec::for_day(3, DAY_LENGTH_SECONDS);
    let last_night = DaySpec::for_section(2, 60.0, "", "E");
    for (spec, shuts_the_main_road) in [(ordinary, false), (last_night, true)] {
        for segment in city.map().street_network().segments() {
            let street = segment.key();
            let is_left = walked.contains(&street)
                || street == her_own
                || street == gone
                || !shuts_the_main_road
                    && i64::from(street.junction.x) == MAIN_ROAD
                    && street.runs_up;
            assert_eq!(
                may_seal(city.map(), &spec, &walk, segment),
                !is_left,
                "{street:?}, the main road shut: {shuts_the_main_road}"
            );
        }
    }
}
