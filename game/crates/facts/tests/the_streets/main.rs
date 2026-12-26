//! The street net, the route cells, the crowd's lanes, who may stand where, the chalk marks, the lights, the through roads
//! and the list of moves beside the old game's, to the bit: cities it made and wrote, read here, and asked what it was
//! asked. The questions are those of `game/recordings/facts/street_questions.gd`, in the same order.

mod asking;

use asking::{Answers, Asking, Inputs, folder};
use base::{
    Cell, CellRect, CitySizes, HerGround, Json, OrderedMap, OrderedSet, Random, Rect, RunTrace,
    ShutLanes, StreetId, StreetLattice, TileType, Vec2, VehicleFootprint,
};
use facts::map::crowd_lanes::{self, CrowdLanes};
use facts::map::marks_and_lights::{ChalkMarks, ThroughRoads, TrafficSignals};
use facts::map::mover::{BlockedLayer, Mover};
use facts::map::route_cells::RouteCells;
use facts::map::street_network::{BlockSide, Segment, StreetNetwork};
use facts::map::today::DawnWishes;
use facts::moves::proposed_moves::{MoveProposal, ProposedMoves};
use facts::moves::roads_shared::{CarOnTheRoad, DrivenWay, RoadShare};
use facts::moves::separation::SeparationPass;
use facts::{BodyOwner, CityMap, CityNow, CityState, MoveId, Today};

/// The sizes of the cities whose streets have tiles of another size than their blocks: `UNEVEN` of `streets.gd`.
const UNEVEN: [(&str, &str); 3] = [
    ("block", "10x10"),
    ("streets-up", "80,128"),
    ("streets-across", "72,96"),
];

const CARDINALS: [Vec2; 4] = [Vec2::UP, Vec2::DOWN, Vec2::LEFT, Vec2::RIGHT];

const VEHICLES: [&str; 6] = [
    "crowd_car",
    "unmarked_van",
    "army_truck",
    "police_car",
    "fire_truck",
    "events_vehicle_turning",
];

/// The cities the old game wrote, by the list it left.
fn cities() -> Vec<(i64, CityMap)> {
    let folder = folder();
    let read = |name: &str| {
        let path = folder.join(name);
        std::fs::read_to_string(&path).unwrap_or_else(|why| panic!("{}: {why}", path.display()))
    };
    read("streets.list")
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
            (seed.parse().expect("a seed is a number"), map)
        })
        .collect()
}

#[test]
fn the_streets_answer_as_the_old_game_does() {
    let mut asking = Asking::of("streets");
    for (seed, map) in cities() {
        let map = &map;
        let mut ask = |name: &str, question: &mut dyn FnMut(&mut Inputs, &mut Answers)| {
            asking.ask(&format!("{name} {seed}"), question);
        };
        let mut today = Today::new(map);
        ask("the net", &mut |_, o| net(o, map));
        ask("a street's tile", &mut |i, o| containing(i, o, map));
        ask("streets around blocks", &mut |i, o| around(i, o, map));
        ask("routes", &mut |i, o| routes(i, o, map));
        ask("cells", &mut |i, o| cells(i, o, map));
        ask("walkable lanes", &mut |i, o| walkable(i, o, map));
        ask("a lane", &mut |i, o| lane(i, o, map));
        ask("the way beside", &mut |i, o| {
            let now = CityNow { map, today: &today };
            way_beside(i, o, &now);
        });
        ask("busyness", &mut |i, o| busy(i, o, map));
        ask("a corridor picked", &mut |i, o| pick(i, o, map));
        ask("the arterial", &mut |_, o| {
            o.place(CrowdLanes::arterial_sidewalk(map));
        });
        ask("lanes of the cars", &mut |i, o| {
            lanes_of_the_cars(i, o, map)
        });
        ask("movers", &mut movers_made);
        ask("the ground's record", &mut |i, o| record(i, o, map));
        ask("chalk marks", &mut |_, o| marks(o, map));
        ask("a chalk mark", &mut |i, o| a_mark(i, o, map));
        ask("the lights", &mut |_, o| lights(o, map));
        ask("a light's turn", &mut |i, o| light_ops(i, o, map));
        ask("through roads", &mut |_, o| {
            through_roads(o, &CityNow { map, today: &today });
        });
        ask("a proposal", &mut proposal);
        ask("a list of moves", &mut list_of_moves);
        ask("the road shared", &mut road);
        ask("keeping off", &mut separation);
        fill_the_day(&mut today, map, seed);
        ask("through roads today", &mut |_, o| {
            through_roads(o, &CityNow { map, today: &today });
        });
        ask("chalk marks of later days", &mut |_, o| marks_later(o, map));
    }
    asking.finish();
}

// ------------------------------------------------------------------------------------------------ the street net ---

fn key(o: &mut Answers, segment: Option<&Segment>) {
    let key = segment.map(Segment::key);
    match key {
        Some(StreetId { junction, runs_up }) => {
            o.cell(junction);
            o.whole(i64::from(runs_up));
        }
        None => {
            o.cell(Cell::new(-99, -99));
            o.whole(-99);
        }
    }
}

fn keys(o: &mut Answers, segments: &[Segment]) {
    o.whole(segments.len() as i64);
    for segment in segments {
        key(o, Some(segment));
    }
}

fn cell_list<'a>(o: &mut Answers, tiles: impl ExactSizeIterator<Item = &'a Cell>) {
    o.whole(tiles.len() as i64);
    for &tile in tiles {
        o.cell(tile);
    }
}

fn net(o: &mut Answers, map: &CityMap) {
    let count = StreetNetwork::junction_count();
    o.cell(count);
    o.whole(StreetNetwork::node_total());
    let network = map.street_network();
    o.whole(network.segments().len() as i64);
    for segment in network.segments() {
        key(o, Some(segment));
        o.cell(segment.a());
        o.cell(segment.b());
        o.yes(segment.is_horizontal());
        o.cell_rect(segment.tile_rect());
        o.cell_rect(segment.run_rect());
        o.cell_rect(segment.mouth_rect(true));
        o.cell_rect(segment.mouth_rect(false));
        o.cell(segment.other_end(segment.a()));
        o.cell(segment.other_end(segment.b()));
        o.cell(segment.other_end(segment.a() + segment.b()));
        o.whole(segment.section(map.lattice()).width());
    }
    for x in -1..count.x + 1 {
        for y in -1..count.y + 1 {
            let junction = Cell::new(x, y);
            o.yes(StreetNetwork::in_bounds(junction));
            o.whole(StreetNetwork::node_of(junction));
            keys(o, &network.at_junction(junction));
        }
    }
    let blocks = base::tuning::CITY_BLOCKS;
    for x in -1..blocks.x + 1 {
        for y in -1..blocks.y + 1 {
            for side in [
                BlockSide::North,
                BlockSide::South,
                BlockSide::West,
                BlockSide::East,
            ] {
                key(o, network.beside_block(Cell::new(x, y), side));
            }
        }
    }
}

fn any_tile(i: &mut Inputs, map: &CityMap) -> Cell {
    let x = i.whole(-3, i64::from(map.size_in_tiles().x) + 2) as i32;
    Cell::new(x, i.whole(-3, i64::from(map.size_in_tiles().y) + 2) as i32)
}

fn containing(i: &mut Inputs, o: &mut Answers, map: &CityMap) {
    let tile = any_tile(i, map);
    key(o, map.street_network().segment_containing(tile));
}

fn around(i: &mut Inputs, o: &mut Answers, map: &CityMap) {
    let at = i.cell(-2, 10);
    let size = i.cell(0, 4);
    keys(
        o,
        &map.street_network().around_blocks(CellRect::at(at, size)),
    );
}

fn routes(i: &mut Inputs, o: &mut Answers, map: &CityMap) {
    let network = map.street_network();
    let segments = network.segments();
    let pick = |i: &mut Inputs| segments[i.whole(0, segments.len() as i64 - 1) as usize];
    let from = pick(i);
    let access: Vec<Segment> = (0..i.whole(0, 4)).map(|_| pick(i)).collect();
    let share = i.whole(0, 60);
    let mut closed = OrderedSet::new();
    for segment in segments {
        if i.whole(0, 99) < share {
            closed.insert(segment.key());
        }
    }
    let cap = i.whole(0, 4);
    o.whole(network.route_count(&from, &access, &closed, cap));
}

// ------------------------------------------------------------------------------------------------ the route cells ---

fn cells(i: &mut Inputs, o: &mut Answers, map: &CityMap) {
    let lattice = map.lattice();
    let mut cells = RouteCells::new(lattice, lattice.map_tiles());
    if i.yes() {
        let wide = i.whole(1, 200) as i32;
        cells = RouteCells::new(lattice, Cell::new(wide, i.whole(1, 200) as i32));
    }
    o.cell(cells.count());
    for _ in 0..6 {
        let x = i.whole(-300, 400) as i32;
        o.cell(cells.cell_of(Cell::new(x, i.whole(-300, 400) as i32)));
        let column = i.whole(-40, 60) as i32;
        let cell = Cell::new(column, i.whole(-40, 60) as i32);
        o.cell_rect(cells.rect_of(cell));
        o.place(cells.middle_of(cell));
    }
}

// ----------------------------------------------------------------------------------------------- the crowd's lanes ---

fn walkable(i: &mut Inputs, o: &mut Answers, map: &CityMap) {
    let vertical = i.yes();
    let index = i.whole(0, 12);
    let along = i.whole(-3, 220);
    let offsets = CrowdLanes::walkable_offsets(map, vertical, index, along);
    o.whole(offsets.len() as i64);
    for offset in offsets {
        o.whole(offset);
    }
}

fn lane(i: &mut Inputs, o: &mut Answers, map: &CityMap) {
    let vertical = i.yes();
    let street = map.lattice().streets(vertical);
    let index = i.whole(-2, 13);
    let lanes = street.sidewalk_lanes();
    let mut named = lanes.to_vec();
    named.extend_from_slice(street.road_lanes());
    let offset = named[i.whole(0, named.len() as i64 - 1) as usize];
    let every = street.every_lane();
    let any = every[i.whole(0, every.len() as i64 - 1) as usize];
    let mut coordinate = i.between(-300.0, 8000.0);
    if i.yes() {
        coordinate = (CrowdLanes::lane_center(street, index, lanes[0])
            + CrowdLanes::lane_center(street, index, lanes[1]))
            * 0.5;
    }
    o.whole(CrowdLanes::corridor_count(index));
    o.number(CrowdLanes::lane_center(street, index, offset));
    o.number(CrowdLanes::walker_lane_center(street, index, any, every));
    if lanes.contains(&offset) {
        o.number(CrowdLanes::walker_lane_center(street, index, offset, lanes));
    }
    o.whole(CrowdLanes::corridor_at(street, coordinate));
    o.whole(CrowdLanes::nearest_sidewalk(street, index, coordinate));
    o.number(CrowdLanes::road_direction(street, offset));
    let way = i.whole(-1, 1);
    o.whole(CrowdLanes::road_lane(street, way as f64));
    o.whole(CrowdLanes::arterial_index(i.whole(0, 30)));
}

fn way_beside(i: &mut Inputs, o: &mut Answers, now: &CityNow) {
    let tile = any_tile(i, now.map);
    o.place(CrowdLanes::way_beside(now, tile));
}

fn busy(i: &mut Inputs, o: &mut Answers, map: &CityMap) {
    let vertical = i.yes();
    let index = i.whole(-1, 12);
    let cars = i.yes();
    o.number(CrowdLanes::busyness_for(map, vertical, index, cars));
}

fn pick(i: &mut Inputs, o: &mut Answers, map: &CityMap) {
    let mut rng = Random::new(i.bits());
    let vertical = i.yes();
    let low = i.whole(-1, 12) as i32;
    let span = Cell::new(low, i.whole(-1, 12) as i32);
    let cars = i.yes();
    o.whole(CrowdLanes::pick_corridor_in_range(
        &mut rng, map, vertical, span, cars,
    ));
    o.number(rng.randf());
}

fn lanes_of_the_cars(i: &mut Inputs, o: &mut Answers, map: &CityMap) {
    let vertical = i.yes();
    let from = i.between(-500.0, 8000.0);
    let to = from + i.between(-100.0, 1500.0);
    let lanes = crowd_lanes::lanes_of_the_cars(map.lattice(), vertical, from, to);
    o.whole(lanes.len() as i64);
    for lane in lanes {
        o.yes(lane.vertical);
        o.whole(lane.corridor);
        o.whole(lane.offset);
        o.number(lane.direction);
    }
    let corridor = i.whole(-1, 20);
    let offset = i.whole(0, 10);
    let direction = [-1.0, 1.0, 0.0, 0.5, -2.5][i.whole(0, 4) as usize];
    let up = i.yes();
    o.whole(crowd_lanes::lane_key(up, corridor, offset, direction));
    let x = i.between(-4.0, 4.0);
    let moved = Vec2::new(x, i.between(-4.0, 4.0));
    let step = i.between(0.0, 8.0);
    o.yes(crowd_lanes::makes_ground(moved, step));
}

// ------------------------------------------------------------------------------------------------ who may stand ---

fn mover(o: &mut Answers, mover: Mover, layer: i64) {
    o.whole(mover.layers_blocked());
    o.number(mover.body_reach());
    o.yes(mover.is_blocked_by(layer));
}

fn movers_made(i: &mut Inputs, o: &mut Answers) {
    let layers = i.whole(0, 1023);
    let reach = i.between(-5.0, 40.0);
    let small = [0.0, 0.000001, 0.00001, 0.0001, -0.000001][i.whole(0, 4) as usize];
    let layer = 1 << i.whole(0, 9);
    mover(o, Mover::new(layers, reach), layer);
    mover(o, Mover::of(layers), layer);
    mover(o, Mover::lattice(), layer);
    mover(o, Mover::ground(), layer);
    mover(o, Mover::on_foot(reach), layer);
    mover(o, Mover::on_foot(small), layer);
    mover(o, Mover::on_foot(0.0), layer);
    mover(o, Mover::put_down(), layer);
    mover(o, Mover::vehicle(reach), layer);
    let vertical = i.yes();
    mover(o, Mover::in_a_lane(vertical, layers), layer);
}

/// A few tiles of the city's north-west, where its streets cross.
fn patch_near(i: &mut Inputs) -> Vec<Cell> {
    let at = i.cell(-2, 24);
    let size = i.cell(1, 3);
    CellRect::at(at, size).cells().collect()
}

fn record(i: &mut Inputs, o: &mut Answers, map: &CityMap) {
    let lattice = map.lattice();
    let mut layer = BlockedLayer::default();
    for _ in 0..30 {
        let kind = i.whole(0, 9);
        match kind {
            0 => layer.lay_posts(&patch_near(i)),
            1 => layer.replace_closed_tiles(patch_near(i).into_iter().collect()),
            2 => layer.release(BodyOwner::Garbage(i.whole(1, 5) as u32)),
            3 => {
                if i.whole(0, 3) == 0 {
                    layer.clear_bodies();
                }
            }
            4 => {
                let owner = BodyOwner::Garbage(i.whole(1, 5) as u32);
                layer.obstruct(owner, &[], Some(&ShutLanes::under(lattice, &[])), false);
            }
            _ => {
                let owner = BodyOwner::Garbage(i.whole(1, 5) as u32);
                let tiles = patch_near(i);
                let gives_way = i.whole(0, 3) == 0;
                let shut = ShutLanes::under(lattice, &tiles);
                layer.obstruct(owner, &tiles, Some(&shut), gives_way);
            }
        }
        o.whole(layer.body_ground_changes());
        for _ in 0..4 {
            let x = i.whole(-2, 27) as i32;
            let tile = Cell::new(x, i.whole(-2, 27) as i32);
            let layers = i.whole(0, 1023);
            o.yes(layer.blocks(tile, layers));
        }
    }
    let held = layer.todays_body_tiles();
    o.whole(held.len() as i64);
    for (&tile, &count) in held.iter() {
        o.cell(tile);
        o.whole(count);
    }
    let layers = i.whole(0, 1023);
    let tiles = layer.tiles_of(layers);
    cell_list(o, tiles.iter().collect::<Vec<_>>().into_iter());
    let mut ground = vec![0; 20 * 20];
    let layers = i.whole(0, 1023);
    layer.lay_out(&mut ground, 20, 20, layers, 7);
    for value in ground {
        o.yes(value != 0);
    }
}

// ----------------------------------------------------------------------------------------------------- the marks ---

fn marks(o: &mut Answers, map: &CityMap) {
    let marks = map.chalk_marks();
    cell_list(o, marks.tiles().iter());
    let today = Today::new(map);
    for &mouth in today.tiles_of_type(TileType::Alley) {
        for &tile in marks.tiles() {
            let off = tile - mouth;
            if tile == mouth || off.x * off.x + off.y * off.y == 1 {
                o.yes(marks.belongs_to(tile, mouth));
            }
        }
    }
}

fn a_mark(i: &mut Inputs, o: &mut Answers, map: &CityMap) {
    let marks = map.chalk_marks();
    let tiles = marks.tiles();
    let mut tile = any_tile(i, map);
    if !tiles.is_empty() && i.yes() {
        tile = tiles[i.whole(0, tiles.len() as i64 - 1) as usize];
    }
    o.yes(marks.may_stand_on(tile));
    let at = map.grid().middle_of(tile);
    let x = i.between(-40.0, 40.0);
    let off = Vec2::new(x, i.between(-40.0, 40.0));
    let wide = i.between(0.0, 30.0);
    let picture = Rect {
        position: at + off,
        size: Vec2::new(wide, i.between(0.0, 30.0)),
    };
    o.yes(marks.is_hidden_by(picture));
}

/// The marks of the ground as each day paints it, days 1 to 13 one on top of the other.
fn marks_later(o: &mut Answers, map: &CityMap) {
    let mut today = Today::new(map);
    let mut state = CityState::default();
    let mut trace = RunTrace::default();
    for day in 1..14 {
        state.begin_day(map.plans_by_block(), day, &mut trace);
        today.repaint(map, &state, &DawnWishes::default(), &mut trace);
        let marks = ChalkMarks::of(CityNow { map, today: &today });
        cell_list(o, marks.tiles().iter());
    }
}

// ----------------------------------------------------------------------------------------------------- the lights ---

fn lights(o: &mut Answers, map: &CityMap) {
    let signals = TrafficSignals::new(map);
    o.whole(signals.heads().len() as i64);
    for head in signals.heads() {
        o.cell(head.junction());
        o.place(head.heading());
        o.place(head.place());
    }
    for x in -3..15 {
        for y in -3..15 {
            o.yes(signals.has_lights(Cell::new(x, y)));
        }
    }
}

fn light_ops(i: &mut Inputs, o: &mut Answers, map: &CityMap) {
    let mut signals = TrafficSignals::new(map);
    for _ in 0..20 {
        match i.whole(0, 9) {
            0 => signals.use_power(i.yes()),
            1 => signals.restart_cycle(),
            _ => signals.advance(i.between(0.0, 25.0)),
        }
        let mut x = map.main_road_corridor();
        if i.whole(0, 5) == 0 {
            x = i.whole(-1, 12);
        }
        let junction = Cell::new(x as i32, i.whole(-2, 13) as i32);
        let vertical = i.yes();
        o.yes(signals.is_powered());
        o.yes(signals.is_signalled(junction));
        o.yes(signals.main_arm_is_vertical(junction));
        o.yes(signals.green_for(junction, vertical));
        o.yes(signals.amber_for(junction, vertical));
        o.yes(signals.walk_is_open(junction));
        o.number(signals.seconds_until_green(junction, vertical));
        o.yes(signals.is_red(junction, vertical));
    }
}

// ----------------------------------------------------------------------------------------------- the through roads ---

fn through_roads(o: &mut Answers, now: &CityNow) {
    let map = now.map;
    let boxes = map.lattice().block_of(map.size_in_tiles()) + Cell::ONE;
    o.cell(boxes);
    for mover in [
        Mover::vehicle(0.0),
        Mover::vehicle(10.0),
        Mover::lattice(),
        Mover::ground(),
        Mover::on_foot(0.0),
    ] {
        let roads = ThroughRoads::over(*now, mover);
        for y in -1..boxes.y + 1 {
            for x in -1..boxes.x + 1 {
                for toward in [Cell::UP, Cell::DOWN, Cell::LEFT, Cell::RIGHT] {
                    o.yes(roads.goes_on(Cell::new(x, y), toward));
                }
            }
        }
    }
}

/// Shuts ground for the day: bodies, most of them on the carriageways, one in six of which gives way.
fn fill_the_day(today: &mut Today, map: &CityMap, seed: i64) {
    let mut i = Inputs::of(&format!("the streets' day {seed}"));
    for number in 0..400 {
        let mut tile = any_tile(&mut i, map);
        let size = i.cell(1, 3);
        if i.yes() {
            let street = map.lattice().up();
            let start = street.start_of(i.whole(0, 11)) + street.road_start();
            tile.x = (start + i.whole(-1, 3)) as i32;
        }
        let tiles = map.rect_tiles(CellRect::at(tile, size));
        let gives_way = i.whole(0, 5) == 0;
        today.obstruct_tiles(BodyOwner::Garbage(number + 1), &tiles, gives_way);
    }
    for _ in 0..60 {
        today.release_obstruction(BodyOwner::Garbage(i.whole(1, 400) as u32));
    }
}

// ----------------------------------------------------------------------------------------------------- a proposal ---

fn place_near(i: &mut Inputs) -> Vec2 {
    let x = i.between(-300.0, 300.0);
    Vec2::new(x, i.between(-300.0, 300.0))
}

fn small(i: &mut Inputs) -> Vec2 {
    let x = i.between(-6.0, 6.0);
    Vec2::new(x, i.between(-6.0, 6.0))
}

fn facing(i: &mut Inputs) -> Vec2 {
    if i.yes() {
        return cardinal(i);
    }
    let x = i.between(-1.0, 1.0);
    Vec2::new(x, i.between(-1.0, 1.0))
}

fn cardinal(i: &mut Inputs) -> Vec2 {
    CARDINALS[i.whole(0, 3) as usize]
}

fn pose(o: &mut Answers, the_move: &MoveProposal) {
    o.place(the_move.stands_at());
    o.place(the_move.steps_to());
    o.number(the_move.body_radius());
    o.places(the_move.body_places());
    o.yes(the_move.gives_way());
    o.yes(the_move.is_on_the_list());
    o.yes(the_move.is_walked_round());
    o.yes(the_move.has_parked());
    o.yes(the_move.is_mid_step());
}

fn proposal(i: &mut Inputs, o: &mut Answers) {
    let mut the_move = MoveProposal::new(i.yes());
    for _ in 0..24 {
        match i.whole(0, 9) {
            0 => the_move.propose(place_near(i)),
            1 => {
                let at = place_near(i);
                the_move.propose_to(at, place_near(i));
            }
            2 => o.place(the_move.commit()),
            3 => the_move.step_to(place_near(i)),
            4 => the_move.use_body_radius(i.between(0.0, 40.0)),
            5 => {
                let long = i.between(1.0, 130.0);
                let half = Vec2::new(long, i.between(1.0, 40.0));
                the_move.use_a_long_body(half, facing(i));
            }
            6 => the_move.be_walked_round(i.yes()),
            7 => the_move.be_parked(i.yes()),
            8 => the_move.stand_on_the_list(i.yes()),
            _ => the_move.place(place_near(i)),
        }
        pose(o, &the_move);
    }
}

fn list_of_moves(i: &mut Inputs, o: &mut Answers) {
    let mut list = ProposedMoves::default();
    // The number of every move that was ever joined, by the number of its joining.
    let mut joined: Vec<MoveId> = Vec::new();
    for _ in 0..30 {
        let kind = i.whole(0, 9);
        if kind < 4 || joined.is_empty() {
            let gives_way = i.yes();
            joined.push(list.join(MoveProposal::new(gives_way), place_near(i)));
        } else {
            let id = joined[i.whole(0, joined.len() as i64 - 1) as usize];
            if kind < 6 {
                list.leave(id);
            } else if kind == 6 {
                let to = place_near(i);
                if let Some(the_move) = list.the_move_mut(id) {
                    the_move.step_to(to);
                }
            } else if kind == 7 {
                if let Some(the_move) = list.the_move_mut(id) {
                    the_move.commit();
                }
            } else {
                let reach = i.between(0.0, 40.0);
                if let Some(the_move) = list.the_move_mut(id) {
                    the_move.use_body_radius(reach);
                }
            }
        }
        o.whole(list.size());
        let probe = joined[i.whole(0, joined.len() as i64 - 1) as usize];
        o.yes(list.has(probe));
        let number = |id: MoveId| {
            joined
                .iter()
                .position(|&other| other == id)
                .expect("listed") as i64
        };
        for (id, the_move) in list.all() {
            o.whole(number(*id));
            o.place(the_move.stands_at());
            o.place(the_move.steps_to());
        }
        o.whole(list.keeping_their_course().len() as i64);
        for &id in list.keeping_their_course() {
            o.whole(number(id));
        }
    }
}

// ----------------------------------------------------------------------------------------------- the road shared ---

fn a_way(i: &mut Inputs) -> DrivenWay {
    let name = VEHICLES[i.whole(0, VEHICLES.len() as i64 - 1) as usize];
    let mut way = DrivenWay::new(&VehicleFootprint::of(name));
    let mut at = place_near(i);
    let heading = cardinal(i);
    for _ in 0..i.whole(0, 4) {
        match i.whole(0, 3) {
            0 => {
                for _ in 0..i.whole(1, 5) {
                    at += heading * 4.0;
                    let facing = facing(i);
                    way.passes(at, facing);
                }
            }
            1 => way.turns_onto(i.yes()),
            _ => {
                let length = i.between(0.0, 250.0);
                way.goes_straight(at, heading, length);
                at += heading * length;
            }
        }
    }
    way
}

fn a_car(i: &mut Inputs) -> CarOnTheRoad {
    let at = place_near(i);
    let heading = if i.whole(0, 4) != 0 {
        cardinal(i)
    } else {
        facing(i)
    };
    let long = i.between(20.0, 70.0);
    CarOnTheRoad::new(at, heading, Vec2::new(long, i.between(10.0, 30.0)))
}

fn way_asked(i: &mut Inputs, o: &mut Answers, way: &DrivenWay) {
    o.number(way.length());
    o.number(way.turns_after());
    o.yes(way.is_turning_onto(true));
    o.yes(way.is_turning_onto(false));
    o.whole(way.pieces().len() as i64);
    for piece in way.pieces() {
        o.number(piece.begins_after());
        o.number(piece.length());
        o.place(piece.heading());
        o.place(piece.place(17.5));
    }
    let at = place_near(i);
    let wide = i.between(0.0, 200.0);
    let ground = Rect {
        position: at,
        size: Vec2::new(wide, i.between(0.0, 200.0)),
    };
    o.whole(way.pieces_near(ground).len() as i64);
    let her_at = place_near(i);
    let mut her = HerGround::new(her_at);
    if i.yes() {
        let pram = her_at + small(i) * 5.0;
        her = HerGround::with_stroller(her_at, pram, i.between(4.0, 14.0));
    }
    let road = i.between(-20.0, 500.0);
    o.yes(way.touches(&her, road, her.middle(), her.stroller()));
    let middle = her_at + small(i) * 8.0;
    let stroller = middle + small(i) * 4.0;
    o.yes(way.touches(&her, road, middle, stroller));
    let going = small(i);
    o.yes(way.stays_clear_of(&her, going, road));
}

fn road(i: &mut Inputs, o: &mut Answers) {
    let mut share = RoadShare::default();
    let mut way = a_way(i);
    let mut car = a_car(i);
    way_asked(i, o, &way);
    for _ in 0..14 {
        match i.whole(0, 8) {
            0 => {
                car = a_car(i);
                way = a_way(i);
                share.asks(&car, &way);
            }
            1 => share.is_held(i.yes()),
            2 => share.takes(i.cell(0, 3)),
            3 => {
                let bounds = i.cell(0, 3);
                share.clears(bounds, cardinal(i));
            }
            4 => {
                let cars: Vec<CarOnTheRoad> = (0..i.whole(0, 5)).map(|_| a_car(i)).collect();
                let mut held = OrderedMap::new();
                for _ in 0..i.whole(0, 4) {
                    let bounds = i.cell(0, 3);
                    held.insert(bounds, i.whole(1, 3));
                }
                share.tell(&cars, &held);
            }
            5 => {
                let sees = i.between(0.0, 600.0);
                o.number(share.room_along(&a_way(i), sees));
                o.number(share.room_along(&way, sees));
            }
            6 => {
                let at = place_near(i);
                let heading = cardinal(i);
                let long = i.between(20.0, 70.0);
                let half = Vec2::new(long, i.between(10.0, 30.0));
                let gap = i.between(0.0, 40.0);
                o.yes(share.is_clear_of_it(at, heading, half, gap));
            }
            7 => {
                let from = place_near(i);
                let heading = cardinal(i);
                o.yes(share.comes_over(from, heading));
                let facing = facing(i);
                o.number(car.overlap(from, facing, Vec2::new(30.0, 14.0)));
            }
            _ => {
                o.yes(share.is_asked());
                let bounds = i.cell(0, 3);
                let vertical = i.yes();
                let turns = i.yes();
                o.yes(share.is_in_the_way_in(bounds, vertical, turns));
                let taken = share.boxes_taken();
                cell_list(o, taken.iter());
                let cleared = share.boxes_cleared();
                o.whole(cleared.len() as i64);
                for (&one, &heading) in cleared.iter() {
                    o.cell(one);
                    o.place(heading);
                }
            }
        }
    }
}

// -------------------------------------------------------------------------------------------- keeping off the rest ---

fn a_figure(i: &mut Inputs) -> MoveProposal {
    let mut the_move = MoveProposal::new(false);
    if i.whole(0, 7) != 0 {
        the_move.use_body_radius(i.between(1.0, 30.0));
    }
    if i.whole(0, 5) == 0 {
        let long = i.between(20.0, 100.0);
        let half = Vec2::new(long, i.between(8.0, 30.0));
        the_move.use_a_long_body(half, cardinal(i));
    }
    the_move.be_walked_round(i.whole(0, 3) == 0);
    the_move
}

fn separation(i: &mut Inputs, o: &mut Answers) {
    let mut list = ProposedMoves::default();
    let mut pass = SeparationPass::default();
    let mut walker = MoveProposal::new(true);
    walker.use_body_radius(i.between(3.0, 12.0));
    let walker = list.join(walker, place_near(i));
    let mut figures: Vec<MoveId> = Vec::new();
    for _ in 0..i.whole(1, 7) {
        let figure = a_figure(i);
        figures.push(list.join(figure, place_near(i)));
    }
    for _ in 0..16 {
        for &figure in &figures {
            let kind = i.whole(0, 11);
            let changed = list.the_move_mut(figure).expect("on the list");
            if kind < 6 {
                changed.place(changed.stands_at() + small(i));
            } else if kind == 6 {
                changed.place(place_near(i));
            } else if kind == 7 {
                changed.be_parked(i.yes());
            } else if kind == 8 {
                changed.be_walked_round(i.yes());
            } else if kind == 9 {
                changed.use_body_radius(i.between(1.0, 30.0));
            }
        }
        if i.whole(0, 9) == 0 {
            let figure = a_figure(i);
            figures.push(list.join(figure, place_near(i)));
        }
        if i.whole(0, 9) == 0 && !figures.is_empty() {
            let gone = i.whole(0, figures.len() as i64 - 1) as usize;
            list.leave(figures.remove(gone));
        }
        pass.gather(&list);
        o.yes(pass.has_any());
        o.yes(pass.has_keepers_for_cars());
        let mut at = place_near(i);
        if !figures.is_empty() && i.whole(0, 2) != 0 {
            let near = figures[i.whole(0, figures.len() as i64 - 1) as usize];
            at = list.the_move(near).expect("on the list").stands_at() + small(i) * 8.0;
        }
        let near = pass.walker_keepers_near(at);
        o.whole(near.len() as i64);
        for keeper in &near {
            o.place(keeper.at());
            o.place(keeper.step());
        }
        o.yes(pass.has_a_changed_one_near(at));
        let step = small(i);
        let radius = i.between(3.0, 12.0);
        let most = i.whole(0, 40);
        o.whole(pass.steps_before_a_touch(at, step, radius, most));
        let changed = list.the_move_mut(walker).expect("on the list");
        changed.place(at);
        changed.step_to(at + small(i) * 4.0);
        o.yes(pass.touches_one_of(&list, &near, walker));
        let side = facing(i);
        o.place(pass.clear_of_the_keepers(&list, walker, side));
        let axis = cardinal(i);
        o.place(pass.clear_along(&list, walker, axis));
        o.yes(pass.overlaps_one_standing(&list, walker));
        let from = at - small(i) * 30.0;
        let forward = cardinal(i);
        let half_width = i.between(4.0, 40.0);
        let widest = i.between(4.0, 40.0);
        let reach = i.between(0.0, 500.0);
        let lead = i.between(0.0, 20.0);
        let parked = i.whole(0, 4) == 0;
        o.number(pass.edge_ahead(from, forward, half_width, widest, reach, lead, parked));
        let long = i.between(10.0, 80.0);
        let half = Vec2::new(long, i.between(5.0, 30.0));
        o.number(pass.room_ahead(from, forward, half));
    }
}
