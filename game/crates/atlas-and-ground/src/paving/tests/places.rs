//! The places of `paving.rs` to the px: what each function lays, with which picture and in which order, on rectangles
//! and hand-drawn streets whose numbers are written out. The px are those of `src/city/ground_paving.gd`.

use super::super::*;
use super::{city_of, lay_a_park, round_of};
use crate::fakes::{Floors, Sheet, game_lattice, lattice_of, streets, three_streets};
use base::{BlockPurpose, TileType};
use facts::{AuthoredScene, BlockPlan, CityDraft, Playground};
use rows::ground_kit;
use std::collections::{BTreeMap, BTreeSet};

const ROAD: i64 = tiles::ROAD;
const WALK: i64 = tiles::SIDEWALK;
const GRASS: i64 = tiles::GRASS;
const ALLEY: i64 = tiles::ALLEY;

fn r(x: f64, y: f64, wide: f64, deep: f64) -> Rect {
    Rect::new(x, y, wide, deep)
}

fn at(x: f64, y: f64) -> Vec2 {
    Vec2::new(x, y)
}

fn strip(picture: &str, x: f64, y: f64, wide: f64, deep: f64, floor: i64) -> Lying {
    Lying::strip(picture, r(x, y, wide, deep), floor)
}

fn whole(picture: &str, x: f64, y: f64, floor: i64) -> Lying {
    Lying::whole(picture, at(x, y), floor)
}

/// Three streets each way of the game's widths: street 1 runs from 608 px to 896 across the screen and from 624 to
/// 864 down it, its road from 688 to 816 and from 696 to 792.
fn a_city() -> CityDraft {
    let lattice = game_lattice();
    streets(&lattice, three_streets(&lattice), |_| None)
}

#[test]
fn an_arm_of_a_box_is_as_deep_as_the_sidewalk_beside_the_road() {
    let around = r(10.0, 20.0, 300.0, 200.0);
    let road = r(90.0, 90.0, 140.0, 60.0);
    assert_eq!(arm(around, road, Cell::UP), r(90.0, 20.0, 140.0, 70.0));
    assert_eq!(arm(around, road, Cell::DOWN), r(90.0, 150.0, 140.0, 70.0));
    assert_eq!(arm(around, road, Cell::LEFT), r(10.0, 90.0, 80.0, 60.0));
    assert_eq!(arm(around, road, Cell::RIGHT), r(230.0, 90.0, 80.0, 60.0));
}

#[test]
fn a_curb_is_8_px_along_its_side_and_the_main_roads_differ_only_along_it() {
    let ground = r(10.0, 20.0, 100.0, 60.0);
    for (side, main, expected) in [
        (
            Cell::UP,
            false,
            strip("curb_n", 10.0, 20.0, 100.0, 8.0, WALK),
        ),
        (
            Cell::DOWN,
            false,
            strip("curb_s", 10.0, 72.0, 100.0, 8.0, WALK),
        ),
        (
            Cell::LEFT,
            false,
            strip("curb_w", 10.0, 20.0, 8.0, 60.0, WALK),
        ),
        (
            Cell::RIGHT,
            false,
            strip("curb_e", 102.0, 20.0, 8.0, 60.0, WALK),
        ),
        (
            Cell::UP,
            true,
            strip("curb_n", 10.0, 20.0, 100.0, 8.0, WALK),
        ),
        (
            Cell::DOWN,
            true,
            strip("curb_s", 10.0, 72.0, 100.0, 8.0, WALK),
        ),
        (
            Cell::LEFT,
            true,
            strip("curb_main_w", 10.0, 20.0, 8.0, 60.0, WALK),
        ),
        (
            Cell::RIGHT,
            true,
            strip("curb_main_e", 102.0, 20.0, 8.0, 60.0, WALK),
        ),
    ] {
        let mut found = Vec::new();
        add_curb(&mut found, ground, side, main);
        assert_eq!(found, [expected], "{side:?} {main}");
    }
}

fn crossing(arm: Rect, side: Cell, main: bool, worn: &str) -> Vec<Lying> {
    let mut found = Vec::new();
    add_crossing(&mut found, arm, side, main, worn);
    found
}

fn bars(picture: &str, shown: Rect, anchor: Vec2) -> Vec<Lying> {
    vec![Lying::new(picture, shown, anchor, ROAD)]
}

#[test]
fn a_crossings_bars_lie_on_the_middle_of_its_arm_on_whole_px() {
    // 129 px of road hold five bars of 24, and 81 px of sidewalk a picture 72 deep: each a px off the middle.
    assert_eq!(
        crossing(r(80.0, 10.0, 129.0, 81.0), Cell::UP, false, "a"),
        bars("crossing_up_a", r(84.0, 14.0, 120.0, 72.0), at(84.0, 14.0))
    );
    // Across, 101 px of road hold six bars of 16, and 89 px of sidewalk a picture 80 wide.
    assert_eq!(
        crossing(r(10.0, 80.0, 89.0, 101.0), Cell::LEFT, false, "b"),
        bars(
            "crossing_across_b",
            r(14.0, 82.0, 80.0, 96.0),
            at(14.0, 82.0)
        )
    );
    // A sidewalk narrower than the picture cuts it, and the picture stays on the middle.
    assert_eq!(
        crossing(r(0.0, 0.0, 128.0, 64.0), Cell::DOWN, false, "a"),
        bars("crossing_up_a", r(4.0, 0.0, 120.0, 64.0), at(4.0, -4.0))
    );
}

#[test]
fn the_main_roads_dots_are_8_px_at_each_edge_of_the_sidewalk() {
    assert_eq!(
        crossing(r(80.0, 10.0, 131.0, 73.0), Cell::UP, true, "a"),
        [
            strip("crossing_main_n", 81.0, 10.0, 128.0, 8.0, ROAD),
            strip("crossing_main_s", 81.0, 75.0, 128.0, 8.0, ROAD),
        ]
    );
    assert_eq!(
        crossing(r(10.0, 80.0, 73.0, 99.0), Cell::RIGHT, true, "a"),
        [
            strip("crossing_main_w", 10.0, 81.0, 8.0, 96.0, ROAD),
            strip("crossing_main_e", 75.0, 81.0, 8.0, 96.0, ROAD),
        ]
    );
}

fn line(road: Rect, runs_up: bool, main: bool) -> Vec<Lying> {
    let mut found = Vec::new();
    add_line(&mut found, road, runs_up, main);
    found
}

#[test]
fn a_line_is_whole_dashes_on_the_middle_and_the_main_roads_runs_the_whole_length() {
    assert_eq!(
        line(r(10.0, 20.0, 129.0, 300.0), true, false),
        [strip("line_up", 68.0, 42.0, 12.0, 256.0, ROAD)]
    );
    assert_eq!(
        line(r(10.0, 20.0, 300.0, 97.0), false, false),
        [strip("line_across", 32.0, 62.0, 256.0, 12.0, ROAD)]
    );
    assert_eq!(
        line(r(10.0, 20.0, 129.0, 300.0), true, true),
        [strip("line_main", 68.0, 20.0, 12.0, 300.0, ROAD)]
    );
}

fn stop(half: Rect, side: Cell, picture: &str) -> Vec<Lying> {
    let mut found = Vec::new();
    add_stop(&mut found, half, side, picture);
    found
}

#[test]
fn a_stop_bar_keeps_clear_of_curb_and_line_and_a_wider_road_takes_more_pictures() {
    let south = |wide: f64| stop(r(0.0, 0.0, wide, 200.0), Cell::DOWN, "stop_south");
    let one = |x: f64| whole("stop_south", x, 192.0, ROAD);
    // The picture is 54 px and keeps 5 from each side: a narrower half cuts it.
    assert_eq!(
        south(60.0),
        [strip("stop_south", 5.0, 192.0, 50.0, 8.0, ROAD)]
    );
    assert_eq!(
        south(64.0),
        [strip("stop_south", 5.0, 192.0, 54.0, 8.0, ROAD)]
    );
    // Up to 2 px short it stays one; past that another is laid over its end.
    assert_eq!(south(66.0), [one(5.0)]);
    assert_eq!(south(67.0), [one(5.0), one(8.0)]);
    // 110 px too many are three more pictures, on whole px.
    assert_eq!(south(174.0), [one(5.0), one(41.0), one(78.0), one(115.0)]);
    let west = stop(r(0.0, 0.0, 200.0, 100.0), Cell::LEFT, "stop_west");
    let one = |y: f64| whole("stop_west", 0.0, y, ROAD);
    assert_eq!(west, [one(3.0), one(29.0), one(56.0)]);
}

fn way(points: &[(f64, f64)]) -> ParkWay {
    let points: Vec<Vec2> = points.iter().map(|&(x, y)| at(x, y)).collect();
    ParkWay::new(&points)
}

#[test]
fn a_path_is_straight_lengths_40_by_42_wide_with_the_curves_picture_between() {
    for (points, expected) in [
        (
            [(100.0, 0.0), (100.0, 50.0), (124.0, 122.0), (124.0, 150.0)],
            [
                strip("path_up", 80.0, 0.0, 40.0, 50.0, GRASS),
                whole("path_up_24_e", 80.0, 50.0, GRASS),
                strip("path_up", 104.0, 122.0, 40.0, 28.0, GRASS),
            ],
        ),
        (
            [(100.0, 0.0), (100.0, 50.0), (76.0, 122.0), (76.0, 150.0)],
            [
                strip("path_up", 80.0, 0.0, 40.0, 50.0, GRASS),
                whole("path_up_24_w", 56.0, 50.0, GRASS),
                strip("path_up", 56.0, 122.0, 40.0, 28.0, GRASS),
            ],
        ),
        (
            [(0.0, 100.0), (50.0, 100.0), (122.0, 124.0), (150.0, 124.0)],
            [
                strip("path_across", 0.0, 79.0, 50.0, 42.0, GRASS),
                whole("path_across_24_s", 50.0, 79.0, GRASS),
                strip("path_across", 122.0, 103.0, 28.0, 42.0, GRASS),
            ],
        ),
        (
            [(0.0, 100.0), (50.0, 100.0), (122.0, 76.0), (150.0, 76.0)],
            [
                strip("path_across", 0.0, 79.0, 50.0, 42.0, GRASS),
                whole("path_across_24_n", 50.0, 55.0, GRASS),
                strip("path_across", 122.0, 55.0, 28.0, 42.0, GRASS),
            ],
        ),
    ] {
        let mut found = Vec::new();
        add_way(&mut found, &way(&points));
        assert_eq!(found, expected, "{points:?}");
    }
}

#[test]
fn a_way_comes_out_over_a_row_of_stones_at_its_end() {
    for (end, expected) in [
        (
            (100.0, 150.0),
            strip("mouth_s", 80.0, 142.0, 40.0, 8.0, GRASS),
        ),
        (
            (100.0, 50.0),
            strip("mouth_n", 80.0, 50.0, 40.0, 8.0, GRASS),
        ),
        (
            (150.0, 100.0),
            strip("mouth_e", 142.0, 79.0, 8.0, 42.0, GRASS),
        ),
        (
            (50.0, 100.0),
            strip("mouth_w", 50.0, 79.0, 8.0, 42.0, GRASS),
        ),
    ] {
        assert_eq!(mouth_of(&way(&[(100.0, 100.0), end])), expected);
    }
}

/// What `park()` has to lay in the park of `block`: its edges, its paths, the way to its playground, its round place,
/// the openings and the stones. Notes by which sides the paths leave and which way the gravel to the playground runs.
fn a_parks_paving(
    city: &CityDraft,
    block: Cell,
    openings: &mut BTreeSet<(i32, i32)>,
    ways_in: &mut BTreeSet<&'static str>,
) {
    let layout = city.laid().layout_of(block).expect("carved").clone();
    let lawn = city.laid().grid().rect_of(layout.open_ground());
    let (x, y) = (lawn.position.x(), lawn.position.y());
    let (wide, deep) = (lawn.size.x(), lawn.size.y());
    let mut expected = vec![
        strip("lawn_edge_n", x, y, wide, 6.0, GRASS),
        strip("lawn_edge_s", x, y + deep - 6.0, wide, 6.0, GRASS),
        strip("lawn_edge_w", x, y, 6.0, deep, GRASS),
        strip("lawn_edge_e", x + wide - 6.0, y, 6.0, deep, GRASS),
    ];
    let laid = city.laid().park_layout(block).expect("a park");
    let paths = laid.paths();
    assert!(!paths.place().is_empty());
    for way in paths.runs() {
        add_way(&mut expected, way);
    }
    if laid.way_in().has_area() {
        let picture = if laid.path_side().y == 0 {
            "path_across"
        } else {
            "path_up"
        };
        ways_in.insert(picture);
        expected.push(Lying::strip(picture, laid.way_in(), GRASS));
    }
    let round = format!("round_{}", paths.place());
    let size_of_round = size_of(&round);
    let corner = paths.meets() - size_of_round * 0.5;
    let rim = Rect::at(corner, size_of_round);
    expected.push(Lying::whole(&round, corner, GRASS));
    // Each opening is on the middle of its side and reaches 12 px past the round place's rim.
    for side in paths.openings() {
        openings.insert((side.x, side.y));
        let picture = format!("{round}_{}", name_of(side));
        let size = size_of(&picture);
        let middle = paths.meets() - size * 0.5;
        let corner = match side {
            Cell::UP => at(middle.x(), rim.position.y() - 12.0),
            Cell::DOWN => at(middle.x(), rim.end().y() + 12.0 - size.y()),
            Cell::LEFT => at(rim.position.x() - 12.0, middle.y()),
            _ => at(rim.end().x() + 12.0 - size.x(), middle.y()),
        };
        expected.push(Lying::whole(&picture, corner, GRASS));
    }
    expected.extend(paths.runs().iter().map(mouth_of));
    assert_eq!(park(city.so_far(), block, &layout), expected, "{block:?}");
}

/// The parks of a city of larger blocks and of the game's, enough that paths leave by all four sides and a playground
/// is reached both ways.
#[test]
fn a_park_is_edged_then_pathed_then_its_round_place_opened_and_its_stones_laid() {
    let (mut openings, mut ways_in) = (BTreeSet::new(), BTreeSet::new());
    for (size, seed) in ["10x10", "18x18", "18x10", "10x18"]
        .into_iter()
        .flat_map(|size| (0..4).map(move |seed| (size, seed)))
    {
        let lattice = lattice_of(&[("block", size)]);
        let mut city = city_of(&lattice, Cell::new(7, 2));
        city.generated_from(seed);
        let blocks: Vec<Cell> = (0..6).map(|number| Cell::new(1 + number, 2)).collect();
        for &block in &blocks {
            lay_a_park(&mut city, block);
        }
        for block in blocks {
            a_parks_paving(&city, block, &mut openings, &mut ways_in);
        }
    }
    // A playground beside the lawn's north edge, whose path runs across and not up.
    let lattice = lattice_of(&[("block", "18x18")]);
    let mut city = city_of(&lattice, Cell::new(3, 3));
    let block = Cell::new(2, 2);
    let tiles_of = lattice.block_rect(block);
    city.fill_rect(tiles_of, TileType::Park);
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(tiles_of);
    let play = CellRect::at(tiles_of.position + Cell::new(2, 0), Cell::new(3, 3));
    layout.carve_playground(play);
    city.fill_rect(play, TileType::Playground);
    city.carve_block(block, layout);
    a_parks_paving(&city, block, &mut openings, &mut ways_in);
    assert_eq!(openings.len(), 4, "{openings:?}");
    assert_eq!(ways_in.len(), 2, "{ways_in:?}");
}

/// The concrete round a playground of `wide` by `deep` px at (64, 32).
fn concrete(wide: f64, deep: f64, floor: i64) -> [Lying; 4] {
    [
        strip("play_edge_n", 64.0, 32.0, wide, 5.0, floor),
        strip("play_edge_s", 64.0, 27.0 + deep, wide, 5.0, floor),
        strip("play_edge_w", 64.0, 32.0, 5.0, deep, floor),
        strip("play_edge_e", 59.0 + wide, 32.0, 5.0, deep, floor),
    ]
}

#[test]
fn a_playground_has_its_light_tiles_its_mat_and_its_concrete_in_that_order() {
    let city = a_city();
    let now = city.so_far();
    let seed = now.map.city_seed();
    let block_of = |floor| {
        (0..64)
            .map(|x| Cell::new(x, 1))
            .find(|&block| tiles::play_floor_of(seed, block) == floor)
            .expect("both floors are drawn")
    };
    // Room for the large set, whose slide has a mat; a small one has a swing alone.
    let ground = r(64.0, 32.0, 256.0, 192.0);
    let laid = Playground::new(ground);
    let corner = laid.mat() - at(14.0, 10.0);
    let poured = tiles::PLAY_POURED;
    let mut expected = vec![Lying::whole("play_mat", corner, poured)];
    expected.extend(concrete(256.0, 192.0, poured));
    assert_eq!(
        playground(now, block_of(poured), ground, Some(&laid)),
        expected
    );
    let tiled = tiles::PLAY_TILES;
    let mut expected = Vec::new();
    add_light_tiles(&mut expected, now, ground);
    assert!(!expected.is_empty());
    expected.push(Lying::whole("play_mat", corner, tiled));
    expected.extend(concrete(256.0, 192.0, tiled));
    assert_eq!(
        playground(now, block_of(tiled), ground, Some(&laid)),
        expected
    );
    let small = r(64.0, 32.0, 128.0, 96.0);
    assert_eq!(
        playground(now, block_of(poured), small, Some(&Playground::new(small))),
        concrete(128.0, 96.0, poured)
    );
    assert!(playground(now, block_of(tiled), ground, None).is_empty());
}

/// One rubber tile in 18 is light, on the joints of the tiles of 16 by 10 2/3 px, a picture 11 deep whose lowest row is
/// the seam, and none in the outer row or column.
#[test]
fn light_rubber_tiles_lie_on_the_tiles_joints_within_the_outer_row() {
    let city = a_city();
    // 10 by 10 whole tiles, and a rest both ways.
    let (mut across, mut down) = (BTreeSet::new(), BTreeSet::new());
    let mut drawn = BTreeSet::new();
    for number in 0..200 {
        let corner = at(f64::from(number) * 32.0, 64.0);
        let mut found = Vec::new();
        add_light_tiles(
            &mut found,
            city.so_far(),
            Rect::at(corner, at(165.0, 110.0)),
        );
        assert_eq!(found.len(), 5, "100 tiles hold five light ones");
        let mut own = Vec::new();
        for lying in found {
            let shift = lying.rect.position - corner;
            let column = shift.x() / 16.0;
            let row = ((shift.y() + 11.0) * 3.0 / 32.0).round() - 1.0;
            assert_eq!(column.fract(), 0.0, "{shift:?}");
            assert_eq!(
                shift.y(),
                ((row + 1.0) * 32.0 / 3.0).round() - 11.0,
                "{shift:?}"
            );
            assert_eq!(
                lying,
                Lying::whole("play_tile_light", lying.rect.position, tiles::PLAY_TILES)
            );
            across.insert(column as i64);
            down.insert(row as i64);
            own.push((column as i64, row as i64));
        }
        drawn.insert(own);
    }
    assert_eq!(across, (1..=8).collect());
    assert_eq!(down, (1..=8).collect());
    assert!(drawn.len() > 190, "each playground has its own lot");
}

/// The corner `corner` (0 or 1 each way) of junction (1, 1) of `city`.
fn corner_of(city: &CityDraft, corner: (i32, i32), main: bool) -> Vec<Lying> {
    let now = city.so_far();
    let lattice = now.map.lattice();
    let (up, across) = (lattice.up(), lattice.across());
    let around = r(
        up.start_px(1),
        across.start_px(1),
        up.width_px(),
        across.width_px(),
    );
    let road = Rect::at(
        around.position + at(up.sidewalk_px(), across.sidewalk_px()),
        at(up.road_px(), across.road_px()),
    );
    let mut found = Vec::new();
    Paving::new(now).add_corner(
        &mut found,
        now,
        Cell::ONE,
        (around, road),
        Cell::new(corner.0, corner.1),
        main,
    );
    found
}

fn turned(picture: &str, x: f64, y: f64) -> Lying {
    whole(picture, x, y, WALK)
}

/// The tiles of junction (1, 1)'s arm on `side`, made plain sidewalk.
fn without_the_arm(city: &mut CityDraft, side: Cell) {
    let lattice = city.laid().lattice().clone();
    let (up, across) = (lattice.up(), lattice.across());
    let whole = lattice.box_rect(Cell::ONE);
    let (sidewalk_x, sidewalk_y) = (up.road_start() as i32, across.road_start() as i32);
    let (road_x, road_y) = (up.road() as i32, across.road() as i32);
    let (x, y) = (whole.position.x, whole.position.y);
    let arm = match side {
        Cell::UP => CellRect::new(x + sidewalk_x, y, road_x, sidewalk_y),
        Cell::DOWN => CellRect::new(x + sidewalk_x, y + sidewalk_y + road_y, road_x, sidewalk_y),
        Cell::LEFT => CellRect::new(x, y + sidewalk_y, sidewalk_x, road_y),
        _ => CellRect::new(x + sidewalk_x + road_x, y + sidewalk_y, sidewalk_x, road_y),
    };
    city.fill_rect(arm, TileType::Sidewalk);
}

#[test]
fn a_blocks_corner_is_rounded_at_the_roads_corner_where_both_streets_are_crossed() {
    let city = a_city();
    for (corner, picture, x, y) in [
        ((0, 0), "se", 608.0, 624.0),
        ((0, 1), "ne", 608.0, 792.0),
        ((1, 0), "sw", 816.0, 624.0),
        ((1, 1), "nw", 816.0, 792.0),
    ] {
        for (main, prefix) in [(false, "corner_"), (true, "corner_main_")] {
            assert_eq!(
                corner_of(&city, corner, main),
                [turned(&format!("{prefix}{picture}"), x, y)],
                "{corner:?} {main}"
            );
        }
    }
}

#[test]
fn a_corner_with_one_crossing_has_one_lowered_curb_and_with_none_nothing() {
    let mut city = a_city();
    without_the_arm(&mut city, Cell::LEFT);
    // The south-west corner of the box keeps the crossing over the street running up, at its east.
    assert_eq!(
        corner_of(&city, (0, 0), false),
        [turned("ramp_e", 608.0, 624.0)]
    );
    assert_eq!(
        corner_of(&city, (0, 0), true),
        [turned("ramp_main_e", 608.0, 624.0)]
    );
    without_the_arm(&mut city, Cell::UP);
    assert!(corner_of(&city, (0, 0), false).is_empty());
    let mut city = a_city();
    without_the_arm(&mut city, Cell::UP);
    // Lowered toward the south: the main road's curb is another only along the main road.
    for main in [false, true] {
        assert_eq!(
            corner_of(&city, (0, 0), main),
            [turned("ramp_s", 608.0, 624.0)]
        );
    }
}

#[test]
fn on_a_wider_sidewalk_plain_curb_goes_on_from_the_corner_to_the_houses() {
    // Sidewalks of 96 px both ways: 16 px past the picture's 80 and 24 past its 72.
    let lattice = lattice_of(&[("streets-up", "96,192"), ("streets-across", "96,128")]);
    let city = streets(&lattice, three_streets(&lattice), |_| None);
    let around = lattice.box_rect(Cell::ONE);
    let corner = city.laid().grid().rect_of(around).position;
    let (x, y) = (corner.x(), corner.y());
    let curb = |picture: &str, dx: f64, dy: f64, wide: f64, deep: f64| {
        strip(picture, x + dx, y + dy, wide, deep, WALK)
    };
    assert_eq!(
        corner_of(&city, (0, 0), false),
        [
            curb("curb_s", 0.0, 88.0, 16.0, 8.0),
            curb("curb_e", 88.0, 0.0, 8.0, 24.0),
            turned("corner_se", x + 16.0, y + 24.0),
        ]
    );
    // The far corner begins past the road: 192 px across and 128 down.
    assert_eq!(
        corner_of(&city, (1, 1), true),
        [
            curb("curb_n", 368.0, 224.0, 16.0, 8.0),
            curb("curb_main_w", 288.0, 296.0, 8.0, 24.0),
            turned("corner_main_nw", x + 288.0, y + 224.0),
        ]
    );
}

#[test]
fn a_corner_wider_than_its_sidewalk_is_cut_to_it() {
    // A sidewalk of 64 px down the screen, under the picture's 72.
    let lattice = lattice_of(&[("streets-across", "64,128")]);
    let city = streets(&lattice, three_streets(&lattice), |_| None);
    let corner = city
        .laid()
        .grid()
        .rect_of(lattice.box_rect(Cell::ONE))
        .position;
    assert_eq!(
        corner_of(&city, (0, 0), false),
        [Lying::new(
            "corner_se",
            r(corner.x(), corner.y(), 80.0, 64.0),
            corner - at(0.0, 8.0),
            WALK,
        )]
    );
}

#[test]
fn an_arm_has_a_crossing_where_the_first_road_tile_of_its_outer_row_is_one() {
    let lattice = game_lattice();
    let (up, across) = (lattice.up(), lattice.across());
    let (wide, deep) = (up.width() as i32, across.width() as i32);
    let (road_x, road_y) = (up.road_start() as i32, across.road_start() as i32);
    for (side, asked) in [
        (Cell::UP, Cell::new(road_x, 0)),
        (Cell::DOWN, Cell::new(road_x, deep - 1)),
        (Cell::LEFT, Cell::new(0, road_y)),
        (Cell::RIGHT, Cell::new(wide - 1, road_y)),
    ] {
        let tile = lattice.box_origin(Cell::ONE) + asked;
        let city = streets(&lattice, three_streets(&lattice), |here| {
            Some(if here == tile { 'x' } else { '.' })
        });
        let paving = Paving::new(city.so_far());
        for other in SIDES {
            assert_eq!(
                paving.has_crossing(city.so_far(), Cell::ONE, other),
                other == side,
                "{side:?} asked {other:?}"
            );
        }
    }
}

/// What lies in junction `number`, without its lid, and its crossings all as the first of the two.
fn box_of(city: &CityDraft, number: Cell) -> Vec<Lying> {
    let now = city.so_far();
    let lid = source_of("lid");
    Paving::new(now)
        .junction(now, number)
        .into_iter()
        .filter(|lying| lying.source != lid)
        .map(|lying| {
            if lying.source == source_of("crossing_up_b") {
                Lying::new("crossing_up_a", lying.rect, lying.anchor, lying.floor)
            } else if lying.source == source_of("crossing_across_b") {
                Lying::new("crossing_across_a", lying.rect, lying.anchor, lying.floor)
            } else {
                lying
            }
        })
        .collect()
}

/// Junction (1, 1) of the game's widths: its arms north, south, west and east.
const ARMS: [(f64, f64, f64, f64); 4] = [
    (688.0, 624.0, 128.0, 72.0),
    (688.0, 792.0, 128.0, 72.0),
    (608.0, 696.0, 80.0, 96.0),
    (816.0, 696.0, 80.0, 96.0),
];

/// A lid on a tile narrower than its picture reaches over a curb beside it, which stays on top.
#[test]
fn a_junction_lays_its_lid_first() {
    let city = a_city();
    let now = city.so_far();
    let paving = Paving::new(now);
    let lidded = (0..16)
        .map(|y| paving.junction(now, Cell::new(1, y)))
        .find(|found| found.iter().any(|lying| lying.source == source_of("lid")))
        .expect("every other junction has a lid");
    assert_eq!(lidded[0].source, source_of("lid"));
}

#[test]
fn a_junction_lays_its_arms_north_south_west_east_and_then_its_corners() {
    let city = a_city();
    let mut expected = Vec::new();
    for (side, (x, y, wide, deep)) in SIDES.into_iter().zip(ARMS) {
        add_crossing(&mut expected, r(x, y, wide, deep), side, false, "a");
    }
    for corner in [(0, 0), (0, 1), (1, 0), (1, 1)] {
        expected.extend(corner_of(&city, corner, false));
    }
    assert_eq!(box_of(&city, Cell::ONE), expected);
}

#[test]
fn a_street_that_does_not_cross_a_junction_leaves_its_curb_running_on_along_the_road() {
    let mut city = a_city();
    without_the_arm(&mut city, Cell::UP);
    let found = box_of(&city, Cell::ONE);
    assert_eq!(found[0], strip("curb_s", 688.0, 688.0, 128.0, 8.0, WALK));
}

#[test]
fn the_main_roads_first_junction_has_its_line_into_the_tunnel_and_no_other_street_has() {
    let plain = a_city();
    let first = Cell::new(1, 0);
    let arm = r(688.0, 0.0, 128.0, 72.0);
    let mut expected = Vec::new();
    add_crossing(&mut expected, arm, Cell::UP, false, "a");
    assert_eq!(box_of(&plain, first)[..1], expected[..]);
    let mut main = a_city();
    main.lay_main_road(1);
    let found = box_of(&main, first);
    assert_eq!(found[0], strip("line_main", 746.0, 0.0, 12.0, 72.0, ROAD));
    // Only the arm into the tunnel: the other three have their crossings.
    let line = source_of("line_main");
    assert_eq!(found.iter().filter(|lying| lying.source == line).count(), 1);
    let mut others = Vec::new();
    for (side, (x, y, wide, deep)) in SIDES.into_iter().zip(ARMS).skip(1) {
        // The arms of the first junction lie a block's length above those of junction (1, 1).
        add_crossing(&mut others, r(x, y - 624.0, wide, deep), side, true, "a");
    }
    assert!(found[1..].starts_with(&others), "{found:?}");
    let mut expected = Vec::new();
    add_crossing(
        &mut expected,
        r(688.0, 624.0, 128.0, 72.0),
        Cell::UP,
        true,
        "a",
    );
    assert_eq!(box_of(&main, Cell::ONE)[..2], expected[..]);
}

/// The street beside block (1, 1) without what lies on it here and there, which is by lot.
fn street_of(city: &CityDraft, runs_up: bool) -> Vec<Lying> {
    let now = city.so_far();
    let by_lot: Vec<i64> = ground_kit::names()
        .into_iter()
        .filter(|name| {
            ["patch", "lid", "valve", "seam", "drain", "plate"]
                .iter()
                .any(|kind| name.starts_with(kind))
        })
        .map(source_of)
        .collect();
    Paving::new(now)
        .street(now, Cell::ONE, runs_up)
        .into_iter()
        .filter(|lying| !by_lot.contains(&lying.source))
        .collect()
}

#[test]
fn a_street_lays_each_sides_curb_and_gutter_then_its_line_and_the_bars() {
    let city = a_city();
    // Running up, from 864 to 1248 px beside the block.
    let along = |picture: &str, x: f64, floor| strip(picture, x, 864.0, 8.0, 384.0, floor);
    assert_eq!(
        street_of(&city, true),
        [
            along("curb_e", 680.0, WALK),
            along("gutter_w", 688.0, ROAD),
            along("curb_w", 816.0, WALK),
            along("gutter_e", 808.0, ROAD),
            strip("line_up", 746.0, 864.0, 12.0, 384.0, ROAD),
            strip("stop_south", 693.0, 1240.0, 54.0, 8.0, ROAD),
            strip("stop_north", 757.0, 864.0, 54.0, 8.0, ROAD),
        ]
    );
    // Running across, from 896 to 1216 px; its bars' pictures are a px shorter than their room.
    let along = |picture: &str, y: f64, floor| strip(picture, 896.0, y, 320.0, 8.0, floor);
    assert_eq!(
        street_of(&city, false),
        [
            along("curb_s", 688.0, WALK),
            along("gutter_n", 696.0, ROAD),
            along("curb_n", 792.0, WALK),
            along("gutter_s", 784.0, ROAD),
            strip("line_across", 896.0, 738.0, 320.0, 12.0, ROAD),
            whole("stop_west", 896.0, 699.0, ROAD),
            whole("stop_east", 1208.0, 747.0, ROAD),
        ]
    );
}

/// A cover reaches over the line and a drain lies over the gutter, so what is listed later is on top.
#[test]
fn a_streets_lots_are_laid_over_its_gutters_and_under_its_line_and_stop_bars() {
    let city = a_city();
    let now = city.so_far();
    let paving = Paving::new(now);
    for runs_up in [true, false] {
        let mut seen = BTreeSet::new();
        for block in (0..8).map(|y| Cell::new(1, y)) {
            let ranks: Vec<u8> = paving
                .street(now, block, runs_up)
                .iter()
                .map(|lying| match name(lying).split('_').next() {
                    Some("curb" | "gutter") => 0,
                    Some("line") => 2,
                    Some("stop") => 3,
                    _ => 1,
                })
                .collect();
            assert!(ranks.is_sorted(), "{block:?}: {ranks:?}");
            seen.extend(ranks);
        }
        assert_eq!(seen.len(), 4, "{seen:?}");
    }
}

#[test]
fn only_the_street_running_up_can_be_the_main_road() {
    let mut city = a_city();
    city.lay_main_road(1);
    let found = street_of(&city, true);
    assert_eq!(found[0].source, source_of("curb_main_e"));
    assert_eq!(found[2].source, source_of("curb_main_w"));
    assert_eq!(found[4].source, source_of("line_main"));
    assert_eq!(street_of(&city, false), street_of(&a_city(), false));
}

#[test]
fn each_bar_is_for_the_crossing_at_its_end_of_the_street() {
    let lattice = game_lattice();
    let (up, across) = (lattice.up(), lattice.across());
    let (road_x, road_y) = (up.road_start() as i32, across.road_start() as i32);
    let (far_x, far_y) = (up.width() as i32 - 1, across.width() as i32 - 1);
    for (runs_up, junction, asked, picture) in [
        (true, Cell::new(1, 2), Cell::new(road_x, 0), "stop_south"),
        (
            true,
            Cell::new(1, 1),
            Cell::new(road_x, far_y),
            "stop_north",
        ),
        (
            false,
            Cell::new(1, 1),
            Cell::new(far_x, road_y),
            "stop_west",
        ),
        (false, Cell::new(2, 1), Cell::new(0, road_y), "stop_east"),
    ] {
        let tile = lattice.box_origin(junction) + asked;
        let city = streets(&lattice, three_streets(&lattice), |here| {
            Some(if here == tile { 'x' } else { '.' })
        });
        let found = street_of(&city, runs_up);
        let bars: Vec<i64> = found[5..].iter().map(|lying| lying.source).collect();
        assert_eq!(bars, [source_of(picture)], "{picture}");
    }
}

/// What lies here and there on a street running up (`runs_up`) or across beside block `number`, `long` px of it.
fn here_and_there(city: &CityDraft, number: Cell, runs_up: bool, long: f64) -> Vec<Lying> {
    let now = city.so_far();
    let lattice = now.map.lattice();
    let street = lattice.streets(runs_up);
    let (side, wide, road) = (street.sidewalk_px(), street.width_px(), street.road_px());
    let ground = if runs_up {
        (
            r(1000.0, 2000.0, wide, long),
            r(1000.0 + side, 2000.0, road, long),
        )
    } else {
        (
            r(1000.0, 2000.0, long, wide),
            r(1000.0, 2000.0 + side, long, road),
        )
    };
    let mut found = Vec::new();
    add_here_and_there(&mut found, now, number, street, ground, runs_up);
    found
}

/// The name of the picture a lying thing is of.
fn name(lying: &Lying) -> &'static str {
    ground_kit::names()
        .into_iter()
        .find(|name| source_of(name) == lying.source)
        .expect("a picture of the family")
}

/// Where the things of 1600 lots lie, from the street's low corner at (1000, 2000): the places along it and across
/// it of the covers, of the drains and of the plates.
#[derive(Default)]
struct Spots {
    covers: (BTreeSet<i64>, BTreeSet<i64>),
    drains: BTreeSet<(&'static str, i64, i64)>,
    plates: (BTreeSet<i64>, BTreeSet<i64>),
    /// How many plates lie on the side of the lower px.
    plates_low: usize,
    counts: BTreeMap<&'static str, usize>,
}

fn spots(runs_up: bool, long: f64) -> Spots {
    let city = a_city();
    let mut spots = Spots::default();
    for number in (0..50).flat_map(|x| (0..32).map(move |y| Cell::new(x, y))) {
        let mut taken = BTreeSet::new();
        for lying in here_and_there(&city, number, runs_up, long) {
            let shift = lying.rect.position - at(1000.0, 2000.0);
            let (alongside, over) = if runs_up {
                (shift.y() as i64, shift.x() as i64)
            } else {
                (shift.x() as i64, shift.y() as i64)
            };
            let name = name(&lying);
            *spots.counts.entry(name).or_default() += 1;
            let floor = if name == "plate" { WALK } else { ROAD };
            assert_eq!(lying, Lying::whole(name, lying.rect.position, floor));
            if name == "plate" {
                spots.plates.0.insert(alongside);
                spots.plates.1.insert(over);
                spots.plates_low += usize::from(over < 100);
            } else if name.starts_with("drain") {
                spots.drains.insert((name, alongside, over));
            } else {
                assert!(
                    taken.insert(alongside),
                    "two things in one place, {number:?}"
                );
                spots.covers.0.insert(alongside);
                spots.covers.1.insert(over);
            }
        }
    }
    spots
}

fn every(places: &[i64]) -> BTreeSet<i64> {
    places.iter().copied().collect()
}

#[test]
fn what_lies_here_and_there_keeps_to_the_lanes_two_steps_to_a_thing() {
    // The lanes' middles are 102 and 186 px into the street, the plate's strip 20 px from the houses on each side.
    let up = spots(true, 384.0);
    assert_eq!(up.covers.0, every(&[0, 64, 128, 192, 256]));
    assert_eq!(up.covers.1, every(&[86, 170]));
    assert_eq!(
        up.drains,
        [("drain_w", 320, 80), ("drain_e", 320, 192)].into()
    );
    assert_eq!(up.plates.0, every(&[96, 128, 160, 192, 224, 256]));
    assert_eq!(up.plates.1, every(&[4, 252]));
    let across = spots(false, 320.0);
    assert_eq!(across.covers.0, every(&[0, 64, 128, 192]));
    assert_eq!(across.covers.1, every(&[80, 128]));
    assert_eq!(
        across.drains,
        [("drain_n", 256, 72), ("drain_s", 256, 152)].into()
    );
    assert_eq!(across.plates.0, every(&[96, 128, 160, 192]));
    assert_eq!(across.plates.1, every(&[2, 206]));
    // A block of four steps has one place, and its plate three steps in.
    let short = spots(true, 128.0);
    assert_eq!(short.covers.0, every(&[0]));
    assert_eq!(short.plates.0, every(&[96]));
}

/// **The share of the lots that lays each thing is the old game's**, held by the count over 1600 lots: a patch 6 in 10, a
/// lid, a valve and a seam 5, a drain 6 at each side, a plate 35 in 100, in that order while places are left.
#[test]
fn each_thing_is_laid_on_the_share_of_streets_the_old_game_lays_it_on() {
    let up = BTreeMap::from([
        ("drain_e", 946),
        ("drain_w", 952),
        ("lid", 806),
        ("patch_c", 965),
        ("plate", 551),
        ("seam_a", 407),
        ("seam_b", 367),
        ("valve", 791),
    ]);
    assert_eq!(spots(true, 384.0).counts, up);
    let across = BTreeMap::from([
        ("drain_n", 989),
        ("drain_s", 941),
        ("lid", 811),
        ("patch_a", 455),
        ("patch_b", 461),
        ("plate", 551),
        ("valve", 814),
    ]);
    assert_eq!(spots(false, 320.0).counts, across);
    // Which side of the street a plate is on is even.
    assert_eq!(spots(true, 384.0).plates_low, 276);
}

/// A lot is its street's: these are what three of them lay, the same in every run of a seed.
#[test]
fn a_streets_lot_is_drawn_by_its_block_and_its_way() {
    let city = a_city();
    let said = |number: Cell, runs_up: bool| -> Vec<(&'static str, f32, f32)> {
        here_and_there(&city, number, runs_up, 384.0)
            .iter()
            .map(|lying| (name(lying), lying.rect.position.x, lying.rect.position.y))
            .collect()
    };
    assert_eq!(
        said(Cell::new(1, 2), true),
        [
            ("patch_c", 1170.0, 2192.0),
            ("valve", 1170.0, 2128.0),
            ("drain_w", 1080.0, 2320.0),
            ("drain_e", 1192.0, 2320.0),
        ]
    );
    assert_eq!(
        said(Cell::new(2, 1), true),
        [
            ("lid", 1086.0, 2064.0),
            ("valve", 1170.0, 2192.0),
            ("drain_w", 1080.0, 2320.0),
            ("drain_e", 1192.0, 2320.0),
        ]
    );
    assert_eq!(
        said(Cell::new(1, 2), false),
        [
            ("patch_a", 1064.0, 2080.0),
            ("lid", 1192.0, 2080.0),
            ("valve", 1256.0, 2128.0),
            ("drain_n", 1320.0, 2072.0),
        ]
    );
    assert_eq!(
        said(Cell::new(2, 1), false),
        [
            ("patch_b", 1064.0, 2128.0),
            ("lid", 1128.0, 2080.0),
            ("drain_s", 1320.0, 2152.0),
            ("plate", 1256.0, 2002.0),
        ]
    );
}

/// The lids and the worn crossings of the 35 junctions that lie within 7 by 5 blocks.
#[test]
fn every_other_junction_has_a_lid_on_the_middle_of_one_of_its_road_tiles() {
    let lattice = game_lattice();
    let city = city_of(&lattice, Cell::new(8, 6));
    let now = city.so_far();
    let paving = Paving::new(now);
    let mut spots = BTreeSet::new();
    let (mut lids, mut worn_a, mut lidded) = (0, 0, Vec::new());
    for number in (1..8).flat_map(|x| (1..6).map(move |y| Cell::new(x, y))) {
        let origin = at(
            lattice.up().start_px(number.x.into()),
            lattice.across().start_px(number.y.into()),
        );
        for lying in paving.junction(now, number) {
            if lying.source == source_of("lid") {
                let shift = lying.rect.position - origin;
                assert_eq!(lying, Lying::whole("lid", lying.rect.position, ROAD));
                spots.insert((shift.x() as i64, shift.y() as i64));
                lidded.push((number.x, number.y));
                lids += 1;
            }
            let crossings = [source_of("crossing_up_a"), source_of("crossing_across_a")];
            worn_a += usize::from(crossings.contains(&lying.source));
        }
    }
    // The road's three tiles across are 128 px from 80 px in, its two down 96 from 72.
    let x = [86, 128, 170];
    let y = [80, 128];
    let all: BTreeSet<(i64, i64)> = x.iter().flat_map(|&x| y.map(|y| (x, y))).collect();
    assert_eq!(spots, all);
    assert_eq!((lids, worn_a), (17, 73));
    assert_eq!(
        lidded[..6],
        [(1, 1), (1, 2), (1, 4), (2, 1), (2, 3), (2, 5)]
    );
}

#[test]
fn each_floor_repeats_from_the_corner_its_kind_has() {
    // Tiles of 40 by 28 and uneven streets, where no corner is another's by chance.
    let lattice = lattice_of(&[
        ("block", "11x12"),
        ("tile", "40x28"),
        ("streets-up", "96,176"),
        ("streets-across", "64,80"),
    ]);
    let mut city = streets(&lattice, three_streets(&lattice), |_| None);
    city.lay_main_road(1);
    let paving = Paving::new(city.so_far());
    let tile = lattice.block_rect(Cell::ONE).position;
    let block = city.laid().grid().rect_of(lattice.block_rect(Cell::ONE));
    assert_eq!((block.position.x, block.position.y), (1176.0, 752.0));
    let from = |source| paving.floor_from(city.so_far(), tile, source);
    // Street 1 begins at (808, 544): 8 px past a slab's joint and 24 past a course's.
    assert_eq!(from(tiles::SIDEWALK), at(8.0, 24.0));
    assert_eq!(from(tiles::SIDEWALK_KERB_W), at(8.0, 24.0));
    for in_the_block in [
        tiles::ALLEY,
        tiles::PLAZA,
        tiles::QUIET_SQUARE,
        tiles::COURTYARD,
        tiles::ALLEY_CRACKED_BROKEN_B,
    ] {
        assert_eq!(from(in_the_block), block.position, "{in_the_block}");
    }
    // The mountainside comes round from 320 px west of the main road's middle, its foot on the city's edge.
    for mountain in [tiles::MOUNTAIN, tiles::MOUNTAIN_FOOT] {
        assert_eq!(from(mountain), at(992.0 - 320.0, -384.0), "{mountain}");
    }
    for of_the_city in [tiles::ROAD, tiles::PRECINCT, tiles::GRASS, -1] {
        assert_eq!(from(of_the_city), Vec2::ZERO, "{of_the_city}");
    }
}

/// What `lay_on()` lays on the tile `tile` of `city` painted `source`, taking `rect` for its ground: each piece's
/// number and place.
fn laid_on(city: &CityDraft, tile: Cell, rect: Rect, source: i64) -> Vec<(i64, Rect)> {
    let sheet = Sheet::of_the_ground_pictures();
    let floors = Floors::new(|_| -1);
    let asked = GroundAsk {
        city: city.so_far(),
        dressing: &floors,
        route: None,
        pictures: &sheet,
    };
    let mut region = Region::default();
    Paving::new(asked.city).lay_on(&mut region, &asked, tile, rect, source);
    region
        .pieces
        .iter()
        .map(|piece| (sheet.what(piece.picture).0, piece.on))
        .collect()
}

#[test]
fn every_cracked_ground_is_harmed_as_its_name_says() {
    use tiles::*;
    for (harm, of) in [
        (
            "hairline",
            [
                ROAD_CRACKED_HAIRLINE_A,
                ROAD_CRACKED_HAIRLINE_B,
                SIDEWALK_CRACKED_HAIRLINE_A,
                SIDEWALK_CRACKED_HAIRLINE_B,
                ALLEY_CRACKED_HAIRLINE_A,
                ALLEY_CRACKED_HAIRLINE_B,
            ],
        ),
        (
            "cracked",
            [
                ROAD_CRACKED_CRACKED_A,
                ROAD_CRACKED_CRACKED_B,
                SIDEWALK_CRACKED_CRACKED_A,
                SIDEWALK_CRACKED_CRACKED_B,
                ALLEY_CRACKED_CRACKED_A,
                ALLEY_CRACKED_CRACKED_B,
            ],
        ),
        (
            "broken",
            [
                ROAD_CRACKED_BROKEN_A,
                ROAD_CRACKED_BROKEN_B,
                SIDEWALK_CRACKED_BROKEN_A,
                SIDEWALK_CRACKED_BROKEN_B,
                ALLEY_CRACKED_BROKEN_A,
                ALLEY_CRACKED_BROKEN_B,
            ],
        ),
    ] {
        for source in of {
            assert_eq!(harm_of(source), Some(harm), "{source}");
        }
    }
    for whole in [ROAD, SIDEWALK, ALLEY, PLAZA] {
        assert_eq!(harm_of(whole), None, "{whole}");
    }
}

#[test]
fn a_crack_lies_on_the_middle_of_its_tile_and_is_one_of_six_by_the_tiles_place() {
    let city = a_city();
    // A tile of odd sides: the 32 px picture on the whole px before its middle.
    let rect = r(100.0, 200.0, 45.0, 43.0);
    let crack = |tile| {
        let found = laid_on(&city, tile, rect, tiles::ALLEY_CRACKED_BROKEN_A);
        assert_eq!(found[0].1, r(106.0, 205.0, 32.0, 32.0), "{tile:?}");
        found[0].0
    };
    let letters =
        ["a", "b", "c", "d", "e", "f"].map(|letter| source_of(&format!("broken_{letter}")));
    let mut counts = [0; 6];
    for tile in CellRect::new(0, 0, 30, 20).cells() {
        let found = crack(tile);
        counts[letters
            .iter()
            .position(|&of| of == found)
            .expect("a letter")] += 1;
    }
    assert_eq!(counts, [110, 100, 90, 110, 100, 90]);
    let pinned = [Cell::new(1, 2), Cell::new(2, 1), Cell::new(3, 8)].map(crack);
    assert_eq!(pinned, [letters[5], letters[1], letters[5]]);
}

#[test]
fn a_cracked_tile_keeps_what_lies_on_its_floor() {
    let city = a_city();
    let lattice = game_lattice();
    // The curb's tile of the street running up beside block (1, 1).
    let tile = Cell::new(
        (lattice.up().start_of(1) + lattice.up().curb_lanes()[0]) as i32,
        lattice.block_rect(Cell::ONE).position.y + 1,
    );
    let rect = city.laid().grid().rect_of(CellRect::at(tile, Cell::ONE));
    let found = laid_on(&city, tile, rect, tiles::SIDEWALK_CRACKED_BROKEN_A);
    assert!(found.len() > 1);
    assert!(found.iter().any(|&(of, _)| of == source_of("curb_e")));
}

#[test]
fn a_box_is_the_junctions_from_its_first_tile_on() {
    let city = a_city();
    let tile = game_lattice().box_origin(Cell::ONE);
    let rect = city.laid().grid().rect_of(CellRect::at(tile, Cell::ONE));
    let found = laid_on(&city, tile, rect, tiles::SIDEWALK);
    assert!(found.iter().any(|&(of, _)| of == source_of("corner_se")));
}

#[test]
fn her_steps_stand_before_her_door_with_the_lowest_on_the_sidewalk() {
    let lattice = game_lattice();
    let mut city = streets(&lattice, three_streets(&lattice), |_| None);
    let block = lattice.block_rect(Cell::ONE);
    let home = CellRect::new(block.position.x + 3, block.position.y + 8, 3, 2);
    city.fill_rect(home, TileType::Home);
    city.lay_home(home);
    let ground = city.laid().grid().rect_of(home);
    let steps = whole(
        "her_steps",
        ground.position.x() + ground.size.x() * 0.5 - 32.0,
        ground.end().y() - 64.0,
        WALK,
    );
    assert_eq!(her_steps(city.so_far()), steps);
    let tile = home.position + Cell::new(1, 1);
    let rect = city.laid().grid().rect_of(CellRect::at(tile, Cell::ONE));
    let found = laid_on(&city, tile, rect, tiles::STOOP);
    assert_eq!(found, [(source_of("her_steps"), rect)]);
}

#[test]
fn a_park_with_no_grass_today_has_nothing_of_a_park_on_it() {
    let lattice = game_lattice();
    let mut city = city_of(&lattice, Cell::new(3, 3));
    let block = Cell::new(2, 2);
    lay_a_park(&mut city, block);
    let tile = lattice.block_rect(block).position;
    assert!(!Paving::new(city.so_far()).parks.is_empty());
    city.fill_rect(lattice.block_rect(block), TileType::Building);
    assert!(Paving::new(city.so_far()).parks.is_empty());
    let rect = city.laid().grid().rect_of(CellRect::at(tile, Cell::ONE));
    assert!(laid_on(&city, tile, rect, GRASS).is_empty());
}

/// A park of four blocks with the streets between them, anchored at (1, 1), and a playground in the block at its far
/// corner.
fn a_park_of_four_blocks() -> (CityDraft, CellRect, CellRect) {
    let lattice = game_lattice();
    let mut city = city_of(&lattice, Cell::new(4, 4));
    let anchor = Cell::ONE;
    let far = Cell::new(2, 2);
    let lot = lattice.block_rect(anchor).merge(lattice.block_rect(far));
    city.record_zone(anchor, CellRect::new(1, 1, 2, 2));
    for block in [Cell::new(2, 1), Cell::new(1, 2), far] {
        city.record_zone_member(block, anchor);
    }
    city.fill_rect(lot, TileType::Park);
    let corner = lattice.block_rect(far).position + Cell::new(1, 3);
    let play = CellRect::at(corner, Cell::new(8, 6));
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(lot);
    layout.carve_playground(play);
    city.fill_rect(play, TileType::Playground);
    city.carve_block(anchor, layout);
    city.plan_block(anchor, BlockPlan::of(BlockPurpose::Park));
    (city, lot, play)
}

#[test]
fn a_park_of_several_blocks_is_one_park_in_each_of_them() {
    let (city, lot, _) = a_park_of_four_blocks();
    let lattice = game_lattice();
    let ground = city.laid().grid().rect_of(lot);
    for (block, side, x, y) in [
        (Cell::new(1, 1), "lawn_edge_n", 0, 0),
        (Cell::new(2, 1), "lawn_edge_e", 1, 0),
        (Cell::new(1, 2), "lawn_edge_w", 0, 1),
        (Cell::new(2, 2), "lawn_edge_s", 1, 1),
    ] {
        let rect = lattice.block_rect(block);
        let tile = rect.position + Cell::new(x * (rect.size.x - 1), y * (rect.size.y - 1));
        let on = city.laid().grid().rect_of(CellRect::at(tile, Cell::ONE));
        assert!(ground.encloses(on));
        let found = laid_on(&city, tile, on, GRASS);
        assert!(
            found.iter().any(|&(of, _)| of == source_of(side)),
            "{block:?}: {found:?}"
        );
    }
}

#[test]
fn a_playground_in_any_block_of_a_park_has_its_concrete_its_mat_and_its_own_corner() {
    let (city, _, play) = a_park_of_four_blocks();
    let paved = tiles::play_floor_of(city.laid().city_seed(), Cell::ONE);
    let ground = city.laid().grid().rect_of(play);
    let paving = Paving::new(city.so_far());
    assert_eq!(
        paving.floor_from(city.so_far(), play.position, paved),
        ground.position
    );
    let mut found = Vec::new();
    for tile in play.cells() {
        let on = city.laid().grid().rect_of(CellRect::at(tile, Cell::ONE));
        found.extend(laid_on(&city, tile, on, paved));
    }
    for picture in [
        "play_edge_n",
        "play_edge_s",
        "play_edge_w",
        "play_edge_e",
        "play_mat",
    ] {
        assert!(
            found.iter().any(|&(of, _)| of == source_of(picture)),
            "{picture}"
        );
    }
}

/// A city with an alley of `tiles` in the block (1, 1), all buildings but the streets and the alley.
fn an_alley(tiles_of: CellRect) -> CityDraft {
    let lattice = game_lattice();
    let mut city = city_of(&lattice, Cell::new(2, 2));
    city.fill_rect(lattice.block_rect(Cell::ONE), TileType::Building);
    city.fill_rect(tiles_of, TileType::Alley);
    city
}

/// The block (1, 1) is 10 tiles across and 12 down; its first tile lies at (896, 864) px.
#[test]
fn an_alley_running_up_has_its_gutters_its_drain_three_steps_from_the_end_and_its_mouth() {
    let block = game_lattice().block_rect(Cell::ONE);
    // From the sidewalk at the north to the block's middle: a building at its south end.
    let tiles_of = CellRect::new(block.position.x + 2, block.position.y, 1, 5);
    let city = an_alley(tiles_of);
    let expected = [
        strip("gutter_w", 960.0, 864.0, 8.0, 160.0, ALLEY),
        strip("gutter_e", 984.0, 864.0, 8.0, 160.0, ALLEY),
        strip("alley_gutter_up", 970.0, 864.0, 12.0, 160.0, ALLEY),
        whole("alley_drain", 960.0, 928.0, ALLEY),
        strip("alley_mouth_n", 960.0, 864.0, 32.0, 10.0, ALLEY),
    ];
    for tile in tiles_of.cells() {
        assert_eq!(alley(city.so_far(), tile), expected, "{tile:?}");
    }
}

#[test]
fn an_alley_running_across_has_the_same_laid_the_other_way() {
    let block = game_lattice().block_rect(Cell::ONE);
    // From the block's middle to the sidewalk at the east.
    let tiles_of = CellRect::new(block.position.x + 5, block.position.y + 2, 5, 1);
    let city = an_alley(tiles_of);
    let expected = [
        strip("gutter_n", 1056.0, 928.0, 160.0, 8.0, ALLEY),
        strip("gutter_s", 1056.0, 952.0, 160.0, 8.0, ALLEY),
        strip("alley_gutter_across", 1056.0, 938.0, 160.0, 12.0, ALLEY),
        whole("alley_drain", 1120.0, 928.0, ALLEY),
        strip("alley_mouth_e", 1206.0, 928.0, 10.0, 32.0, ALLEY),
    ];
    for tile in tiles_of.cells() {
        assert_eq!(alley(city.so_far(), tile), expected, "{tile:?}");
    }
}

#[test]
fn a_short_alley_has_no_drain_and_one_tile_of_alley_runs_up() {
    let block = game_lattice().block_rect(Cell::ONE);
    let one = CellRect::new(block.position.x + 3, block.position.y + 3, 1, 1);
    let city = an_alley(one);
    let found = alley(city.so_far(), one.position);
    let names: Vec<&str> = found.iter().map(name).collect();
    assert_eq!(names, ["gutter_w", "gutter_e", "alley_gutter_up"]);
}

#[test]
fn an_alley_has_a_mouth_only_onto_a_sidewalk() {
    let block = game_lattice().block_rect(Cell::ONE);
    let tiles_of = CellRect::new(block.position.x + 2, block.position.y + 2, 1, 4);
    let mut city = an_alley(tiles_of);
    city.fill_rect(
        CellRect::new(tiles_of.position.x, tiles_of.position.y - 1, 1, 1),
        TileType::Park,
    );
    city.fill_rect(
        CellRect::new(tiles_of.position.x, tiles_of.end().y, 1, 1),
        TileType::Sidewalk,
    );
    let found = alley(city.so_far(), tiles_of.position);
    let mouths: Vec<&str> = found
        .iter()
        .map(name)
        .filter(|name| name.starts_with("alley_mouth"))
        .collect();
    assert_eq!(mouths, ["alley_mouth_s"]);
}

/// Outside the window of a scene every tile is an alley's floor, so only the map's own edge ends the run.
#[test]
fn an_alley_ends_at_the_maps_edge_where_a_scenes_window_has_alley_floor_past_it() {
    let lattice = game_lattice();
    let mut city = streets(&lattice, three_streets(&lattice), |_| None);
    city.lay_a_scene(AuthoredScene {
        window: CellRect::new(10, 10, 4, 4),
        has_exterior: true,
        ..AuthoredScene::default()
    });
    let found = alley(city.so_far(), Cell::ZERO);
    let map = city
        .laid()
        .grid()
        .rect_of(CellRect::at(Cell::ZERO, three_streets(&lattice)));
    assert_eq!(
        round_of(&found.iter().map(|lying| lying.rect).collect::<Vec<_>>()),
        map
    );
}
