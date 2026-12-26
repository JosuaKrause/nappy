//! Which floor a playground gets.

use super::*;

/// A lot keeps its floor, and over many the two come about as often: neither the city nor either part of the lot's place
/// is left out of the draw.
#[test]
fn a_playgrounds_floor_is_the_lots_own_and_half_of_them_have_each() {
    let of = |along: fn(i32) -> (i64, Cell)| {
        (0..200)
            .map(|step| {
                let (city, lot) = along(step);
                assert_eq!(play_floor_of(city, lot), play_floor_of(city, lot));
                play_floor_of(city, lot)
            })
            .filter(|&floor| floor == PLAY_TILES)
            .count()
    };
    let by_city = of(|step| (i64::from(step), Cell::new(3, 4)));
    let by_x = of(|step| (4242, Cell::new(step, 4)));
    let by_y = of(|step| (4242, Cell::new(3, step)));
    for tiles in [by_city, by_x, by_y] {
        assert!((60..=140).contains(&tiles), "{tiles} of 200 have tiles");
    }
    assert_eq!(PLAY_FLOORS, [13, 36]);
}
