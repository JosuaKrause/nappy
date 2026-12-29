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
    // The middle of the zone's last block is a block away from the one across the street, and half of that from the lot's
    // own middle, though the anchor's block is as far off as any.
    let inside = map.grid().rect_of(last).center();
    assert_eq!(map.block_at(inside), anchor);
}

/// A city read from a file holds its zones and nothing of which block belongs to which.
#[test]
fn a_zone_that_was_only_recorded_is_known_by_each_of_its_blocks() {
    let lattice = odd_streets(8);
    let mut facts = CityFacts::nothing_laid(lattice.map_tiles());
    let blocks = CellRect::new(2, 1, 2, 2);
    facts.zones.insert(blocks.position, blocks);
    let city = CityDraft::of_facts(facts, &lattice, lattice.ground_rule());
    for block in blocks.cells() {
        assert_eq!(city.laid().anchor_of(block), blocks.position);
        assert_eq!(city.laid().lot_blocks(block), blocks);
    }
    let beside = Cell::new(4, 1);
    assert_eq!(city.laid().anchor_of(beside), beside);
}

/// While she walks nothing of a block is made that could have been made before.
#[test]
fn a_finished_city_has_its_edges_and_its_parks_ready() {
    let (city, _) = a_park(Cell::new(8, 8));
    let ready = |map: &CityMap| {
        let made = &map.derived;
        [
            made.calm_edges.values().all(|edge| edge.get().is_some()),
            made.park_layouts.values().all(|park| park.get().is_some()),
            made.park_furniture
                .values()
                .all(|things| things.get().is_some()),
        ]
    };
    assert_eq!(city.laid().derived.calm_edges.len(), 1);
    assert_eq!(ready(city.laid()), [false; 3]);
    let map = city.finish();
    assert_eq!(ready(&map), [true; 3]);
    assert_eq!(ready(&map.whole_city()), [true; 3]);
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

#[test]
fn a_precinct_crosses_the_main_road_between_its_first_and_last_block() {
    let across = PrecinctSpan {
        runs_up: false,
        corridor: 4,
        from_block: 1,
        to_block: 3,
    };
    let up = PrecinctSpan {
        runs_up: true,
        ..across
    };
    for (main_road, lies) in [(1, false), (2, true), (3, true), (4, false)] {
        assert_eq!(across.lies_across(main_road), lies, "{main_road}");
        assert!(!up.lies_across(main_road), "one beside it crosses nothing");
    }
}

#[test]
fn past_each_edge_of_the_city_is_a_building() {
    let city = CityDraft::drawn(&odd_streets(8), &["...", "..."]).expect("it is well drawn");
    let map = city.laid();
    assert_eq!(map.laid_tile(Cell::new(2, 1)), TileType::Sidewalk);
    for (x, y) in [(3, 0), (0, 2), (-1, 0), (0, -1)] {
        let outside = Cell::new(x, y);
        assert_eq!(map.laid_tile(outside), TileType::Building, "{x}, {y}");
        assert!(!map.is_walkable(outside), "{x}, {y}");
    }
}

/// A block's open ground is its calm area; a block that has none, carved or not, is taken whole.
#[test]
fn a_calm_area_is_the_open_ground_or_else_the_block() {
    let lattice = odd_streets(8);
    let mut city = empty(&lattice);
    let (open, shut, bare) = (Cell::ONE, Cell::new(2, 1), Cell::new(3, 1));
    let ground = CellRect::at(lattice.block_rect(open).position, Cell::new(3, 2));
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(ground);
    city.carve_block(open, layout);
    let mut layout = BlockLayout::new();
    layout.carve_alley(CellRect::at(lattice.block_rect(shut).position, Cell::ONE));
    city.carve_block(shut, layout);
    let map = city.laid();
    assert_eq!(map.calm_area_rect(open), ground);
    assert_eq!(map.calm_area_rect(shut), lattice.block_rect(shut));
    assert_eq!(map.calm_area_rect(bare), lattice.block_rect(bare));
    assert!(map.park_layout(shut).is_none() && map.park_furniture(shut).is_none());
    assert_eq!(map.swing_position(bare), Vec2::INF, "no park, no swings");
}

/// A block whose open ground is taken back has no park any more.
#[test]
fn a_block_carved_anew_without_open_ground_loses_its_park() {
    let (mut city, _) = a_park(Cell::new(8, 8));
    assert!(city.laid().park_furniture(Cell::ONE).is_some());
    city.carve_block(Cell::ONE, BlockLayout::new());
    assert!(city.laid().park_layout(Cell::ONE).is_none());
    assert!(city.laid().park_furniture(Cell::ONE).is_none());
    assert!(city.laid().calm_edge(Cell::ONE).is_none());
}

/// A city with one block, (1, 1), whose open ground is the whole of it, on blocks of `size`.
fn a_park(size: Cell) -> (CityDraft, CellRect) {
    let street = StreetSizes::new(64, 64, 2, 2);
    let game = CitySizes::of_the_game();
    let sizes = CitySizes::new(
        size,
        Cell::new(32, 32),
        &street,
        &street,
        2,
        game.archways(),
        game.roof_reach(),
    );
    let lattice = StreetLattice::new(&sizes, None);
    let mut city = empty(&lattice);
    let ground = lattice.block_rect(Cell::ONE);
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(ground);
    city.carve_block(Cell::ONE, layout);
    (city, ground)
}

#[test]
fn a_precinct_is_told_of_the_streets_it_paves_and_of_no_other() {
    let lattice = odd_streets(8);
    let up = Segment::new(&lattice, Cell::ONE, false);
    let across = Segment::new(&lattice, Cell::ONE, true);
    let beside = Segment::new(&lattice, Cell::new(2, 1), false);
    for runs_up in [true, false] {
        let mut city = odd_city();
        city.add_precinct(precinct(runs_up));
        let map = city.laid();
        assert_eq!(map.is_a_precinct(&up), runs_up);
        assert_eq!(map.is_a_precinct(&across), !runs_up);
        assert!(!map.is_a_precinct(&beside));
    }
}

/// The first corridor is a street like any other.
#[test]
fn a_precinct_on_the_first_corridor_paves_it() {
    let mut city = odd_city();
    city.add_precinct(PrecinctSpan {
        corridor: 0,
        ..precinct(true)
    });
    assert_eq!(
        city.laid().street_kind_at(true, Cell::new(2, 30)),
        StreetKind::Pedestrian
    );
}

/// A car drives on no tile that either of its two streets paves, the box where they meet included.
#[test]
fn a_box_that_a_precinct_runs_through_is_driven_by_neither_street() {
    let mut city = odd_city();
    city.add_precinct(precinct(true));
    let map = city.laid();
    let in_the_box = Cell::new(17, 30);
    for up in [true, false] {
        assert!(!map.is_driveable_at(up, in_the_box), "{up}");
        assert!(map.is_driveable_at(up, Cell::new(25, 30)), "{up}");
    }
}

#[test]
fn only_a_sidewalk_has_a_side_away_from_the_road() {
    let map = odd_city().finish();
    assert_eq!(map.sidewalk_inward(Cell::new(15, 8)), Cell::LEFT);
    assert_eq!(map.sidewalk_inward(Cell::new(21, 8)), Cell::RIGHT);
    // The road, a building where the lattice has a sidewalk, and a block.
    for bare in [Cell::new(18, 8), Cell::new(15, 13), Cell::new(10, 10)] {
        assert_eq!(map.sidewalk_inward(bare), Cell::ZERO, "{bare:?}");
    }
}

#[test]
fn a_street_runs_the_way_its_corridor_does() {
    let map = odd_city().finish();
    for (x, y, way) in [
        (15, 8, Cell::DOWN),
        (18, 8, Cell::DOWN),
        (25, 14, Cell::RIGHT),
        (17, 15, Cell::ZERO),
        (10, 10, Cell::ZERO),
    ] {
        assert_eq!(map.street_runs_along(Cell::new(x, y)), way, "{x}, {y}");
    }
}

/// A courtyard is one block of calm however many blocks its building takes; a park is all of them.
#[test]
fn a_courtyard_counts_as_one_block_of_calm() {
    for (purpose, blocks) in [(BlockPurpose::Courtyard, 1), (BlockPurpose::Park, 2)] {
        let mut city = empty(&odd_streets(8));
        city.record_zone(Cell::ONE, CellRect::new(1, 1, 2, 1));
        city.record_zone_member(Cell::new(2, 1), Cell::ONE);
        city.plan_block(Cell::ONE, BlockPlan::of(purpose));
        assert_eq!(city.laid().calm_lot_blocks(Cell::new(2, 1)), blocks);
    }
}

#[test]
fn a_block_nothing_is_planned_for_began_as_housing() {
    let city = empty(&odd_streets(8));
    let start = city.laid().starting_purpose(Cell::ONE);
    assert_eq!(start, BlockPurpose::Residential);
}

#[test]
fn each_purpose_lays_its_own_ground_and_every_other_lays_spoiled() {
    use BlockPurpose as P;
    for (purpose, ground) in [
        (P::Park, TileType::Park),
        (P::Forest, TileType::Forest),
        (P::QuietSquare, TileType::QuietSquare),
        (P::Courtyard, TileType::Courtyard),
        (P::Residential, TileType::Spoiled),
        (P::Commercial, TileType::Spoiled),
        (P::Industrial, TileType::Spoiled),
        (P::Civic, TileType::Spoiled),
        (P::Requisitioned, TileType::Spoiled),
        (P::BoardedUp, TileType::Spoiled),
        (P::BurntOut, TileType::Spoiled),
        (P::BigBuilding, TileType::Spoiled),
    ] {
        assert_eq!(CityMap::open_tile_for(purpose), ground, "{purpose:?}");
    }
}

/// Her swings are in the park that is forced open, whatever else is planned before it.
#[test]
fn the_swing_park_is_the_block_whose_plan_is_forced_open() {
    let mut city = empty(&odd_streets(8));
    city.plan_block(Cell::ONE, BlockPlan::of(BlockPurpose::Park));
    assert_eq!(city.laid().swing_park(), None);
    let mut forced = BlockPlan::of(BlockPurpose::Park);
    forced.force_open_on(12);
    city.plan_block(Cell::new(2, 1), forced);
    assert_eq!(city.laid().swing_park(), Some(Cell::new(2, 1)));
}

/// Her home under a door on the street that runs across from junction (1, 1).
fn a_home_on_a_street() -> (CityDraft, Segment) {
    let (mut city, street) = between_two_regions(None);
    city.lay_home(CellRect::new(24, 12, 2, 2));
    (city, street)
}

#[test]
fn the_street_outside_her_door_is_in_her_region_unless_it_divides_two() {
    let (mut city, street) = a_home_on_a_street();
    assert_eq!(city.laid().home_street().key(), street.key());
    assert_eq!(city.laid().home_region(), -1, "two regions meet at it");
    let all_one = vec![0; StreetNetwork::node_total() as usize];
    city.record_junction_regions(&all_one);
    assert_eq!(city.laid().home_region(), 0);
    city.mark_street_absent(street.key());
    assert_eq!(city.laid().home_region(), -1);
}

#[test]
fn a_junction_that_no_region_has_answers_none() {
    let mut city = empty(&odd_streets(8));
    city.record_junction_regions(&[2]);
    let map = city.laid();
    assert_eq!(map.region_of_node(0), 2);
    assert_eq!(map.region_of_node(1), -1);
    assert_eq!(map.region_of_node(-1), -1);
}

#[test]
fn a_walls_end_is_the_one_recorded_or_the_one_asked_for_otherwise() {
    let lattice = odd_streets(8);
    let mut city = empty(&lattice);
    let recorded = Segment::new(&lattice, Cell::ONE, true).key();
    let other = Segment::new(&lattice, Cell::ONE, false).key();
    city.record_wall_ends(&[(recorded, false)].into_iter().collect());
    let map = city.laid();
    assert!(!map.wall_stands_at_a(recorded, true));
    assert!(!map.wall_stands_at_a(other, false));
    assert!(map.wall_stands_at_a(other, true));
}

#[test]
fn only_a_street_that_runs_up_the_main_roads_corridor_is_the_main_road() {
    let lattice = odd_streets(8);
    let mut city = odd_city();
    city.lay_main_road(1);
    let map = city.laid();
    assert!(map.is_main_road_segment(&Segment::new(&lattice, Cell::ONE, false)));
    assert!(!map.is_main_road_segment(&Segment::new(&lattice, Cell::ONE, true)));
    assert!(!map.is_main_road_segment(&Segment::new(&lattice, Cell::new(2, 1), false)));
}

/// An arrow aims at the middle of the sidewalk in front of the door; a city with no station has none to aim at.
#[test]
fn the_power_stations_door_is_the_middle_of_its_tiles() {
    let lattice = odd_streets(8);
    let mut city = odd_city();
    let map = city.laid();
    assert!(!map.has_power_station() && map.power_station_door_street().is_none());
    assert_eq!(map.power_station_blocks(), CellRect::default());
    assert_eq!(map.power_station_door_tiles(), CellRect::default());
    let street = Segment::new(&lattice, Cell::ONE, true);
    let across = CityMap::POWER_STATION_DOOR_TILES;
    let (blocks, door) = (CellRect::new(1, 1, 2, 1), CellRect::new(22, 20, across, 1));
    city.record_power_station(blocks, street.key(), door);
    let map = city.laid();
    assert!(map.has_power_station());
    assert_eq!(map.power_station_blocks(), blocks);
    assert_eq!(map.power_station_door_tiles(), door);
    let faced = map.power_station_door_street().map(Segment::key);
    assert_eq!(faced, Some(street.key()));
    assert_eq!(map.power_station_door_position(), Vec2::new(736.0, 656.0));
}

/// A block and the street beside it are fifteen tiles up the screen's streets and fourteen across them, 32 px each.
#[test]
fn a_tile_of_walk_is_the_mean_over_a_block_and_a_street_each_way() {
    let lattice = odd_streets(8);
    let city = CityDraft::new(&lattice, GroundRule::new(1.0, 1.0));
    assert_eq!(city.laid().mean_tile_of_walk(), 32.0);
}

#[test]
fn the_border_is_as_deep_as_a_blocks_longer_side() {
    for size in [Cell::new(8, 12), Cell::new(12, 8)] {
        let (city, _) = a_park(size);
        assert_eq!(city.laid().outside_depth(), 12);
    }
}

/// The number a lot's furniture is drawn from is the city's seed and its block's, the same on every day; one block of
/// open ground is one block's worth, whatever the block's shape; and a park with no playground has no piece of one.
#[test]
fn a_parks_furniture_is_one_blocks_worth_for_one_block() {
    let (mut city, ground) = a_park(Cell::new(8, 24));
    city.generated_from(7);
    let map = city.laid();
    let park = map.park_layout(Cell::ONE).expect("a park");
    let number = base::hash::hash_text("park_furniture:7:1:1");
    let one = ParkFurniture::new(park, number, 1.0, None);
    let furniture = map.park_furniture(Cell::ONE).expect("a park");
    assert_eq!(ground.area(), 192);
    assert_eq!(furniture.playground().map(|_| ()), None);
    assert_eq!(furniture.trees().len(), one.trees().len());
    assert_eq!(furniture.pictures(), one.pictures());
}

/// A fountain is twice as likely as a statue, a round bed or nothing.
#[test]
fn what_stands_in_the_middle_of_a_park_is_drawn_by_the_citys_seed() {
    let (mut city, _) = a_park(Cell::new(8, 8));
    let mut drawn: OrderedMap<String, i64> = OrderedMap::new();
    for seed in 0..500 {
        city.generated_from(seed);
        let park = city.laid().park_layout(Cell::ONE).expect("a park");
        let middle = park.middle().to_owned();
        let count = drawn.get(&middle).copied().unwrap_or(0);
        drawn.insert(middle, count + 1);
    }
    let of = |name: &str| drawn.get(&name.to_owned()).copied().unwrap_or(0);
    assert_eq!(drawn.len(), 4);
    assert!((170..230).contains(&of("fountain")), "{drawn:?}");
    for other in ["statue", "round_bed", ""] {
        assert!((70..130).contains(&of(other)), "{drawn:?}");
    }
}

/// Where two lots are as near, the one planned first is taken.
#[test]
fn of_two_lots_as_near_the_first_planned_is_named() {
    let mut city = empty(&odd_streets(8));
    let (left, right) = (Cell::ONE, Cell::new(2, 1));
    city.plan_block(right, BlockPlan::of(BlockPurpose::Park));
    city.plan_block(left, BlockPlan::of(BlockPurpose::Park));
    // The middles of the two blocks are at x = 832 and 1312, y = 768.
    let map = city.laid();
    assert_eq!(map.block_at(Vec2::new(1072.0, 768.0)), right);
    assert_eq!(map.block_at(Vec2::new(1071.0, 768.0)), left);
}

/// A courtyard's archway is paved as an alley and is none.
#[test]
fn a_through_alley_is_alley_ground_inside_an_alleys_lot() {
    let mut city = CityDraft::drawn(&odd_streets(8), &["a#a"]).expect("it is well drawn");
    city.add_alley(CellRect::new(0, 0, 2, 1));
    let map = city.laid();
    assert!(map.is_in_a_through_alley(Cell::new(0, 0)));
    assert!(!map.is_in_a_through_alley(Cell::new(1, 0)), "built over");
    assert!(!map.is_in_a_through_alley(Cell::new(2, 0)), "an archway");
    assert_eq!(map.alley_at(Cell::new(1, 0)), CellRect::new(0, 0, 2, 1));
    assert_eq!(map.alley_at(Cell::new(2, 0)), CellRect::default());
}

/// A field of a walk holds the steps to each tile, -1 where the walk never came and -2 where nobody may.
#[test]
fn a_tile_is_reached_where_the_walk_counted_it() {
    let city = CityDraft::drawn(&odd_streets(8), &["..."]).expect("it is well drawn");
    let map = city.laid();
    let field = [0, -1, -2];
    for (x, reached, distance) in [(0, true, 0), (1, false, -1), (2, false, -1), (3, false, -1)] {
        let tile = Cell::new(x, 0);
        assert_eq!(map.reaches(&field, tile), reached, "{x}");
        assert_eq!(map.distance_at(&field, tile), distance, "{x}");
    }
}

/// A car keeps to the street, a walker to anything that is no building.
#[test]
fn the_ground_lets_each_mover_by_what_stops_it() {
    let city = CityDraft::drawn(&odd_streets(8), &["=.,#"]).expect("it is well drawn");
    let map = city.laid();
    let lets = |layers: i64| [0, 1, 2, 3].map(|x| map.ground_lets(Cell::new(x, 0), layers));
    assert_eq!(lets(Mover::STREETS), [true, true, false, false]);
    assert_eq!(lets(Mover::GROUND), [true, true, true, false]);
    assert_eq!(lets(0), [true; 4]);
}

/// A scene that is a window on no city of its own shows the whole city as it is laid.
#[test]
fn a_scene_without_an_exterior_hides_nothing() {
    let mut city = CityDraft::drawn(&odd_streets(8), &["...."]).expect("it is well drawn");
    city.lay_a_scene(crate::AuthoredScene {
        window: CellRect::new(0, 0, 1, 1),
        ..crate::AuthoredScene::default()
    });
    assert_eq!(city.laid().laid_tile(Cell::new(3, 0)), TileType::Sidewalk);
    assert!(!city.laid().has_stretch() && !city.laid().in_stretch(Cell::ZERO));
}

/// What is read off the ground is read again once a tile or a street of it changes.
#[test]
fn a_calm_edge_is_made_anew_after_a_write() {
    let (mut city, ground) = a_park(Cell::new(8, 8));
    city.plan_block(Cell::ONE, BlockPlan::of(BlockPurpose::Park));
    city.repaint();
    let beside = ground.position - Cell::RIGHT;
    let edge = |city: &CityDraft| city.laid().calm_edge(Cell::ONE).expect("a park").clone();
    assert!(!edge(&city).frontage().contains(&beside));
    city.set_tile(beside, TileType::Sidewalk);
    assert!(edge(&city).frontage().contains(&beside));
    let streets = edge(&city).streets().to_vec();
    let gone = *streets.first().expect("a block has streets round it");
    city.mark_street_absent(gone);
    assert!(!edge(&city).streets().contains(&gone));
    city.restore_street(gone);
    assert!(city.laid().has_street(gone));
    assert!(edge(&city).streets().contains(&gone));
}

/// She does not come into a park over the footing of a statue.
#[test]
fn a_calm_edge_is_made_anew_once_a_post_stands_on_it() {
    let (mut city, ground) = a_park(Cell::new(8, 8));
    let beside = ground.position - Cell::RIGHT;
    city.set_tile(beside, TileType::Sidewalk);
    city.set_tile(ground.position, TileType::Park);
    let mut layout = city.laid().layout_of(Cell::ONE).expect("a park").copy();
    layout.carve_monument(CellRect::at(beside, Cell::ONE), Monument::Statue);
    city.carve_block(Cell::ONE, layout);
    let edge = |city: &CityDraft| city.laid().calm_edge(Cell::ONE).expect("a park").clone();
    assert!(edge(&city).frontage().contains(&beside));
    city.index_posts();
    assert!(!edge(&city).frontage().contains(&beside));
}

#[test]
fn the_chalk_marks_are_made_anew_after_a_write() {
    let rows = ["######", ".aaaa#", "######"];
    let mut city = CityDraft::drawn(&odd_streets(8), &rows).expect("it is well drawn");
    assert!(!city.laid().chalk_marks().tiles().is_empty());
    city.fill_rect(CellRect::new(1, 1, 4, 1), TileType::Building);
    assert!(city.laid().chalk_marks().tiles().is_empty());
}

/// With no wall recorded, the door of a street is at its far end unless that end is in the higher region.
#[test]
fn a_door_of_a_street_inside_one_region_stands_at_its_far_end() {
    let mut city = odd_city();
    let street = Segment::new(&odd_streets(8), Cell::ONE, true);
    let all_one = vec![0; StreetNetwork::node_total() as usize];
    city.record_junction_regions(&all_one);
    let unrecorded = city.laid().door_positions(&street);
    city.record_wall_ends(&[(street.key(), false)].into_iter().collect());
    assert_eq!(city.laid().door_positions(&street), unrecorded);
}

/// Two rows of sidewalk, an alley and a park behind them, of which a scene shows three tiles of the first row.
fn a_stretch_of_a_city() -> CityMap {
    let mut city = CityDraft::drawn(&odd_streets(8), &["......", "......", "aa,,##"])
        .expect("it is well drawn");
    let stretch = crate::Stretch {
        tiles: [1, 2, 3]
            .map(|x| (Cell::new(x, 0), TileType::Sidewalk))
            .into_iter()
            .collect(),
        ..crate::Stretch::default()
    };
    city.lay_a_scene(crate::AuthoredScene {
        stretch: Some(stretch),
        ..crate::AuthoredScene::default()
    });
    city.finish()
}

/// What a scene cuts off is there for whoever plans on the whole city, and the day is one for both.
#[test]
fn the_whole_city_is_read_past_a_scenes_edges_on_the_same_day() {
    let shown = a_stretch_of_a_city();
    let whole = shown.whole_city();
    let (inside, outside, alley) = (Cell::new(2, 0), Cell::new(2, 1), Cell::new(1, 2));
    let mut today = Today::new(&shown);
    let through_the_scene = CityNow {
        map: &shown,
        today: &today,
    };
    let through_the_city = CityNow {
        map: &whole,
        today: &today,
    };
    assert_eq!(through_the_scene.tile_at(outside), TileType::Building);
    assert_eq!(through_the_city.tile_at(outside), TileType::Sidewalk);
    assert!(through_the_scene.tiles_of_type(TileType::Alley).is_empty());
    assert_eq!(through_the_city.tiles_of_type(TileType::Alley).len(), 2);
    assert_eq!(through_the_scene.tiles_of_type(TileType::Sidewalk).len(), 3);
    assert_eq!(through_the_city.tile_types(), whole.laid_tiles());
    assert!(through_the_scene.is_cut_off(outside) && !through_the_city.is_cut_off(outside));
    assert!(shown.is_void(outside) && !whole.is_void(outside) && !shown.is_void(inside));
    assert!(!shown.is_walkable(outside) && whole.is_walkable(outside));
    assert!(!shown.is_open_to_sight(2, 1) && whole.is_open_to_sight(2, 1));
    assert!(!shown.is_street(outside) && whole.is_street(outside));
    assert!(shown.is_walkable(inside) && whole.is_walkable(inside));
    assert!(!shown.is_in_a_through_alley(alley) && whole.laid_tile(alley) == TileType::Alley);
    // It is still the scene's city: only its edges are off.
    assert!(whole.has_stretch() && whole.in_stretch(inside) && whole.scene().is_some());
    // What is stood on the day while the whole city is read stands in the scene.
    today.obstruct_tiles(crate::BodyOwner::Garbage(1), &[inside], false);
    let through_the_scene = CityNow {
        map: &shown,
        today: &today,
    };
    assert!(through_the_scene.is_obstructed(inside));
}

/// The chalk marks are kept once they are asked for. The scene's hide with its void, so the whole city works out its own.
#[test]
fn the_whole_city_keeps_no_chalk_marks_of_its_scene() {
    let shown = a_stretch_of_a_city();
    assert!(shown.chalk_marks().tiles().is_empty());
    let whole = shown.whole_city();
    assert!(!whole.chalk_marks().tiles().is_empty());
    assert!(shown.chalk_marks().tiles().is_empty());
}

/// A recipe's window is taken off as a stretch is.
#[test]
fn the_whole_city_has_no_window() {
    let mut city = CityDraft::drawn(&odd_streets(8), &["===="; 2]).expect("it is well drawn");
    city.lay_a_scene(crate::AuthoredScene {
        window: CellRect::new(0, 0, 2, 2),
        has_exterior: true,
        ..crate::AuthoredScene::default()
    });
    let shown = city.finish();
    let outside = Cell::new(3, 1);
    assert_eq!(shown.laid_tile(outside), TileType::Alley);
    assert!(shown.shows_a_part() && !shown.is_void(outside));
    let whole = shown.whole_city();
    assert_eq!(whole.laid_tile(outside), TileType::Road);
    assert!(whole.is_carriageway(outside) && !whole.shows_a_part());
}

/// A calm edge is read off the ground that is shown: a park nobody reaches in the scene is entered in the city.
#[test]
fn a_calm_edge_of_the_whole_city_is_not_the_scenes() {
    let (mut city, ground) = a_park(Cell::new(8, 8));
    let beside = ground.position - Cell::RIGHT;
    city.set_tile(beside, TileType::Sidewalk);
    city.set_tile(ground.position, TileType::Park);
    let stretch = crate::Stretch {
        tiles: [(Cell::ZERO, TileType::Sidewalk)].into_iter().collect(),
        ..crate::Stretch::default()
    };
    city.lay_a_scene(crate::AuthoredScene {
        stretch: Some(stretch),
        ..crate::AuthoredScene::default()
    });
    let shown = city.finish();
    let frontage = |map: &CityMap| {
        map.calm_edge(Cell::ONE)
            .expect("a park")
            .frontage()
            .to_vec()
    };
    assert!(!frontage(&shown).contains(&beside));
    assert!(frontage(&shown.whole_city()).contains(&beside));
}

/// The rules of the old `tests/test_precinct_posts.gd` that are the map's: no gap of a row is as wide as she is,
/// her walk and a figure's on foot join the two sides only round the row, and only the lattice the routes grow on
/// runs through it.
#[test]
fn nothing_walks_through_a_row_of_posts_but_round_it() {
    let mut city = odd_city();
    city.add_precinct(precinct(false));
    city.index_posts();
    let map = city.laid();
    let posts = map.post_positions();
    for pair in posts.windows(2).filter(|pair| pair[0].x() == pair[1].x()) {
        assert!(pair[0].distance_to(pair[1]) < 2.0 * base::tuning::PLAYER_BODY_RADIUS);
    }
    let post = Cell::new(20, 16);
    let today = crate::Today::new(map);
    let now = crate::CityNow { map, today: &today };
    assert!(
        !map.ground_lets(post, Mover::POSTS),
        "a figure on foot is stopped"
    );
    assert!(Mover::on_foot(8.0).is_blocked_by(Mover::POSTS));
    let (from, to) = (Cell::new(17, 16), Cell::new(23, 16));
    let field = now.walk_field(from, &Default::default());
    assert!(map.reaches(&field, to), "the two sides are joined");
    assert!(
        map.distance_at(&field, to) > i64::from(to.x - from.x) as _,
        "round the row"
    );
    let hers = crate::ReachabilityGrid::build(now, None);
    assert_eq!(hers.node_at(post), crate::ReachabilityGrid::NONE);
    let lattice = crate::ReachabilityGrid::build(now, Some(Mover::ground()));
    assert_ne!(lattice.node_at(post), crate::ReachabilityGrid::NONE);
}
