use super::super::tests::with_an_alley;
use super::*;
use facts::ChalkMarks;

#[test]
fn an_alley_that_leads_through_ends_at_its_two_tiles_the_nearer_first() {
    let stage = with_an_alley();
    let city = CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    };
    let lot = city.map.alley_lots()[0];
    let first = city.tile_to_world(lot.position);
    let last = city.tile_to_world(lot.position + Cell::new(0, lot.size.y - 1));
    let down = Vec2::new(0.0, 32.0);
    assert_eq!(
        ends_from(city, &ChalkMarks::of(city), first + down),
        Some(Ends {
            near: first,
            far: last
        })
    );
    assert_eq!(
        ends_from(city, &ChalkMarks::of(city), last - down),
        Some(Ends {
            near: last,
            far: first
        })
    );
    let edges = edges_of_a_through_alley(city, first + down).expect("it leads through");
    assert_eq!(edges.near, first - down * 0.5);
    assert_eq!(edges.far, last + down * 0.5);
    let axis = Vec2::new(0.0, 1.0);
    assert_eq!(
        depth_of_the_mark(city, first + down, edges.near, axis),
        32.0
    );
    assert_eq!(depth_of_the_mark(city, first, edges.near, axis), 0.0);
    // Deeper than a tile past the first counts as one tile.
    let deeper = first + down * 2.0;
    assert_eq!(depth_of_the_mark(city, deeper, edges.near, axis), 32.0);
}

#[test]
fn a_place_in_the_street_is_in_no_alley() {
    let stage = with_an_alley();
    let city = CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    };
    assert_eq!(
        ends_from(
            city,
            &ChalkMarks::of(city),
            city.map.doorstep_world_position()
        ),
        None
    );
}
