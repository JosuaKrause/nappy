//! The rolls and the measures of one house that others rest on.

use super::{door_bay_from, escapes_from};
use base::{Random, Vec2};
use rows::city_kit::{self, BAY, Escape};

#[test]
fn a_fire_escape_is_cut_at_no_end_of_the_wall() {
    // Its pictures' sizes, and a wall that ends right after the escape's own two bays.
    let pieces = [
        (Escape::Lowest, Vec2::new(120.0, 96.0)),
        (Escape::LowestWithAPot, Vec2::new(120.0, 96.0)),
        (Escape::Flight, Vec2::new(112.0, 120.0)),
        (Escape::FlightWithAPot, Vec2::new(112.0, 120.0)),
    ];
    for (which, size) in pieces {
        let part = city_kit::escape(which);
        let picture = rows::city_kit::drawn_art::picture(part.picture());
        assert_eq!(
            (picture.width(), picture.height()),
            (size.x as i64, size.y as i64)
        );
        for (west, wall) in [(0.0, BAY * 2.0), (BAY * 3.0, BAY * 5.0)] {
            let shows = part.piece_on_a_house(size, west, wall);
            assert_eq!(
                (shows.position, shows.size),
                (Vec2::ZERO, size),
                "{which:?}"
            );
        }
    }
}

#[test]
fn a_door_stands_in_an_inner_bay_where_one_is_open() {
    for seed in 0..40 {
        let bay = |bays, open: &[i64]| door_bay_from(bays, open, &mut Random::new(seed));
        assert!(matches!(bay(5, &[0, 2, 3, 4]), Some(2 | 3)));
        assert_eq!(bay(5, &[0]), Some(0));
        assert!(matches!(bay(2, &[0, 1]), Some(0 | 1)));
        assert_eq!(bay(5, &[]), None);
    }
}

#[test]
fn a_second_escape_hangs_a_bay_clear_of_the_first() {
    let mut twice = 0;
    for seed in 0..200 {
        let escapes = escapes_from(2, 8, 2, &mut Random::new(seed));
        assert_eq!((escapes[0].bay, escapes[0].pots.len()), (2, 2));
        if let Some(second) = escapes.get(1) {
            twice += 1;
            assert!((second.bay - 2).abs() >= 3 && second.bay <= 6);
        }
        assert_eq!(escapes_from(0, 4, 2, &mut Random::new(seed)).len(), 1);
    }
    assert!((40..120).contains(&twice), "{twice} of 200");
}
