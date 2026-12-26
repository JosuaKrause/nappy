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

/// A child by the swings is on the floor and off the ground they cover. What a kneeling child digs lying on the sand
/// is read from the child's picture, which a suite of the pictures holds.
#[test]
fn the_children_are_in_the_sand_or_beside_the_swings() {
    for size in [Vec2::new(256.0, 192.0), Vec2::new(96.0, 96.0)] {
        let there = playground(size);
        let last = &there.pieces()[there.pieces().len() - 1];
        assert!(there.children().len() >= 2);
        for spot in there.children() {
            assert_eq!(spot.is_on_foot(), last.thing() == "swing");
            if spot.is_on_foot() {
                assert!(
                    Rect::at(Vec2::new(1000.0, 2000.0), size).has_point(spot.at())
                        && !last.foot().has_point(spot.at()),
                    "and stands beside the swings"
                );
            } else {
                assert!(last.foot().has_point(spot.at()), "kneels in the sandbox");
            }
        }
    }
}
