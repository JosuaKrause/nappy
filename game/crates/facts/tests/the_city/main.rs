//! The city's map beside the old game's: cities it made and wrote, read here, and asked what it was asked, to the bit. The
//! questions are those of `game/recordings/facts/city_questions.gd`, in the same order.

#[allow(
    dead_code,
    reason = "the reader is written for `base`, which asks more kinds of answers"
)]
#[path = "../../../base/tests/old_game/asking.rs"]
mod asking;

use asking::{Answers, Asking, Inputs};
use base::{
    Cell, CellRect, CitySizes, Json, OrderedMap, OrderedSet, StreetId, StreetLattice, TileType,
    Vec2, tuning,
};
use facts::record::Recorded;
use facts::{BodyOwner, CityMap, CityNow, Mover, Segment, StreetNetwork, Today, WorldMap};
use std::path::PathBuf;

/// The sizes of the cities whose streets have tiles of another size than their blocks: `UNEVEN` of `cities.gd`.
const UNEVEN: [(&str, &str); 3] = [
    ("block", "10x10"),
    ("streets-up", "80,128"),
    ("streets-across", "72,96"),
];

struct City {
    seed: i64,
    map: CityMap,
    file: Json,
}

/// The cities the old game wrote, by the list it left.
fn cities() -> Vec<City> {
    let folder = std::env::var_os("OLD_GAME_ANSWERS").map_or_else(
        || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("tests/old_game/answers"),
        PathBuf::from,
    );
    let read = |name: &str| {
        let path = folder.join(name);
        std::fs::read_to_string(&path).unwrap_or_else(|why| panic!("{}: {why}", path.display()))
    };
    read("cities.list")
        .lines()
        .map(|line| {
            let (seed, sizes) = line.split_once(' ').expect("a seed and its sizes");
            let asked: OrderedMap<String, String> = UNEVEN
                .iter()
                .filter(|_| sizes == "uneven")
                .map(|(name, said)| (name.to_string(), said.to_string()))
                .collect();
            let lattice = StreetLattice::new(&CitySizes::read(&asked), None);
            let text = read(&format!("city-{seed}.json"));
            let file = Json::parse(&text).unwrap_or_else(|why| panic!("{seed}: {why:?}"));
            let value = file.get("value").expect("a file holds a value").clone();
            let map = CityMap::of_a_file(&value, &lattice, &lattice.ground_rule())
                .unwrap_or_else(|why| panic!("{seed}: {} {}", why.at, why.why));
            City {
                seed: seed.parse().expect("a seed is a number"),
                map,
                file: value,
            }
        })
        .collect()
}

#[test]
fn a_city_comes_back_as_it_was_read() {
    for city in cities() {
        let written = Json::parse(&city.map.to_json().write("", false)).expect("it writes JSON");
        let old = city.file.as_record().expect("a record");
        let new = written.as_record().expect("a record");
        for (name, value) in old.iter() {
            assert!(
                new.get(name) == Some(value),
                "{} of {} came back otherwise",
                name,
                city.seed
            );
        }
        assert_eq!(old.len(), new.len());
    }
}

#[test]
fn a_city_answers_as_the_old_game_does() {
    let mut asking = Asking::of("cities");
    for city in cities() {
        let map = &city.map;
        let mut ask = |name: &str, question: &dyn Fn(&mut Inputs, &mut Answers)| {
            asking.ask(&format!("{name} {}", city.seed), question);
        };
        let mut today = Today::new(map);
        let now = CityNow { map, today: &today };
        ask("the whole city", &|_, o| whole(o, &now));
        ask("a tile", &|i, o| tile(i, o, &now));
        ask("a block", &|i, o| block(i, o, map));
        ask("a park", &|_, o| park(o, map));
        ask("a calm edge", &|_, o| calm_edge(o, map));
        ask("a street", &|i, o| street(i, o, map));
        ask("a kind of street", &|i, o| kind(i, o, map));
        ask("a place", &|i, o| place(i, o, &now));
        ask("a body on the main road", &|i, o| body(i, o, map));
        ask("a wall between", &|i, o| wall(i, o, &now));
        ask("a line", &|i, o| line(i, o, &now));
        fill_the_day(&mut today, map, city.seed);
        let now = CityNow { map, today: &today };
        ask("a line today", &|i, o| line(i, o, &now));
        ask("a tile today", &|i, o| tile_today(i, o, &now));
        ask("the ground today", &|_, o| ground_today(o, &now));
    }
    asking.finish();
}

/// The old game's map was painted for day 13 before these were asked; here it is the map of the first day.
#[test]
fn no_later_day_moves_what_the_map_says_of_the_ground() {
    let mut asking = Asking::of("cities-later");
    for city in cities() {
        let today = Today::new(&city.map);
        let now = CityNow {
            map: &city.map,
            today: &today,
        };
        asking.ask(&format!("a tile {}", city.seed), |i, o| tile(i, o, &now));
        asking.ask(&format!("a wall between {}", city.seed), |i, o| {
            wall(i, o, &now)
        });
    }
    asking.finish();
}

fn cells<'a>(o: &mut Answers, tiles: impl ExactSizeIterator<Item = &'a Cell>) {
    o.whole(tiles.len() as i64);
    for tile in tiles {
        o.cell(*tile);
    }
}

fn cell_rect(o: &mut Answers, rect: CellRect) {
    o.cell(rect.position);
    o.cell(rect.size);
}

fn key(o: &mut Answers, segment: Option<&Segment>) {
    let nowhere = Cell::new(-99, -99);
    match segment.map(Segment::key) {
        Some(StreetId { junction, runs_up }) => {
            o.cell(junction);
            o.whole(runs_up.into());
        }
        None => {
            o.cell(nowhere);
            o.whole(-99);
        }
    }
}

fn whole(o: &mut Answers, now: &CityNow) {
    let map = now.map;
    o.whole(map.city_seed());
    o.place(now.world_size());
    key(o, Some(map.home_street()));
    o.whole(map.home_region());
    o.cell(map.home_tile());
    o.place(map.home_world_position());
    o.place(map.doorstep_world_position());
    cells(o, map.doorstep_tiles().iter());
    o.place(map.stepping_out_position());
    o.yes(map.has_power_station());
    key(o, map.power_station_door_street());
    o.place(map.power_station_door_position());
    o.number(map.mean_tile_of_walk());
    o.whole(map.outside_depth());
    o.whole(map.least_building_rows());
    o.cell(map.swing_park().unwrap_or(Cell::new(-1, -1)));
    o.places(&map.post_positions());
    cells(o, map.post_tiles().iter());
    o.places(&map.possible_door_points());
    for segment in map.boundary_segments() {
        key(o, Some(segment));
    }
    for segment in map.street_segments() {
        key(o, Some(&segment));
    }
    for node in -1..=StreetNetwork::node_total() {
        o.whole(map.region_of_node(node));
    }
    for kind in [TileType::Alley, TileType::Crossing, TileType::Home] {
        cells(o, map.laid_tiles_of_type(kind).iter());
    }
}

fn any_tile(i: &mut Inputs, map: &CityMap) -> Cell {
    let size = map.size_in_tiles();
    let x = i.whole(-3, i64::from(size.x) + 2) as i32;
    Cell::new(x, i.whole(-3, i64::from(size.y) + 2) as i32)
}

fn tile(i: &mut Inputs, o: &mut Answers, now: &CityNow) {
    let map = now.map;
    let tile = any_tile(i, map);
    o.yes(now.in_bounds(tile));
    o.yes(map.is_walkable(tile));
    o.yes(map.is_street(tile));
    o.yes(map.is_carriageway(tile));
    o.yes(map.is_crossing(tile));
    o.yes(now.is_open_to_sight(tile.x.into(), tile.y.into()));
    o.cell(map.sidewalk_inward(tile));
    o.cell(map.corridor_offsets(tile));
    o.cell(map.street_runs_along(tile));
    o.cell(map.junction_box_at(tile));
    cell_rect(o, map.alley_at(tile));
    cell_rect(o, map.lot_at(tile));
    o.yes(map.is_in_a_through_alley(tile));
    o.yes(map.is_on_home_block(tile));
    o.whole(map.street_kind_at(true, tile) as i64);
    o.whole(map.street_kind_at(false, tile) as i64);
    o.yes(map.is_driveable_at(true, tile));
    o.yes(map.is_driveable_at(false, tile));
    o.number(now.road_px_at(tile));
    o.place(now.tile_to_world(tile));
    for layers in [
        Mover::GROUND,
        Mover::POSTS,
        Mover::STREETS,
        Mover::GROUND | Mover::POSTS | Mover::STREETS,
    ] {
        o.yes(now.ground_lets(tile, layers));
    }
}

fn block(i: &mut Inputs, o: &mut Answers, map: &CityMap) {
    let block = i.cell(-1, 11);
    cell_rect(o, map.calm_area_rect(block));
    o.cell(map.anchor_of(block));
    cell_rect(o, map.lot_blocks(block));
    o.whole(map.calm_lot_blocks(block));
    cell_rect(o, map.lot_rect(block));
    o.whole(map.starting_purpose(block) as i64);
    o.yes(map.has_plan_for(block));
    o.yes(map.layout_of(block).is_some());
    cells(o, map.perimeter_tiles(block).iter());
    o.place(map.swing_position(block));
}

fn park(o: &mut Answers, map: &CityMap) {
    for block in map.blocks_with_layouts() {
        let park = map.park_layout(block);
        o.yes(park.is_some());
        let Some(park) = park else { continue };
        cell_rect(o, park.playground());
        o.text(park.middle());
        o.rect(park.way_in());
        o.place(park.paths().meets());
        let furniture = map.park_furniture(block).expect("a park is furnished");
        o.yes(furniture.playground().is_some());
        o.whole(furniture.benches().len() as i64);
        o.whole(furniture.solids().len() as i64);
        for thing in furniture.solids() {
            o.place(thing.at());
        }
    }
}

fn calm_edge(o: &mut Answers, map: &CityMap) {
    for block in map.blocks_with_layouts() {
        if let Some(edge) = map.calm_edge(block) {
            cells(o, edge.cells().iter());
            cells(o, edge.frontage().iter());
        }
    }
}

fn street(i: &mut Inputs, o: &mut Answers, map: &CityMap) {
    let segment = &i.one_of(map.street_network().segments());
    key(o, Some(segment));
    o.yes(map.has_street(segment.key()));
    o.yes(map.is_hard_blocker(segment.key()));
    o.yes(map.is_main_road_segment(segment));
    o.yes(map.is_a_precinct(segment));
    o.whole(map.ground_region_of(segment).unwrap_or(-1));
    o.yes(map.wall_stands_at_a(segment.key(), i.yes()));
    o.places(&map.door_positions(segment));
}

fn kind(i: &mut Inputs, o: &mut Answers, map: &CityMap) {
    let vertical = i.yes();
    let index = i.whole(-1, 12);
    let along = i.whole(-3, 220);
    o.whole(map.street_kind(vertical, index, along) as i64);
    o.yes(map.is_driveable(vertical, index, along));
    o.yes(map.is_main_road(vertical, index));
}

fn place(i: &mut Inputs, o: &mut Answers, now: &CityNow) {
    let place = i.ground();
    let tile = now.world_to_tile(place);
    o.cell(tile);
    o.cell(now.map.block_at(place));
    o.cell(now.map.lot_holding(place));
    o.rect(now.tile_rect_to_world(CellRect::at(tile, i.cell(0, 9))));
}

fn body(i: &mut Inputs, o: &mut Answers, map: &CityMap) {
    let left = map.lattice().up().start_of(map.main_road_corridor());
    let x = (left + i.whole(-6, 12)) as i32;
    let y = i.whole(0, i64::from(map.size_in_tiles().y) - 1) as i32;
    let tiles: Vec<Cell> = (0..i.whole(0, 4) as i32)
        .map(|step| Cell::new(x + step, y))
        .collect();
    o.yes(map.main_road_has_any_of(&tiles));
}

fn ends(i: &mut Inputs, now: &CityNow) -> (Vec2, Vec2) {
    let tile = any_tile(i, now.map);
    let start = now.grid().start_of(tile);
    let (mut x, mut y) = (start.x(), start.y());
    if i.yes() {
        x += i.between(0.0, 32.0);
    }
    if i.yes() {
        y += i.between(0.0, 32.0);
    }
    let from = Vec2::new(x, y);
    if i.whole(0, 3) == 0 {
        return (from, now.grid().start_of(tile + i.cell(-6, 6)));
    }
    let x = i.between(-200.0, 200.0);
    let away = Vec2::new(x, i.between(-200.0, 200.0));
    let away = match i.whole(0, 5) {
        0 => Vec2::new(0.0, away.y()),
        1 => Vec2::new(away.x(), 0.0),
        2 => Vec2::new(away.x(), away.x()),
        _ => away,
    };
    (from, from + away)
}

fn wall(i: &mut Inputs, o: &mut Answers, now: &CityNow) {
    let (from, to) = ends(i, now);
    let (depth, thin) = (tuning::WALL_SHIELD_DEPTH, tuning::THIN_WALL_SHIELD_DEPTH);
    o.yes(now.wall_between(from, to, depth, thin));
    let depth = i.between(1.0, 32.0);
    let thin = i.between(1.0, 32.0);
    o.yes(now.wall_between(from, to, depth, thin));
}

fn movers() -> [Mover; 7] {
    [
        Mover::lattice(),
        Mover::ground(),
        Mover::on_foot(0.0),
        Mover::put_down(),
        Mover::vehicle(0.0),
        Mover::of(Mover::GROUND | Mover::WALKER_GROUND),
        Mover::of(Mover::TODAY),
    ]
}

fn line(i: &mut Inputs, o: &mut Answers, now: &CityNow) {
    let (from, to) = ends(i, now);
    let beside = now.world_to_tile(from);
    let own: OrderedSet<Cell> = (0..i.whole(0, 4)).map(|_| beside + i.cell(-2, 2)).collect();
    let none = OrderedSet::new();
    o.yes(now.clear_line(from, to, None, &none));
    for mover in movers() {
        o.yes(now.clear_line(from, to, Some(mover), &none));
        o.yes(now.clear_line(from, to, Some(mover), &own));
        o.yes(now.step_is_clear(from, to, mover));
    }
}

fn fill_the_day(today: &mut Today, map: &CityMap, seed: i64) {
    let mut i = Inputs::of(&format!("the day {seed}"));
    for _ in 0..400 {
        for tile in patch(&mut i, map) {
            today.seal_soft_tile(tile);
        }
    }
    for number in 0..800 {
        let tiles = patch(&mut i, map);
        let gives_way = i.whole(0, 5) == 0;
        today.obstruct_tiles(BodyOwner::Garbage(number + 1), &tiles, gives_way);
    }
    for _ in 0..100 {
        today.release_obstruction(BodyOwner::Garbage(i.whole(1, 800) as u32));
    }
}

fn patch(i: &mut Inputs, map: &CityMap) -> Vec<Cell> {
    let at = any_tile(i, map);
    map.rect_tiles(CellRect::at(at, i.cell(1, 3)))
}

fn tile_today(i: &mut Inputs, o: &mut Answers, now: &CityNow) {
    let tile = any_tile(i, now.map);
    o.yes(now.is_obstructed(tile));
    for mover in movers() {
        o.yes(now.passable(tile, mover));
        o.yes(now.is_clear_today(tile, mover));
    }
}

fn ground_today(o: &mut Answers, now: &CityNow) {
    cells(o, now.obstructed_tiles().keys());
    cells(o, now.tiles_shut_to(Mover::TODAY).iter());
    for mover in movers() {
        let ground = now.ground_for(mover);
        let is_shut = |cell: &i32| *cell == facts::BLOCKED;
        let place = |at: Option<usize>| at.map_or(-1, |at| at as i64);
        o.whole(ground.len() as i64);
        o.whole(ground.iter().filter(|cell| is_shut(cell)).count() as i64);
        o.whole(place(ground.iter().position(is_shut)));
        o.whole(place(ground.iter().rposition(is_shut)));
    }
}
