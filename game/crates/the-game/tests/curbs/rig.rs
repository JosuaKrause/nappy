//! A map of nothing but streets, her on it, and the crowd joined with what it is lent.
//!
//! **The root has no seam that puts one car down before her**, so the crowd is lent here as `People::lent` of the root
//! lends it, with the same way finder, turns and way past her, and what it takes for seen is the picture round her.

use base::floats::clampf;
use base::her_ground::TURNS_AT;
use base::tuning;
use base::vehicle_footprint::CROWD_CAR;
use base::{
    Cell, CitySizes, Rect, StreetLattice, TileType, UnshortenedGround, Vec2, VehicleFootprint,
    VehicleTouch,
};
use crowd::{Arcs, Curbs, Huts, Keeper, Kit};
use facts::{CityDraft, CityMap, CityNow, Gates, HeldFor, Moves, Today, TrafficSignals};
use finding_the_way::{Navigator, WayPastHer};
use her::{Her, HerMakeup};
use ports::{
    AroundTheCrowd, CarId, Crowd as _, CrowdId, CrowdView, HerFigure, HerKeys, HerNow, HerPlaced,
    LaneBodyNow, TakesHerPlace as _, Told,
};
use rows::{EventCatalogue, PictureSizes};
use std::cell::{OnceCell, RefCell};
use std::rc::Rc;

/// Whether every case of the old suites is asked for, by `OLD_SWEEPS=all`: each sweep says what it asks without it.
pub fn is_the_large_set_asked_for() -> bool {
    std::env::var("OLD_SWEEPS").is_ok_and(|word| word == "all")
}

/// The old suites' tick for a crowd.
pub const TICK: f64 = 1.0 / 30.0;

/// The main road's street up the picture where a case names none.
pub const MAIN_ROAD: i64 = 5;

pub fn lattice() -> StreetLattice {
    StreetLattice::new(&CitySizes::of_the_game(), None)
}

thread_local! {
    static SIZES: OnceCell<Rc<PictureSizes>> = const { OnceCell::new() };
    static MAPS: RefCell<Vec<(i64, CityMap)>> = const { RefCell::new(Vec::new()) };
}

/// [`painted`], painted once for each test.
pub fn street_map(main_road: i64) -> CityMap {
    MAPS.with_borrow_mut(|maps| {
        if let Some((_, map)) = maps.iter().find(|(road, _)| *road == main_road) {
            return map.clone();
        }
        let map = painted(main_road);
        maps.push((main_road, map.clone()));
        map
    })
}

/// **A full-size map with nothing on it but its streets**, painted as every generated city's are, with the main road up
/// the picture on `main_road`. It has no home, no calm ground and no block plans. Replaces `tests/fixtures/street_map.gd`.
fn painted(main_road: i64) -> CityMap {
    let lattice = lattice();
    let (up, across) = (lattice.up(), lattice.across());
    let size = lattice.map_tiles();
    let mut draft = CityDraft::new(&lattice, lattice.ground_rule());
    draft.lay_main_road(main_road);
    let spine = up.start_of(main_road)..up.end_of(main_road);
    let band = lattice.sidewalk() as i32;
    for y in 0..size.y {
        for x in 0..size.x {
            let (on_up, on_across) = (up.offset_at(x.into()), across.offset_at(y.into()));
            let is_on = (on_up >= 0, on_across >= 0);
            let road = (
                is_on.0 && up.is_road(on_up),
                is_on.1 && across.is_road(on_across),
            );
            let mut kind = match (is_on, road) {
                ((false, false), _) => TileType::Building,
                ((true, true), (true, true)) => TileType::Road,
                ((true, true), (true, false) | (false, true)) => TileType::Crossing,
                (_, (true, _) | (_, true)) => TileType::Road,
                _ => TileType::Sidewalk,
            };
            // The border's stubs are sealed, but for the main road's two ends.
            let at_an_end = y < band || y >= size.y - band;
            let at_a_side = x < band || x >= size.x - band;
            let stub = at_a_side || at_an_end && !spine.contains(&i64::from(x));
            if kind == TileType::Crossing && stub {
                kind = TileType::Sidewalk;
            }
            draft.set_tile(Cell::new(x, y), kind);
        }
    }
    draft.index_posts();
    draft.finish()
}

/// The middle of the first crosswalk tile on a road lane across the screen, at a junction off the main road
/// (`StreetMap.a_zebra()`).
pub fn a_crosswalk(map: &CityMap) -> Vec2 {
    let lattice = map.lattice();
    let (up, across) = (lattice.up(), lattice.across());
    let size = map.size_in_tiles();
    for y in 1..size.y - 1 {
        let offset = across.offset_at(y.into());
        if offset < 0 || !across.is_road(offset) {
            continue;
        }
        for x in 12..size.x - 16 {
            let tile = Cell::new(x, y);
            if map.laid_tile(tile) == TileType::Crossing
                && map.laid_tile(tile - Cell::new(5, 0)) == TileType::Road
                && !map.is_main_road(true, up.index_at(i64::from(x) + 2))
            {
                return map.grid().middle_of(tile);
            }
        }
    }
    panic!("a map of streets has a crosswalk");
}

/// The row of the first road lane that comes to the main road from the west (`StreetMap.lane_to_the_main_road()`).
pub fn lane_to_the_main_road(map: &CityMap) -> i32 {
    let lattice = map.lattice();
    let (up, across) = (lattice.up(), lattice.across());
    (1..map.size_in_tiles().y - 1)
        .find(|&y| {
            let before = up.start_of(map.main_road_corridor()) - 4;
            across.offset_at(y.into()) == across.road_start()
                && map.laid_tile(Cell::new(before as i32, y)) == TileType::Road
        })
        .expect("a lane comes to the main road")
}

/// The pictures' sizes the bake measured, which an event's car is as large as.
pub fn sizes() -> Rc<PictureSizes> {
    SIZES.with(|sizes| Rc::clone(sizes.get_or_init(read_the_sizes)))
}

fn read_the_sizes() -> Rc<PictureSizes> {
    let file = concat!(
        env!("CARGO_MANIFEST_DIR"),
        "/../rows/data/picture_sizes.json"
    );
    let file = std::fs::read_to_string(file).expect("the bake's own file");
    let file = base::Json::parse(&file).expect("the bake's own file");
    Rc::new(PictureSizes::read(&file).expect("the bake's own file"))
}

pub fn car_footprint() -> VehicleFootprint {
    VehicleFootprint::of(CROWD_CAR)
}

pub fn car_touch() -> VehicleTouch {
    VehicleTouch::new(&car_footprint())
}

/// Her and her stroller, put where a case has her: her own step is not asked, since the old suites move her.
pub struct Mother {
    her: Her,
}

impl Mother {
    pub fn at(place: Vec2, facing: Vec2) -> Self {
        let config = the_game::run_config("");
        let figure = HerFigure {
            is_the_father: false,
            is_carrying: false,
        };
        let makeup = HerMakeup {
            figure,
            step_rate: config.step_rate(),
            lead_grows: config.lead_growth(),
        };
        Self {
            her: Her::new(makeup, place, facing),
        }
    }

    /// She stands at `place`, turned to `facing`, going at `velocity`.
    pub fn put(&mut self, city: CityNow<'_>, place: Vec2, facing: Vec2, velocity: Vec2) {
        let at = HerPlaced {
            place,
            facing,
            velocity,
            run_excess: 0.0,
            stride: 0.0,
        };
        let keys = HerKeys {
            way: Vec2::ZERO,
            runs: false,
        };
        self.her.step_to(TICK, &keys, &city, &at);
    }

    pub fn now(&self) -> &HerNow {
        self.her.now()
    }
}

/// Her velocity one step on from `from` toward `heading` at `pace`, as her own step eases it (`her`'s `eased`).
pub fn eased(travel: &UnshortenedGround, from: Vec2, heading: Vec2, pace: f64, delta: f64) -> Vec2 {
    let going = travel.of_seen(from);
    let speed = if heading == Vec2::ZERO { 0.0 } else { pace };
    let wanted = travel.of_seen(travel.step(heading, speed));
    travel.seen(going.move_toward(wanted, tuning::quickness(going, wanted) * delta))
}

/// Which way she is turned a step on, turning with her stroller toward `heading`.
pub fn turned_toward(faces: Vec2, heading: Vec2, delta: f64) -> Vec2 {
    let most = TURNS_AT * delta;
    faces.rotated(clampf(faces.angle_to(heading), -most, most))
}

/// The crowd of a map of streets, with nobody in it but who is put down.
pub struct Street {
    map: CityMap,
    today: Today,
    lights: TrafficSignals,
    keeper: Keeper,
    kit: Kit,
    gates: Gates,
    moves: Moves,
    huts: Huts,
    turns: Arcs,
    /// Whether a car struck her in any step so far, and how often one sounded its horn at her.
    struck: bool,
    horns: u32,
}

impl Street {
    pub fn new(map: CityMap) -> Self {
        let lattice = Rc::new(map.lattice().clone());
        let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
        let boom = rows.by_id("checkpoint_gate").expect("the gate has a row");
        let kit = Kit::new(&map, &sizes());
        let curbs = Curbs::new(&map, kit.curb_grounds());
        let keeper = Keeper::new(&map, boom, curbs, Box::new(kit.places_of_cars()));
        Self {
            today: Today::new(&map),
            lights: TrafficSignals::new(&map),
            keeper,
            kit,
            gates: Gates::default(),
            moves: Moves::default(),
            huts: Huts::new(&lattice),
            turns: Arcs::new(&lattice),
            struck: false,
            horns: 0,
            map,
        }
    }

    pub fn map(&self) -> &CityMap {
        &self.map
    }

    pub fn lights_mut(&mut self) -> &mut TrafficSignals {
        &mut self.lights
    }

    pub fn city(&self) -> CityNow<'_> {
        CityNow {
            map: &self.map,
            today: &self.today,
        }
    }

    fn lent<T>(
        &mut self,
        focus: Option<Vec2>,
        call: impl FnOnce(&mut Keeper, &mut AroundTheCrowd<'_>) -> T,
    ) -> T {
        let view = seen_from(focus.unwrap_or(Vec2::ZERO));
        let mut around = AroundTheCrowd {
            city: CityNow {
                map: &self.map,
                today: &self.today,
            },
            lights: &mut self.lights,
            gates: &mut self.gates,
            moves: &mut self.moves,
            huts: &mut self.huts,
            ways: &Navigator,
            turns: &self.turns,
            past_her: &WayPastHer,
            view: &view,
            focus: focus.as_ref(),
            shot: None,
            lands: None,
            makes: &self.kit,
        };
        call(&mut self.keeper, &mut around)
    }

    /// A car in a lane at `place`, going `heading` at `speed`.
    pub fn add_car(&mut self, place: Vec2, heading: Vec2, speed: f64, seed: i64) -> CarId {
        let made = self.lent(None, |keeper, around| {
            keeper.add_an_actor(around, true, place, heading, Some(speed), seed)
        });
        match made.expect("the rig's car is placed") {
            CrowdId::Car(car) => car,
            CrowdId::Walker(_) => unreachable!("a car was asked for"),
        }
    }

    /// One step of the whole crowd, whose field lies round her.
    pub fn step(&mut self, her: Option<&HerNow>, delta: f64) {
        self.step_looking_at(her, her.map(|her| her.place), delta);
    }

    /// One step of the whole crowd with its field round `focus`.
    pub fn step_looking_at(&mut self, her: Option<&HerNow>, focus: Option<Vec2>, delta: f64) {
        let (mut orders, mut told) = (Vec::new(), Vec::new());
        self.lent(focus, |keeper, around| {
            keeper.step(around, her, delta, &mut orders, &mut told);
        });
        for told in &told {
            self.struck |= matches!(told, Told::HardFail(_));
            self.horns += u32::from(matches!(told, Told::CarNearMiss(..)));
        }
    }

    /// The crowd has followed her standing there for `seconds`, with no car on the street yet: what the old suites did by
    /// telling the wish alone. The lights stay where they are.
    pub fn she_is_waited_for(&mut self, her: &HerNow, seconds: f64) {
        let lights = self.lights.clone();
        self.step(Some(her), seconds);
        self.lights = lights;
    }

    pub fn car(&self, car: CarId) -> LaneBodyNow {
        let bodies = self.keeper.bodies();
        let found = bodies.iter().find(|body| body.id == CrowdId::Car(car));
        (*found.expect("the car is there")).clone()
    }

    pub fn was_struck(&self) -> bool {
        self.struck
    }

    pub fn horns(&self) -> u32 {
        self.horns
    }

    /// Shuts every arm of `junction` but those that lead `open` ways, so that a car there must take one of them.
    pub fn shut_the_arms_of(&mut self, junction: Cell, open: &[Vec2]) {
        let area = self.map.lattice().box_rect(junction);
        let half = Cell::new(area.size.x / 2, area.size.y / 2);
        for way in [Vec2::UP, Vec2::DOWN, Vec2::LEFT, Vec2::RIGHT] {
            if open.contains(&way) {
                continue;
            }
            let out = Cell::new(way.x() as i32 * (half.x + 1), way.y() as i32 * (half.y + 1));
            let network = self.map.street_network();
            let street = network.segment_containing(area.position + half + out);
            let key = street.expect("a junction of four arms").key();
            self.today.hold_segment(key, HeldFor::Seal);
        }
    }
}

/// What the root takes for seen from a camera at `camera` (`people::seen_from`).
fn seen_from(camera: Vec2) -> CrowdView {
    use base::screen::{DESIGN_SIZE, ROTATED_SIZE};
    let half = tuning::VIEW_HALF_EXTENT;
    let shown = Rect::at(camera - half, half * 2.0);
    let zoom = DESIGN_SIZE.x() / (half.x() * 2.0);
    let long = DESIGN_SIZE.x().max(ROTATED_SIZE.x()) / zoom;
    let high = DESIGN_SIZE.y().max(ROTATED_SIZE.y()) / zoom;
    let square = Vec2::new(long, high);
    CrowdView {
        drawn: shown.grow(64.0),
        shown,
        square: Rect::at(camera - square * 0.5, square),
    }
}

/// A place by its two numbers on a street that runs up the picture or across it: across it, then along it.
pub fn on_a_street(vertical: bool, across: f64, along: f64) -> Vec2 {
    if vertical {
        Vec2::new(across, along)
    } else {
        Vec2::new(along, across)
    }
}
