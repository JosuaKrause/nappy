//! Made cities: what holds of every one, whatever was drawn. The answers of the routes and the regions are made up
//! (`stand_ins.rs`), and `old_game.rs` lays recorded cities beside the old game's.

mod guarantees;
mod old_game;
pub(crate) mod stand_ins;

use crate::pieces::least_rows_of;
use crate::street_kinds::precinct_rect;
use crate::{CityPins, FAULT, PinnedStation, city_with_pins, generate, validation_problems};
use base::{BlockPurpose, Cell, CellRect, RunTrace, StreetId, StreetKind, TileType, tuning};
use facts::{CityDraft, CityMap, CityNow, LessonWalk, RouteTree, TutorialRoute};
use ports::CityChecks;
use stand_ins::{NothingRefused, OneRegion, sizes_named, sweep};
use std::collections::BTreeSet;

fn overlap(lots: &[CellRect]) -> bool {
    let mut seen = BTreeSet::new();
    lots.iter()
        .flat_map(|lot| lot.cells())
        .any(|tile| !seen.insert(tile))
}

/// The streets a wall was built across, each with its wall: those built over in part.
fn dead_ends(map: &CityMap) -> Vec<(StreetId, CellRect)> {
    let whole = |key: &StreetId| map.street_network().by_key(*key).unwrap().tile_rect();
    map.streets_built_over()
        .iter()
        .filter(|(key, ground)| whole(key) != **ground)
        .map(|(key, ground)| (*key, *ground))
        .collect()
}

#[test]
fn every_city_of_the_sweep_keeps_its_rules() {
    let (mut squares, mut monuments) = (0, BTreeSet::new());
    let (mut courts, mut complexes, mut alleys, mut landmarks, mut ends_at_the_spine) =
        (0, 0, 0, 0, 0);
    for (which, city) in sweep() {
        let map = city.laid();
        let lattice = map.lattice();
        assert_eq!(
            validation_problems(city.so_far(), &NothingRefused),
            Vec::<String>::new(),
            "{which}"
        );

        // Buildings and front yards cover every solid tile once.
        let lots = [map.building_lots(), map.front_yard_lots()].concat();
        let solid = map.laid_tiles_of_type(TileType::Building).len() as i64;
        let covered: i64 = lots.iter().map(|lot| lot.area()).sum();
        assert_eq!(covered, solid, "{which}");
        assert!(!overlap(&lots), "{which}");
        let is_deep = |lot: &CellRect| i64::from(lot.size.y) >= least_rows_of(map, *lot);
        assert!(map.building_lots().iter().all(is_deep), "{which}");

        // Her home is in the middle block, open to its street, with no alley on the block and a yard on each side where a
        // building does not fit.
        let (home, block) = (map.home_tile_rect(), map.home_block_coordinate());
        assert_eq!(block, Cell::new(5, 5), "{which}");
        assert_eq!(home.end().y, lattice.block_rect(block).end().y, "{which}");
        assert!(
            home.cells()
                .all(|tile| map.laid_tile(tile) == TileType::Home)
        );
        assert!(map.is_walkable(home.position + Cell::DOWN * 2), "{which}");
        assert!(!map.layout_of(block).unwrap().has_alley(), "{which}");
        let yards = if map.least_building_rows() > 2 { 2 } else { 0 };
        assert_eq!(map.front_yard_lots().len(), yards, "{which}");

        // Two precincts of three blocks, on ground nobody built over and no car drives on, the main road through neither.
        let main_road = map.main_road_corridor();
        assert!((3..=8).contains(&main_road), "{which}");
        assert_eq!(map.precinct_stretches().len(), 2, "{which}");
        for span in map.precinct_stretches() {
            assert_eq!(span.to_block - span.from_block, 2, "{which}");
            assert!(!span.lies_across(main_road), "{which}");
            let is_at_the_spine = span.from_block == main_road || span.to_block == main_road - 1;
            ends_at_the_spine += usize::from(!span.runs_up && is_at_the_spine);
            for tile in precinct_rect(*span, lattice).cells() {
                assert_eq!(map.laid_tile(tile), TileType::Sidewalk, "{which}");
            }
        }

        // No crossing leads onto ground that stopped being a street.
        let zones = map.zone_anchors().into_iter().map(|at| map.lot_rect(at));
        let walls = map.streets_built_over().values().copied();
        for gone in zones.chain(walls) {
            let beside = gone.grow(lattice.sidewalk() as i32);
            for tile in beside.cells().filter(|tile| !gone.has_cell(*tile)) {
                assert_ne!(map.laid_tile(tile), TileType::Crossing, "{which}: {tile:?}");
            }
        }

        for block in map.blocks_with_layouts() {
            let (lot, layout) = (map.lot_rect(block), map.layout_of(block).unwrap());
            if layout.has_alley() {
                alleys += 1;
                let alley = layout.alley_rect();
                let runs_up = i64::from(alley.size.x) == tuning::ALLEY_WIDTH_TILES;
                let least = map.least_building_rows() as i32;
                let from = alley.position - lot.position;
                let after = lot.end() - alley.end();
                if runs_up {
                    assert!(from.x % 2 == 0 && from.x >= 2 && after.x >= 2, "{which}");
                } else {
                    let half = (least / 2).max(1);
                    assert!(from.y % half == 0, "{which}");
                    assert!(from.y >= least && after.y >= least, "{which}");
                }
            }
            match map.starting_purpose(block) {
                BlockPurpose::QuietSquare => {
                    squares += 1;
                    let footing = layout.monument_rect();
                    assert_eq!(footing.size, Cell::new(2, 2), "{which}");
                    let off = lot.end() - footing.end() - (footing.position - lot.position);
                    assert_eq!(off, Cell::new(lot.size.x % 2, lot.size.y % 2), "{which}");
                    assert!(footing.cells().all(|tile| !map.is_walkable(tile)));
                    monuments.insert(format!("{:?}", layout.monument()));
                }
                BlockPurpose::Courtyard => {
                    let court = layout.open_ground();
                    let north = court.position.y - lot.position.y;
                    let south = lot.end().y - court.end().y;
                    let least = map.least_building_rows() as i32;
                    if map.lot_blocks(block).size == Cell::ONE {
                        courts += 1;
                        assert_eq!(court.size, Cell::new(4, 4), "{which}");
                        let leaves = least.min((lot.size.y - 4) / 2);
                        assert!(north >= leaves && south >= leaves, "{which}");
                    } else {
                        complexes += 1;
                        assert_eq!(court.size, lattice.block_size() + Cell::new(2, 2));
                        assert!(north >= least && south >= least, "{which}");
                        assert_eq!(north % (least / 2).max(1), 0, "{which}");
                    }
                    let ways_in = layout.passage_rects();
                    assert_eq!(ways_in.len() as i64, lattice.sizes().archways(), "{which}");
                    for way in &ways_in {
                        assert!(lot.encloses(*way) && !way.intersects(court), "{which}");
                        assert!(way.grow(1).intersects(court), "{which}");
                        let leaves_the_lot = |tile: Cell| !lot.has_cell(tile);
                        assert!(way.grow(1).cells().any(leaves_the_lot), "{which}");
                    }
                    if let [one, other] = ways_in[..] {
                        // Each through the middle of the side across from the other's.
                        let (a, b) = (
                            one.center() - court.center(),
                            other.center() - court.center(),
                        );
                        assert!(a.x * b.x < 0 || a.y * b.y < 0, "{which}");
                    }
                }
                _ => {}
            }
        }

        // Four to eight dead ends: ordinary streets off her door and off the calm, a wall at one end of each.
        let ends = dead_ends(map);
        assert!((4..=8).contains(&ends.len()), "{which}: {}", ends.len());
        let now = city.so_far();
        let calm: BTreeSet<Cell> = now
            .today
            .calm_blocks_now()
            .iter()
            .flat_map(|at| map.lot_blocks(*at).cells())
            .collect();
        for (key, wall) in ends {
            let street = map.street_network().by_key(key).unwrap();
            let ground = street.tile_rect();
            assert!(
                !map.has_street(key) && key != map.home_street().key(),
                "{which}"
            );
            assert_eq!(
                map.street_kind_at(!street.is_horizontal(), ground.center()),
                StreetKind::Ordinary
            );
            let across = if key.runs_up { Cell::LEFT } else { Cell::UP };
            let beside = [key.junction, key.junction + across];
            assert!(!beside.iter().any(|block| calm.contains(block)), "{which}");
            let deep = if street.is_horizontal() {
                wall.size.x
            } else {
                wall.size.y
            };
            let least = map.least_building_rows().max(2) as i32;
            assert_eq!(
                deep,
                if street.is_horizontal() { 2 } else { least },
                "{which}"
            );
            assert!(ground.encloses(wall), "{which}: inside its street");
            assert!(wall.position == ground.position || wall.end() == ground.end());
        }

        // One or two large buildings, the station among them, solid, with one street each gone.
        let pairs = map.big_building_pairs();
        assert!((1..=2).contains(&pairs.len()), "{which}");
        landmarks += pairs.len() - 1;
        for pair in pairs {
            let mass = lattice.blocks_rect(*pair);
            assert!(mass.cells().all(|tile| !map.is_walkable(tile)), "{which}");
            assert!(map.building_lots().contains(&mass), "{which}");
            for block in pair.cells() {
                assert_eq!(map.starting_purpose(block), BlockPurpose::BigBuilding);
            }
        }
        let door = map.power_station_door_tiles();
        let mass = lattice.blocks_rect(map.power_station_blocks());
        assert_eq!(
            (door.size, door.position.y),
            (Cell::new(2, 1), mass.end().y)
        );
        assert!(door.cells().all(|tile| map.is_walkable(tile)), "{which}");
        for block in map.blocks_with_plans() {
            assert!(
                map.plan_of(block).unwrap().steps_in_order()[1..]
                    .iter()
                    .all(|step| {
                        let first = match step.becomes() {
                            BlockPurpose::BurntOut => 3,
                            _ => 8,
                        };
                        (first..=13).contains(&step.earliest_day())
                    })
            );
        }
    }
    assert!(squares > 0 && monuments.len() == 2 && courts > 0 && complexes > 0);
    assert!(alleys > 0 && landmarks > 0 && ends_at_the_spine > 0);
}

#[test]
fn a_seed_gives_the_same_city_again_and_another_seed_another() {
    let lattice = sizes_named("even");
    let of = |seed: i64| {
        let mut trace = RunTrace::new();
        let city = generate(seed, &lattice, &NothingRefused, &mut trace);
        city.laid().laid_tiles().to_vec()
    };
    assert_eq!(of(8919), of(8919));
    assert!(of(8919) != of(16838));
}

/// Every candidate for the station is built and taken down again, which leaves the city as it was but for the station, and
/// after the last seed the search gives what it has and says so.
#[test]
fn a_city_nothing_passes_is_given_with_a_line_in_the_log() {
    let lattice = sizes_named("even");
    let mut trace = RunTrace::new();
    let city = generate(1000, &lattice, &OneRegion, &mut trace);
    assert_eq!(city.laid().city_seed(), 1063);
    let told = trace.take();
    assert_eq!(told.len(), 1);
    assert_eq!(told[0].kind, FAULT);
    assert_eq!(
        told[0].text,
        "CityGenerator: no seed near 1000 satisfied every guarantee (no power station was placed)"
    );
    let lots = [city.laid().building_lots(), city.laid().front_yard_lots()].concat();
    let map = city.laid();
    for street in map.street_network().segments() {
        let ground = street.tile_rect();
        let mut zones = map.zone_anchors().into_iter().map(|at| map.lot_rect(at));
        let is_gone = zones.any(|lot| lot.encloses(ground)) || map.is_hard_blocker(street.key());
        assert_eq!(map.has_street(street.key()), !is_gone, "{:?}", street.key());
    }
    let solid = city.laid().laid_tiles_of_type(TileType::Building).len();
    assert_eq!(lots.iter().map(|lot| lot.area()).sum::<i64>(), solid as i64);
}

#[test]
fn a_scenes_city_has_no_tutorial() {
    let (lattice, pins) = (sizes_named("even"), Default::default());
    let mut trace = RunTrace::new();
    let city = city_with_pins(1000, &lattice, &pins, &NothingRefused, &mut trace);
    assert!(city.laid().tutorial_ground().is_none());
}

/// Regions that are all one for the city of one seed, and as `NothingRefused` has them for every other.
struct RefusedAt(i64);

impl CityChecks for RefusedAt {
    fn runs_routes(&self, city: CityNow<'_>) -> RouteTree {
        NothingRefused.runs_routes(city)
    }
    fn lesson_route(&self, city: CityNow<'_>, walk: &LessonWalk) -> Option<TutorialRoute> {
        NothingRefused.lesson_route(city, walk)
    }
    fn assign_regions(&self, city: &mut CityDraft, draws: &mut base::Random) {
        if city.laid().city_seed() == self.0 {
            OneRegion.assign_regions(city, draws);
        } else {
            NothingRefused.assign_regions(city, draws);
        }
    }
}

/// The page takes any seed, and the one after the largest there is is the lowest.
#[test]
fn the_seed_after_the_largest_one_is_the_lowest() {
    let lattice = sizes_named("even");
    let mut trace = RunTrace::new();
    let city = generate(i64::MAX, &lattice, &RefusedAt(i64::MAX), &mut trace);
    assert_eq!(city.laid().city_seed(), i64::MIN);
}

/// Keeps the state of every stream the regions are asked with.
struct Streams(std::cell::RefCell<Vec<i64>>);

impl CityChecks for Streams {
    fn runs_routes(&self, city: CityNow<'_>) -> RouteTree {
        NothingRefused.runs_routes(city)
    }
    fn lesson_route(&self, city: CityNow<'_>, walk: &LessonWalk) -> Option<TutorialRoute> {
        NothingRefused.lesson_route(city, walk)
    }
    fn assign_regions(&self, city: &mut CityDraft, draws: &mut base::Random) {
        self.0.borrow_mut().push(draws.state());
        NothingRefused.assign_regions(city, draws);
    }
}

/// So that they move nothing else the seed decides, and so that each candidate for the station is asked alike.
#[test]
fn the_regions_have_the_seeds_own_stream_at_every_asking() {
    let asked = Streams(Default::default());
    generate(1000, &sizes_named("even"), &asked, &mut RunTrace::new());
    let expected = base::Random::new(base::hash::hash_text("regions:1000")).state();
    let asked = asked.0.into_inner();
    assert!(!asked.is_empty());
    assert!(asked.iter().all(|state| *state == expected));
}

/// No candidate for the station asks for the regions here, since the pinned one stands on her own block.
#[test]
fn a_city_with_no_station_has_its_regions_all_the_same() {
    let pins = CityPins {
        power_station: Some(PinnedStation {
            blocks: CellRect::new(5, 5, 2, 1),
            door_block: Cell::new(5, 5),
        }),
        ..CityPins::default()
    };
    let lattice = sizes_named("even");
    let mut trace = RunTrace::new();
    let city = city_with_pins(1000, &lattice, &pins, &NothingRefused, &mut trace);
    assert!(!city.laid().has_power_station());
    assert!(city.laid().home_region() >= 0);
}
