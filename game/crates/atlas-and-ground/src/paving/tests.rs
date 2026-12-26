//! The rules of `paving.rs`, carried over from `tests/test_ground_paving.gd`, on hand-drawn streets of the game's widths
//! and of others a run may be started on. What is read is the pieces that lie on the tiles: the picture each is of and
//! the px it fills.

use super::*;
use crate::fakes::{Floors, Sheet, game_lattice, lattice_of, lattices, streets, three_streets};
use base::BlockPurpose;
use base::StreetLattice;
use facts::{BlockPlan, CityDraft, ParkPaths};
use rows::ground_kit;

mod places;

/// The ground a hand-drawn tile is painted with: a road and a crossing lie as road, a sidewalk as sidewalk, a park as
/// grass and a playground as its own floor.
fn ground_of(city: CityNow<'_>, tile: Cell) -> i64 {
    match city.tile_at(tile) {
        TileType::Road | TileType::Crossing => tiles::ROAD,
        TileType::Sidewalk => tiles::SIDEWALK,
        TileType::Park => tiles::GRASS,
        TileType::Playground => {
            tiles::play_floor_of(city.map.city_seed(), city.map.lattice().block_of(tile))
        }
        _ => -1,
    }
}

/// What is laid over `over` on the first day, each tile painted as it is drawn or, with `painted`, as that.
struct Laid {
    region: Region,
    sheet: Sheet,
}

fn laid(city: &CityDraft, over: CellRect, painted: Option<i64>) -> Laid {
    let sheet = Sheet::of_the_ground_pictures();
    let floors = Floors::new(|_| -1);
    let asked = GroundAsk {
        city: city.so_far(),
        dressing: &floors,
        route: None,
        pictures: &sheet,
    };
    let mut paving = Paving::new(asked.city);
    let mut region = Region::default();
    for tile in over.cells() {
        let source = painted.unwrap_or_else(|| ground_of(asked.city, tile));
        if source >= 0 {
            let rect = asked.city.map.grid().rect_of(CellRect::at(tile, Cell::ONE));
            paving.lay_on(&mut region, &asked, tile, rect, source);
        }
    }
    Laid { region, sheet }
}

impl Laid {
    /// The sources of the pictures whose name begins with `named`.
    fn named(named: &str) -> Vec<i64> {
        ground_kit::names()
            .into_iter()
            .filter(|name| name.starts_with(named))
            .map(source_of)
            .collect()
    }

    /// Every part laid of the pictures whose name begins with `named`, in the order laid.
    fn parts_of(&self, named: &str) -> Vec<Rect> {
        let sources = Self::named(named);
        self.region
            .pieces
            .iter()
            .filter(|piece| sources.contains(&self.sheet.what(piece.picture).0))
            .map(|piece| piece.on)
            .collect()
    }

    fn has(&self, source: i64) -> bool {
        self.region
            .pieces
            .iter()
            .any(|piece| self.sheet.what(piece.picture).0 == source)
    }
}

/// The least rectangle round `parts`, and how many px they cover together.
fn round_of(parts: &[Rect]) -> Rect {
    parts
        .iter()
        .copied()
        .reduce(Rect::merge)
        .unwrap_or_default()
}

fn area(parts: &[Rect]) -> f64 {
    parts.iter().map(|part| part.area()).sum()
}

fn near(a: f64, b: f64) -> bool {
    (a - b).abs() < 0.001
}

/// The tiles of the map's street `index`, `length` of them from `from`, running up or across.
fn street_tiles(lattice: &StreetLattice, runs_up: bool, from: i32, length: i32) -> CellRect {
    let section = lattice.streets(runs_up);
    let (start, width) = (section.start_of(1) as i32, section.width() as i32);
    if runs_up {
        CellRect::new(start, from, width, length)
    } else {
        CellRect::new(from, start, length, width)
    }
}

#[test]
fn a_crossing_is_whole_bars_on_the_middle_of_its_road() {
    for lattice in lattices() {
        let city = streets(&lattice, three_streets(&lattice), |_| None);
        let laid = laid(&city, lattice.box_rect(Cell::ONE), None);
        for (way, street, every) in [
            ("up", lattice.up(), BARS_UP),
            ("across", lattice.across(), BARS_ACROSS),
        ] {
            let bars = round_of(&laid.parts_of(&format!("crossing_{way}")));
            let (wide, middle) = if way == "up" {
                (bars.size.x(), bars.center().x())
            } else {
                (bars.size.y(), bars.center().y())
            };
            let road = street.road_px();
            assert!(
                wide > road - every && wide <= road,
                "{way}: {wide} of {road}"
            );
            assert_eq!(wide % every, 0.0, "{way}: {wide}");
            assert!(
                (middle - street.middle_px(1)).abs() <= 0.5,
                "{way}: {middle}"
            );
        }
        assert!(
            !laid.parts_of("corner_").is_empty(),
            "the box has its corners"
        );
    }
}

#[test]
fn a_street_has_its_curbs_its_line_and_its_stop_bar_all_along() {
    for lattice in lattices() {
        let city = streets(&lattice, three_streets(&lattice), |_| None);
        let block = lattice.block_rect(Cell::ONE);
        for runs_up in [true, false] {
            let tiles_of = if runs_up {
                street_tiles(&lattice, true, block.position.y, block.size.y)
            } else {
                street_tiles(&lattice, false, block.position.x, block.size.x)
            };
            let street = lattice.streets(runs_up);
            let ground = city.so_far().map.grid().rect_of(tiles_of);
            let laid = laid(&city, tiles_of, None);
            let low = if runs_up {
                ground.position.x()
            } else {
                ground.position.y()
            } + street.sidewalk_px();
            let (near_side, far_side) = if runs_up {
                ("curb_e", "curb_w")
            } else {
                ("curb_s", "curb_n")
            };
            for (picture, place) in [(near_side, low - STRIP), (far_side, low + street.road_px())] {
                let parts = laid.parts_of(picture);
                let strip = round_of(&parts);
                let (at, long, whole) = if runs_up {
                    (strip.position.x(), strip.size.y(), ground.size.y())
                } else {
                    (strip.position.y(), strip.size.x(), ground.size.x())
                };
                assert!(near(at, place), "{picture}: {strip:?}");
                assert!(
                    near(long, whole),
                    "{picture} runs the whole block: {strip:?}"
                );
                assert!(
                    near(area(&parts), strip.area()),
                    "{picture} with no gap, once"
                );
            }
            let line = round_of(&laid.parts_of(if runs_up { "line_up" } else { "line_across" }));
            let (from, long, room, off) = if runs_up {
                (
                    line.position.x(),
                    line.size.y(),
                    ground.size.y(),
                    line.center().y() - ground.center().y(),
                )
            } else {
                (
                    line.position.y(),
                    line.size.x(),
                    ground.size.x(),
                    line.center().x() - ground.center().x(),
                )
            };
            assert!(near(from, low + street.road_px() * 0.5 - 6.0), "{line:?}");
            assert!(
                (long % 64.0).abs() < 0.001 && long > room - 64.0 && off.abs() <= 0.5,
                "as many whole dashes as the block has room for, on its middle: {line:?} in {room}"
            );
            // The bar of the cars that go to the lower or the right end, and of those that come back, each on its half.
            let both = if runs_up {
                ["stop_south", "stop_north"]
            } else {
                ["stop_east", "stop_west"]
            };
            for picture in both {
                let bar = laid.parts_of(picture);
                let whole = round_of(&bar);
                let wide = if runs_up {
                    whole.size.x()
                } else {
                    whole.size.y()
                };
                let half = street.road_px() * 0.5;
                assert!(
                    area(&bar) >= whole.area() && wide > half - 14.0 && wide < half,
                    "{picture} fills its half of the road before the crossing: {wide} of {half}"
                );
            }
        }
    }
}

#[test]
fn a_tile_draws_only_what_is_over_it() {
    for lattice in lattices() {
        let city = streets(&lattice, three_streets(&lattice), |_| None);
        let mut asked = 0;
        for tile in lattice
            .with_the_streets_round(lattice.block_rect(Cell::ONE))
            .cells()
        {
            let one = CellRect::at(tile, Cell::ONE);
            let on = city.so_far().map.grid().rect_of(one);
            for part in laid(&city, one, None).region.pieces {
                asked += 1;
                assert!(on.encloses(part.on), "{tile:?}: {:?} of {on:?}", part.on);
            }
        }
        assert!(asked > 0);
    }
}

#[test]
fn a_street_that_ends_has_a_curb_over_its_mouth() {
    let lattice = game_lattice();
    let mut city = streets(&lattice, three_streets(&lattice), |_| None);
    let box_of = lattice.box_rect(Cell::ONE);
    let up = lattice.up();
    let mouth = CellRect::new(
        box_of.position.x + up.road_start() as i32,
        box_of.position.y,
        up.road() as i32,
        lattice.sidewalk() as i32,
    );
    city.fill_rect(mouth, TileType::Sidewalk);
    let over_the_mouth = laid(&city, mouth, None);
    let curb = round_of(&over_the_mouth.parts_of("curb_s"));
    let ground = city.so_far().map.grid().rect_of(mouth);
    assert!(near(curb.size.x(), ground.size.x()) && near(curb.end().y(), ground.end().y()));
    assert!(over_the_mouth.parts_of("crossing").is_empty());
    let corners = laid(&city, box_of, None);
    assert!(
        !corners.parts_of("ramp_").is_empty(),
        "a corner with one crossing has one lowered curb"
    );
}

#[test]
fn a_curb_on_her_route_is_the_yellow_one() {
    let lattice = game_lattice();
    let city = streets(&lattice, three_streets(&lattice), |_| None);
    let block = lattice.block_rect(Cell::ONE);
    let curb = CellRect::new(
        (lattice.up().start_of(1) + lattice.up().curb_lanes()[0]) as i32,
        block.position.y + 1,
        1,
        1,
    );
    let twin = tiles::route_twin_of(tiles::SIDEWALK_KERB_E);
    let laid = laid(&city, curb, Some(twin));
    assert!(laid.has(tinted_source_of("curb_e")));
    assert!(!laid.has(source_of("curb_e")));
}

#[test]
fn nothing_of_a_street_lies_on_a_precinct() {
    let lattice = game_lattice();
    let city = streets(&lattice, three_streets(&lattice), |_| None);
    let block = lattice.block_rect(Cell::ONE);
    let whole = street_tiles(&lattice, true, block.position.y, block.size.y);
    let laid = laid(&city, whole, Some(tiles::PRECINCT));
    assert!(
        laid.region.pieces.is_empty(),
        "{}",
        laid.region.pieces.len()
    );
}

#[test]
fn a_course_of_slabs_begins_at_the_houses_whatever_a_block_measures() {
    for lattice in lattices() {
        let city = streets(&lattice, three_streets(&lattice), |_| None);
        let paving = Paving::new(city.so_far());
        for index in 0..2 {
            let tile = Cell::new(
                lattice.up().start_of(index) as i32,
                lattice.across().start_of(index) as i32,
            );
            let from = paving.floor_from(city.so_far(), tile, tiles::SIDEWALK);
            let street = Vec2::new(
                lattice.up().start_px(index),
                lattice.across().start_px(index),
            );
            assert!(fposmod(street.x() - from.x(), 32.0) < 0.001, "{from:?}");
            assert!(fposmod(street.y() - from.y(), 20.0) < 0.001, "{from:?}");
        }
    }
}

#[test]
fn the_main_roads_crossing_is_two_dotted_lines_and_there_is_none_at_the_tunnel() {
    let lattice = game_lattice();
    let mut city = streets(&lattice, three_streets(&lattice), |_| None);
    city.lay_main_road(1);
    let road = CellRect::new(
        (lattice.up().start_of(1) + lattice.up().road_start()) as i32,
        0,
        lattice.up().road() as i32,
        lattice.sidewalk() as i32,
    );
    for number in [1, 0] {
        let arm = CellRect::at(
            road.position + Cell::new(0, lattice.across().start_of(number) as i32),
            road.size,
        );
        let laid = laid(&city, arm, Some(tiles::ROAD));
        let ground = city.so_far().map.grid().rect_of(arm);
        if number == 0 {
            assert!(laid.parts_of("crossing_").is_empty());
            assert!(!laid.parts_of("line_main").is_empty());
        } else {
            let north = round_of(&laid.parts_of("crossing_main_n"));
            let south = round_of(&laid.parts_of("crossing_main_s"));
            assert!(near(north.position.y(), ground.position.y()), "{north:?}");
            assert!(near(south.end().y(), ground.end().y()), "{south:?}");
            assert!(laid.parts_of("crossing_up").is_empty());
        }
    }
}

#[test]
fn every_curve_a_path_may_take_has_a_picture_as_long_as_the_curve() {
    let up = ground_kit::size_of("path_up").x();
    let across = ground_kit::size_of("path_across").y();
    for (far, long) in ParkPaths::CURVES {
        for end in ["e", "w"] {
            assert_eq!(
                ground_kit::size_of(&format!("path_up_{far}_{end}")),
                Vec2::new(up + far as f64, long as f64)
            );
        }
        for end in ["n", "s"] {
            assert_eq!(
                ground_kit::size_of(&format!("path_across_{far}_{end}")),
                Vec2::new(long as f64, across + far as f64)
            );
        }
    }
}

/// A block of the drawn city made a park, with the playground its layout gives it, as the generator carves one.
fn lay_a_park(city: &mut CityDraft, block: Cell) {
    let tiles_of = city.so_far().map.lattice().block_rect(block);
    city.fill_rect(tiles_of, TileType::Park);
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(tiles_of);
    city.carve_block(block, layout.clone());
    let playground = city.laid().park_layout(block).expect("a park").playground();
    layout.carve_playground(playground);
    city.fill_rect(layout.playground_rect(), TileType::Playground);
    city.carve_block(block, layout);
    city.plan_block(block, BlockPlan::of(BlockPurpose::Park));
}

/// A drawn city whose blocks up to `blocks` have streets round them.
fn city_of(lattice: &StreetLattice, blocks: Cell) -> CityDraft {
    let size = lattice.box_rect(blocks + Cell::ONE).end();
    streets(lattice, size, |_| None)
}

/// **Where a way comes out it keeps its whole row of stones**, and nothing laid after the stones lies over them: parks
/// of one block, whose open place is the small one, and of a larger block, whose open place is the large one.
#[test]
fn a_way_keeps_its_stones_where_it_comes_out() {
    let mut places = Vec::new();
    for size in ["10x10", "18x18"] {
        let lattice = lattice_of(&[("block", size)]);
        let mut city = city_of(&lattice, Cell::new(7, 2));
        let blocks: Vec<Cell> = (0..6).map(|number| Cell::new(1 + number, 2)).collect();
        for &block in &blocks {
            lay_a_park(&mut city, block);
        }
        let round_them = blocks
            .iter()
            .map(|&block| lattice.block_rect(block))
            .reduce(CellRect::merge)
            .expect("there are parks");
        let laid = laid(&city, round_them, None);
        let stone_sources = Laid::named("mouth_");
        let pieces = &laid.region.pieces;
        for (index, stone) in pieces.iter().enumerate() {
            if !stone_sources.contains(&laid.sheet.what(stone.picture).0) {
                continue;
            }
            for later in &pieces[index + 1..] {
                assert!(
                    !later.on.intersects(stone.on),
                    "{size}: {later:?} over {stone:?}"
                );
            }
        }
        let row = ground_kit::size_of("mouth_n");
        let level = ground_kit::size_of("mouth_e");
        let mut rows = 0.0;
        for &block in &blocks {
            let paths = city.laid().park_layout(block).expect("a park").paths();
            places.push(paths.place().to_string());
            for way in paths.runs() {
                rows += if way.toward().x == 0 {
                    row.x() * row.y()
                } else {
                    level.x() * level.y()
                };
            }
        }
        let stones = area(&laid.parts_of("mouth_"));
        assert!(
            rows > 0.0 && near(stones, rows),
            "{size}: {stones} of {rows}"
        );
    }
    for place in ["small", "large"] {
        assert!(
            places.iter().any(|asked| asked == place),
            "no {place} place"
        );
    }
}

#[test]
fn a_parks_paths_are_whole_from_its_sides_to_the_round_place() {
    let lattice = game_lattice();
    let mut city = city_of(&lattice, Cell::new(3, 3));
    let block = Cell::new(2, 2);
    lay_a_park(&mut city, block);
    let laid = laid(&city, lattice.block_rect(block), None);
    let paths = city.laid().park_layout(block).expect("a park").paths();
    assert!(paths.runs().len() > 1 && !laid.parts_of("round_").is_empty());
    let mut gravel = laid.parts_of("path_");
    gravel.extend(laid.parts_of("round_"));
    for way in paths.runs() {
        let points = way.points();
        for pair in points.windows(2) {
            for step in 0..=20 {
                let at = pair[0].lerp(pair[1], f64::from(step) / 20.0);
                assert!(
                    gravel.iter().any(|part| part.grow(0.5).has_point(at)),
                    "a way is gravel from end to end: bare at {at:?}"
                );
            }
        }
    }
    assert!(laid.parts_of("mouth_").len() >= paths.runs().len());
}

#[test]
fn a_playground_has_concrete_all_round_and_its_floor_begins_at_its_corner() {
    for lattice in lattices() {
        let mut city = city_of(&lattice, Cell::new(3, 3));
        let block = Cell::new(2, 2);
        lay_a_park(&mut city, block);
        let tiles_of = city
            .laid()
            .layout_of(block)
            .expect("carved")
            .playground_rect();
        let ground = city.laid().grid().rect_of(tiles_of);
        let laid = laid(&city, tiles_of, None);
        for side in ["n", "s", "w", "e"] {
            let band = round_of(&laid.parts_of(&format!("play_edge_{side}")));
            let (long, side_long) = if side == "n" || side == "s" {
                (band.size.x(), ground.size.x())
            } else {
                (band.size.y(), ground.size.y())
            };
            assert!(
                ground.encloses(band) && near(long, side_long),
                "the concrete runs the whole {side} side: {band:?} of {ground:?}"
            );
        }
        let paved = tiles::play_floor_of(city.laid().city_seed(), block);
        let paving = Paving::new(city.so_far());
        assert_eq!(
            paving.floor_from(city.so_far(), tiles_of.position, paved),
            ground.position
        );
    }
}

#[test]
fn what_lies_by_a_road_tiles_middle_lies_on_a_whole_px_the_lower_where_the_tile_is_odd() {
    // Roads whose outer tiles are 33 px.
    let odd = lattice_of(&[("streets-up", "96,162"), ("streets-across", "64,98")]);
    let mut halves = 0;
    for street in [odd.up(), odd.across()] {
        for at in 0..street.road() {
            let offset = street.road_start() + at;
            let (low, high) = (street.px_of(offset), street.px_of(offset + 1));
            let middle = middle_of(street, at);
            assert_eq!(middle.fract(), 0.0, "{low} to {high}");
            let short = (high - middle) - (middle - low);
            assert!(short == 0.0 || short == 1.0, "{middle} in {low} to {high}");
            halves += u32::from(short == 1.0);
        }
    }
    assert!(halves > 0, "a tile of an odd number of px was asked");
}

#[test]
fn an_alley_has_its_gutter_its_mouth_and_from_four_steps_of_length_a_drain() {
    let lattice = game_lattice();
    let block = lattice.block_rect(Cell::ONE);
    for long in [3, 4] {
        let mut city = city_of(&lattice, Cell::new(2, 2));
        city.fill_rect(block, TileType::Building);
        let alley = CellRect::new(block.position.x + 2, block.position.y, 1, long);
        city.fill_rect(alley, TileType::Alley);
        let ground = city.laid().grid().rect_of(alley);
        let laid = laid(&city, alley, Some(tiles::ALLEY));
        let gutter = round_of(&laid.parts_of("alley_gutter_up"));
        assert!(near(gutter.size.y(), ground.size.y()), "{gutter:?}");
        assert!(near(gutter.center().x(), ground.center().x()), "{gutter:?}");
        // The south end is in the block, the north end meets the sidewalk.
        let mouth = round_of(&laid.parts_of("alley_mouth_"));
        assert!(near(mouth.position.y(), ground.position.y()), "{mouth:?}");
        assert!(laid.parts_of("alley_mouth_s").is_empty());
        assert_eq!(
            !laid.parts_of("alley_drain").is_empty(),
            long == 4,
            "{long} tiles"
        );
    }
}

#[test]
fn past_the_citys_edge_the_main_roads_line_goes_on_over_the_middle_of_the_road() {
    let lattice = game_lattice();
    let mut city = streets(&lattice, three_streets(&lattice), |_| None);
    city.lay_main_road(1);
    let spine = (lattice.up().start_of(1) + lattice.up().road_start()) as i32;
    let past = CellRect::new(
        spine,
        city.laid().size_in_tiles().y + 1,
        lattice.up().road() as i32,
        3,
    );
    let ground = city.laid().grid().rect_of(past);
    let laid = laid(&city, past, Some(tiles::ROAD));
    let line = round_of(&laid.parts_of("line_main"));
    assert_eq!(laid.parts_of("line_main").len(), laid.region.pieces.len());
    assert!(
        near(line.center().x(), lattice.up().middle_px(1)),
        "{line:?}"
    );
    assert!(near(line.size.y(), ground.size.y()), "{line:?}");
}

#[test]
fn a_lighter_rubber_tile_lies_within_the_concrete_round_its_playground() {
    let lattice = game_lattice();
    let mut city = city_of(&lattice, Cell::new(7, 7));
    let seed = city.laid().city_seed();
    let blocks: Vec<Cell> = (1..7)
        .flat_map(|y| (1..7).map(move |x| Cell::new(x, y)))
        .filter(|&block| tiles::play_floor_of(seed, block) == tiles::PLAY_TILES)
        .collect();
    assert!(!blocks.is_empty(), "a playground of rubber tiles was drawn");
    for block in blocks {
        lay_a_park(&mut city, block);
        let tiles_of = city
            .laid()
            .layout_of(block)
            .expect("carved")
            .playground_rect();
        let ground = city.laid().grid().rect_of(tiles_of);
        let laid = laid(&city, tiles_of, None);
        let lit = laid.parts_of("play_tile_light");
        assert!(!lit.is_empty(), "{block:?}");
        for part in lit {
            assert!(
                ground.grow(-PLAY_EDGE).encloses(part),
                "{part:?} in {ground:?}"
            );
        }
    }
}
