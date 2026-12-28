//! What a player meets of every made city, past what the maker's own check asks (`validation`): the rules of the old
//! `tests/test_generator.gd`, `test_generator_sizes.gd` and `test_blocks.gd` that no other test here holds, on the
//! sweep and on the smallest and narrowest sizes a run may be started on.

use super::stand_ins::{NothingRefused, sizes_named, sweep};
use crate::zones::{MIN_CALM_ZONES, the_square};
use crate::{generate, validation_problems};
use base::{BlockPurpose, Cell, CellRect, RunTrace, TileType, tuning};
use facts::CityMap;

/// The pieces of a precinct's end: `length` tiles along the precinct from `along`, `width` tiles across it from
/// `across`.
fn along_and_across(runs_up: bool, along: i64, length: i64, across: i64, width: i64) -> CellRect {
    let [along, length, across, width] = [along, length, across, width].map(|one| one as i32);
    if runs_up {
        CellRect::new(across, along, width, length)
    } else {
        CellRect::new(along, across, length, width)
    }
}

/// Every block belongs to one lot, and the lot to one arc: a zone's blocks share their anchor's, and only the
/// anchor has one.
fn every_block_has_an_arc_through_its_lot(which: &str, city: &facts::CityDraft) {
    let map = city.laid();
    let blocks = CellRect::at(Cell::ZERO, Cell::new(11, 11));
    for block in blocks.cells() {
        let anchor = map.anchor_of(block);
        assert!(map.plan_of(anchor).is_some(), "{which}: {block:?}");
        assert_eq!(map.plan_of(block).is_some(), block == anchor, "{which}");
    }
}

fn a_calm_zone_is_one_lot_of_one_kind_of_ground(which: &str, city: &facts::CityDraft) {
    let map = city.laid();
    let (mut open, mut squares, mut complexes) = (0, 0, 0);
    for anchor in map.zone_anchors() {
        let footprint = map.zone_footprint(anchor);
        assert!(
            tuning::CALM_ZONE_SHAPES.contains(&footprint.size),
            "{which}"
        );
        for block in footprint.cells() {
            assert_eq!(map.anchor_of(block), anchor, "{which}");
        }
        if map.starting_purpose(anchor) == BlockPurpose::Courtyard {
            complexes += 1;
            continue;
        }
        open += 1;
        squares += i64::from(footprint.size == the_square());
        let footing = map.layout_of(anchor).expect("a layout").monument_rect();
        for tile in map.lot_rect(anchor).cells() {
            assert!(
                map.is_walkable(tile) || footing.has_cell(tile),
                "{which}: {tile:?}"
            );
            let kind = map.laid_tile(tile);
            assert!(
                kind == TileType::Playground
                    || facts::Tile::is_calm(kind)
                    || footing.has_cell(tile),
                "{which}: {kind:?}"
            );
        }
    }
    assert!(
        (MIN_CALM_ZONES..=tuning::MAX_CALM_ZONES).contains(&open),
        "{which}: {open}"
    );
    assert!(squares >= 1, "{which}");
    assert!(complexes <= tuning::MAX_APARTMENT_COMPLEXES, "{which}");
}

/// Whatever one street is shut, some calm ground is still reached from home.
fn no_one_street_cuts_home_off_from_every_calm_area(which: &str, city: &facts::CityDraft) {
    let now = city.so_far();
    let map = now.map;
    let doorstep = map.doorstep_tiles()[0];
    for segment in map.street_network().segments() {
        let ground = segment.tile_rect();
        if ground.has_cell(doorstep) {
            continue;
        }
        let shut = ground.cells().collect();
        let field = now.walk_field(map.home_tile_rect().position, &shut);
        assert!(
            now.reaches_calm_outside(&field, CellRect::default()),
            "{which}: shutting {:?} cuts every calm area off",
            segment.key()
        );
    }
}

fn no_calm_area_is_at_the_maps_edge_or_beside_the_main_road(which: &str, city: &facts::CityDraft) {
    let now = city.so_far();
    let main_road = now.map.main_road_corridor();
    for &anchor in now.today.calm_blocks_now() {
        for block in now.map.lot_blocks(anchor).cells() {
            assert!(
                CellRect::new(1, 1, 9, 9).has_cell(block),
                "{which}: {block:?}"
            );
            let column = i64::from(block.x);
            assert!(
                column != main_road && column != main_road - 1,
                "{which}: {block:?} beside {main_road}"
            );
        }
    }
}

/// Where a precinct meets a crossing street, the crossing loses its arm into the paving and stays a junction of the
/// cars' road.
fn a_precinct_ends_in_a_t_junction(which: &str, city: &facts::CityDraft) -> i64 {
    let mut ends = 0;
    let map = city.laid();
    let lattice = map.lattice();
    for span in map.precinct_stretches() {
        let street = lattice.streets(span.runs_up);
        let crossing = lattice.streets(!span.runs_up);
        let across = street.start_of(span.corridor) + street.road_start();
        let arms = [
            (crossing.start_of(span.from_block), crossing.road_end()),
            (crossing.start_of(span.to_block + 1), 0),
        ];
        for (box_start, spur) in arms {
            let spur = along_and_across(
                span.runs_up,
                box_start + spur,
                lattice.sidewalk(),
                across,
                street.road(),
            );
            for tile in spur.cells() {
                assert_ne!(map.laid_tile(tile), TileType::Crossing, "{which}: {tile:?}");
            }
            let middle = along_and_across(
                span.runs_up,
                box_start + crossing.road_start(),
                crossing.road(),
                across,
                street.road(),
            );
            if !map.is_street(middle.position) {
                continue;
            }
            ends += 1;
            for tile in middle.cells() {
                assert_eq!(map.laid_tile(tile), TileType::Road, "{which}: {tile:?}");
            }
        }
    }
    ends
}

/// The park's layout stands the playground the block was laid with, inside its open ground, and there is a bench to
/// sit on by its paths.
fn every_park_is_laid_out_with_its_playground_and_its_benches(
    which: &str,
    city: &facts::CityDraft,
) -> i64 {
    let mut parks = 0;
    let map = city.laid();
    for block in map.blocks_with_plans() {
        if map.starting_purpose(block) != BlockPurpose::Park {
            continue;
        }
        parks += 1;
        let layout = map.layout_of(block).expect("a layout");
        let park = map.park_layout(block).expect("a park's layout");
        assert_eq!(park.playground(), layout.playground_rect(), "{which}");
        assert!(
            layout.open_ground().grow(-1).encloses(park.playground()),
            "{which}"
        );
        let furniture = map.park_furniture(block).expect("its furniture");
        assert!(furniture.benches().len() >= 2, "{which}: {block:?}");
    }
    parks
}

fn an_alley_is_one_route_cell_wide(which: &str, city: &facts::CityDraft) -> i64 {
    let mut alleys = 0;
    let map = city.laid();
    for &alley in map.alley_lots() {
        alleys += 1;
        let cells = map.route_cells();
        let cell = cells.rect_of(cells.cell_of(alley.position));
        let is_one = if i64::from(alley.size.x) == tuning::ALLEY_WIDTH_TILES {
            cell.position.x == alley.position.x && cell.size.x == alley.size.x
        } else {
            cell.position.y == alley.position.y && cell.size.y == alley.size.y
        };
        assert!(is_one, "{which}: {alley:?} in {cell:?}");
    }
    alleys
}

/// The rules of one city each, all asked of the sweep, which is made once.
#[test]
fn every_city_of_the_sweep_is_the_one_a_player_is_owed() {
    let (mut ends, mut parks, mut alleys) = (0, 0, 0);
    for (index, (which, city)) in sweep().into_iter().enumerate() {
        every_block_has_an_arc_through_its_lot(&which, &city);
        a_calm_zone_is_one_lot_of_one_kind_of_ground(&which, &city);
        no_calm_area_is_at_the_maps_edge_or_beside_the_main_road(&which, &city);
        ends += a_precinct_ends_in_a_t_junction(&which, &city);
        parks += every_park_is_laid_out_with_its_playground_and_its_benches(&which, &city);
        alleys += an_alley_is_one_route_cell_wide(&which, &city);
        // A flood per street is the dear part, so a few of the cities are asked.
        if index % 16 == 0 {
            no_one_street_cuts_home_off_from_every_calm_area(&which, &city);
        }
    }
    assert!(ends > 0 && parks > 0 && alleys > 0);
}

/// How wide a court's way in is, across it, in px.
fn width_of_a_way_in(map: &CityMap, way: CellRect) -> f64 {
    let opens_up_or_down = map.is_walkable(way.position + Cell::UP)
        && map.is_walkable(Cell::new(way.position.x, way.end().y));
    let ground = map.grid().rect_of(way);
    f64::from(if opens_up_or_down {
        ground.size.x
    } else {
        ground.size.y
    })
}

/// The sizes at the ends of what a run may be started on keep the city's guarantees, their solid ground is covered
/// once, and every court's way in lets her through.
#[test]
fn the_smallest_and_largest_sizes_keep_every_guarantee() {
    for sizes in ["shallow", "narrow", "wide", "large"] {
        let lattice = sizes_named(sizes);
        let mut ways_in = 0;
        for seed in [1000, 8919] {
            let city = generate(seed, &lattice, &NothingRefused, &mut RunTrace::new());
            let map = city.laid();
            assert_eq!(
                validation_problems(city.so_far(), &NothingRefused),
                Vec::<String>::new(),
                "{sizes} {seed}"
            );
            let lots = [map.building_lots(), map.front_yard_lots()].concat();
            let covered: i64 = lots.iter().map(|lot| lot.area()).sum();
            let solid = map.laid_tiles_of_type(TileType::Building).len() as i64;
            assert_eq!(covered, solid, "{sizes} {seed}");
            for block in map.blocks_with_layouts() {
                for way in map.layout_of(block).expect("a layout").passage_rects() {
                    ways_in += 1;
                    let wide = width_of_a_way_in(map, way);
                    assert!(
                        wide >= 2.0 * tuning::PLAYER_BODY_RADIUS + 4.0,
                        "{sizes} {seed}: {wide} px"
                    );
                }
            }
        }
        assert!(ways_in > 0, "{sizes}");
    }
}

/// The arcs are the seed's: the same seed plans the same ones, another seed others.
#[test]
fn a_seed_plans_the_same_arcs_again() {
    let lattice = sizes_named("even");
    let arcs = |seed: i64| {
        let city = generate(seed, &lattice, &NothingRefused, &mut RunTrace::new());
        let map = city.laid();
        map.blocks_with_plans()
            .into_iter()
            .map(|block| {
                format!(
                    "{block:?} {:?}",
                    map.plan_of(block).expect("a plan").steps_in_order()
                )
            })
            .collect::<Vec<_>>()
    };
    assert_eq!(arcs(8919), arcs(8919));
    assert!(arcs(8919) != arcs(16838));
}

/// A calm area is a route and no lap: one walk across it does not fill the meter, a walk across a zone fills a
/// quarter of it or more, and a small area costs about as many walks across as a big one.
#[test]
fn a_calm_zone_is_a_route_rather_than_a_lap() {
    let lattice = sizes_named("even");
    let shapes = [Cell::ONE]
        .into_iter()
        .chain(tuning::CALM_ZONE_SHAPES.iter().copied());
    let walks_to_fill: Vec<f64> = shapes
        .map(|shape| {
            let tiles = lattice.blocks_rect(CellRect::at(Cell::ONE, shape));
            let mut way = lattice.grid().rect_of(tiles).size;
            if shape.x > shape.y {
                way.y = 0.0;
            } else if shape.y > shape.x {
                way.x = 0.0;
            }
            let area = f64::from(shape.x * shape.y);
            let fill = tuning::METER_MAX / tuning::sleepiness_gain_calm(area);
            let across = way.length() / tuning::WALK_SPEED;
            assert!(across < fill, "{shape:?}: {across} s of {fill}");
            assert!(shape == Cell::ONE || across > fill * 0.25, "{shape:?}");
            fill / across
        })
        .collect();
    let most = walks_to_fill
        .iter()
        .fold(0.0_f64, |most, &one| most.max(one));
    let least = walks_to_fill
        .iter()
        .fold(most, |least, &one| least.min(one));
    assert!(most / least < 1.5, "{walks_to_fill:?}");
}
