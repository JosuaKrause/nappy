//! Who may go past the map's edges and who keeps coming to her own door, a minute of the day's crowd at each: the
//! mountain at the main road's north end, the bridge at its south, the plain edges, and the streets round her home.

use super::*;
use crate::cars::{Car, CarSizes};
use crate::kind::LaneKind;
use crate::walkers::Walker;
use base::{CellRect, VehicleFootprint, tuning};
use facts::{HeldFor, StreetNetwork};
use ports::WalkerId;
use rows::city_edge_sizes::{BRIDGE_DECK_PX, DARK_FROM_PX};

const STEP: f64 = 1.0 / 60.0;
const MAIN: i64 = 5;
/// The everyday set's ten seconds of traffic, and the large set's thirty.
const EVERY_DAY: u32 = 600;
const LARGE: u32 = 1800;

impl Street {
    /// The first day with its field round `at`, and `steps` of it, every body handed to `saw` after each step.
    fn watched_round(
        &mut self,
        at: Vec2,
        draws: i64,
        steps: u32,
        mut saw: impl FnMut(&LaneBodyNow),
    ) {
        let day = crate::DayOfTheCrowd {
            day: 1,
            focus: Some(at),
            is_empty: false,
            is_city_view: false,
            walkers_uniformly: false,
            walkers_by: 1.0,
            cars_by: 1.0,
        };
        self.focus = Some(at);
        let mut draws = base::Random::new(draws);
        self.keeper
            .start_day(&mut around!(self), None, &day, &mut draws);
        for _ in 0..steps {
            let (mut orders, mut told) = (Vec::new(), Vec::new());
            self.keeper
                .step(&mut around!(self), None, STEP, &mut orders, &mut told);
            self.keeper.bodies.iter().for_each(|body| saw(body.now()));
        }
    }

    fn size(&self) -> Vec2 {
        self.city().world_size()
    }

    fn is_on_the_map(&self, at: Vec2) -> bool {
        let size = self.size();
        at.x() >= 0.0 && at.y() >= 0.0 && at.x() < size.x() && at.y() < size.y()
    }
}

fn the_ends_of_the_main_road(steps: u32) {
    let long = VehicleFootprint::of("crowd_car").half_length(true) * 2.0;
    let tile = tuning::TILE_SIZE as f64;
    for (end, draws) in [(0, 40), (1, 41)] {
        let mut street = Street::on_a_main_road(MAIN);
        let (size, spine) = (street.size(), street.map.lattice().up().middle_px(MAIN));
        let at = Vec2::new(spine, if end == 0 { tile } else { size.y() - tile });
        let under_the_roof = street.map.outside_depth() as f64 * tile;
        let (mut arrives, mut leaves, mut south, mut past) = (0.0_f64, 0.0_f64, 0.0_f64, 0);
        let mut inbound = 0;
        let mut outbound = 0;
        street.watched_round(at, draws, steps, |now| {
            if !matches!(now.id, CrowdId::Car(_)) {
                return;
            }
            let (y, heads) = (now.place.y(), now.heading.y());
            arrives = arrives.max(-y);
            if heads < 0.0 {
                leaves = leaves.max(-y);
            }
            south = south.max(y - size.y());
            if y < 0.0 || y > size.y() {
                past += 1;
                if (y < 0.0) == (heads > 0.0) {
                    inbound += 1;
                } else {
                    outbound += 1;
                }
            }
        });
        assert!(
            arrives <= under_the_roof,
            "{end}: under the roof: {arrives}"
        );
        assert!(
            leaves <= DARK_FROM_PX + long,
            "{end}: gone in the dark: {leaves}"
        );
        assert!(south <= BRIDGE_DECK_PX, "{end}: on the deck: {south}");
        assert!(past > 0, "{end}: cars were past the edge");
        // Traffic goes both ways through the hole in the border.
        let room = if end == 1 {
            BRIDGE_DECK_PX - long
        } else {
            under_the_roof - long * 0.5
        };
        // A car is put at most 420 px past the edge and leaves by the whole of the room.
        let shows = base::floats::minf(420.0, room) / room;
        assert!(outbound > 0, "{end}: cars leave by it");
        assert!(
            f64::from(inbound) >= f64::from(outbound) * shows / 4.0,
            "{end}: and come by it: {inbound} in, {outbound} out"
        );
    }
}

#[test]
fn no_car_drives_on_across_the_mountain_or_off_the_bridge() {
    the_ends_of_the_main_road(EVERY_DAY);
}

#[test]
#[ignore = "the large set, asked for by `-- --ignored large`"]
fn large_no_car_drives_past_the_ends_in_half_a_minute() {
    the_ends_of_the_main_road(LARGE);
}

fn over_the_bridge(steps: u32) {
    let tile = tuning::TILE_SIZE as f64;
    let mut street = Street::on_a_main_road(MAIN);
    let size = street.size();
    let at = Vec2::new(street.map.lattice().up().middle_px(MAIN), size.y() - tile);
    let (mut walkers, mut cars) = (0.0_f64, 0.0_f64);
    street.watched_round(at, 1, steps, |now| {
        let over = now.place.y() - size.y();
        match now.id {
            CrowdId::Walker(_) => walkers = walkers.max(over),
            CrowdId::Car(_) => cars = cars.max(over),
        }
    });
    assert!(
        walkers <= tile + 1.0,
        "no walker overruns by more than a tile: {walkers}"
    );
    assert!(cars > tile * 2.0, "a car on the bridge does: {cars}");
}

#[test]
fn only_cars_go_over_the_bridge() {
    over_the_bridge(EVERY_DAY);
}

#[test]
#[ignore = "the large set, asked for by `-- --ignored large`"]
fn large_only_cars_go_over_the_bridge_in_half_a_minute() {
    over_the_bridge(LARGE);
}

fn over_the_plain_edges(steps: u32) {
    let tile = tuning::TILE_SIZE as f64;
    let size = Street::new().size();
    let aside = bare_streets().0.up().start_px(MAIN) * 0.5;
    let edges = [
        ("north", Vec2::new(aside, tile)),
        ("south", Vec2::new(aside, size.y() - tile)),
        ("west", Vec2::new(tile, size.y() * 0.5)),
        ("east", Vec2::new(size.x() - tile, size.y() * 0.5)),
    ];
    for (which, (edge, at)) in edges.into_iter().enumerate() {
        let mut street = Street::on_a_main_road(MAIN);
        let mut places = Vec::new();
        street.watched_round(at, 30 + which as i64, steps, |now| places.push(now.place));
        let out = places
            .iter()
            .filter(|at| !street.is_on_the_map(**at))
            .count();
        assert_eq!(out, 0, "{edge}: of {}", places.len());
        // Somebody came up to that edge, or nobody was there to cross it.
        let size = street.size();
        let is_near = |at: &&Vec2| match edge {
            "north" => at.y() < 4.0 * tile,
            "south" => at.y() > size.y() - 4.0 * tile,
            "west" => at.x() < 4.0 * tile,
            _ => at.x() > size.x() - 4.0 * tile,
        };
        assert!(places.iter().any(|at| is_near(&at)), "{edge}");
    }
}

#[test]
fn nobody_enters_across_a_plain_edge() {
    over_the_plain_edges(EVERY_DAY / 2);
}

#[test]
#[ignore = "the large set, asked for by `-- --ignored large`"]
fn large_nobody_enters_across_a_plain_edge_in_half_a_minute() {
    over_the_plain_edges(LARGE);
}

impl Street {
    /// How far a picture reaches along its street past the body's middle, as its own kind says.
    fn picture_reach(&self, now: &LaneBodyNow) -> f64 {
        match now.id {
            CrowdId::Walker(_) => {
                Walker::new(WalkerId(0), self.kit.curb_grounds(), 1).picture_reach(now.runs_up)
            }
            CrowdId::Car(_) => {
                let sizes = CarSizes::new(self.map.lattice(), &rows::PictureSizes::default());
                Car::new(Rc::new(sizes)).picture_reach(now.runs_up)
            }
        }
    }

    /// How many px short of its picture's room the body is, along its street: nothing when the whole of it is on the map.
    fn short_of_room(&self, now: &LaneBodyNow) -> f64 {
        let size = self.size();
        let (along, limit) = if now.runs_up {
            (now.place.y(), size.y())
        } else {
            (now.place.x(), size.x())
        };
        let reach = self.picture_reach(now);
        base::floats::maxf(
            0.0,
            base::floats::maxf(reach - along, along - (limit - reach)),
        )
    }
}

/// The morning places every walker with his whole picture inside the map, and so is whoever is put down anew later, a
/// car too (`tests/crowd_closures_rig.gd`), on streets with no main road, whose ends alone go on past the map.
///
/// The morning's cars are not asked: the one its queue pushes back behind the car ahead can stand part past the edge,
/// in the old game as here, so the old case's claim for them holds in neither.
#[test]
fn the_crowd_is_put_down_with_room_for_its_picture() {
    let tile = tuning::TILE_SIZE as f64;
    let size = Street::new().size();
    let edges = [
        Vec2::new(tile, size.y() * 0.5),
        Vec2::new(size.x() * 0.5, tile),
        Vec2::new(size.x() - tile, size.y() * 0.5),
        Vec2::new(size.x() * 0.5, size.y() - tile),
    ];
    for (which, at) in edges.into_iter().enumerate() {
        let mut street = Street::new();
        let day = crate::DayOfTheCrowd {
            day: 1,
            focus: Some(at),
            is_empty: false,
            is_city_view: false,
            walkers_uniformly: false,
            walkers_by: 1.0,
            cars_by: 1.0,
        };
        street.focus = Some(at);
        let mut draws = base::Random::new(40 + which as i64);
        street
            .keeper
            .start_day(&mut around!(street), None, &day, &mut draws);
        assert!(street.keeper.bodies.len() > 20);
        for body in &street.keeper.bodies {
            let now = body.now();
            if matches!(now.id, CrowdId::Car(_)) {
                continue;
            }
            let short = street.short_of_room(now);
            assert_eq!(short, 0.0, "the morning, {which}: {now:?}");
        }
        // Whoever jumps from one step to the next has been put down anew.
        let mut was: Vec<(CrowdId, Vec2)> = Vec::new();
        let mut put_down = 0;
        for step in 0..EVERY_DAY {
            was.clear();
            was.extend(
                street
                    .keeper
                    .bodies
                    .iter()
                    .map(|body| (body.now().id, body.now().place)),
            );
            let (mut orders, mut told) = (Vec::new(), Vec::new());
            street
                .keeper
                .step(&mut around!(street), None, STEP, &mut orders, &mut told);
            for (body, before) in street.keeper.bodies.iter().zip(&was) {
                let now = body.now();
                assert_eq!(now.id, before.0, "the list keeps its order");
                if now.place.distance_to(before.1) > 4.0 * tile {
                    put_down += 1;
                    let short = street.short_of_room(now);
                    assert_eq!(short, 0.0, "step {step}, {which}: {now:?}");
                }
            }
        }
        assert!(put_down > 0, "{which}: somebody was put down anew");
    }
}

/// The streets round her home are held for the home alone, and the crowd goes on down them.
#[test]
fn her_own_doorstep_hold_shuts_no_street_of_the_crowd() {
    let mut street = Street::new();
    let home = CellRect::at(Cell::new(4, 4), Cell::ONE);
    let network = StreetNetwork::new(street.map.lattice());
    let round: Vec<_> = network.around_blocks(home);
    assert_eq!(round.len(), 4);
    for segment in &round {
        street.today.hold_segment(segment.key(), HeldFor::Home);
    }
    let lattice = street.map.lattice().clone();
    let at = Vec2::new(
        lattice.up().middle_px(4),
        lattice.across().middle_px(4) + 200.0,
    );
    let (mut walkers, mut cars) = (0, 0);
    let mut seen = Vec::new();
    street.watched_round(at, 4242, EVERY_DAY / 2, |now| {
        seen.push((now.id, now.place))
    });
    for (id, place) in seen {
        let tile = street.city().world_to_tile(place);
        let here = network.segment_containing(tile);
        if here.is_some_and(|here| round.iter().any(|one| one.key() == here.key())) {
            match id {
                CrowdId::Walker(_) => walkers += 1,
                CrowdId::Car(_) => cars += 1,
            }
        }
    }
    assert!(walkers > 0 && cars > 0, "{walkers} walkers, {cars} cars");
}
