//! Where the engine stops for a front whose own road is cut short.

use super::stops_for;
use crate::drawn::{FAR_OFF, Street, a_street_with, far_off};
use base::Vec2;
use facts::{PrecinctSpan, WorldMap};

fn front(street: &Street) -> Vec2 {
    let length = street
        .map
        .street_network()
        .by_key(far_off())
        .expect("a street")
        .tile_rect()
        .size
        .x;
    street
        .city()
        .tile_to_world(street.tile(far_off(), length / 2, 0))
}

#[test]
fn a_front_short_of_road_has_the_ends_of_road_beside_it_too_nearest_first() {
    let street = a_street_with(|draft| {
        for corridor in [i64::from(FAR_OFF.0), i64::from(FAR_OFF.0) + 1] {
            draft.add_precinct(PrecinctSpan {
                runs_up: true,
                corridor,
                from_block: i64::from(FAR_OFF.1) - 2,
                to_block: i64::from(FAR_OFF.1) + 1,
            });
        }
    });
    let at = front(&street);
    assert!(ports::is_short_of_road(
        street.city(),
        street.city().world_to_tile(at)
    ));
    let stops = stops_for(street.city(), at, 2000.0, at);
    assert!(stops.len() > 2, "{stops:?}");
    let off: Vec<f64> = stops[1..]
        .iter()
        .map(|stop| stop.0[0].at.distance_to(at))
        .collect();
    assert!(off.is_sorted(), "{off:?}");
    let near = stops_for(street.city(), at, off[0] - 1.0, at);
    assert_eq!(near.len(), 1, "an end past the reach asked is none");
}
