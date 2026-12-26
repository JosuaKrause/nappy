//! A park's playground and what stands in the park, on parks laid on ground drawn here. No map is needed.

use super::*;
use base::{TileGrid, tuning};
use rows::park_seat;

const FIRST: Cell = Cell::new(40, 60);
/// The sizes of a park in tiles and how many blocks' worth of ground each has.
const SIZES: [(Cell, f64); 5] = [
    (Cell::new(10, 10), 1.0),
    (Cell::new(10, 12), 1.0),
    (Cell::new(27, 10), 2.25),
    (Cell::new(10, 26), 2.2),
    (Cell::new(27, 26), 5.85),
];
const NUMBERS: i64 = 16;
const MANY: i64 = 200;
const MIDDLES: [&str; 4] = ["fountain", "statue", "round_bed", ""];

fn layout(size: Cell, number: i64) -> ParkLayout {
    ParkLayout::new(
        &TileGrid::even(),
        CellRect::at(FIRST, size),
        number,
        &[],
        PathStyle::Swinging,
        CellRect::default(),
        MIDDLES[number as usize % MIDDLES.len()],
    )
}

fn furnished(size: Cell, number: i64) -> ParkFurniture {
    let lots = SIZES
        .iter()
        .find(|(of, _)| *of == size)
        .expect("a size of the table")
        .1;
    let layout = layout(size, number);
    ParkFurniture::new(&layout, number, lots, layout.laid_out())
}

/// Every park of `SIZES`, each with its number.
fn parks() -> impl Iterator<Item = (Cell, f64, Vec<(ParkLayout, ParkFurniture)>)> {
    SIZES.into_iter().map(|(size, lots)| {
        let found = (0..NUMBERS)
            .map(|number| (layout(size, number), furnished(size, number)))
            .collect();
        (size, lots, found)
    })
}

fn face(way: &str) -> Vec2 {
    face_of(Some(way))
}

fn is_tree(thing: &ParkStanding) -> bool {
    park_things::TREES.contains(&thing.thing())
}

fn is_bench(thing: &ParkStanding) -> bool {
    thing.thing() == BENCH
}

fn are_one(can: &ParkStanding, bench: &ParkStanding) -> bool {
    can.thing() == ParkFurniture::BIN
        && is_bench(bench)
        && bench.walked_round().encloses(can.foot())
}

fn but_the_trees(park: &ParkFurniture) -> Vec<&ParkStanding> {
    park.solids()
        .iter()
        .filter(|thing| !is_tree(thing))
        .collect()
}

fn of(park: &ParkFurniture, thing: &str) -> Vec<ParkStanding> {
    park.others()
        .into_iter()
        .filter(|one| one.thing() == thing)
        .collect()
}

#[test]
fn the_benches_stand_by_a_path_and_face_it() {
    for (size, lots, parks) in parks() {
        let mut ways = Vec::new();
        for (layout, park) in &parks {
            let benches = park.benches();
            assert!(
                (3..=12).contains(&benches.len()) && (lots <= 4.0 || benches.len() >= 6),
                "{size:?} has {} benches",
                benches.len()
            );
            let by_the_playground: Vec<Vec2> = layout
                .bench_spots()
                .iter()
                .filter(|spot| spot.looks_at_the_playground())
                .map(BenchSpot::at)
                .collect();
            let mut there = 0;
            for bench in benches {
                let way = bench.way().expect("a bench faces a way");
                if !ways.contains(&way.to_string()) {
                    ways.push(way.to_string());
                }
                there += usize::from(by_the_playground.contains(&bench.at()));
                let foot = bench.foot();
                let out = if layout.middle().is_empty() {
                    10.0
                } else {
                    ParkLayout::HER_WAY
                };
                let before = Rect::at(foot.position + face(way) * out, foot.size);
                assert!(
                    layout.is_clear(foot) && !layout.is_clear(before),
                    "a bench stands before a path at {:?}",
                    bench.at()
                );
                assert!(!park.is_on_the_open_lawn(foot));
            }
            let owed = if layout.playground().size == Cell::new(8, 6) {
                2
            } else {
                by_the_playground.len().min(1)
            };
            assert!(there >= owed, "{size:?} has {there} at the playground");
        }
        assert_eq!(
            ways.len(),
            park_seat::FACES.len(),
            "and they face every way"
        );
    }
}

#[test]
fn she_has_her_way_past_everything_solid() {
    for (size, _, parks) in parks() {
        let mut kinds: Vec<String> = Vec::new();
        for (layout, park) in &parks {
            let solids = park.solids();
            for (at, thing) in solids.iter().enumerate() {
                if !kinds.iter().any(|kind| kind == thing.thing()) {
                    kinds.push(thing.thing().to_string());
                }
                let foot = thing.foot();
                let round_it = foot.grow(ParkLayout::HER_WAY);
                let others = solids
                    .iter()
                    .enumerate()
                    .filter(|(number, other)| {
                        *number != at
                            && other.foot().intersects(round_it)
                            && !are_one(thing, other)
                            && !are_one(other, thing)
                    })
                    .count();
                // Past the park's edge the ground goes on, and trees stand near it.
                let inside = if is_tree(thing) { foot } else { round_it };
                assert!(
                    layout.lawn().encloses(inside) && others == 0,
                    "{size:?}: {} at {:?}",
                    thing.thing(),
                    thing.at()
                );
                if thing.at() == layout.paths().meets() || park.pieces().contains(thing) {
                    continue;
                }
                assert!(
                    layout.is_clear(foot) && !park.is_on_the_open_lawn(foot),
                    "{size:?}: {} on a path or the lawn",
                    thing.thing()
                );
            }
        }
        // Which trees a handful of parks have is chance; that there are trunks among what was asked is not.
        for kind in [
            "bench",
            "fountain",
            "statue",
            "round_bed",
            ParkFurniture::BIN,
        ] {
            assert!(
                kinds.iter().any(|of| of == kind),
                "of every kind: {kinds:?}"
            );
        }
        assert!(
            park_things::TREES
                .iter()
                .any(|tree| kinds.iter().any(|of| of == tree))
        );
    }
}

#[test]
fn benches_stand_round_the_middle() {
    for (size, lots, parks) in parks() {
        let mut straight = 0;
        for (layout, park) in &parks {
            if layout.middle().is_empty() {
                continue;
            }
            let meets = layout.paths().meets();
            let middle = of(park, layout.middle())
                .into_iter()
                .filter(|one| one.at() == meets)
                .count();
            assert_eq!(middle, 1, "its {} where its paths meet", layout.middle());
            let mut round_it = 0;
            for bench in park.benches() {
                let off = meets - bench.foot().center();
                let face = face(bench.way().expect("a way"));
                let aside = (off - face * off.dot(face)).length();
                if off.dot(face) > 0.0 && off.length() < 140.0 {
                    round_it += 1;
                    straight += i32::from(aside < 24.0);
                }
            }
            assert!(round_it > 0, "{size:?} has a bench that faces the middle");
        }
        // A park of one block leaves a side out, where no path is in the way of a bench.
        assert!(
            straight > 0 || lots > 1.0,
            "some have it straight before them"
        );
    }
}

#[test]
fn every_second_bench_has_a_trash_can_at_its_end() {
    for (size, _, parks) in parks() {
        let mut cans = 0;
        for (_, park) in &parks {
            let here = of(park, ParkFurniture::BIN);
            cans += here.len();
            assert!(here.len() <= park.benches().len() / 2);
            for can in &here {
                let at_it: Vec<&ParkStanding> = park
                    .benches()
                    .iter()
                    .filter(|bench| are_one(can, bench))
                    .collect();
                // The bench is walked round with its can, as it stands among the benches.
                let solid = park
                    .solids()
                    .iter()
                    .filter(|bench| are_one(can, bench))
                    .count();
                assert_eq!((at_it.len(), solid), (1, 1), "{size:?}: a can at one bench");
                let bench = at_it[0];
                let off = can.foot().center() - bench.foot().center();
                assert!(
                    off.dot(face(bench.way().expect("a way"))).abs() <= 1.0
                        && !can.foot().intersects(bench.foot()),
                    "{size:?}: a can at its bench's end"
                );
            }
        }
        assert!(cans > parks.len() / 2, "and there are some: {cans}");
    }
}

#[test]
fn beds_and_lamps_stand_beside_the_paths() {
    for (size, _, parks) in parks() {
        let mut beds = 0;
        let mut lamps = 0;
        for (layout, park) in &parks {
            for bed in of(park, "long_bed")
                .into_iter()
                .chain(of(park, "round_bed"))
            {
                if bed.at() == layout.paths().meets() {
                    continue;
                }
                beds += 1;
                assert!(
                    layout.is_clear(bed.foot().grow(6.0))
                        && !layout.is_clear(bed.foot().grow(11.0)),
                    "{size:?}: a bed at {:?}",
                    bed.at()
                );
            }
            let here = of(park, "park_lamp");
            lamps += here.len();
            for lamp in &here {
                assert!(
                    layout.is_clear(lamp.foot())
                        && !layout.is_clear(lamp.foot().grow(11.0))
                        && !park.is_on_the_open_lawn(lamp.foot()),
                    "{size:?}: a lamp at {:?}",
                    lamp.at()
                );
                let lantern = Rect::at(
                    lamp.drawn().position,
                    Vec2::new(lamp.drawn().size.x(), 24.0),
                );
                assert!(
                    !lantern.intersects(layout.play_ground())
                        && !but_the_trees(park)
                            .iter()
                            .any(|thing| thing.drawn().intersects(lantern)),
                    "{size:?}: the lantern at {:?} lies over something",
                    lamp.at()
                );
                assert!(
                    !here
                        .iter()
                        .any(|other| other != lamp && other.at().distance_to(lamp.at()) < 190.0),
                    "{size:?}: two lamps close together"
                );
            }
        }
        assert!(
            beds > 0 && lamps >= parks.len() / 2,
            "some: {beds}, {lamps}"
        );
    }
}

#[test]
fn a_monument_hides_who_stands_behind_it_and_a_chaser_goes_round_it() {
    let size = Cell::new(27, 26);
    let small = Vec2::new(4.0, 4.0);
    for number in 0..MIDDLES.len() as i64 {
        let layout = layout(size, number);
        let park = furnished(size, number);
        let high: Vec<&ParkStanding> = park
            .solids()
            .iter()
            .filter(|thing| thing.stops_a_chaser())
            .collect();
        let expected = if ["fountain", "statue"].contains(&layout.middle()) {
            2
        } else {
            1
        };
        assert_eq!(high.len(), expected, "{}", layout.middle());
        if expected == 1 {
            continue;
        }
        let monument = high[1];
        assert!(
            monument
                .tiles_under(&TileGrid::even())
                .contains(&TileGrid::even().tile_at(layout.paths().meets())),
            "the tile it stands on is one of those he keeps off"
        );
        let behind = Vec2::new(monument.at().x(), monument.drawn().position.y() + 12.0);
        assert!((park.share_hidden(behind, small) - 1.0).abs() < 1e-12);
        assert!(
            park.share_hidden(monument.at() + Vec2::new(0.0, 24.0), small)
                .abs()
                < 1e-12
        );
    }
}

#[test]
fn the_trees_hide_nothing_and_are_no_more_than_before() {
    for (size, lots, parks) in parks() {
        for (layout, park) in &parks {
            let trees = park.trees();
            let solids = but_the_trees(park);
            assert!(
                !trees.is_empty() && trees.len() as i64 <= roundi(10.0 * lots),
                "{size:?} has {}",
                trees.len()
            );
            for tree in trees {
                let crown = tree.drawn();
                assert!(
                    layout.is_clear(crown)
                        && !park.is_on_the_open_lawn(crown)
                        && !solids.iter().any(|thing| thing.drawn().intersects(crown)),
                    "{size:?} hides something at {:?}",
                    tree.at()
                );
                assert!(layout.lawn().has_point(tree.at()), "off the lawn");
            }
        }
    }
}

fn crosses(from: Vec2, to: Vec2, ground: Rect) -> bool {
    let steps = base::floats::ceili(from.distance_to(to));
    (0..=steps).any(|step| {
        ground.has_point(from.lerp(to, step as f64 / base::floats::maxf(1.0, steps as f64)))
    })
}

#[test]
fn a_walk_goes_round_what_stands() {
    for (size, _, parks) in parks() {
        let (mut walks, mut led) = (0, 0);
        for (layout, park) in &parks {
            let lawn = layout.lawn();
            let benches = park.benches();
            let end = lawn.end();
            let mut starts = vec![
                lawn.position,
                end,
                Vec2::new(end.x(), lawn.position.y()),
                Vec2::new(lawn.position.x(), end.y()),
            ];
            starts.extend(benches.iter().map(ParkStanding::at));
            let first = &benches[0];
            let behind = first.foot().center()
                - face(first.way().expect("a way")) * (first.foot().size * 0.5 + Vec2::ONE * 5.0);
            let middle = lawn.center();
            for start in starts {
                for to in [
                    behind,
                    Vec2::new(middle.x(), lawn.position.y()),
                    Vec2::new(middle.x(), end.y()),
                    Vec2::new(lawn.position.x(), middle.y()),
                    Vec2::new(end.x(), middle.y()),
                ] {
                    let way = park.way_round_what_stands(start, to);
                    walks += 1;
                    led += i32::from(way.len() > 1);
                    let mut at = start;
                    for &point in &way {
                        for thing in park.solids() {
                            if at == start && thing.at() == start {
                                let ahead = face(thing.way().expect("a bench"));
                                assert!(
                                    (point - at).dot(ahead) > 0.0,
                                    "{size:?}: nobody gets up through their back rest"
                                );
                            } else {
                                assert!(
                                    !crosses(at, point, thing.foot()),
                                    "{size:?}: no walk goes through anything solid"
                                );
                            }
                        }
                        at = point;
                    }
                    assert_eq!(at, to, "the walk ends where it was to go");
                }
            }
        }
        assert!(
            led > 0 && led < walks,
            "{size:?}: some are led round, {led} of {walks}"
        );
    }
}

#[test]
fn a_crown_hides_who_stands_behind_it() {
    let small = Vec2::new(4.0, 4.0);
    for (size, _, parks) in parks() {
        for (layout, park) in &parks {
            let lawn = layout.lawn();
            let mut nearest = f64::NEG_INFINITY;
            for tree in park.trees() {
                nearest = base::floats::maxf(nearest, tree.at().y());
                let up = if tree.thing() == BUSH {
                    -6.0
                } else {
                    tree.drawn().size.y() * -0.6
                };
                let behind = tree.at() + Vec2::new(0.0, up);
                assert!(
                    park.share_hidden(behind, small) >= 1.0,
                    "{size:?} shows who is behind the {}",
                    tree.thing()
                );
            }
            for tree in park.trees() {
                let before = Vec2::new(tree.at().x(), nearest);
                assert!(
                    park.share_hidden(before, small) <= 0.0,
                    "{size:?} hides who stands before every tree"
                );
            }
            let wide = park.share_hidden(
                Vec2::new(lawn.center().x(), lawn.position.y()),
                Vec2::new(lawn.size.x(), 90.0),
            );
            assert!(wide < 1.0, "{size:?} hides the whole width of the park");
        }
    }
}

fn places(park: &ParkFurniture) -> Vec<Vec2> {
    park.benches()
        .iter()
        .chain(&park.others())
        .chain(park.trees())
        .map(ParkStanding::at)
        .collect()
}

#[test]
fn the_same_number_furnishes_the_same_park() {
    let size = Cell::new(10, 12);
    assert_eq!(places(&furnished(size, 3)), places(&furnished(size, 3)));
    let layout = layout(size, 3);
    let other = |number| ParkFurniture::new(&layout, number, 1.0, layout.laid_out());
    assert_ne!(
        places(&other(4)),
        places(&other(5)),
        "another number another"
    );
}

#[test]
fn every_park_has_a_lamp_and_only_the_last_resort_is_by_the_edge() {
    let mut by_the_edge = 0;
    for size in [Cell::new(10, 10), Cell::new(10, 12)] {
        for number in 0..MANY {
            let park = furnished(size, number);
            let farther_in = layout(size, number).lawn().grow(-ParkLayout::HER_WAY);
            let lamps = of(&park, "park_lamp");
            assert!(!lamps.is_empty(), "every small park has a lamp");
            for lamp in &lamps {
                if !farther_in.encloses(lamp.foot()) {
                    by_the_edge += 1;
                    assert_eq!(lamps.len(), 1, "one by the edge is the only one there");
                }
            }
        }
    }
    assert!(by_the_edge > 0);
}

#[test]
fn only_trees_clear_of_a_fence_stand_behind_it() {
    let fence = tuning::CLOSURE_BARRIER_DEPTH;
    let size = Cell::new(10, 12);
    let mut left_out = 0;
    for number in 0..NUMBERS {
        let park = furnished(size, number);
        let behind_it = layout(size, number).lawn().grow(-fence);
        let trees = park.trees_within_a_fence(fence);
        left_out += park.trees().len() - trees.len();
        for tree in &trees {
            assert!(behind_it.has_point(tree.at()) && park.trees().contains(tree));
        }
        for bench in park.benches() {
            assert!(
                behind_it.encloses(bench.foot()),
                "nothing on the line of a fence"
            );
        }
    }
    assert!(left_out > 0, "some trees are left out");
}

#[test]
fn something_solid_leaves_her_way_past_a_bench() {
    let park = furnished(Cell::new(10, 12), 3);
    let reach = 9.0;
    let mut asked = 0;
    for bench in park.benches() {
        let before = face(bench.way().expect("a way"));
        let front = bench.foot().center() + before * bench.foot().size * 0.5;
        let past = front + before * (reach + ParkLayout::HER_WAY + 0.1);
        assert!(
            !park.leaves_her_way(front + before * (reach + ParkLayout::HER_WAY - 0.1), reach),
            "a body nearer a bench than her way is refused"
        );
        let mut things = park.solids().to_vec();
        things.extend(park.others());
        if things.iter().all(|other| {
            other == bench
                || !other
                    .foot()
                    .grow(reach + ParkLayout::HER_WAY)
                    .has_point(past)
        }) {
            asked += 1;
            assert!(
                park.leaves_her_way(past, reach),
                "and one she passes is not"
            );
        }
    }
    assert!(asked > 0, "of the benches with nothing else before them");
}

// --------------------------------------------------------------------------------------- the playground ---

fn playground(size: Vec2) -> Playground {
    Playground::new(Rect::at(Vec2::new(1000.0, 2000.0), size))
}

#[test]
fn a_ground_has_the_largest_set_it_has_room_for() {
    for size in [Vec2::new(256.0, 192.0), Vec2::new(272.0, 204.0)] {
        assert_eq!(playground(size).pieces().len(), 4, "{size:?}");
    }
    for size in [
        Vec2::new(96.0, 96.0),
        Vec2::new(96.0, 320.0),
        Vec2::new(256.0, 160.0),
    ] {
        let there = playground(size);
        assert_eq!(there.pieces().len(), 1, "{size:?}");
        assert_eq!(there.pieces()[0].thing(), "swing");
    }
}

#[test]
fn every_piece_stands_on_the_ground() {
    for size in [Vec2::new(256.0, 192.0), Vec2::new(96.0, 96.0)] {
        let ground = Rect::at(Vec2::new(1000.0, 2000.0), size);
        for piece in playground(size).pieces() {
            assert!(
                ground.encloses(piece.foot()),
                "{} on {size:?}",
                piece.thing()
            );
        }
    }
}

#[test]
fn she_gets_between_any_two_pieces() {
    let there = playground(Vec2::new(256.0, 192.0));
    for (number, one) in there.pieces().iter().enumerate() {
        for (other_number, other) in there.pieces().iter().enumerate() {
            if number != other_number {
                assert!(
                    !one.foot()
                        .grow(ParkLayout::HER_WAY)
                        .intersects(other.foot())
                );
            }
        }
    }
}

#[test]
fn a_mat_lies_at_the_slides_end_alone() {
    let large = playground(Vec2::new(256.0, 192.0));
    let mat = large.mat();
    assert!(mat.x < large.place_of("slide").x && mat.x > large.place_of("swing").x);
    for piece in large.pieces() {
        assert!(
            !piece.foot().has_point(mat),
            "not under the {}",
            piece.thing()
        );
    }
    assert!(!playground(Vec2::new(96.0, 96.0)).mat().is_finite());
}

#[test]
fn the_floor_is_open_where_a_way_in_leads() {
    for size in [
        Vec2::new(256.0, 192.0),
        Vec2::new(272.0, 204.0),
        Vec2::new(96.0, 96.0),
    ] {
        let ground = Rect::at(Vec2::new(1000.0, 2000.0), size);
        let there = playground(size);
        for side in [Cell::UP, Cell::DOWN, Cell::LEFT, Cell::RIGHT] {
            let at = there.open_at(side);
            let up = side.x == 0;
            let start = if up {
                Vec2::new(at, ground.position.y())
            } else {
                Vec2::new(ground.position.x(), at)
            };
            let mut walked = Rect::at(start, Vec2::ZERO).grow(ParkLayout::HER_WAY * 0.5);
            let across = there.pieces().len() > 1 && !up;
            let by = if across {
                Vec2::new(ground.size.x(), 0.0)
            } else {
                Vec2::ZERO
            };
            walked = walked.merge(Rect::at(walked.position + by, walked.size));
            if up && side == Cell::DOWN {
                walked.position = Vec2::new(
                    walked.position.x(),
                    ground.end().y() - ParkLayout::HER_WAY * 0.5,
                );
            }
            for piece in there.pieces() {
                assert!(
                    !piece.foot().intersects(walked),
                    "a way in from {side:?} on {size:?} leads past the {}",
                    piece.thing()
                );
            }
        }
    }
}

/// What a kneeling child digs lying on the sand is read from the child's picture, which a suite of the pictures holds.
#[test]
fn the_children_kneel_in_the_sand_and_nowhere_else() {
    let small = playground(Vec2::new(96.0, 96.0));
    assert!(small.children().is_empty(), "it has no sandbox");
    let large = playground(Vec2::new(256.0, 192.0));
    let sandbox = &large.pieces()[large.pieces().len() - 1];
    assert!(large.children().len() >= 2);
    for spot in large.children() {
        assert_eq!(spot.play(), Play::InTheSand);
        assert!(sandbox.foot().has_point(spot.at()));
    }
}

/// Who swings is on the ground the swings cover, and who pushes on the floor right behind the same seat, off it.
#[test]
fn at_every_playgrounds_swings_one_swings_and_one_pushes() {
    for size in [Vec2::new(256.0, 192.0), Vec2::new(96.0, 96.0)] {
        let there = playground(size);
        let foot = there.pieces()[0].foot();
        let [swings, pushes] = there.at_the_swings();
        assert_eq!([swings.play(), pushes.play()], [Play::Swings, Play::Pushes]);
        assert_eq!(swings.at(), Playground::seat_at(there.place_of("swing")));
        assert!(foot.has_point(swings.at()));
        assert!(Rect::at(Vec2::new(1000.0, 2000.0), size).has_point(pushes.at()));
        assert!(!foot.has_point(pushes.at()) && pushes.at().y() < foot.position.y());
        assert_eq!(pushes.at().x(), swings.at().x());
        assert_eq!([swings.way(), pushes.way()], ["south", "south"]);
    }
}

// ------------------------------------------------------------------------------- one rule at a time, by hand ---

fn v(x: f64, y: f64) -> Vec2 {
    Vec2::new(x, y)
}

/// A strip of lawn from the grid's corner, `across` tiles long and 96 px deep, which has no room for a path or a
/// playground, with nothing standing on it.
fn strip(across: i32) -> ParkFurniture {
    let layout = ParkLayout::new(
        &TileGrid::even(),
        CellRect::new(0, 0, across, 3),
        0,
        &[],
        PathStyle::Swinging,
        CellRect::default(),
        "",
    );
    let mut park = ParkFurniture::new(&layout, 0, 1.0, None);
    park.benches.clear();
    park.trees.clear();
    park.bins.clear();
    park.beds.clear();
    park.lamps.clear();
    park.solids.clear();
    park.drawn.clear();
    park.open_lawn_reach = 0.0;
    park
}

/// A strip as `strip()` is, of 64 px tiles: 192 px deep, for what is higher than 96 px has room for.
fn deep_strip() -> ParkFurniture {
    let tiles = base::TileAxis::new(&[64]);
    let mut park = strip(30);
    park.layout = ParkLayout::new(
        &TileGrid::new(&tiles, &tiles),
        CellRect::new(0, 0, 30, 3),
        0,
        &[],
        PathStyle::Swinging,
        CellRect::default(),
        "",
    );
    park
}

fn standing(thing: &str, x: f64, y: f64) -> ParkStanding {
    ParkStanding::new(v(x, y), thing, None)
}

fn bench(way: &str, x: f64, y: f64) -> ParkStanding {
    ParkStanding::new(v(x, y), BENCH, Some(way))
}

#[test]
fn the_large_playgrounds_pieces_floor_and_children_are_where_the_table_says() {
    // A px over the set's ground each way: its corner is cut to the whole px.
    let there = playground(v(257.0, 193.0));
    let at: Vec<(&str, Vec2)> = there
        .pieces()
        .iter()
        .map(|piece| (piece.thing(), piece.at() - v(1000.0, 2000.0)))
        .collect();
    assert_eq!(
        at,
        [
            ("swing", v(62.0, 52.0)),
            ("slide", v(196.0, 52.0)),
            ("seesaw", v(74.0, 150.0)),
            ("sandbox", v(204.0, 150.0)),
        ]
    );
    for (side, open) in [
        (Cell::LEFT, 2090.0),
        (Cell::RIGHT, 2090.0),
        (Cell::UP, 1118.0),
        (Cell::DOWN, 1137.0),
    ] {
        assert_eq!(there.open_at(side), open, "{side:?}");
    }
    assert_eq!(there.mat(), v(1148.0, 2053.0));
    assert_eq!(Playground::swing_reach(), v(60.0, 30.0));
    let children: Vec<(Vec2, String)> = there
        .children()
        .iter()
        .map(|spot| (spot.at() - v(1000.0, 2000.0), spot.way().to_string()))
        .collect();
    let expected = [
        (v(183.0, 158.0), "east"),
        (v(227.0, 160.0), "west"),
        (v(205.0, 135.0), "south"),
    ];
    assert_eq!(children, expected.map(|(at, way)| (at, way.to_string())));
    let spot = &there.children()[0];
    assert_eq!(
        spot.room(),
        Rect::new(spot.at().x() - 7.0, spot.at().y() - 26.0, 14.0, 26.0)
    );
}

#[test]
fn the_small_playgrounds_swing_floor_and_children_are_where_the_table_says() {
    let there = playground(v(96.0, 96.0));
    assert_eq!(there.place_of("swing"), v(1048.0, 2046.0));
    for (side, open) in [
        (Cell::LEFT, 2075.0),
        (Cell::RIGHT, 2075.0),
        (Cell::UP, 1048.0),
        (Cell::DOWN, 1048.0),
    ] {
        assert_eq!(there.open_at(side), open, "{side:?}");
    }
    let children = there.at_the_swings().map(|spot| spot.at());
    assert_eq!(children, [v(1033.0, 2047.0), v(1033.0, 2028.0)]);
}

#[test]
fn a_park_keeps_the_childrens_room_and_counts_no_less_than_one_block() {
    let layout = layout(Cell::new(10, 10), 3);
    let there = layout.laid_out().expect("a playground");
    let park = ParkFurniture::new(&layout, 3, 0.25, Some(there));
    assert_eq!(park.lots, 1.0);
    for child in there.children().iter().chain(&there.at_the_swings()) {
        assert!(park.pictures().contains(&child.room()));
    }
}

/// A saved run lays the same park again: benches, lamps, trash cans, beds and trees in this order, each kind from
/// its own generator, made of the hash of `park_furniture:`, the kind and the park's number.
#[test]
fn each_kind_of_thing_is_placed_in_turn_from_its_own_draws() {
    let size = Cell::new(27, 26);
    for number in 0..3 {
        let layout = layout(size, number);
        let whole = ParkFurniture::new(&layout, number, 5.85, layout.laid_out());
        let mut park = whole.clone();
        park.benches.clear();
        park.trees.clear();
        park.bins.clear();
        park.beds.clear();
        park.lamps.clear();
        park.solids = park.pieces.clone();
        park.solids.extend(park.middle.iter().cloned());
        park.drawn = park.pieces.iter().map(ParkStanding::drawn).collect();
        let there = layout.laid_out().expect("a playground");
        park.drawn
            .extend(there.children().iter().map(ChildSpot::room));
        let draws = |kind: &str| {
            let text = format!("park_furniture:{kind}:{number}");
            base::Random::new(base::hash::hash_text(&text))
        };
        park.stand_the_benches(&mut draws("benches"));
        park.stand_the_lamps(&mut draws("lamps"));
        park.stand_the_bins();
        park.lay_the_beds(&mut draws("beds"));
        park.plant_the_trees(&mut draws("trees"));
        assert_eq!(park.benches, whole.benches, "{number}");
        assert_eq!(park.lamps, whole.lamps, "{number}");
        assert_eq!(park.bins, whole.bins, "{number}");
        assert_eq!(park.beds, whole.beds, "{number}");
        assert_eq!(park.trees, whole.trees, "{number}");
    }
}

#[test]
fn a_fence_keeps_the_trunks_16_px_behind_it() {
    let mut park = strip(30);
    park.trees = vec![
        standing("park_oak", 24.5, 40.0),
        standing("park_oak", 23.0, 40.0),
    ];
    assert_eq!(park.trees_within_a_fence(8.0), park.trees[..1]);
}

#[test]
fn what_is_drawn_of_a_lamp_hides_nobody_but_its_foot_is_kept() {
    let mut park = strip(30);
    park.lamps = vec![standing(LAMP, 200.0, 60.0)];
    let foot = park.lamps[0].foot();
    assert_eq!(park.pictures(), [foot.grow(4.0)]);
}

#[test]
fn her_way_is_left_past_the_foot_of_everything_solid_and_of_a_lamp() {
    let mut park = strip(30);
    park.solids = vec![standing("fountain", 200.0, 50.0)];
    park.lamps = vec![standing(LAMP, 600.0, 50.0)];
    let right = |thing: &ParkStanding, off: f64| v(thing.foot().end().x() + off, 50.0);
    let solid = park.solids[0].clone();
    let lamp = park.lamps[0].clone();
    for (thing, reach, room) in [
        (&solid, 0.0, 10.0),
        (&solid, 9.0, 9.0 + ParkLayout::HER_WAY),
        (&lamp, 0.0, 10.0),
        (&lamp, 9.0, 19.0),
    ] {
        assert!(
            !park.leaves_her_way(right(thing, room - 0.5), reach),
            "{reach}"
        );
        assert!(
            park.leaves_her_way(right(thing, room + 0.5), reach),
            "{reach}"
        );
    }
}

#[test]
fn the_share_hidden_is_read_at_a_point_every_4_px() {
    let mut park = strip(30);
    let statue = standing("statue", 300.0, 90.0);
    let picture = statue.drawn();
    park.middle = Some(statue);
    let figure = v(10.0, 10.0);
    // Its right 3 px lie over the picture: one of the three columns of points.
    let at = v(picture.position.x() - 2.0, picture.position.y() + 30.0);
    assert!((park.share_hidden(at, figure) - 1.0 / 3.0).abs() < 1e-6);
    // Feet level with the statue's: not behind it.
    assert_eq!(park.share_hidden(v(300.0, 90.0), figure), 0.0);
}

#[test]
fn the_open_lawn_is_reached_only_within_its_reach() {
    let mut park = strip(30);
    park.open_lawn_at = v(100.0, 50.0);
    park.open_lawn_reach = 20.0;
    assert!(park.is_on_the_open_lawn(Rect::new(119.0, 40.0, 10.0, 20.0)));
    assert!(!park.is_on_the_open_lawn(Rect::new(120.0, 40.0, 10.0, 20.0)));
}

#[test]
fn the_open_lawn_is_the_first_of_the_widest_places_and_six_tenths_of_it() {
    // 960 by 96 px is looked at every 21 px and a half, so that there are about 200 places; 512 by 96 every 16.
    for (across, step) in [(30, (960.0_f64 * 96.0 / 200.0).sqrt()), (16, 16.0)] {
        let mut park = strip(across);
        park.find_the_open_lawn();
        let low = 96.0 - 2.5 * step;
        let widest = if across == 16 { 40.0 } else { low };
        let at = park.open_lawn_at;
        let expected = if across == 16 {
            v(40.0, 40.0)
        } else {
            v(2.5 * step, 2.5 * step)
        };
        assert!((at - expected).length() < 1e-3, "{across}: {at:?}");
        assert!((park.open_lawn_reach - 0.6 * widest).abs() < 1e-3);
    }
    let mut park = furnished(Cell::new(27, 26), 0);
    park.layout = ParkLayout::new(
        &TileGrid::even(),
        CellRect::new(0, 0, 80, 80),
        0,
        &[],
        PathStyle::Swinging,
        CellRect::default(),
        "",
    );
    park.find_the_open_lawn();
    assert_eq!(park.open_lawn_reach, 140.0, "and no more");
}

#[test]
fn a_bed_is_picked_out_of_the_row_and_a_bench_by_swapping_in_the_last() {
    for number in 0..6 {
        let things: Vec<ParkStanding> = (0..4)
            .map(|at| standing("long_bed", 100.0 * at as f64, 40.0))
            .collect();
        let mut left = things.clone();
        let mut twin = base::Random::new(number);
        let picked = pick_one(&mut base::Random::new(number), &mut left);
        let at = twin.randi_range(0, 3) as usize;
        assert_eq!(picked, things[at]);
        let mut rest = things.clone();
        rest.remove(at);
        assert_eq!(left, rest, "the others keep their order");

        let benches: Vec<ParkStanding> = (0..4)
            .map(|at| bench("south", 200.0 * at as f64 + 50.0, 40.0))
            .collect();
        let mut park = strip(30);
        park.take(&mut base::Random::new(number), &benches, 4, 1.0);
        let mut twin = base::Random::new(number);
        let mut offered = benches.clone();
        let mut expected = Vec::new();
        for last in (0..4).rev() {
            let at = twin.randi_range(0, last) as usize;
            expected.push(offered.swap_remove(at));
        }
        assert_eq!(park.benches, expected);
    }
}

#[test]
fn a_thing_stands_4_px_of_grass_off_every_picture_but_its_benchs() {
    let mut park = strip(30);
    let can = standing(ParkFurniture::BIN, 300.0, 50.0);
    let right_of = |off: f64| {
        let drawn = can.drawn();
        Rect::new(drawn.end().x() + off, drawn.position.y(), 10.0, 10.0)
    };
    park.drawn = vec![right_of(4.5)];
    assert!(park.may_stand(&can, None));
    park.drawn = vec![right_of(3.5)];
    assert!(!park.may_stand(&can, None));
    park.solids = vec![standing("statue", 900.0, 50.0)];
    park.drawn = vec![park.solids[0].drawn(), can.drawn()];
    assert!(!park.may_stand(&can, Some(0)));
    park.solids = vec![standing("statue", 370.0, 50.0)];
    park.drawn = vec![park.solids[0].drawn()];
    assert!(park.may_stand(&can, Some(0)), "drawn over its own bench");
}

#[test]
fn a_bench_keeps_off_the_picture_of_the_middle() {
    let mut park = strip(30);
    let statue = standing("statue", 300.0, 40.0);
    let seat = bench("south", 300.0, 40.0 + 45.0);
    park.solids = Vec::new();
    park.middle = Some(statue.clone());
    assert!(statue.drawn().intersects(seat.drawn()));
    assert!(!park.clears_the_rest(&seat));
    assert!(park.clears_the_rest(&bench("south", 500.0, 85.0)));
}

#[test]
fn a_trash_can_stands_4_px_off_the_end_of_every_second_bench_that_is_nearer_the_viewer() {
    for (way, along) in [("east", Vec2::DOWN), ("south", Vec2::RIGHT)] {
        let mut park = deep_strip();
        park.benches = vec![bench(way, 60.0, 96.0), bench(way, 300.0, 96.0)];
        park.solids = park.benches.clone();
        park.drawn = park.benches.iter().map(ParkStanding::drawn).collect();
        park.stand_the_bins();
        assert_eq!(park.bins.len(), 1);
        let seat = park.benches[1].foot();
        let can = park.bins[0].foot();
        let off = (can.center() - seat.center()).dot(along);
        let gap = off - (seat.size + can.size).dot(along) * 0.5;
        assert!((gap - 4.0).abs() <= 0.5, "{way}: {gap}");
        assert_eq!(park.benches[1].walked_round(), seat.merge(can));
    }
}

#[test]
fn a_lamp_is_lit_only_where_its_foot_and_lantern_are_free() {
    let mut park = strip(30);
    let lamp = |x: f64, y: f64| standing(LAMP, x, y);
    let here = lamp(300.0, 70.0);
    let drawn = here.drawn();
    let foot = here.foot();
    assert!(park.may_be_lit(&here, 10.0));
    // Its lantern may hang 24 px over the sidewalk and no more.
    let top = drawn.position.y() - 70.0;
    assert!(park.may_be_lit(&lamp(300.0, -23.5 - top), -100.0));
    assert!(!park.may_be_lit(&lamp(300.0, -24.5 - top), -100.0));
    // The lantern is the upper 24 px of its picture; what lies under that the shaft may cross.
    park.drawn = vec![Rect::new(
        drawn.position.x(),
        drawn.position.y() + 28.5,
        10.0,
        2.0,
    )];
    assert!(park.may_be_lit(&here, 10.0), "the shaft");
    park.drawn = vec![Rect::new(
        drawn.position.x(),
        drawn.position.y() + 26.5,
        10.0,
        2.0,
    )];
    assert!(!park.may_be_lit(&here, 10.0), "the lantern");
    park.drawn = vec![Rect::new(
        foot.position.x(),
        foot.end().y() + 3.0,
        10.0,
        2.0,
    )];
    assert!(!park.may_be_lit(&here, 10.0), "the foot");
    park.drawn.clear();
    park.open_lawn_at = foot.center();
    park.open_lawn_reach = 1.0;
    assert!(!park.may_be_lit(&here, 10.0), "the open lawn");
    park.open_lawn_reach = 0.0;
    park.lamps = vec![lamp(490.0, 70.0)];
    assert!(park.may_be_lit(&here, 10.0), "190 px apart");
    park.lamps = vec![lamp(489.0, 70.0)];
    assert!(!park.may_be_lit(&here, 10.0));
}

#[test]
fn of_the_places_for_a_lamp_the_nearest_takes_it() {
    let mut park = strip(30);
    let offered = [
        standing(LAMP, 100.0, 70.0),
        standing(LAMP, 300.0, 70.0),
        standing(LAMP, 500.0, 70.0),
    ];
    park.stand_the_nearest_lamp(&offered, v(290.0, 70.0), 10.0);
    assert_eq!(park.lamps, offered[1..2]);
}

#[test]
fn a_tree_is_planted_clear_of_the_lamps_and_the_lawns_edge() {
    let mut park = strip(30);
    // Its crown 4 px above the lawn.
    let y = -4.0 - standing("park_oak", 0.0, 0.0).drawn().position.y();
    let tree = standing("park_oak", 300.0, y);
    let crown = tree.drawn().merge(tree.foot());
    assert!(park.may_be_planted(&tree, &[], &[]));
    // A lamp farther from the viewer is hidden by the crown; one nearer is not.
    assert!(!park.may_be_planted(&tree, &[], &[standing(LAMP, 300.0, y - 10.0)]));
    let nearer = standing(LAMP, 300.0 + crown.size.x() * 0.5 + 2.0, y + 30.0);
    assert!(nearer.drawn().intersects(crown));
    assert!(park.may_be_planted(&tree, &[], std::slice::from_ref(&nearer)));
    // Level with the trunk is not farther from the viewer.
    let level = standing(LAMP, 300.0 + crown.size.x() * 0.5 + 2.0, y);
    assert!(level.drawn().intersects(crown) && !level.foot().grow(4.0).intersects(tree.foot()));
    assert!(park.may_be_planted(&tree, &[], &[level]));
    let at_its_foot = standing(LAMP, tree.foot().end().x() + 9.0, y + 1.0);
    assert!(at_its_foot.foot().grow(4.0).intersects(tree.foot()));
    assert!(!park.may_be_planted(&tree, &[], &[at_its_foot]));
    let top = crown.position.y() - y;
    assert!(park.may_be_planted(&standing("park_oak", 300.0, -23.5 - top), &[], &[]));
    assert!(!park.may_be_planted(&standing("park_oak", 300.0, -24.5 - top), &[], &[]));
    // A bush's foot reaches past its picture, and keeps its room from what is drawn too.
    let bush = standing(BUSH, 300.0, 60.0);
    assert!(bush.foot().end().y() > bush.drawn().end().y());
    let below = Rect::new(295.0, bush.foot().end().y() + 3.8, 10.0, 5.0);
    assert!(!park.may_be_planted(&bush, &[below], &[]));
    park.open_lawn_at = crown.center();
    park.open_lawn_reach = 1.0;
    assert!(!park.may_be_planted(&tree, &[], &[]));
}

/// The draws of a group of trees: its kind, how many of two to five, whether the last is a bush (four in ten),
/// then an angle and a distance for each try, within 58 px across and 40 deep of its middle.
#[test]
fn a_group_of_trees_is_drawn_round_its_middle() {
    let kinds = ["park_maple", "park_birch"];
    let middle = v(500.0, 130.0);
    let (mut bushes, mut most, mut fewest) = (0, 0, 9);
    for number in 0..60 {
        let mut park = deep_strip();
        let mut taken = Vec::new();
        assert!(park.plant_a_group(
            &mut base::Random::new(number),
            middle,
            &kinds,
            100,
            &mut taken
        ));
        let mut twin = base::Random::new(number);
        let kind = kinds[twin.randi_range(0, 1) as usize];
        let many = twin.randi_range(2, 5) as usize;
        let bush = twin.randf() < 0.4;
        // The first try that keeps its trunk 16 px inside the lawn.
        let inside = park.layout.lawn().grow(-16.0);
        let first = std::iter::repeat_with(|| {
            let way = Vec2::from_angle(twin.randf() * std::f64::consts::TAU);
            let far = twin.randf().sqrt();
            (middle + way * far * v(58.0, 40.0)).round()
        })
        .find(|&at| inside.has_point(at))
        .expect("a try on the lawn");
        assert_eq!(park.trees[0].at(), first, "{number}");
        assert_eq!(park.trees[0].thing(), kind);
        let planted = park.trees.len();
        assert!(planted <= many);
        if planted == many {
            let last = park.trees[planted - 1].thing();
            assert_eq!(last, if bush { BUSH } else { kind });
            assert!(
                park.trees[..planted - 1]
                    .iter()
                    .all(|tree| tree.thing() == kind)
            );
            bushes += usize::from(bush);
            most = most.max(many);
            fewest = fewest.min(many);
        }
        assert_eq!(taken.len(), planted);
    }
    assert!(bushes > 0 && most == 5 && fewest == 2);
}

#[test]
fn a_walk_comes_near_within_8_px_of_a_foot_and_from_inside_it() {
    let statue = standing("statue", 300.0, 50.0);
    let foot = statue.foot();
    let walk = |off: f64| {
        let y = foot.end().y() + off;
        comes_near(&statue, v(100.0, y), v(500.0, y))
    };
    assert!(walk(7.5) && !walk(8.5));
    assert!(comes_near(&statue, v(300.0, 50.0), v(302.0, 50.0)));
}

#[test]
fn who_stands_up_from_anything_but_a_bench_steps_off_to_the_south() {
    let statue = standing("statue", 300.0, 50.0);
    let foot = statue.foot();
    assert_eq!(
        in_front_of(&statue),
        v(300.0, foot.center().y() + foot.size.y() * 0.5 + 10.0)
    );
}

#[test]
fn a_walk_goes_round_by_the_shortest_two_corners_the_first_of_equals() {
    let statue = standing("statue", 300.0, 50.0);
    let round = statue.foot().grow(10.0);
    let [top_left, top_right, _, _] = corners_of(round);
    assert_eq!(top_right, v(round.end().x(), round.position.y()));
    let (left, right) = (v(100.0, round.center().y()), v(500.0, round.center().y()));
    assert_eq!(
        round_the_corners(&statue, left, right),
        [top_left, top_right]
    );
    assert_eq!(
        round_the_corners(&statue, right, left),
        [top_right, top_left]
    );
}

#[test]
fn a_walk_that_ends_in_something_is_not_led_round_it() {
    let mut park = strip(30);
    park.solids = vec![standing("statue", 300.0, 50.0)];
    assert!(park.first_between(v(100.0, 50.0), v(500.0, 50.0)).is_some());
    assert!(park.first_between(v(100.0, 50.0), v(300.0, 50.0)).is_none());
}

/// How far the nearest straight length of a path is from `foot`, looked for a tenth of a px at a time.
fn off_the_path(layout: &ParkLayout, foot: Rect) -> f64 {
    let straights: Vec<Rect> = layout
        .paths()
        .runs()
        .iter()
        .flat_map(ParkWay::straights)
        .collect();
    (0..200)
        .map(|tenths| tenths as f64 * 0.1)
        .find(|&off| straights.iter().any(|run| run.intersects(foot.grow(off))))
        .unwrap_or(20.0)
}

#[test]
fn a_lamp_stands_6_px_off_its_path_and_a_bed_8() {
    let (mut lamps, mut beds) = (0, 0);
    for (size, _, parks) in parks() {
        for (layout, park) in &parks {
            if park.lamps.len() > 1 {
                for lamp in &park.lamps {
                    let off = off_the_path(layout, lamp.foot());
                    assert!(!(6.7..7.7).contains(&off), "{size:?}: a lamp {off} off");
                    lamps += usize::from((5.4..6.7).contains(&off));
                }
            }
            for bed in &park.beds {
                let off = off_the_path(layout, bed.foot());
                assert!(!(8.7..9.7).contains(&off), "{size:?}: a bed {off} off");
                beds += usize::from((7.4..8.7).contains(&off));
                let grown = if bed.thing() == "long_bed" {
                    bed.foot().grow_individual(0.0, 10.0, 0.0, 10.0)
                } else {
                    bed.foot().grow_individual(10.0, 0.0, 10.0, 0.0)
                };
                assert!(!layout.is_clear(grown), "{size:?}: along its path");
            }
        }
    }
    assert!(lamps > 0 && beds > 0, "{lamps} {beds}");
}

#[test]
fn a_park_has_a_bench_and_a_half_a_block_up_to_twelve_and_four_beds_at_most() {
    let size = Cell::new(27, 26);
    let mut most_beds = 0;
    for (lots, benches) in [(5.6, 8), (12.0, 12)] {
        let mut most = 0;
        for number in 0..NUMBERS {
            let layout = layout(size, number);
            let park = ParkFurniture::new(&layout, number, lots, layout.laid_out());
            most = most.max(park.benches.len());
            most_beds = most_beds.max(park.beds.len());
        }
        assert_eq!(most, benches, "{lots} blocks");
    }
    assert_eq!(most_beds, 4);
}

#[test]
fn a_thing_stands_on_the_tiles_its_foot_reaches() {
    // A fountain's foot, 64 by 41 px, round the corner of four tiles of 32 px.
    let mut tiles = standing("fountain", 192.0, 192.0).tiles_under(&TileGrid::even());
    tiles.sort_unstable();
    let four = [(5, 5), (5, 6), (6, 5), (6, 6)].map(|(x, y)| Cell::new(x, y));
    assert_eq!(tiles, four);
}

#[test]
fn round_a_large_playground_stand_three_benches_on_different_sides() {
    let mut park = strip(60);
    park.pieces = vec![standing("swing", 0.0, 0.0), standing("slide", 0.0, 0.0)];
    let offered: Vec<ParkStanding> = ["south", "east", "west", "north"]
        .into_iter()
        .enumerate()
        .map(|(at, way)| bench(way, 200.0 * at as f64 + 100.0, 50.0))
        .collect();
    park.stand_round_the_playground(&mut base::Random::new(1), &offered);
    assert_eq!(park.benches, offered[..3]);
}

#[test]
fn a_walk_is_led_round_only_as_deep_as_it_is_asked() {
    let mut park = strip(30);
    park.solids = vec![standing("statue", 300.0, 50.0)];
    let (from, to) = (v(100.0, 50.0), v(500.0, 50.0));
    assert_eq!(park.led_round(from, to, 0), [to]);
    assert_eq!(park.led_round(from, to, 1).len(), 3, "by two corners");
}

// ------------------------------------------------------------------- the picking of benches, on a strip ---

/// Benches that face south in a row on a strip, their feet `gaps` px apart one after the next; a foot is 48 wide.
fn row(gaps: &[f64]) -> Vec<ParkStanding> {
    let mut x = 100.0;
    let mut found = vec![bench("south", x, 50.0)];
    for gap in gaps {
        x += 48.0 + gap;
        found.push(bench("south", x, 50.0));
    }
    found
}

/// Which of the offered benches a park of `lots` blocks takes, drawn from `number`: their numbers in the rows, the
/// place's after the path's `100`.
fn picked(lots: f64, number: i64, place: &[ParkStanding], path: &[ParkStanding]) -> Vec<usize> {
    let mut park = strip(120);
    park.lots = lots;
    let offered = Offered {
        by_the_playground: Vec::new(),
        by_the_place: place.to_vec(),
        by_a_path: path.to_vec(),
    };
    park.pick_benches(&mut base::Random::new(number), &offered);
    park.benches
        .iter()
        .map(|taken| {
            let in_the_path = path.iter().position(|bench| bench == taken);
            in_the_path.unwrap_or_else(|| {
                100 + place
                    .iter()
                    .position(|bench| bench == taken)
                    .expect("offered")
            })
        })
        .collect()
}

/// In how many of 40 draws both of the first two benches of a row are taken.
fn both_first(lots: f64, gap: f64, of_the_place: bool) -> usize {
    // The other two stand far off, so that three benches are there to be had without the second.
    let pair = row(&[gap, 400.0, 400.0]);
    let others = row_from(2000.0, 3, 300.0);
    let base = if of_the_place { 100 } else { 0 };
    (0..40)
        .filter(|&number| {
            let taken = if of_the_place {
                picked(lots, number, &pair[..2], &others)
            } else {
                picked(lots, number, &[], &pair)
            };
            taken.contains(&base) && taken.contains(&(base + 1))
        })
        .count()
}

/// `many` benches that face south, `apart` px from one middle to the next, the first at `x`.
fn row_from(x: f64, many: usize, apart: f64) -> Vec<ParkStanding> {
    (0..many)
        .map(|at| bench("south", x + apart * at as f64, 50.0))
        .collect()
}

/// A block and a half is still a small park: 90 px are kept between benches along a path, 150 in a large one.
#[test]
fn along_a_path_benches_stand_90_px_apart_and_150_in_a_large_park() {
    for lots in [1.0, 1.5] {
        assert_eq!(both_first(lots, 89.0, false), 0, "{lots}");
        assert!(both_first(lots, 91.0, false) > 0, "{lots}");
    }
    assert_eq!(both_first(1.6, 149.0, false), 0);
    assert!(both_first(1.6, 151.0, false) > 0);
}

#[test]
fn between_any_two_benches_40_px_stay_free() {
    assert_eq!(both_first(1.6, 39.0, true), 0);
    assert_eq!(both_first(1.6, 41.0, true), 40);
}

#[test]
fn one_bench_stands_round_an_empty_open_place_and_four_round_a_large_parks() {
    let place = row_from(100.0, 6, 220.0);
    let path = row_from(1900.0, 6, 220.0);
    let of_the_place = |lots: f64, number: i64| {
        picked(lots, number, &place, &path)
            .iter()
            .filter(|&&taken| taken >= 100)
            .count()
    };
    for number in 0..6 {
        assert_eq!(of_the_place(1.0, number), 1, "{number}");
        assert_eq!(of_the_place(1.5, number), 1, "not large yet");
        assert_eq!(of_the_place(4.0, number), 4, "{number}");
    }
}

#[test]
fn a_park_has_12_benches_at_most_and_owes_one_for_every_block_begun() {
    let path = row_from(100.0, 16, 220.0);
    assert_eq!(picked(10.0, 1, &[], &path).len(), 12);
    // 4.1 blocks: six are wanted and five owed, and of the place four are taken before the fifth is looked for.
    let place = row_from(100.0, 8, 220.0);
    assert_eq!(picked(4.0, 1, &place, &[]).len(), 4);
    assert_eq!(picked(4.1, 1, &place, &[]).len(), 5);
}

/// 40 orders are tried for a park that is left short, and the first of those that take most is kept.
#[test]
fn of_equally_full_orders_of_picking_benches_the_first_is_kept() {
    let path = row(&[10.0]);
    let mut kept = [0, 0];
    for number in 0..20 {
        let first = base::Random::new(number).randi_range(0, 1) as usize;
        assert_eq!(picked(1.0, number, &[], &path), [first], "{number}");
        kept[first] += 1;
    }
    assert!(kept[0] > 0 && kept[1] > 0);
}

#[test]
fn a_bench_still_owed_is_looked_for_by_the_place_then_the_playground_then_a_path() {
    let benches = row(&[50.0, 50.0]);
    let offered = Offered {
        by_the_playground: vec![benches[0].clone()],
        by_the_place: vec![benches[1].clone()],
        by_a_path: vec![benches[2].clone()],
    };
    let order = [1, 0, 2].map(|at| benches[at].clone());
    assert_eq!(offered.anywhere(), order);
}

#[test]
fn of_two_benches_that_have_the_middle_alike_a_draw_says_which_comes_first() {
    let offered = [bench("east", 400.0, 50.0), bench("west", 600.0, 50.0)];
    let mut taken = [0, 0];
    for number in 0..20 {
        let mut park = strip(30);
        park.middle = Some(standing("statue", 500.0, 50.0));
        park.take_the_straightest(&mut base::Random::new(number), &offered, 1);
        let mut twin = base::Random::new(number);
        let draws = [twin.randf(), twin.randf()];
        let first = usize::from(draws[1] < draws[0]);
        assert_eq!(park.benches, offered[first..=first], "{number}");
        taken[first] += 1;
    }
    assert!(taken[0] > 0 && taken[1] > 0);
}

// ------------------------------------------------------------------------------------ the lamps, on a strip ---

/// A lamp a place, at these across a strip.
fn lamps_at(across: &[f64]) -> Vec<ParkStanding> {
    across.iter().map(|&x| standing(LAMP, x, 60.0)).collect()
}

/// The lamps of one way from the west to `end`, with places at `across`, in a park of `lots` blocks whose ways meet
/// at `meets`: where across they stand.
fn lit(lots: f64, end: f64, meets: f64, across: &[f64]) -> Vec<f64> {
    let mut park = strip(60);
    park.lots = lots;
    let way = ParkWay::new(&[v(0.0, 48.0), v(end, 48.0)]);
    let ways = [(way, lamps_at(across))];
    park.light_the_ways(&mut base::Random::new(3), &ways, v(meets, 60.0));
    park.lamps.iter().map(|lamp| lamp.at().x()).collect()
}

#[test]
fn a_lamp_stands_nearest_each_ways_end_and_one_nearest_where_they_meet() {
    let across = [100.0, 500.0, 880.0];
    assert_eq!(lit(1.0, 900.0, 120.0, &across), [880.0, 100.0]);
    assert_eq!(lit(1.0, 900.0, 520.0, &across), [880.0, 500.0]);
}

#[test]
fn only_a_large_park_has_more_lamps_all_along() {
    let across = [100.0, 400.0, 700.0, 1000.0, 1300.0, 1600.0];
    assert_eq!(lit(1.5, 1700.0, 100.0, &across), [1600.0, 100.0]);
    let mut all = lit(1.6, 1700.0, 100.0, &across);
    all.sort_by(f64::total_cmp);
    assert_eq!(all, across);
}

#[test]
fn a_park_with_no_lamp_is_tried_6_14_22_and_30_px_off_its_ways_until_one_stands() {
    let tried = |lamps: Vec<ParkStanding>, found_at: f64| {
        let mut park = strip(30);
        park.lamps = lamps;
        let mut offs = Vec::new();
        park.light_by_the_edge(v(0.0, 0.0), |_, off| {
            offs.push(off);
            lamps_at(if off == found_at { &[300.0] } else { &[] })
        });
        (offs, park.lamps.len())
    };
    assert_eq!(tried(Vec::new(), 0.0), (vec![6.0, 14.0, 22.0, 30.0], 0));
    assert_eq!(tried(Vec::new(), 22.0), (vec![6.0, 14.0, 22.0], 1));
    assert_eq!(tried(lamps_at(&[900.0]), 6.0), (vec![], 1));
}

/// A lamp's foot reaches 4 px nearer the viewer than its place, and the strip is 96 px deep.
#[test]
fn the_last_resorts_lamp_may_stand_10_px_in_from_the_edge() {
    let stands = |y: f64| {
        let mut park = strip(30);
        park.light_by_the_edge(v(0.0, 0.0), |_, _| vec![standing(LAMP, 300.0, y)]);
        !park.lamps.is_empty()
    };
    assert!(stands(81.5));
    assert!(!stands(82.5));
}

// --------------------------------------------------------------------------------------------- the trees ---

/// The places the search for groups hands on, and the kinds it hands with each, on a lawn `side` px each way whose
/// corner is at (1000, 2000). A group stands at a place where `stands` says so of its number; the park is never
/// full.
fn places_tried(
    lots: f64,
    side: f64,
    stands: impl Fn(usize) -> bool,
) -> Vec<(Vec2, Vec<&'static str>)> {
    let mut found = Vec::new();
    let lawn = Rect::new(1000.0, 2000.0, side, side);
    seek_places_for_groups(&mut base::Random::new(7), lawn, lots, |_, at, kinds| {
        found.push((at, kinds.to_vec()));
        (stands(found.len() - 1), false)
    });
    found
}

#[test]
fn a_park_is_searched_80_places_a_block_and_no_more_once_it_is_full() {
    // All of a lawn this small is by its edge, so no place is passed over.
    assert_eq!(places_tried(1.0, 100.0, |_| false).len(), 80);
    assert_eq!(places_tried(2.5, 100.0, |_| false).len(), 200);
    let mut asked = 0;
    let lawn = Rect::new(0.0, 0.0, 100.0, 100.0);
    seek_places_for_groups(&mut base::Random::new(7), lawn, 1.0, |_, _, _| {
        asked += 1;
        (false, asked == 3)
    });
    assert_eq!(asked, 3);
}

/// A place is drawn across and then down. Within 80 px of the edge it is tried, and farther in one time in four, by
/// a draw made only there; each band has its own kinds, one as often as it is named.
#[test]
fn places_by_the_edge_are_all_tried_and_one_in_four_farther_in_with_their_own_kinds() {
    let by_the_edge = vec![
        "wood_pine",
        "park_oak",
        "wood_beech",
        "park_maple",
        "park_birch",
    ];
    let within = vec!["park_maple", "park_birch", "park_oak", "park_birch"];
    let tried = places_tried(30.0, 400.0, |_| false);
    let mut twin = base::Random::new(7);
    let mut expected = Vec::new();
    for _ in 0..2400 {
        let x = twin.randf_range(1000.0, 1400.0);
        let y = twin.randf_range(2000.0, 2400.0);
        let at = Vec2::new(x, y);
        let is_inland = Rect::new(1080.0, 2080.0, 240.0, 240.0).has_point(at);
        if is_inland && twin.randf() < 0.75 {
            continue;
        }
        let kinds = if is_inland { &within } else { &by_the_edge };
        expected.push((at, kinds.clone()));
    }
    assert_eq!(tried, expected);
}

/// The places drawn for a lawn whose every place is by its edge, but for those nearer than 96 px to one where a
/// group stands.
fn apart_from_the_groups(stands: impl Fn(usize) -> bool) -> Vec<Vec2> {
    let mut twin = base::Random::new(7);
    let mut found: Vec<Vec2> = Vec::new();
    let mut groups: Vec<Vec2> = Vec::new();
    for _ in 0..2400 {
        let x = twin.randf_range(1000.0, 1150.0);
        let y = twin.randf_range(2000.0, 2150.0);
        let at = Vec2::new(x, y);
        if groups.iter().all(|group| group.distance_to(at) >= 96.0) {
            if stands(found.len()) {
                groups.push(at);
            }
            found.push(at);
        }
    }
    found
}

#[test]
fn no_place_is_tried_within_96_px_of_a_group_that_stands() {
    let places = |stands: fn(usize) -> bool| -> Vec<Vec2> {
        places_tried(30.0, 150.0, stands)
            .into_iter()
            .map(|(at, _)| at)
            .collect()
    };
    for stands in [|_| false, |number| number == 0, |_| true] {
        assert_eq!(places(stands), apart_from_the_groups(stands));
    }
    assert!(places(|_| true).len() < places(|_| false).len());
}

#[test]
fn thirty_two_places_are_tried_for_each_tree_of_a_group() {
    for number in 0..8 {
        let mut park = deep_strip();
        park.open_lawn_at = v(500.0, 90.0);
        park.open_lawn_reach = 1.0e9;
        let mut rng = base::Random::new(number);
        let kinds = ["park_maple", "park_birch"];
        assert!(!park.plant_a_group(&mut rng, v(500.0, 90.0), &kinds, 100, &mut Vec::new()));
        let mut twin = base::Random::new(number);
        twin.randi_range(0, 1);
        let many = twin.randi_range(2, 5);
        twin.randf();
        // An angle and a distance each.
        for _ in 0..many * 32 * 2 {
            twin.randf();
        }
        assert_eq!(rng.randf(), twin.randf(), "{number}");
    }
}

// ----------------------------------------------------------------------------------------------- the walk ---

/// Five things, each in the way of the walk to a corner of the one before it, so that how deep a walk is led shows.
#[test]
fn a_walk_is_led_round_four_things_deep() {
    let mut park = strip(30);
    park.solids = vec![
        standing("statue", 2000.0, 1000.0),
        standing("statue", 1142.0, 972.0),
        standing("statue", 1143.0, 1007.0),
        standing("statue", 939.0, 957.0),
        standing("park_oak", 733.0, 965.0),
    ];
    let (from, to) = (v(0.0, 1000.0), v(3000.0, 1000.0));
    let way = park.way_round_what_stands(from, to);
    assert_eq!(way, park.led_round(from, to, 4));
    assert_ne!(way, park.led_round(from, to, 3));
    assert_ne!(way, park.led_round(from, to, 5));
}

// ---------------------------------------------------------------------------- the whole px, the lamps and the
// trees a park owes ---

#[test]
fn beds_trash_cans_and_lamps_stand_on_whole_px() {
    for (size, _, parks) in parks() {
        for (_, park) in &parks {
            for thing in park.beds.iter().chain(&park.bins).chain(&park.lamps) {
                assert_eq!(
                    thing.at(),
                    thing.at().round(),
                    "{size:?}: {} {:?}",
                    thing.thing(),
                    thing.at()
                );
            }
        }
    }
}

/// The park as it stood when its lamps were to be stood: its pieces, its middle and its benches.
fn before_the_lamps(layout: &ParkLayout, whole: &ParkFurniture) -> ParkFurniture {
    let mut park = whole.clone();
    park.trees.clear();
    park.bins.clear();
    park.beds.clear();
    park.lamps.clear();
    park.benches = whole
        .benches
        .iter()
        .map(|seat| ParkStanding::new(seat.at(), BENCH, seat.way()))
        .collect();
    park.solids = park.pieces.clone();
    park.solids.extend(park.middle.iter().cloned());
    park.solids.extend(park.benches.iter().cloned());
    park.drawn = park.pieces.iter().map(ParkStanding::drawn).collect();
    let children = layout.laid_out().expect("a playground").children();
    park.drawn.extend(children.iter().map(ChildSpot::room));
    park.drawn
        .extend(park.middle.iter().map(ParkStanding::drawn));
    park.drawn
        .extend(park.benches.iter().map(ParkStanding::drawn));
    park
}

/// The places for a lamp `off` px off a way, on whole px.
fn beside_on_whole_px(layout: &ParkLayout, way: &ParkWay, off: f64) -> Vec<ParkStanding> {
    let foot = standing(LAMP, 0.0, 0.0).foot();
    layout
        .beside(way, foot, off)
        .into_iter()
        .map(|at| ParkStanding::new(at.round(), LAMP, None))
        .collect()
}

/// A park of one block has a lamp by its playground's way in, one at each way's end and one nearest where the ways
/// meet; left without any, it has one nearest where they meet, 6, 14, 22 or 30 px off a way and 10 px in from the
/// edge.
#[test]
fn the_lamps_of_a_small_park_are_nearest_the_way_in_the_ways_ends_and_where_they_meet() {
    let mut by_the_edge = 0;
    // One block's worth of ground is what is said of each; on the larger lawns there is room where the ways meet.
    for size in [Cell::new(10, 10), Cell::new(10, 12), Cell::new(20, 20)] {
        for number in 0..MANY {
            let layout = layout(size, number);
            let whole = ParkFurniture::new(&layout, number, 1.0, layout.laid_out());
            let meets = layout.paths().meets();
            let mut expected = before_the_lamps(&layout, &whole);
            let mut park = expected.clone();
            let ways = layout.paths().runs();
            if layout.way_in().has_area() {
                let foot = standing(LAMP, 0.0, 0.0).foot();
                let by_the_way: Vec<ParkStanding> = layout
                    .beside_the_way_in(foot)
                    .into_iter()
                    .map(|at| ParkStanding::new(at, LAMP, None))
                    .collect();
                let middle = layout.way_in().center();
                expected.stand_the_nearest_lamp(&by_the_way, middle, ParkLayout::HER_WAY);
            }
            let mut anywhere = Vec::new();
            for way in ways {
                let beside = beside_on_whole_px(&layout, way, 6.0);
                let end = way.points()[way.points().len() - 1];
                expected.stand_the_nearest_lamp(&beside, end, ParkLayout::HER_WAY);
                anywhere.extend(beside);
            }
            expected.stand_the_nearest_lamp(&anywhere, meets, ParkLayout::HER_WAY);
            for off in [6.0, 14.0, 22.0, 30.0] {
                if expected.lamps.is_empty() {
                    let farther: Vec<ParkStanding> = ways
                        .iter()
                        .flat_map(|way| beside_on_whole_px(&layout, way, off))
                        .collect();
                    expected.stand_the_nearest_lamp(&farther, meets, 10.0);
                    by_the_edge += expected.lamps.len();
                }
            }
            park.stand_the_lamps(&mut base::Random::new(number));
            assert_eq!(park.lamps, expected.lamps, "{size:?} {number}");
        }
    }
    assert!(by_the_edge > 0, "some have none but by the edge");
}

/// The trees planted on a lawn long enough for any number of them, in a park of `lots` blocks whose ground is the
/// open lawn up to `open_to` px across.
fn trees_on_a_long_lawn(number: i64, lots: f64, open_to: f64) -> usize {
    let mut park = deep_strip();
    park.layout = ParkLayout::new(
        &TileGrid::new(&base::TileAxis::new(&[64]), &base::TileAxis::new(&[64])),
        CellRect::new(0, 0, 200, 3),
        0,
        &[],
        PathStyle::Swinging,
        CellRect::default(),
        "",
    );
    park.lots = lots;
    if open_to > 0.0 {
        park.open_lawn_at = v(0.0, 96.0);
        park.open_lawn_reach = open_to;
    }
    park.plant_the_trees(&mut base::Random::new(number));
    park.trees.len()
}

#[test]
fn a_park_is_owed_10_trees_a_block_rounded_to_the_nearest() {
    for number in 0..4 {
        assert_eq!(trees_on_a_long_lawn(number, 1.55, 0.0), 16, "{number}");
        assert_eq!(trees_on_a_long_lawn(number, 1.54, 0.0), 15, "{number}");
    }
}

/// Three places in ten are off the open lawn here: 640 places for groups find the 80 trees a park of eight blocks is
/// owed, where the 80 of one block find fewer than half of them.
#[test]
fn a_park_of_eight_blocks_is_searched_for_all_its_trees() {
    for number in 0..4 {
        assert_eq!(trees_on_a_long_lawn(number, 8.0, 8_960.0), 80, "{number}");
    }
}

// ------------------------------------------------------------------------- what a thing covers and hides ---

/// A slide's foot lies 1.2 px to the east of where it stands.
#[test]
fn the_tiles_a_thing_covers_are_counted_from_the_middle_of_its_foot() {
    let mut tiles = standing("slide", 172.0, 112.0).tiles_under(&TileGrid::even());
    tiles.sort_unstable();
    let row = [4, 5, 6].map(|x| Cell::new(x, 3));
    assert_eq!(tiles, row);
}

/// The lantern of a lamp 43 px nearer the viewer than a can lies over the can's picture and not over its foot, so
/// the can takes the other end of its bench.
#[test]
fn a_trash_can_is_kept_from_behind_a_lamp_by_all_of_its_picture() {
    let mut park = deep_strip();
    park.benches = vec![bench("east", 60.0, 96.0), bench("east", 300.0, 96.0)];
    park.solids = park.benches.clone();
    park.drawn = park.benches.iter().map(ParkStanding::drawn).collect();
    let mut alone = park.clone();
    alone.stand_the_bins();
    let below = alone.bins[0].clone();
    let lamp = standing(LAMP, below.at().x(), below.at().y() + 43.0);
    let lantern = Rect::at(lamp.drawn().position, v(lamp.drawn().size.x(), 24.0)).grow(4.0);
    assert!(lantern.intersects(below.drawn()) && !lantern.intersects(below.foot()));
    assert!(!lamp.foot().grow(4.0).intersects(below.drawn()));
    park.lamps = vec![lamp];
    park.stand_the_bins();
    assert_eq!(park.bins.len(), 1);
    assert!(
        park.bins[0].at().y < park.benches[1].at().y,
        "the upper end"
    );
}

#[test]
fn a_bench_is_not_offered_where_it_would_be_drawn_over_something() {
    let size = Cell::new(10, 12);
    let whole = furnished(size, 3);
    let layout = layout(size, 3);
    let mut park = before_the_lamps(&layout, &whole);
    park.solids.retain(|thing| !is_bench(thing));
    park.benches.clear();
    park.drawn = park.pieces.iter().map(ParkStanding::drawn).collect();
    let first = park.offered_benches().anywhere()[0].clone();
    let picture = first.drawn();
    park.drawn.push(Rect::new(
        picture.position.x(),
        picture.position.y(),
        2.0,
        2.0,
    ));
    assert!(!park.offered_benches().anywhere().contains(&first));
}

#[test]
fn who_stands_up_from_a_bench_steps_off_in_front_of_the_bench_not_of_its_can() {
    let mut seat = bench("south", 300.0, 50.0);
    let foot = seat.foot();
    seat.with = Rect::new(foot.end().x() + 4.0, foot.position.y(), 15.0, 10.0);
    assert_ne!(seat.walked_round(), foot);
    assert_eq!(
        in_front_of(&seat),
        v(foot.center().x(), foot.end().y() + 10.0)
    );
}
