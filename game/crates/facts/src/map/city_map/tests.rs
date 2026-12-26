//! What a city's map answers of the facts it was handed, on hand-drawn ones.

use super::*;
use base::StreetSizes;

/// Streets seven tiles wide up the screen and six across it, round blocks of `block`, sidewalks of two, every tile 32 px:
/// whoever takes the other direction's street answers wrong here. On blocks of eight the streets up the screen begin at
/// x = 0, 15, 30 (their road the three tiles from 2 on), those across it at y = 0, 14, 28 (theirs the two from 2 on).
fn odd_streets(block: i32) -> StreetLattice {
    let game = CitySizes::of_the_game();
    let sizes = CitySizes::new(
        Cell::new(block, block),
        Cell::new(32, 32),
        &StreetSizes::new(64, 96, 2, 3),
        &StreetSizes::new(64, 64, 2, 2),
        2,
        game.archways(),
        game.roof_reach(),
    );
    StreetLattice::new(&sizes, None)
}

fn empty(lattice: &StreetLattice) -> CityDraft {
    CityDraft::new(lattice, lattice.ground_rule())
}

/// Lays the street of number 1 each way: the columns 15 to 21 of the rows 0 to 11, the rows 14 to 19 of the columns 0 to 39.
fn odd_city() -> CityDraft {
    let mut city = empty(&odd_streets(8));
    city.fill_rect(CellRect::new(15, 0, 7, 12), TileType::Sidewalk);
    city.fill_rect(CellRect::new(17, 0, 3, 12), TileType::Road);
    city.fill_rect(CellRect::new(0, 14, 40, 6), TileType::Sidewalk);
    city.fill_rect(CellRect::new(0, 16, 40, 2), TileType::Road);
    city
}

fn precinct(runs_up: bool) -> PrecinctSpan {
    PrecinctSpan {
        runs_up,
        corridor: 1,
        from_block: 1,
        to_block: 2,
    }
}

#[test]
fn a_street_is_a_sidewalk_a_road_or_a_crossing() {
    let mut city = empty(&odd_streets(8));
    let at = Cell::new(5, 5);
    for kind in Tile::EVERY {
        city.set_tile(at, kind);
        let is_street = [TileType::Sidewalk, TileType::Road, TileType::Crossing].contains(&kind);
        assert_eq!(city.laid().is_street(at), is_street, "{kind:?}");
        assert_eq!(city.laid().is_walkable(at), kind != TileType::Building);
    }
}

#[test]
fn the_home_block_is_its_whole_block_and_nothing_beside_it() {
    let lattice = odd_streets(8);
    let mut city = empty(&lattice);
    let home = Cell::new(2, 1);
    let block = lattice.block_rect(home);
    city.record_home_block(home);
    city.lay_home(CellRect::at(
        block.position + Cell::new(3, 0),
        Cell::new(2, 2),
    ));
    let map = city.laid();
    assert!(map.is_on_home_block(block.position + Cell::new(3, 0)));
    assert!(map.is_on_home_block(block.end() - Cell::ONE));
    assert!(!map.is_on_home_block(block.position - Cell::RIGHT));
    let next = lattice.block_rect(home + Cell::RIGHT);
    assert!(!map.is_on_home_block(next.position));
}

#[test]
fn the_border_is_a_block_deep() {
    for block in [8, 12] {
        let depth = empty(&odd_streets(block)).laid().outside_depth();
        assert_eq!(depth, i64::from(block));
    }
}

/// The columns of the main road are the 15th to the 21st; the street across it goes on beside them.
#[test]
fn a_body_is_on_the_main_road_in_the_streets_own_columns() {
    let mut city = odd_city();
    let beside = [Cell::new(14, 16), Cell::new(22, 16), Cell::new(17, 13)];
    assert!(!city.laid().main_road_has_any_of(&[Cell::new(17, 5)]));
    city.lay_main_road(1);
    let map = city.laid();
    assert!(map.main_road_has_any_of(&[Cell::new(14, 16), Cell::new(21, 16)]));
    assert!(!map.main_road_has_any_of(&beside));
    assert!(
        !map.main_road_has_any_of(&[Cell::new(15, 5)]),
        "its sidewalk"
    );
    assert_eq!(map.street_kind_at(true, Cell::new(17, 5)), StreetKind::Main);
    assert_eq!(
        map.street_kind_at(false, Cell::new(17, 16)),
        StreetKind::Ordinary
    );
}

/// From the road's edge of the crossing before its first block to that of the crossing past its last: up the screen the
/// rows 14 + 4 to 42 + 2, across it the columns 15 + 5 to 45 + 2, the end not in.
#[test]
fn a_precinct_is_paved_to_the_road_of_the_crossings_at_its_ends() {
    let mut city = odd_city();
    city.add_precinct(precinct(true));
    city.add_precinct(precinct(false));
    let map = city.laid();
    let is_paved = |up: bool, along: i64| map.street_kind(up, 1, along) == StreetKind::Pedestrian;
    assert!([18, 30, 43].iter().all(|row| is_paved(true, *row)));
    assert!(![17, 44, 100].iter().any(|row| is_paved(true, *row)));
    assert!([20, 30, 46].iter().all(|column| is_paved(false, *column)));
    assert!(![19, 47, 100].iter().any(|column| is_paved(false, *column)));
    assert!(!map.is_driveable(true, 1, 30) && map.is_driveable(true, 2, 30));
}

/// Fourteen px apart and centered in the road: seven across its 96 px (544 to 640), five across its 64 (512 to 576).
#[test]
fn a_precincts_posts_stand_across_its_road_at_each_end() {
    let mut up = odd_city();
    up.add_precinct(precinct(true));
    let rows = [18.5 * 32.0, 43.5 * 32.0];
    let expected: Vec<Vec2> = rows
        .iter()
        .flat_map(|y| (0..7).map(|post| Vec2::new(550.0 + 14.0 * f64::from(post), *y)))
        .collect();
    assert_eq!(up.laid().post_positions(), expected);
    let mut across = odd_city();
    across.add_precinct(precinct(false));
    let columns = [20.5 * 32.0, 46.5 * 32.0];
    let expected: Vec<Vec2> = columns
        .iter()
        .flat_map(|x| (0..5).map(|post| Vec2::new(*x, 516.0 + 14.0 * f64::from(post))))
        .collect();
    assert_eq!(across.laid().post_positions(), expected);
}

/// A post stops her on ground that is open to sight.
#[test]
fn a_posts_tile_is_shut_to_her_and_open_to_sight() {
    let mut city = odd_city();
    city.add_precinct(precinct(false));
    let post = Cell::new(20, 16);
    assert!(city.laid().is_walkable(post));
    city.index_posts();
    let map = city.laid();
    assert!(map.post_tiles().has(&post) && !map.is_walkable(post));
    assert!(map.is_open_to_sight(20, 16));
    assert!(map.ground_lets(post, Mover::GROUND) && !map.ground_lets(post, Mover::POSTS));
}

/// Two tiles wide, with the sidewalk below it.
const HOME: [&str; 5] = ["######", "##HH##", "##HH##", "......", "======"];

#[test]
fn she_steps_out_into_the_notch_under_her_door_straight_above_the_doorstep() {
    let lattice = odd_streets(8);
    let city = CityDraft::drawn(&lattice, &HOME).expect("it is well drawn");
    let map = city.laid();
    let steps_out = map.stepping_out_position();
    assert_eq!(steps_out, Vec2::new(96.0, 48.0));
    assert_eq!(map.laid_tile(map.grid().tile_at(steps_out)), TileType::Home);
    assert_eq!(map.doorstep_world_position(), Vec2::new(96.0, 112.0));
    assert_eq!(map.doorstep_tiles(), [Cell::new(2, 3), Cell::new(3, 3)]);
}

#[test]
fn the_doorstep_is_one_tile_where_a_wall_stands_beside_it() {
    let lattice = odd_streets(8);
    let mut rows = HOME;
    rows[3] = "...###";
    let city = CityDraft::drawn(&lattice, &rows).expect("it is well drawn");
    let map = city.laid();
    assert_eq!(map.doorstep_tiles(), [Cell::new(2, 3)]);
    assert_eq!(map.doorstep_world_position(), Vec2::new(80.0, 112.0));
}

/// A zone of two blocks by two is one lot, whichever of them is asked about.
#[test]
fn a_zone_is_one_lot_by_each_of_its_blocks() {
    let lattice = odd_streets(8);
    let mut city = empty(&lattice);
    let (anchor, member, beside) = (Cell::ONE, Cell::new(2, 2), Cell::new(3, 2));
    let blocks = CellRect::new(1, 1, 2, 2);
    city.record_zone(anchor, blocks);
    for block in blocks.cells() {
        city.record_zone_member(block, anchor);
    }
    city.plan_block(anchor, BlockPlan::of(BlockPurpose::Park));
    city.plan_block(beside, BlockPlan::of(BlockPurpose::Civic));
    let map = city.laid();
    let (first, last) = (lattice.block_rect(anchor), lattice.block_rect(member));
    assert_eq!(map.lot_rect(member), first.merge(last));
    assert_eq!(map.anchor_of(member), anchor);
    assert_eq!(map.calm_lot_blocks(member), 4);
    // At its far corner the middle of the block across the street is nearer than the lot's own.
    let rim = map.grid().middle_of(last.end() - Cell::ONE);
    assert_eq!(map.lot_holding(rim), anchor);
    assert_eq!(map.block_at(rim), beside);
}

#[test]
fn the_tiles_round_a_lot_are_those_that_may_be_walked() {
    let lattice = odd_streets(8);
    let mut city = empty(&lattice);
    let block = Cell::new(1, 1);
    assert!(city.laid().perimeter_tiles(block).is_empty());
    let first = lattice.block_rect(block).position;
    let (above, corner, beside) = (first - Cell::DOWN, first - Cell::ONE, first - Cell::RIGHT);
    for tile in [beside, above, corner, first] {
        city.set_tile(tile, TileType::Sidewalk);
    }
    let around = city.laid().perimeter_tiles(block);
    assert_eq!(
        around,
        [corner, above, beside],
        "the rows first, then the sides"
    );
}

/// The street of junction (1, 1) that runs on across the screen, with a region at each end of it.
fn between_two_regions(wall_at_a: Option<bool>) -> (CityDraft, Segment) {
    let mut city = odd_city();
    let street = Segment::new(&odd_streets(8), Cell::ONE, true);
    let mut regions = vec![0; StreetNetwork::node_total() as usize];
    regions[StreetNetwork::node_of(street.b()) as usize] = 1;
    city.record_junction_regions(&regions);
    if let Some(at_a) = wall_at_a {
        city.record_wall_ends(&[(street.key(), at_a)].into_iter().collect());
    }
    (city, street)
}

/// The ground of a street between two regions belongs to the side its wall does not stand on. With no wall recorded it
/// stands at the end of the lower region.
#[test]
fn a_street_between_two_regions_is_on_the_side_away_from_its_wall() {
    for (wall_at_a, region) in [(None, 1), (Some(true), 1), (Some(false), 0)] {
        let (city, street) = between_two_regions(wall_at_a);
        assert_eq!(city.laid().ground_region_of(&street), Some(region));
    }
    let (mut city, street) = between_two_regions(None);
    let boundary: Vec<StreetId> = city
        .laid()
        .boundary_segments()
        .iter()
        .map(|street| street.key())
        .collect();
    assert_eq!(
        boundary.len(),
        4,
        "every street of the junction in a region of its own"
    );
    assert!(boundary.contains(&street.key()));
    city.mark_street_absent(street.key());
    assert_eq!(city.laid().ground_region_of(&street), None);
    assert_eq!(city.laid().boundary_segments().len(), 3);
}

/// A door on the main road stands two tiles further from the junction than any other, so that a car has room to turn.
#[test]
fn a_door_on_the_main_road_stands_in_from_the_junction() {
    let mut city = odd_city();
    let street = Segment::new(&odd_streets(8), Cell::ONE, false);
    for (at_a, inward) in [(true, 64.0), (false, -64.0)] {
        city.record_wall_ends(&[(street.key(), at_a)].into_iter().collect());
        city.lay_main_road(-1);
        let ordinary = city.laid().door_positions(&street);
        city.lay_main_road(1);
        let main = city.laid().door_positions(&street);
        for (one, other) in ordinary.iter().zip(main) {
            assert_eq!(other - *one, Vec2::new(0.0, inward));
        }
        assert!(ordinary[0].x < ordinary[1].x && ordinary[1].x < ordinary[2].x);
    }
}

/// Through a file and back, a city holds the same facts. One whose posts are not its own is no city.
#[test]
fn a_city_goes_through_a_file() {
    use crate::record::Recorded;
    let lattice = odd_streets(8);
    let mut city = odd_city();
    city.lay_main_road(4);
    city.add_precinct(precinct(true));
    city.record_built_over(
        Segment::new(&lattice, Cell::ONE, true).key(),
        CellRect::new(1, 2, 3, 4),
    );
    let plan = BlockPlan::of(BlockPurpose::QuietSquare).then(
        BlockPurpose::BoardedUp,
        5,
        BlockCause::Military,
    );
    city.plan_block(Cell::new(3, 3), plan);
    city.index_posts();
    let map = city.finish();
    let written = map.to_json();
    let text = written.write("", false);
    let read_in = Json::parse(&text).expect("it writes JSON");
    let twin = CityMap::of_a_file(&read_in, &lattice, &lattice.ground_rule());
    let twin = twin.expect("it reads what it wrote");
    assert_eq!(twin.to_json(), written);
    assert_eq!(twin.plan_of(Cell::new(3, 3)), map.plan_of(Cell::new(3, 3)));

    let no_posts = |(name, value): (&String, &Json)| match name.as_str() {
        "posts" => (name.clone(), Json::List(Vec::new())),
        _ => (name.clone(), value.clone()),
    };
    let record = read_in.as_record().expect("a record");
    let changed = Json::Record(record.iter().map(no_posts).collect());
    let refused = CityMap::of_a_file(&changed, &lattice, &lattice.ground_rule());
    assert_eq!(refused.expect_err("the posts are gone").at, "value.posts");
}
