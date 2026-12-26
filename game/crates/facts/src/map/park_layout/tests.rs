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
        let expected = if size.x > 20 && size.y >= 12 {
            LARGE
        } else {
            ParkLayout::SMALL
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
