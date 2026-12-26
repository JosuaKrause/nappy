//! How a park is laid out, on ground drawn here: its paths, its open place and the playground beside a path, for open
//! parks of every size, for ways in handed to it, for a playground that already lies there and where there is no
//! room. It is handed plain numbers and needs no map.

use super::*;
use base::{Rect, TileGrid, Vec2, floats::maxf};

const FIRST: Cell = Cell::new(40, 60);
/// A park of the smallest block a run is started on, one of the game's, one of a deeper block, the long ones and one
/// of four blocks, in tiles.
const SIZES: [Cell; 6] = [
    Cell::new(8, 8),
    Cell::new(10, 10),
    Cell::new(10, 12),
    Cell::new(27, 10),
    Cell::new(10, 26),
    Cell::new(27, 26),
];
const NUMBERS: i64 = 40;

fn ground(size: Cell) -> CellRect {
    CellRect::at(FIRST, size)
}

fn park_of(
    size: Cell,
    number: i64,
    ways_in: &[WayIn],
    style: PathStyle,
    lies: CellRect,
    middle: &str,
) -> ParkLayout {
    ParkLayout::new(
        &TileGrid::even(),
        ground(size),
        number,
        ways_in,
        style,
        lies,
        middle,
    )
}

fn park(size: Cell, number: i64) -> ParkLayout {
    park_of(
        size,
        number,
        &[],
        PathStyle::Swinging,
        CellRect::default(),
        "",
    )
}

/// Whether a straight length of a way runs along one whole side of `sand`, a strip of grass between them that a lamp
/// has room on.
fn borders(paths: &ParkPaths, sand: Rect) -> bool {
    for way in paths.runs() {
        let up = way.toward().x == 0;
        for pair in way.points().windows(2) {
            let run = Rect::at(pair[0], Vec2::ZERO).expand(pair[1]);
            let end = run.end();
            if up && run.size.x == 0.0 && run.position.y <= sand.position.y && end.y >= sand.end().y
            {
                let gap = maxf(
                    sand.position.x() - run.position.x(),
                    run.position.x() - sand.end().x(),
                ) - HALF_UP;
                if (gap - BESIDE_THE_PATH).abs() <= 2.0 {
                    return true;
                }
            }
            if !up
                && run.size.y == 0.0
                && run.position.x <= sand.position.x
                && end.x >= sand.end().x
            {
                let gap = maxf(
                    sand.position.y() - run.position.y(),
                    run.position.y() - sand.end().y(),
                ) - HALF_ACROSS;
                if (gap - BESIDE_THE_PATH).abs() <= 2.0 {
                    return true;
                }
            }
        }
    }
    false
}

/// What is wrong with `park` on `lawn`, empty where nothing is: it has an open place on the lawn and off its middle,
/// its ways turn no corner and end at the lawn's edge, its playground lies along one of them, and gravel leads from
/// there to its floor.
fn faults(park: &ParkLayout, lawn: Rect, sand: Rect) -> Vec<&'static str> {
    let mut found = Vec::new();
    let paths = park.paths();
    if paths.place().is_empty() {
        return vec!["no paths"];
    }
    let half = place_of(paths.place());
    if !lawn
        .grow(-8.0)
        .encloses(Rect::at(paths.meets() - half, half * 2.0))
    {
        found.push("the open place is not on the lawn");
    }
    if paths.meets().distance_to(lawn.center()) < 4.0 {
        found.push("the open place is the middle itself");
    }
    for way in paths.runs() {
        let points = way.points();
        let side = way.toward().to_vec2();
        let last = points[points.len() - 1];
        if points[0] != paths.meets()
            || lawn.grow(-0.5).has_point(last)
            || !lawn.grow(0.5).has_point(last)
        {
            found.push("a way does not run from the open place to the edge");
        }
        for pair in points.windows(2) {
            let gone = pair[1] - pair[0];
            let along = gone.dot(side);
            let aside = gone.dot(Vec2::new(side.y(), side.x())).abs();
            let curve = ParkPaths::CURVES
                .iter()
                .find(|(far, _)| *far == aside as i64);
            if along <= 0.0 || aside > 0.0 && curve.is_none_or(|(_, a)| *a != along as i64) {
                found.push("a way turns a corner");
            }
        }
    }
    if paths.ground().iter().any(|g| g.intersects(sand.grow(-2.5))) {
        found.push("gravel under the playground");
    }
    if !borders(paths, sand) {
        found.push("the playground borders on no path");
    }
    let way_in = park.way_in();
    if !paths.ground().iter().any(|g| way_in.intersects(*g))
        || !sand.grow(0.5).intersects(way_in)
        || sand.intersects(way_in)
    {
        found.push("no gravel leads to the playground's floor");
    }
    found
}

fn check_all(named: &str, size: Cell, laid: impl Fn(i64) -> ParkLayout) {
    let grid = TileGrid::even();
    let mut wrong = Vec::new();
    for number in 0..NUMBERS {
        let park = laid(number);
        let mut why = faults(
            &park,
            grid.rect_of(ground(size)),
            grid.rect_of(park.playground()),
        );
        if !ground(size).grow(-1).encloses(park.playground()) {
            why.push("the playground lies on the park's edge");
        }
        if !why.is_empty() {
            wrong.push((number, why));
        }
    }
    assert!(
        wrong.is_empty(),
        "{named} of {size:?} tiles is laid out for every number, not {wrong:?}"
    );
}

#[test]
fn every_open_park_is_laid_out() {
    for size in SIZES {
        check_all("an open park", size, |number| park(size, number));
        let mut sides = Vec::new();
        let mut places = Vec::new();
        for number in 0..NUMBERS {
            let one = park(size, number);
            sides.push(one.paths().runs().len());
            if !places.contains(&one.playground()) {
                places.push(one.playground());
            }
            let again = park(size, number);
            assert_eq!(again.playground(), one.playground());
            assert_eq!(again.paths().meets(), one.paths().meets());
        }
        let expected = if size.x.max(size.y) <= 12 { 3 } else { 4 };
        assert!(
            sides.iter().all(|&count| count == expected),
            "a park of one block leaves a side out: {size:?} {sides:?}"
        );
        assert!(
            places.len() > 1,
            "the playground is not always in one place"
        );
    }
}

/// The gaps of a hedge, 64 px wide, so that a path 40 px wide lies in one while it comes out no more than 12 px off
/// its middle: near the middle of their sides, and not on one line with each other.
#[test]
fn the_paths_come_out_where_the_ways_in_are() {
    let size = Cell::new(27, 26);
    let middle = TileGrid::even().rect_of(ground(size)).center();
    let layouts = [
        vec![
            WayIn::new(Cell::UP, middle.x() - 48.0),
            WayIn::new(Cell::LEFT, middle.y() + 32.0),
        ],
        vec![
            WayIn::new(Cell::UP, middle.x() + 16.0),
            WayIn::new(Cell::DOWN, middle.x() + 16.0),
            WayIn::new(Cell::LEFT, middle.y()),
            WayIn::new(Cell::RIGHT, middle.y()),
        ],
    ];
    for ways_in in layouts {
        let laid = |number| {
            park_of(
                size,
                number,
                &ways_in,
                PathStyle::Swinging,
                CellRect::default(),
                "",
            )
        };
        check_all("a park with ways in", size, laid);
        let mut missed = 0;
        for number in 0..NUMBERS {
            let one = laid(number);
            let paths = one.paths();
            for way_in in &ways_in {
                let end = paths
                    .runs()
                    .iter()
                    .filter(|way| way.toward() == way_in.side())
                    .map(|way| way.points()[way.points().len() - 1])
                    .next_back()
                    .unwrap_or(Vec2::INF);
                let along = if way_in.side().x == 0 {
                    end.x()
                } else {
                    end.y()
                };
                missed += usize::from((along - way_in.at()).abs() > 12.0);
            }
            missed += paths.runs().len().abs_diff(ways_in.len());
        }
        assert_eq!(
            missed, 0,
            "a path comes out at each way in and nowhere else"
        );
    }
}

#[test]
fn a_park_two_blocks_wide_has_the_large_playground() {
    for size in SIZES {
        // 8 by 6 tiles, or 3 by 3.
        let expected = if size.x > 20 && size.y >= 12 {
            Cell::new(8, 6)
        } else {
            Cell::new(3, 3)
        };
        for number in 0..NUMBERS {
            assert_eq!(park(size, number).playground().size, expected, "{size:?}");
        }
    }
}

#[test]
fn a_playground_that_lies_there_stays_and_a_path_runs_along_it() {
    let given = [
        (Cell::new(10, 10), CellRect::new(1, 1, 4, 4)),
        (Cell::new(10, 10), CellRect::new(3, 3, 3, 3)),
        (Cell::new(27, 26), CellRect::new(5, 4, 4, 3)),
    ];
    for (size, there) in given {
        let there = CellRect::at(there.position + FIRST, there.size);
        let one = park_of(size, 7, &[], PathStyle::Swinging, there, "");
        let grid = TileGrid::even();
        assert_eq!(one.playground(), there);
        let why = faults(&one, grid.rect_of(ground(size)), grid.rect_of(there));
        assert!(why.is_empty(), "a path runs along it: {why:?}");
    }
}

fn curves(way: &ParkWay) -> usize {
    way.points()
        .windows(2)
        .filter(|pair| pair[0].x != pair[1].x && pair[0].y != pair[1].y)
        .count()
}

#[test]
fn straight_paths_have_no_curve() {
    let size = Cell::new(27, 26);
    let laid = |number, style| park_of(size, number, &[], style, CellRect::default(), "");
    check_all("a square", size, |number| laid(number, PathStyle::Straight));
    let total = |style| {
        (0..NUMBERS)
            .map(|number| {
                laid(number, style)
                    .paths()
                    .runs()
                    .iter()
                    .map(curves)
                    .sum::<usize>()
            })
            .sum::<usize>()
    };
    assert_eq!(total(PathStyle::Straight), 0);
    assert!(total(PathStyle::Swinging) > 0);
}

#[test]
fn a_bench_stands_before_a_path_and_not_on_it() {
    for size in SIZES {
        let mut ways = Vec::new();
        for number in 0..NUMBERS {
            let one = park(size, number);
            let spots = one.bench_spots();
            assert!(!spots.is_empty(), "every park has places for benches");
            for spot in spots {
                if !ways.contains(&spot.way().to_string()) {
                    ways.push(spot.way().to_string());
                }
                let foot = park_seat::foot(spot.way());
                let foot = Rect::at(foot.position + spot.at(), foot.size);
                assert!(one.is_clear(foot), "no foot on gravel or playground");
                let face = park_seat::FACES
                    .iter()
                    .find(|(way, _)| *way == spot.way())
                    .expect("a way")
                    .1;
                assert!(
                    !one.is_clear(Rect::at(foot.position + face * 10.0, foot.size)),
                    "one of them right before it"
                );
            }
        }
        assert_eq!(ways.len(), park_seat::FACES.len(), "facing every way");
    }
}

/// What stands in a park's middle changes no tile of a city, so a run that is saved goes on in the same one. And a
/// bench at the open place leaves her way to the foot of what stands there.
#[test]
fn a_middle_moves_no_path_and_no_playground() {
    for size in SIZES {
        for middle in ["fountain", "statue", "round_bed"] {
            for number in 0..NUMBERS {
                let bare = park(size, number);
                let one = park_of(
                    size,
                    number,
                    &[],
                    PathStyle::Swinging,
                    CellRect::default(),
                    middle,
                );
                let runs = |park: &ParkLayout| {
                    park.paths()
                        .runs()
                        .iter()
                        .map(|way| way.points().to_vec())
                        .collect::<Vec<_>>()
                };
                assert_eq!(one.playground(), bare.playground());
                assert_eq!(one.paths().meets(), bare.paths().meets());
                assert_eq!(one.paths().place(), bare.paths().place());
                assert_eq!(runs(&one), runs(&bare));
                assert_eq!(one.middle(), middle);
                let foot = park_things::FEET
                    .iter()
                    .find(|(thing, _)| *thing == middle)
                    .expect("a thing of a park")
                    .1;
                let foot = Rect::at(foot.position + one.paths().meets(), foot.size);
                for spot in one.bench_spots() {
                    let bench = park_seat::foot(spot.way());
                    let bench = Rect::at(bench.position + spot.at(), bench.size);
                    let off = foot.center() - bench.center();
                    let face = park_seat::FACES
                        .iter()
                        .find(|(way, _)| *way == spot.way())
                        .expect("a way")
                        .1;
                    // Straight before it, where nothing but the room between them keeps the two apart.
                    if spot.is_by_the_place()
                        && off.dot(face) > 0.0
                        && off.dot(Vec2::ONE - face.abs()).abs() < 24.0
                    {
                        assert!(
                            !foot.grow(ParkLayout::HER_WAY).intersects(bench),
                            "she passes between the middle and a bench before it"
                        );
                    }
                }
            }
        }
    }
}

#[test]
fn ground_with_no_room_has_no_paths() {
    for size in [Cell::new(3, 3), Cell::new(30, 3), Cell::new(5, 5)] {
        let one = park(size, 3);
        assert!(one.paths().place().is_empty() && one.paths().runs().is_empty());
        let fits = ground(size)
            .grow(-1)
            .encloses(CellRect::at(FIRST + Cell::ONE, ParkLayout::SMALL));
        assert_eq!(
            one.playground().has_area(),
            fits,
            "a playground where one fits"
        );
    }
}

// ------------------------------------------------------------------------------- one rule at a time, by hand ---

/// A grid of square tiles `side` px wide.
fn tiles_of(side: i64) -> TileGrid {
    TileGrid::new(&base::TileAxis::new(&[side]), &base::TileAxis::new(&[side]))
}

/// A park from the grid's corner, `tiles` across and down, with nothing laid on it yet.
fn bare(grid: &TileGrid, tiles: Cell) -> ParkLayout {
    let tiles = CellRect::at(Cell::ZERO, tiles);
    ParkLayout {
        grid: grid.clone(),
        tiles,
        lawn: grid.rect_of(tiles),
        style: PathStyle::Swinging,
        ways_in: Vec::new(),
        tried: ParkLayout::SMALL,
        play_tiles: CellRect::default(),
        pieces: None,
        way_in: Rect::default(),
        path_side: Cell::ZERO,
        paths: ParkPaths::new("", Vec2::INF, &[]),
        middle: String::new(),
        taken: Vec::new(),
    }
}

fn v(x: f64, y: f64) -> Vec2 {
    Vec2::new(x, y)
}

fn free(side: Cell) -> WayIn {
    WayIn::new(side, f64::INFINITY)
}

fn near(a: f64, b: f64) -> bool {
    (a - b).abs() < 1e-3
}

/// Two generators of one number stand at the same draw.
fn same_draws(mut one: Random, mut other: Random) -> bool {
    (0..3).all(|_| one.randi_range(0, 1_000_000) == other.randi_range(0, 1_000_000))
}

#[test]
fn a_straight_way_is_42_px_of_gravel_and_its_ground_40() {
    let way = ParkWay::new(&[v(100.0, 100.0), v(100.0, 160.0)]);
    assert_eq!(way.toward(), Cell::DOWN);
    assert_eq!(way.straights(), [Rect::new(79.0, 100.0, 42.0, 60.0)]);
    assert_eq!(way.ground(), [Rect::new(80.0, 100.0, 40.0, 60.0)]);
}

#[test]
fn a_curve_is_a_square_of_gravel_every_8_px_eased_to_the_side() {
    // 24 aside over 72 along: ten squares, the fourth a third of the way, where the ease is 7 parts in 27.
    let way = ParkWay::new(&[v(100.0, 100.0), v(124.0, 172.0), v(124.0, 196.0)]);
    let ground = way.ground();
    assert_eq!(ground.len(), 11, "the curve's ten and the straight length");
    assert_eq!(ground[0], Rect::new(80.0, 80.0, 40.0, 40.0));
    assert_eq!(ground[9], Rect::new(104.0, 152.0, 40.0, 40.0));
    let third = ground[3].position;
    assert!(
        near(third.x(), 80.0 + 24.0 * 7.0 / 27.0) && near(third.y(), 104.0),
        "{third:?}"
    );
    assert_eq!(way.straights().len(), 1, "a curve is no straight length");
}

#[test]
fn a_round_place_is_banded_every_4_px_to_the_reach_of_its_name() {
    for (named, half) in [
        ("large", v(84.0, 60.0)),
        ("middle", v(64.0, 46.0)),
        ("small", v(46.0, 32.0)),
    ] {
        let paths = ParkPaths::new(named, v(200.0, 200.0), &[]);
        let bands = paths.ground();
        assert_eq!(
            bands.len(),
            base::floats::ceili(half.y() / 2.0) as usize,
            "{named}"
        );
        let widest = bands
            .iter()
            .fold(0.0, |most, band| maxf(most, band.size.x()));
        assert!(near(widest, 2.0 * half.x()), "{named} is {widest} wide");
        assert!(near(bands[0].position.y(), 200.0 - half.y()), "{named}");
        // A band is as wide as the round is at the edge of it nearer the middle.
        let at = (half.y() - 4.0) / half.y();
        let wide = half.x() * (1.0 - at * at).sqrt();
        assert!(
            near(bands[0].size.x(), 2.0 * wide),
            "{named}: {:?}",
            bands[0]
        );
    }
}

#[test]
fn the_place_widens_16_px_into_a_way_and_33_to_each_side() {
    let way = ParkWay::new(&[v(200.0, 200.0), v(400.0, 200.0)]);
    let paths = ParkPaths::new("small", v(200.0, 200.0), std::slice::from_ref(&way));
    assert!(
        paths
            .ground()
            .contains(&Rect::new(246.0, 167.0, 16.0, 66.0))
    );
}

#[test]
fn a_small_lawn_leaves_one_side_out_by_one_draw_and_a_roomy_one_none() {
    for number in 0..8 {
        for (width, sides) in [(500, 3), (501, 4)] {
            let park = bare(&tiles_of(1), Cell::new(width, 400));
            let mut rng = Random::new(number);
            let mut twin = Random::new(number);
            let found: Vec<Cell> = park.open_sides(&mut rng).iter().map(WayIn::side).collect();
            assert_eq!(found.len(), sides, "{width} px");
            if sides == 3 {
                let out = if twin.randf() < 0.5 {
                    Cell::LEFT
                } else {
                    Cell::RIGHT
                };
                let kept: Vec<Cell> = [Cell::UP, Cell::DOWN, Cell::LEFT, Cell::RIGHT]
                    .into_iter()
                    .filter(|&side| side != out)
                    .collect();
                assert_eq!(found, kept);
            } else {
                assert_eq!(found, [Cell::UP, Cell::DOWN, Cell::LEFT, Cell::RIGHT]);
            }
            assert!(same_draws(rng, twin), "{width} px");
        }
    }
}

#[test]
fn the_large_playground_is_tried_past_500_px_across() {
    for (first, expected) in [(20, ParkLayout::SMALL), (21, LARGE)] {
        let mut columns = vec![20; 25];
        columns[0] = first;
        let grid = TileGrid::new(&base::TileAxis::new(&columns), &base::TileAxis::new(&[20]));
        for number in 0..8 {
            let one = ParkLayout::new(
                &grid,
                CellRect::new(0, 0, 25, 30),
                number,
                &[],
                PathStyle::Swinging,
                CellRect::default(),
                "",
            );
            assert_eq!(one.playground().size, expected, "{first} and 24 of 20 px");
        }
    }
}

#[test]
fn a_lawn_of_more_than_500_px_both_ways_has_the_larger_places() {
    let sizes = |width, height, style| {
        let mut park = bare(&tiles_of(1), Cell::new(width, height));
        park.style = style;
        park.sizes()
    };
    let swinging = PathStyle::Swinging;
    assert_eq!(sizes(501, 501, swinging), ["large", "middle", "small"]);
    assert_eq!(sizes(900, 500, swinging), ["small"]);
    assert_eq!(sizes(500, 900, PathStyle::Straight), ["middle", "small"]);
}

#[test]
fn a_shuffle_draws_from_the_last_entry_down_to_the_second() {
    for number in 0..8 {
        let mut rng = Random::new(number);
        let mut twin = Random::new(number);
        let mut things = ['a', 'b', 'c', 'd'];
        shuffle(&mut things, &mut rng);
        let mut expected = ['a', 'b', 'c', 'd'];
        expected.swap(3, twin.randi_range(0, 3) as usize);
        expected.swap(2, twin.randi_range(0, 2) as usize);
        expected.swap(1, twin.randi_range(0, 1) as usize);
        assert_eq!(things, expected);
        assert!(same_draws(rng, twin));
    }
}

#[test]
fn a_playground_goes_beside_a_way_in_that_has_a_way_across_from_it() {
    let mut park = bare(&tiles_of(32), Cell::new(20, 20));
    park.ways_in = vec![free(Cell::LEFT), free(Cell::UP)];
    let plots = |park: &ParkLayout, any| {
        park.corners(any, &mut Random::new(3))
            .iter()
            .map(|plot| (park.ways_in[plot.beside].side, plot.hand))
            .collect::<Vec<_>>()
    };
    assert_eq!(
        plots(&park, false),
        [(Cell::UP, Cell::LEFT), (Cell::LEFT, Cell::UP)],
        "the ways that run up first"
    );
    let any = plots(&park, true);
    assert_eq!(any.len(), 4);
    assert!(any[..2].iter().all(|(side, _)| *side == Cell::UP));
    park.ways_in = vec![free(Cell::UP)];
    assert_eq!(plots(&park, false).len(), 2, "with none across, both hands");
}

/// The places beside a way up, along a playground that lies to its left (tiles 2 to 6 across, 40 to 44 down, of
/// 4 px): one line 38 px from the playground, and every row that leaves the round place room below it.
#[test]
fn along_a_playground_the_places_are_tried_from_the_middle_out() {
    let mut park = bare(&tiles_of(4), Cell::new(125, 125));
    park.ways_in = vec![free(Cell::UP)];
    let plot = Plot {
        beside: 0,
        hand: Cell::LEFT,
    };
    let lies = CellRect::new(40, 2, 4, 4);
    let mut rng = Random::new(1);
    let found = park.places(plot, v(46.0, 32.0), lies, 1.0, &mut rng);
    assert!(!found.is_empty());
    let middle = v(250.0, 250.0);
    assert!(found.windows(2).all(|pair| {
        pair[0].distance_squared_to(middle) <= pair[1].distance_squared_to(middle)
    }));
    // The playground's right edge is at 176 px, and the line 20 and 18 px past it.
    assert!(found.iter().all(|at| near(at.x(), 214.0)), "{found:?}");
    // Its lower edge is at 24 px: a place is 32 and 16 px below it or more.
    assert!(found.iter().all(|at| at.y() >= 72.0), "{found:?}");
    assert!(same_draws(rng, Random::new(1)), "sorted, with no draw");
}

#[test]
fn a_place_lies_within_96_px_of_the_middle_and_is_drawn_in_a_shuffled_order() {
    let mut park = bare(&tiles_of(4), Cell::new(125, 125));
    park.ways_in = vec![free(Cell::UP)];
    let plot = Plot {
        beside: 0,
        hand: Cell::LEFT,
    };
    let number = 5;
    let mut rng = Random::new(number);
    let found = park.places(plot, v(46.0, 32.0), CellRect::default(), 1.0, &mut rng);
    let over = |at: &Vec2| at.x();
    let least = found.iter().map(over).fold(f64::INFINITY, minf);
    let most = found.iter().map(over).fold(0.0, maxf);
    // A column's start and 38 px: from 154 to 346, both exactly 96 px from the middle.
    assert!(near(least, 154.0) && near(most, 346.0), "{least} {most}");
    let mut twin = Random::new(number);
    for index in (1..found.len()).rev() {
        twin.randi_range(0, index as i64);
    }
    assert!(same_draws(rng, twin), "one draw less than there are places");
}

#[test]
fn a_row_of_places_is_the_middle_of_a_tile_cut_to_the_px() {
    let mut park = bare(&tiles_of(25), Cell::new(20, 20));
    park.ways_in = vec![free(Cell::UP)];
    let plot = Plot {
        beside: 0,
        hand: Cell::LEFT,
    };
    let found = park.places(
        plot,
        v(46.0, 32.0),
        CellRect::default(),
        1.0,
        &mut Random::new(2),
    );
    assert!(
        found.iter().all(|at| near(at.y().rem_euclid(25.0), 12.0)),
        "{found:?}"
    );
}

#[test]
fn a_playground_lies_on_the_columns_and_rows_beside_the_way() {
    let mut park = bare(&tiles_of(32), Cell::new(30, 30));
    park.ways_in = vec![free(Cell::UP), free(Cell::DOWN), free(Cell::LEFT)];
    let rim = v(46.0, 32.0);
    let beside = |beside: usize, hand: Cell, at: Vec2| {
        park.playground_beside(at, Plot { beside, hand }, rim)
    };
    // Left of a way up: its right edge is the column line at 320 px, 38 px from the way, and it ends on the last
    // line 48 px above the place.
    assert_eq!(
        beside(0, Cell::LEFT, v(358.0, 496.0)),
        CellRect::new(7, 11, 3, 3)
    );
    // Right of a way down: from the column line 38 px past it, and from the first row line 48 px below.
    assert_eq!(
        beside(1, Cell::RIGHT, v(282.0, 528.0)),
        CellRect::new(10, 18, 3, 3)
    );
    // Below a way left: 39 px from the way, and ending on the last column line 62 px before it.
    assert_eq!(
        beside(2, Cell::DOWN, v(382.0, 281.0)),
        CellRect::new(7, 10, 3, 3)
    );
}

#[test]
fn the_curves_a_way_may_make_add_up_to_within_12_px_of_its_gap() {
    let mut park = bare(&tiles_of(1), Cell::new(500, 280));
    let swings = |park: &ParkLayout, aside: f64| {
        park.swings(aside, Cell::UP, Cell::ZERO, &mut Random::new(0))
    };
    assert_eq!(swings(&park, -12.0), [Vec::<i64>::new()], "straight on");
    assert_eq!(swings(&park, 24.0)[0], [24]);
    // Three curves at the most: 312 px is three of the widest, and 12 less is still near enough.
    assert_eq!(swings(&park, 300.0), [vec![104, 104, 104]]);
    assert!(swings(&park, 325.0).is_empty());
    park.style = PathStyle::Straight;
    assert!(
        swings(&park, 12.5).is_empty(),
        "a straight path cannot bend"
    );
}

#[test]
fn a_way_that_may_come_out_anywhere_swings_no_farther_than_a_fifth_of_the_lawn() {
    let park = bare(&tiles_of(1), Cell::new(500, 280));
    for number in 0..8 {
        for (side, sizes) in [(Cell::UP, vec![56, 24]), (Cell::LEFT, vec![56, 24])] {
            for (not_to, barred) in [(Cell::ZERO, 0), (Cell::RIGHT, 1), (Cell::UP, -1)] {
                let mut rng = Random::new(number);
                let mut twin = Random::new(number);
                let first = if twin.randf() < 0.5 { 1 } else { -1 };
                let mut expected = Vec::new();
                for &far in &sizes {
                    for hand in [first, -first] {
                        if hand != barred {
                            expected.push(vec![far * hand]);
                        }
                    }
                }
                expected.push(Vec::new());
                let found = park.swings(f64::INFINITY, side, not_to, &mut rng);
                assert_eq!(found, expected, "{side:?}");
                assert!(same_draws(rng, twin), "one draw picks the hand tried first");
            }
        }
    }
    let wide = bare(&tiles_of(1), Cell::new(520, 280));
    let found = wide.swings(f64::INFINITY, Cell::UP, Cell::ZERO, &mut Random::new(0));
    assert_eq!(found.len(), 7, "104 px is a fifth of 520");
    let mut straight = wide;
    straight.style = PathStyle::Straight;
    let mut rng = Random::new(4);
    let found = straight.swings(f64::INFINITY, Cell::UP, Cell::ZERO, &mut rng);
    assert_eq!(found, [Vec::<i64>::new()]);
    assert!(
        same_draws(rng, Random::new(4)),
        "a straight path draws nothing"
    );
}

#[test]
fn a_way_runs_straight_curves_aside_and_runs_on_to_the_edge() {
    let park = bare(&tiles_of(1), Cell::new(500, 500));
    for (aside, along) in [(24.0, 72.0), (56.0, 112.0), (104.0, 152.0)] {
        let way_in = WayIn::new(Cell::UP, 250.0 + aside);
        for number in 0..12 {
            let mut rng = Random::new(number);
            let mut twin = Random::new(number);
            let way = park
                .way(
                    v(250.0, 400.0),
                    &way_in,
                    v(46.0, 32.0),
                    40.0,
                    Cell::ZERO,
                    &[],
                    &mut rng,
                )
                .expect("room for one curve");
            // 40 px off the place, 24 straight, the curve and 24 again; the rest is shared out in steps of 8.
            let spare = 400.0 - (40.0 + 24.0 + along + 24.0);
            let from = 64.0 + 8.0 * twin.randi_range(0, (spare / 8.0) as i64) as f64;
            let bend = 400.0 - from;
            assert_eq!(
                way.points(),
                [
                    v(250.0, 400.0),
                    v(250.0, bend),
                    v(250.0 + aside, bend - along),
                    v(250.0 + aside, 0.0),
                ]
            );
            assert!(same_draws(rng, twin));
        }
    }
    let way_in = WayIn::new(Cell::UP, 274.0);
    let way = |y: f64| {
        let at = v(250.0, y);
        park.way(
            at,
            &way_in,
            v(46.0, 32.0),
            40.0,
            Cell::ZERO,
            &[],
            &mut Random::new(0),
        )
    };
    assert!(way(160.0).is_some(), "just long enough");
    assert!(way(159.0).is_none());
}

#[test]
fn a_way_keeps_20_px_from_the_lawns_edge_and_off_what_is_taken() {
    let park = bare(&tiles_of(1), Cell::new(500, 500));
    let way = |x: f64| ParkWay::new(&[v(x, 300.0), v(x, 0.0)]);
    assert!(park.has_room(&way(40.0), &[]));
    assert!(!park.has_room(&way(39.0), &[]));
    let elsewhere = Rect::new(400.0, 400.0, 10.0, 10.0);
    let across = Rect::new(100.0, 100.0, 100.0, 10.0);
    assert!(park.has_room(&way(150.0), &[elsewhere]));
    assert!(!park.has_room(&way(150.0), &[elsewhere, across]));
}

/// Ways in from above, below and the left of a round place at the middle of a straight-pathed lawn, beside a
/// playground to its right.
fn ways_of(sides: &[Cell], rim: Vec2, there: Rect) -> (usize, Random) {
    let mut park = bare(&tiles_of(1), Cell::new(500, 500));
    park.style = PathStyle::Straight;
    park.ways_in = sides.iter().map(|&side| free(side)).collect();
    let plot = Plot {
        beside: 0,
        hand: Cell::RIGHT,
    };
    let mut rng = Random::new(9);
    let found = park.ways_from(v(250.0, 250.0), rim, plot, there, &mut rng);
    (found.len(), rng)
}

#[test]
fn a_way_keeps_off_the_playground_and_off_the_other_ways() {
    let rim = v(44.0, 32.0);
    let at = |x: f64, y: f64| Rect::new(x, y, 96.0, 96.0);
    // The way the playground lies beside keeps 17 px from it, any other 8. Each way's gravel is 20 px wide of its
    // middle.
    let one = [Cell::UP];
    assert_eq!(ways_of(&one, rim, at(287.0, 50.0)).0, 1);
    assert_eq!(ways_of(&one, rim, at(286.5, 50.0)).0, 0);
    let two = [Cell::UP, Cell::DOWN];
    assert_eq!(ways_of(&two, rim, at(278.0, 300.0)).0, 2);
    assert_eq!(ways_of(&two, rim, at(277.5, 300.0)).0, 1);
    // Ways keep 24 px apart.
    let corner = [Cell::UP, Cell::LEFT];
    let away = at(400.0, 50.0);
    assert_eq!(ways_of(&corner, v(44.0, 32.0), away).0, 2);
    assert_eq!(ways_of(&corner, v(43.5, 32.0), away).0, 1);
}

#[test]
fn a_way_that_fails_ends_the_drawing_of_ways() {
    let sides = [Cell::UP, Cell::DOWN, Cell::LEFT];
    let (found, rng) = ways_of(&sides, v(44.0, 32.0), Rect::new(277.5, 300.0, 96.0, 96.0));
    assert_eq!(found, 1);
    // One draw for the way above and one for the way below, which does not fit; none for the third.
    let mut twin = Random::new(9);
    twin.randi_range(0, 22);
    twin.randi_range(0, 24);
    assert!(same_draws(rng, twin));
}

#[test]
fn gravel_leads_28_px_from_the_floor_toward_its_path() {
    let mut park = bare(&tiles_of(32), Cell::new(20, 20));
    park.play_tiles = CellRect::new(4, 4, 3, 3);
    let floor = Rect::new(128.0, 128.0, 96.0, 96.0);
    park.pieces = Some(Playground::new(floor));
    // The small playground is open 48 px along its upper and lower sides and 75 along the others.
    for (side, expected) in [
        (Cell::UP, Rect::new(156.0, 100.0, 40.0, 28.0)),
        (Cell::DOWN, Rect::new(156.0, 224.0, 40.0, 28.0)),
        (Cell::LEFT, Rect::new(100.0, 182.0, 28.0, 42.0)),
        (Cell::RIGHT, Rect::new(224.0, 182.0, 28.0, 42.0)),
    ] {
        park.path_side = side;
        assert_eq!(park.gravel_to_the_floor(), expected, "{side:?}");
    }
}

#[test]
fn a_thing_beside_the_way_in_stands_4_px_off_it_in_the_middle_of_the_grass() {
    let mut park = bare(&tiles_of(1), Cell::new(500, 500));
    park.play_tiles = CellRect::new(100, 100, 96, 96);
    park.path_side = Cell::UP;
    park.way_in = Rect::new(120.5, 72.0, 40.0, 28.0);
    let foot = Rect::new(-6.0, -4.0, 12.0, 8.0);
    assert_eq!(
        park.beside_the_way_in(foot),
        [v(111.0, 91.0), v(171.0, 91.0)],
        "whole px"
    );
}

#[test]
fn places_beside_a_way_are_every_8_px_on_both_sides() {
    let park = bare(&tiles_of(1), Cell::new(500, 500));
    let way = ParkWay::new(&[v(100.0, 300.0), v(100.0, 200.0)]);
    let foot = Rect::new(-6.0, -4.0, 12.0, 8.0);
    let found = park.beside(&way, foot, 6.0);
    assert_eq!(found.len(), 24);
    assert_eq!(found[..2], [v(67.0, 204.0), v(133.0, 204.0)]);
    assert_eq!(found[23], v(133.0, 292.0));
    let short = ParkWay::new(&[v(100.0, 208.0), v(100.0, 200.0)]);
    assert_eq!(
        park.beside(&short, foot, 6.0).len(),
        2,
        "as long as the foot"
    );
}

#[test]
fn the_clear_ground_round_a_point_ends_at_the_nearest_thing_laid() {
    let mut park = bare(&tiles_of(1), Cell::new(500, 500));
    assert_eq!(park.clear_round(v(10.0, 10.0)), f64::INFINITY);
    park.taken = vec![
        Rect::new(100.0, 0.0, 10.0, 500.0),
        Rect::new(0.0, 900.0, 10.0, 10.0),
    ];
    assert_eq!(park.clear_round(v(40.0, 10.0)), 60.0);
}

/// The places of benches that face `way`, along `along` of the park.
fn spots_of(park: &ParkLayout, way: &str) -> Vec<BenchSpot> {
    park.bench_spots()
        .into_iter()
        .filter(|spot| spot.way() == way)
        .collect()
}

#[test]
fn benches_line_a_playground_every_8_px_4_px_off_it() {
    let mut park = bare(&tiles_of(1), Cell::new(400, 400));
    let floor = CellRect::new(304, 200, 96, 96);
    park.play_tiles = floor;
    park.taken = vec![park.grid.rect_of(floor)];
    // Above it, facing down: the foot's front is 5.2 px below its middle.
    let above = spots_of(&park, park_seat::SOUTH);
    let at: Vec<Vec2> = above.iter().map(BenchSpot::at).collect();
    let expected: Vec<Vec2> = (0..7).map(|k| v(328.0 + 8.0 * k as f64, 187.0)).collect();
    assert_eq!(at, expected, "the last as far as the lawn's edge");
    assert!(
        above
            .iter()
            .all(|spot| spot.looks_at_the_playground() && !spot.is_by_the_place())
    );
    // Left of it, facing right: the front is 8.1 px before the middle, and 4 px of room again.
    let left = spots_of(&park, park_seat::EAST);
    assert!(
        left.iter().all(|spot| near(spot.at().x(), 288.0)),
        "{left:?}"
    );
}

#[test]
fn benches_stand_round_the_place_as_far_as_its_shoulder() {
    let mut park = bare(&tiles_of(1), Cell::new(400, 400));
    park.paths = ParkPaths::new("small", v(200.0, 200.0), &[]);
    let before = spots_of(&park, park_seat::SOUTH);
    // Most of the 48 px of a bench lies before the place: its near end less than 0.85 of 46 px off the middle.
    let across: Vec<Vec2> = before.iter().map(BenchSpot::at).collect();
    assert_eq!(across[0].x(), 144.0);
    assert_eq!(across[across.len() - 1].x(), 256.0);
    assert!(before.iter().all(BenchSpot::is_by_the_place));
    let at = |x: f64| across.iter().find(|at| at.x() == x).expect("a spot").y();
    // Straight before the middle its front is 4 px off the rim, 32 px up; at x 256 the rim is at 23 px.
    assert_eq!(at(200.0), 159.0);
    assert_eq!(at(256.0), 168.0);
}

#[test]
fn a_bench_before_a_middle_leaves_her_way_to_it_by_the_whole_px() {
    assert_eq!(ParkLayout::HER_WAY, tuning::PLAYER_BODY_RADIUS * 2.0 + 4.0);
    let mut park = bare(&tiles_of(1), Cell::new(400, 400));
    park.middle = "fountain".to_string();
    for meets in [200.0, 200.5, 200.8] {
        park.paths = ParkPaths::new("small", v(200.0, meets), &[]);
        // Half the fountain's 41.2 px, her way less the 4 px before a bench, and the bench's 9.2.
        let exact = meets - (20.6 + ParkLayout::HER_WAY - 4.0) - 9.2;
        let found = spots_of(&park, park_seat::SOUTH)
            .into_iter()
            .find(|spot| spot.at().x() == 200.0)
            .expect("a spot straight before it");
        let nearest = base::floats::floori(exact + 1e-3) as f64;
        assert!(
            found.at().y() <= nearest + 0.5 && found.at().y() > exact - 1.0,
            "{found:?}"
        );
    }
}

#[test]
fn a_bench_before_a_path_looks_across_it_at_a_playground() {
    let mut park = bare(&tiles_of(1), Cell::new(500, 500));
    let way = ParkWay::new(&[v(250.0, 500.0), v(250.0, 0.0)]);
    park.paths = ParkPaths::new("", Vec2::INF, std::slice::from_ref(&way));
    park.taken = way.straights();
    park.play_tiles = CellRect::new(296, 200, 96, 96);
    park.taken.push(park.grid.rect_of(park.play_tiles));
    let along_it = |spot: &&BenchSpot| (216.0..=280.0).contains(&spot.at().y());
    let east = spots_of(&park, park_seat::EAST);
    let beside: Vec<&BenchSpot> = east.iter().filter(along_it).collect();
    assert!(beside.iter().any(|spot| spot.at().x() < 250.0), "{east:?}");
    assert!(
        beside
            .iter()
            .filter(|spot| spot.at().x() < 250.0)
            .all(|spot| spot.looks_at_the_playground())
    );
    let west = spots_of(&park, park_seat::WEST);
    let west: Vec<&BenchSpot> = west.iter().filter(|spot| spot.at().x() < 296.0).collect();
    assert!(!west.is_empty());
    assert!(
        west.into_iter()
            .filter(along_it)
            .all(|spot| !spot.looks_at_the_playground()),
        "with its back to it"
    );
}

#[test]
fn a_playground_is_across_up_to_84_px_ahead() {
    let mut park = bare(&tiles_of(1), Cell::new(500, 500));
    park.play_tiles = CellRect::new(100, 200, 96, 96);
    let across = |y: f64| park.playground_lies_across(v(150.0, y), Vec2::DOWN, Vec2::RIGHT);
    assert!(across(117.0));
    assert!(!across(115.0));
}

#[test]
fn ground_with_no_room_has_no_middle_and_its_playground_a_tile_in() {
    let one = park_of(
        Cell::new(5, 5),
        3,
        &[],
        PathStyle::Swinging,
        CellRect::default(),
        "fountain",
    );
    assert!(one.paths().place().is_empty());
    assert_eq!(one.middle(), "");
    assert_eq!(
        one.playground(),
        CellRect::at(FIRST + Cell::ONE, ParkLayout::SMALL)
    );
}

#[test]
fn the_grass_between_the_floor_and_its_path_is_taken() {
    for number in 0..NUMBERS {
        let one = park(Cell::new(10, 10), number);
        let way_in = one.way_in();
        let floor = one.play_ground();
        let side = one.path_side().to_vec2();
        // A px of the gravel 6 px out from the floor, where neither the path nor the floor lies.
        let out = way_in.center() + side * (6.0 - 14.0);
        assert!(!floor.has_point(out));
        assert!(!one.is_clear(Rect::at(out, Vec2::ONE)), "{number}");
    }
}

#[test]
fn a_small_parks_place_lies_within_a_sixth_of_its_middle() {
    for size in [Cell::new(10, 10), Cell::new(27, 26)] {
        let lawn = TileGrid::even().rect_of(ground(size));
        let reach = (lawn.size * 0.15).min(Vec2::ONE * 96.0);
        for number in 0..NUMBERS {
            let off = (park(size, number).paths().meets() - lawn.center()).abs();
            assert!(
                off.x() <= reach.x() + 1.0 && off.y() <= reach.y() + 1.0,
                "{size:?} {off:?}"
            );
        }
    }
}

#[test]
fn a_place_is_first_tried_within_15_percent_of_the_lawns_middle() {
    let mut farthest: f64 = 0.0;
    for number in 0..40 {
        let mut park = bare(&tiles_of(1), Cell::new(400, 400));
        park.style = PathStyle::Straight;
        park.ways_in = vec![free(Cell::UP), free(Cell::DOWN)];
        assert!(park.lay_the_largest(&mut Random::new(number)));
        let off = (park.paths.meets() - v(200.0, 200.0)).abs();
        farthest = maxf(farthest, maxf(off.x(), off.y()));
    }
    assert!(farthest > 55.0 && farthest <= 60.0, "{farthest}");
}
