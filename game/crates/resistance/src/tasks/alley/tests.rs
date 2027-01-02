use super::super::tests::with_an_alley;
use super::*;
use base::CellRect;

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

/// Past a passage it is the far side of the courtyard straight on, on the passage's own line, whether the mark stands in
/// the passage or, past one of a single tile, in the courtyard itself.
#[test]
fn past_a_passage_the_other_end_is_the_courtyards_far_side_straight_on() {
    for passage_tiles in [4, 1] {
        let column = 25;
        let stage = crate::testing::Stage::on(crate::testing::town_with(|draft, lattice| {
            let street = crate::testing::across_start(lattice, 1);
            let top = street + i32::try_from(lattice.across().width()).expect("tiles");
            let passage = CellRect::new(column, top, 1, passage_tiles);
            let court = CellRect::new(column - 1, top + passage_tiles, 4, 4);
            draft.fill_rect(court, TileType::Courtyard);
            draft.add_courtyard(court);
            draft.fill_rect(passage, TileType::Alley);
        }));
        let city = CityNow {
            map: &stage.city.map,
            today: &stage.city.today,
        };
        let marks = ChalkMarks::of(city);
        let &[mark] = marks.tiles() else {
            panic!("one mark: {:?}", marks.tiles());
        };
        let ends = ends_from(city, &marks, city.tile_to_world(mark)).expect("a passage");
        let far = city.world_to_tile(ends.far);
        let near = city.world_to_tile(ends.near);
        assert_eq!(near, mark + Cell::UP, "{passage_tiles}");
        assert_eq!(
            far,
            near + Cell::new(0, passage_tiles + 3),
            "{passage_tiles}"
        );
    }
}
