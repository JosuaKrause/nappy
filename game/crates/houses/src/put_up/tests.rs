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

#[test]
fn the_power_stations_yard_is_the_block_its_door_is_not_on() {
    let mut city = ACity::new(7);
    let blocks = CellRect::new(1, 1, 2, 1);
    let mass = city.lattice.blocks_rect(blocks);
    city.lay(mass, TileType::Building);
    city.is_a(BLOCK, BlockPurpose::BigBuilding);
    let block = city.block(BLOCK).size.x;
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
    let map = city.map();
    let houses = standing_on(&map);
    let hall = houses[0].house.hall();
    assert!(houses[0].house.is_the_power_station());
    assert_eq!(hall.start, i64::from(block));
    assert_eq!(hall.end, houses[0].house.columns());
    let door_middle = map.grid().rect_of(door).center().x();
    assert!((houses[0].house.ways_in()[0] - door_middle).abs() < TILE);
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
