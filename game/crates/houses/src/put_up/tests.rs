//! Where the houses of a map stand and how each meets the ones round it, on a city laid by hand.

use super::{Listed, Standing, listed_in, put_up};
use crate::a_city::{ACity, BLOCK, DealtWindows, HOME, no_sizes};
use crate::house::Condition;
use crate::roof_units::TILE;
use base::{BlockPurpose, Cell, CellRect, Json, TileType};
use facts::CityMap;
use facts::map::city_map::PowerStation;

fn standing_on(map: &CityMap) -> Vec<Standing> {
    let mut windows = DealtWindows::default();
    put_up(map, map, &no_sizes(), &mut windows).expect("houses the old game would stand")
}

/// A house with its front on the street and one right behind it, whose front the first one's roof runs up.
fn back_to_back(purpose: BlockPurpose) -> Vec<Standing> {
    let mut city = ACity::new(7);
    city.is_a(BLOCK, purpose);
    let deep = city.block(BLOCK).size.y / 2;
    city.lot(BLOCK, (0, 0), (6, deep));
    city.lot(BLOCK, (0, deep), (6, deep));
    standing_on(&city.map())
}

#[test]
fn a_roof_runs_up_the_wall_of_the_house_right_behind_it() {
    let houses = back_to_back(BlockPurpose::Residential);
    let (behind, before) = (&houses[0], &houses[1]);
    let up = before.house.rows_up_the_wall_of(&behind.house, false);
    assert!(up > 0);
    assert_eq!(before.house.covers.goes_on, vec![up; 6]);
    // On tiles as wide as a column nothing is moved along a front.
    for one in &houses {
        assert!(one.house.covers.partly.is_empty() && one.house.covers.shifts.is_empty());
    }
    assert_eq!(before.house.covers.covered, vec![false; 6]);
    assert_eq!(behind.house.covers.covered, vec![true; 6]);
    assert_eq!(behind.house.covers.rows, vec![(up, up); 6]);
    assert_eq!(behind.house.covers.goes_on, vec![0; 6]);
    assert_eq!(behind.house.covers.seamless, vec![false; 6]);
}

#[test]
fn only_the_front_before_a_sidewalk_is_one_people_paste_on() {
    let houses = back_to_back(BlockPurpose::Residential);
    assert_eq!(houses[0].faces_a_sidewalk, vec![false; 6]);
    assert_eq!(houses[1].faces_a_sidewalk, vec![true; 6]);
}

#[test]
fn a_roof_reaches_over_the_sidewalk_behind_it_and_over_nothing_else() {
    let houses = back_to_back(BlockPurpose::Residential);
    let reach = houses[0].house.covers.reach.clone();
    assert!(reach[0] > 0.0 && reach.iter().all(|px| *px == reach[0]));
    assert_eq!(houses[1].house.covers.reach, vec![0.0; 6]);
}

#[test]
fn a_road_anywhere_behind_a_lot_takes_its_whole_reach() {
    let mut city = ACity::new(7);
    let lot = city.lot(BLOCK, (0, 0), (6, 6));
    city.lay(
        CellRect::new(lot.position.x + 5, lot.position.y - 1, 1, 1),
        TileType::Road,
    );
    let houses = standing_on(&city.map());
    assert_eq!(houses[0].house.covers.reach, vec![0.0; 6]);
}

#[test]
fn a_column_with_nothing_solid_that_has_a_roof_before_it_keeps_its_front() {
    let mut city = ACity::new(7);
    // The ground south of it is solid and nobody's lot.
    city.lot(BLOCK, (0, 0), (6, 6));
    let houses = standing_on(&city.map());
    assert_eq!(houses[0].house.covers.covered, vec![false; 6]);
    assert_eq!(houses[0].house.covers.rows, vec![(0, 0); 6]);
    // Nor does one with a way to walk before it.
    let mut city = ACity::new(7);
    let lot = city.lot(BLOCK, (0, 0), (6, 6));
    city.lay(
        CellRect::new(lot.position.x, lot.end().y, 6, 1),
        TileType::Sidewalk,
    );
    let houses = standing_on(&city.map());
    assert_eq!(houses[0].house.covers.rows, vec![(0, 0); 6]);
}

#[test]
fn a_wall_at_an_alley_is_told_so_column_by_column() {
    let mut city = ACity::new(7);
    let lot = city.lot(BLOCK, (0, 0), (6, 6));
    city.lay(
        CellRect::new(lot.position.x, lot.end().y, 2, 1),
        TileType::Alley,
    );
    let houses = standing_on(&city.map());
    let alley = &houses[0].house.covers.alley;
    assert_eq!(*alley, vec![true, true, false, false, false, false]);
}

#[test]
fn a_house_of_her_block_is_covered_by_none_and_the_same_on_every_seed() {
    let on_seed = |seed| {
        let mut city = ACity::new(seed);
        city.lot(HOME, (0, 0), (10, 5));
        city.lot(HOME, (0, 5), (10, 6));
        city.lot(BLOCK, (0, 0), (6, 6));
        standing_on(&city.map())
    };
    let (one, other) = (on_seed(1), on_seed(2));
    assert!(one[0].house.covers.covered.is_empty());
    assert_eq!(one[0].house.variant(), other[0].house.variant());
    assert_ne!(one[2].house.variant(), other[2].house.variant());
    assert!(one[0].house.is_on_her_block() && !one[2].house.is_on_her_block());
}

#[test]
fn her_house_is_the_one_her_door_stands_before_and_has_three_floors() {
    let mut city = ACity::new(1);
    let notch = city.facts.home_rect;
    let corner = city.block(HOME).position;
    let beside = notch.position.x - corner.x;
    let deep = notch.position.y - corner.y;
    city.lot(HOME, (0, 0), (beside, deep));
    city.lot(HOME, (beside, 0), (4, deep));
    let west = CellRect::new(notch.position.x - 2, notch.position.y, 2, 1);
    let east = CellRect::new(notch.end().x, notch.position.y, 2, 1);
    city.facts.front_yards = vec![west, east];
    let houses = standing_on(&city.map());
    assert!(!houses[0].house.is_hers() && houses[0].house.is_on_her_block());
    assert_eq!(houses[0].house.floors(), 1);
    assert!(houses[1].house.is_hers());
    assert_eq!(houses[1].house.floors(), 3);
    assert!(houses[2].house.is_a_yard() && houses[3].house.is_a_yard());
    assert_eq!(houses[2].house.size().y(), TILE);
}

#[test]
fn a_wall_gives_way_so_that_the_roof_keeps_three_rows() {
    let mut city = ACity::new(3);
    city.is_a(BLOCK, BlockPurpose::Civic);
    city.lot(BLOCK, (0, 0), (4, 5));
    city.lot(BLOCK, (4, 0), (4, 12));
    let houses = standing_on(&city.map());
    assert_eq!(
        (houses[0].house.floors(), houses[0].house.roof_rows()),
        (1, 3)
    );
    assert_eq!(houses[1].house.floors(), 3);
}

#[test]
fn the_pieces_of_a_courtyard_are_one_house() {
    let mut city = ACity::new(7);
    city.is_a(BLOCK, BlockPurpose::Courtyard);
    city.facts
        .block_layouts
        .insert(BLOCK, facts::map::blocks::BlockLayout::new());
    city.lot(BLOCK, (0, 0), (6, 6));
    city.lot(BLOCK, (0, 6), (6, 6));
    let other = Cell::new(2, 1);
    city.lot(other, (0, 0), (6, 6));
    let houses = standing_on(&city.map());
    assert_eq!(houses[0].piece_of, Some(0));
    assert_eq!(houses[1].piece_of, Some(0));
    assert_eq!(houses[2].piece_of, None);
    assert_eq!(houses[0].house.tint, Some(houses[0].house.variant()));
    assert_eq!(houses[1].house.tint, houses[0].house.tint);
    assert_eq!(houses[2].house.tint, None);
    // The roof of the one before goes on into the other's all the way, with no seam.
    assert_eq!(houses[0].house.covers.seamless, vec![true; 6]);
    let whole_wall = houses[0].house.wall_rows();
    assert_eq!(houses[1].house.covers.goes_on, vec![whole_wall; 6]);
}

#[test]
fn a_house_is_dealt_its_windows_after_the_one_wall_to_wall_on_its_west() {
    let mut city = ACity::new(7);
    // Listed from the east.
    city.lot(BLOCK, (6, 0), (4, 6));
    city.lot(BLOCK, (0, 0), (6, 6));
    let map = city.map();
    let kind = rows::room_moves::Kind::Light;
    let mut windows = DealtWindows {
        moves: vec![(Cell::new(2, 1), kind)],
        ..DealtWindows::default()
    };
    put_up(&map, &map, &no_sizes(), &mut windows).expect("houses the old game would stand");
    let order: Vec<u32> = windows.asked.iter().map(|(house, _)| *house).collect();
    assert_eq!(order, vec![1, 0]);
    // The western one has three bays, and the window that moves is in its last.
    assert_eq!(windows.asked[1].1.to_the_west, vec![(1, kind)]);
    assert!(windows.asked[0].1.to_the_west.is_empty());
}

#[test]
fn a_scene_stands_its_own_house_as_its_file_lists_it() {
    let mut city = ACity::new(7);
    city.lot(BLOCK, (0, 0), (6, 6));
    let lot = city.lot(BLOCK, (0, 6), (6, 6));
    let ground = lot.grow(2);
    city.show_alone(
        ground,
        lot,
        r#"{"district": "commercial", "variant": 41, "height": 2, "condition": "burnt"}"#,
    );
    let map = city.map();
    let houses = put_up(
        &map,
        &map.whole_city(),
        &no_sizes(),
        &mut DealtWindows::default(),
    )
    .expect("words of a recipe");
    assert_eq!(houses.len(), 1);
    assert_eq!(houses[0].house.lot, lot);
    assert_eq!(houses[0].listed_condition, Some(Condition::Burnt));
    assert_eq!(houses[0].house.variant(), 41);
    assert_eq!(houses[0].house.wall_rows(), 2);
    // Its roof still runs up the wall of the house behind, which the scene does not show.
    assert_eq!(houses[0].house.covers.goes_on, vec![2; 6]);
}

/// The station's mass of two blocks and the street between, with its door this many tiles from its west end.
fn a_station(door_at: i32) -> (ACity, CellRect) {
    let mut city = ACity::new(7);
    let blocks = CellRect::new(1, 1, 2, 1);
    let mass = city.lattice.blocks_rect(blocks);
    city.lay(mass, TileType::Building);
    city.is_a(BLOCK, BlockPurpose::BigBuilding);
    city.facts.building_lots.push(mass);
    city.facts.power_station = Some(PowerStation {
        blocks,
        door_street: base::StreetId {
            junction: Cell::ZERO,
            runs_up: false,
        },
        door: CellRect::new(mass.position.x + door_at, mass.end().y, 2, 1),
    });
    (city, mass)
}

#[test]
fn the_power_stations_yard_is_the_block_its_door_is_not_on() {
    let block = ACity::new(7).block(BLOCK).size.x;
    let wide = a_station(0).1.size.x;
    // The door in the eastern block, from its first tile on, leaves the yard the western one.
    for door_at in [block, wide - block + 2] {
        let (city, mass) = a_station(door_at);
        let map = city.map();
        let houses = standing_on(&map);
        let station = &houses[0].house;
        assert!(station.is_the_power_station());
        assert_eq!(station.hall(), i64::from(block)..station.columns());
        let door = map.grid().rect_of(map.power_station_door_tiles());
        assert_eq!(
            map.power_station_door_tiles().position.x,
            mass.position.x + door_at
        );
        assert!((station.ways_in()[0] - door.center().x()).abs() < TILE);
    }
    // And one in the western block leaves it the eastern one.
    for door_at in [2, block - 1] {
        let (city, _) = a_station(door_at);
        let houses = standing_on(&city.map());
        let station = &houses[0].house;
        assert_eq!(station.hall(), 0..station.columns() - i64::from(block));
    }
}

#[test]
fn no_other_house_is_the_power_station() {
    let (mut city, mass) = a_station(2);
    city.facts.building_lots.push(CellRect::new(
        mass.position.x,
        mass.position.y - 8,
        mass.size.x,
        6,
    ));
    let houses = standing_on(&city.map());
    assert!(houses[0].house.is_the_power_station() && !houses[1].house.is_the_power_station());
}

/// A wall right behind the power station is covered over its hall and keeps its front over its yard, where no roof
/// stands to run up it.
#[test]
fn the_stations_hall_alone_covers_the_wall_behind_it() {
    let mut city = ACity::new(7);
    let blocks = CellRect::new(1, 2, 2, 1);
    let mass = city.lattice.blocks_rect(blocks);
    city.lay(mass, TileType::Building);
    let under = Cell::new(1, 2);
    city.is_a(under, BlockPurpose::BigBuilding);
    let block = city.block(under).size.x;
    let door = CellRect::new(mass.end().x - block + 2, mass.end().y, 2, 1);
    city.facts.building_lots.push(mass);
    city.facts.power_station = Some(PowerStation {
        blocks,
        door_street: base::StreetId {
            junction: Cell::ZERO,
            runs_up: false,
        },
        door,
    });
    // Two walls right north of it, one over the yard and one over the hall.
    let north = mass.position.y - 6;
    for x in [mass.position.x, mass.end().x - 4] {
        city.facts.building_lots.push(CellRect::new(x, north, 4, 6));
    }
    let houses = standing_on(&city.map());
    let (station, yard, hall) = (&houses[0].house, &houses[1].house, &houses[2].house);
    assert_eq!(yard.covers.covered, vec![false; 4]);
    assert_eq!(hall.covers.covered, vec![true; 4]);
    let up = station.rows_up_the_wall_of(hall, false);
    let goes_on = |column: i64| station.covers.goes_on[column as usize];
    assert!(station.hall().contains(&(station.columns() - 1)));
    assert_eq!(goes_on(station.columns() - 1), up);
    assert!((0..station.hall().start).all(|column| goes_on(column) == 0));
    // A house south of the yard ends with its lot: no wall of the station stands behind it.
    assert!(
        station
            .covers
            .covered
            .iter()
            .take(4)
            .all(|covered| !covered)
    );
}

/// Each district builds houses of its own heights, a civic one three floors where the lot is deep enough for them and
/// three rows of roof.
#[test]
fn each_district_builds_its_own_heights() {
    let heights = |purpose, deep| {
        let mut all: Vec<i64> = (0..40)
            .flat_map(|seed| {
                let mut city = ACity::new(seed);
                city.is_a(BLOCK, purpose);
                city.lot(BLOCK, (0, 0), (4, deep));
                let houses = standing_on(&city.map());
                [houses[0].house.floors()]
            })
            .collect();
        all.sort_unstable();
        all.dedup();
        all
    };
    assert_eq!(heights(BlockPurpose::Residential, 14), [2, 3]);
    assert_eq!(heights(BlockPurpose::Commercial, 14), [2, 3]);
    assert_eq!(heights(BlockPurpose::Industrial, 14), [1, 2]);
    assert_eq!(heights(BlockPurpose::Civic, 14), [3]);
    assert_eq!(heights(BlockPurpose::BoardedUp, 14), [1]);
    assert_eq!(heights(BlockPurpose::Civic, 6), [1]);
    assert_eq!(heights(BlockPurpose::Civic, 7), [2]);
    // A big building is higher than any other, since it is what one finds the way by.
    assert_eq!(heights(BlockPurpose::BigBuilding, 24), [5, 6]);
    assert_eq!(heights(BlockPurpose::Courtyard, 14), [2, 3]);
}

/// A lot of three rows has one floor under its roof.
#[test]
fn a_lot_of_three_rows_has_a_floor_and_a_roof() {
    let mut city = ACity::new(3);
    city.lot(BLOCK, (0, 0), (4, 3));
    let house = &standing_on(&city.map())[0].house;
    assert_eq!((house.floors(), house.roof_rows()), (1, 1));
}

/// A house behind one with fewer floors is covered as high as the lower one's wall alone, with a seam between the two.
#[test]
fn a_lower_house_in_front_covers_a_wall_as_high_as_its_own() {
    let mut city = ACity::new(7);
    city.lot(BLOCK, (0, 0), (6, 7));
    city.lot(BLOCK, (0, 7), (6, 5));
    let houses = standing_on(&city.map());
    let (behind, before) = (&houses[0].house, &houses[1].house);
    assert!(behind.floors() > before.floors());
    let own = before.floors() * 2;
    assert!(own < behind.wall_rows());
    assert_eq!(behind.covers.rows, vec![(own, own); 6]);
    assert_eq!(before.covers.goes_on, vec![own; 6]);
    assert_eq!(behind.covers.seamless, vec![false; 6]);
}

fn read(entry: &str) -> Result<Listed, &'static str> {
    Listed::read(&Json::parse(entry).expect("the test's own words"))
}

/// An entry as `scene-recipes/task-10-neighbor.json` has it, under every word a district has.
#[test]
fn a_scene_names_a_district_by_the_old_enums_word_in_small_letters() {
    for (word, purpose) in [
        ("park", BlockPurpose::Park),
        ("forest", BlockPurpose::Forest),
        ("quiet_square", BlockPurpose::QuietSquare),
        ("courtyard", BlockPurpose::Courtyard),
        ("residential", BlockPurpose::Residential),
        ("commercial", BlockPurpose::Commercial),
        ("industrial", BlockPurpose::Industrial),
        ("civic", BlockPurpose::Civic),
        ("requisitioned", BlockPurpose::Requisitioned),
        ("boarded_up", BlockPurpose::BoardedUp),
        ("burnt_out", BlockPurpose::BurntOut),
        ("big_building", BlockPurpose::BigBuilding),
    ] {
        let entry = format!(
            r#"{{"district": "{word}", "variant": 3989483203, "height": 4, "condition": "lived_in"}}"#
        );
        let listed = Listed {
            district: purpose,
            variant: 3_989_483_203,
            rows: 4,
            condition: Condition::LivedIn,
        };
        assert_eq!(read(&entry), Ok(listed), "{word}");
    }
}

#[test]
fn a_scene_that_lists_a_house_the_old_reader_would_refuse_is_refused() {
    let entry = |district: &str, variant: &str, height: &str, condition: &str| {
        format!(
            r#"{{"district": {district}, "variant": {variant}, "height": {height}, "condition": {condition}}}"#
        )
    };
    let (house, burnt) = (r#""residential""#, r#""burnt""#);
    // Her front yards are one tile high.
    assert!(read(&entry(house, "7", "1", burnt)).is_ok());
    for unread in [
        entry(r#""Residential""#, "7", "4", burnt),
        entry("4", "7", "4", burnt),
        entry(house, "7", "4", r#""gutted""#),
        entry(house, "7", "4", "2"),
        entry(house, "7.5", "4", burnt),
        entry(house, r#""7""#, "4", burnt),
        entry(house, "7", "4.5", burnt),
        entry(house, "7", "0", burnt),
        r#"{"variant": 7, "height": 4, "condition": "burnt"}"#.to_owned(),
        r#"{"district": "civic", "height": 4, "condition": "burnt"}"#.to_owned(),
        r#"{"district": "civic", "variant": 7, "condition": "burnt"}"#.to_owned(),
        r#"{"district": "civic", "variant": 7, "height": 4}"#.to_owned(),
    ] {
        let why = read(&unread).expect_err(&unread);
        assert!(why.contains("requires lot [x,y,w,h], a district"), "{why}");
    }
    let why = read(&entry(house, "7", "3", burnt)).expect_err("a floor and a half");
    assert!(why.contains("a height is whole floors of 2 tiles"), "{why}");
}

/// The whole scene is refused, with a line for each house that cannot be read, and a city lists nothing.
#[test]
fn one_house_that_cannot_be_read_refuses_the_scene() {
    let mut city = ACity::new(7);
    let lot = city.lot(BLOCK, (0, 0), (6, 6));
    city.show_alone(
        lot.grow(2),
        lot,
        r#"{"district": "residential", "variant": 1, "height": 4, "condition": "gutted"}"#,
    );
    let map = city.map();
    let refused = put_up(&map, &map, &no_sizes(), &mut DealtWindows::default());
    assert_eq!(refused.map(|_| ()), Err(vec![super::NO_SUCH_HOUSE]));
    assert_eq!(listed_in(&ACity::new(7).map()), Ok(Vec::new()));
}

/// A shop's door is a way in of its own, beside the door to the homes over it, so a house shows which district it was
/// stood in: the scene's, whatever its block is.
#[test]
fn a_scenes_listed_district_shapes_the_front() {
    let ways_in = |district: &str| {
        let mut city = ACity::new(7);
        let lot = city.lot(BLOCK, (0, 0), (6, 6));
        let listed = format!(
            r#"{{"district": "{district}", "variant": 41, "height": 4, "condition": "lived_in"}}"#
        );
        city.show_alone(lot.grow(2), lot, &listed);
        standing_on(&city.map())[0].house.ways_in().len()
    };
    assert_eq!((ways_in("residential"), ways_in("commercial")), (1, 2));
}

/// A scene that shows a window of its city stands the houses that lie in it whole, and no other.
#[test]
fn a_window_scene_stands_the_houses_inside_it() {
    let mut city = ACity::new(7);
    let inside = city.lot(BLOCK, (0, 0), (6, 6));
    city.lot(BLOCK, (4, 6), (6, 6));
    city.show_a_window(CellRect::new(inside.position.x, inside.position.y, 8, 12));
    let map = city.map();
    let houses = standing_on(&map);
    assert_eq!(houses.len(), 1);
    assert_eq!(houses[0].house.lot, inside);
}

/// A courtyard's pieces wear the color of its first, also where a window leaves that one out of the picture.
#[test]
fn a_courtyards_color_is_its_first_pieces_wherever_the_window_is() {
    let yard = |shows_the_second_alone: bool| {
        let mut city = ACity::new(7);
        city.is_a(BLOCK, BlockPurpose::Courtyard);
        city.facts
            .block_layouts
            .insert(BLOCK, facts::map::blocks::BlockLayout::new());
        city.lot(BLOCK, (0, 0), (6, 6));
        let second = city.lot(BLOCK, (0, 6), (6, 6));
        if shows_the_second_alone {
            city.show_a_window(second);
        }
        standing_on(&city.map())
    };
    let (shown, whole) = (yard(true), yard(false));
    assert_eq!(shown.len(), 1);
    assert_eq!(shown[0].house.tint, Some(whole[0].house.variant()));
}

/// On streets whose tiles are wider than a column, one column stands over two of them: it is covered where both have a
/// roof before them, and where one has, it says how far to move to stand clear of it. An alley under either makes it a
/// plain wall, and anything but sidewalk behind either takes the roof's reach there.
#[test]
fn a_column_over_two_of_the_streets_wider_tiles_answers_for_both() {
    let asked = |front: Option<(i32, i32)>, at_its_foot: TileType, behind: TileType| {
        let mut city = ACity::sized(7, &uneven());
        let block = city.block(BLOCK);
        // Eight tiles from two before the block's end on into the street.
        let lot = city.lot(BLOCK, (block.size.x - 2, 2), (8, 4));
        city.lay(lot, TileType::Building);
        let map = city.map();
        // The column of the front from 96 px on lies over the lot's third and fourth tile.
        let tiles = map.grid().columns();
        let west = tiles.start_of(i64::from(lot.position.x));
        let edge = tiles.start_of(i64::from(lot.position.x) + 3);
        assert_eq!(edge - west, 104.0);
        let mut city = ACity::sized(7, &uneven());
        city.lot(BLOCK, (block.size.x - 2, 2), (8, 4));
        city.lay(lot, TileType::Building);
        let south = CellRect::new(lot.position.x + 3, lot.end().y, 1, 1);
        city.lay(south, at_its_foot);
        city.lay(
            CellRect::new(lot.position.x + 3, lot.position.y - 1, 1, 1),
            behind,
        );
        if let Some((from, wide)) = front {
            let front = CellRect::new(lot.position.x + from, lot.end().y, wide, 4);
            city.lay(front, TileType::Building);
            city.facts.building_lots.push(front);
        }
        let houses = standing_on(&city.map());
        houses[0].house.covers.clone()
    };
    let partly = |covers: &crate::house::Covers| {
        let found = covers.partly.iter().find(|(column, _)| *column == 3);
        found.map(|(_, shift)| *shift)
    };
    // A roof before the eastern of the two tiles alone: the column moves west of it, and before the western one, east.
    let east = asked(Some((3, 5)), TileType::Building, TileType::Sidewalk);
    assert!(!east.covered[3] && east.covered[4]);
    assert_eq!(partly(&east), Some(-24.0));
    let west = asked(Some((0, 3)), TileType::Sidewalk, TileType::Sidewalk);
    assert!(!west.covered[3] && west.covered[2]);
    assert_eq!(partly(&west), Some(8.0));
    // Before both it is covered, and moves nowhere.
    let both = asked(Some((0, 8)), TileType::Building, TileType::Sidewalk);
    assert!(both.covered[3] && partly(&both).is_none());
    let bare = asked(None, TileType::Sidewalk, TileType::Sidewalk);
    assert!(!bare.alley[3] && bare.reach[3] > 0.0);
    let alley = asked(None, TileType::Alley, TileType::Sidewalk);
    assert!(alley.alley[3] && !alley.alley[2]);
    let park = asked(None, TileType::Sidewalk, TileType::Park);
    assert!(park.reach[3] == 0.0 && park.reach[2] > 0.0);
}

fn uneven() -> base::OrderedMap<String, String> {
    let mut asked = base::OrderedMap::new();
    asked.insert("streets-up".to_owned(), "80,128".to_owned());
    asked
}

/// A house's height goes by how many rows of 32 px its lot is deep, to the nearest whole one.
#[test]
fn a_lot_of_tiles_lower_than_a_column_is_counted_in_rows_of_32_px() {
    let floors = |deep| {
        let mut asked = base::OrderedMap::new();
        asked.insert("tile".to_owned(), "32x28".to_owned());
        let mut city = ACity::sized(3, &asked);
        city.is_a(BLOCK, BlockPurpose::Civic);
        city.lot(BLOCK, (0, 0), (4, deep));
        standing_on(&city.map())[0].house.floors()
    };
    // Nine tiles of 28 px are 7.9 rows, and ten are 8.75.
    assert_eq!((floors(9), floors(10)), (2, 3));
}
