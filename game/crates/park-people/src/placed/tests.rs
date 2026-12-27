//! Where a park's people stand and who they are, over the two parks of many cities laid by hand. Carries
//! `tests/test_park_people.gd`.

use super::*;
use crate::tests::{LARGE, SMALL, city};
use base::CellRect;
use facts::CityMap;
use std::collections::BTreeSet;

const CITIES: i64 = 24;

fn people(map: &CityMap, block: Cell, kept: &[Rect]) -> Vec<Placed> {
    placed(map, block, map.layout_of(block).expect("a park"), kept)
}

/// Every park of every city: the city, its block, and who is placed there.
fn parks() -> impl Iterator<Item = (CityMap, Cell, Vec<Placed>)> {
    (0..CITIES).flat_map(|seed| {
        [SMALL, LARGE].map(|block| {
            let map = city(seed);
            let there = people(&map, block, &[]);
            (map, block, there)
        })
    })
}

fn is_a_child(one: &Placed) -> bool {
    CHILDREN.contains(&one.who)
}

/// The room somebody is given, as world ground.
fn room(one: &Placed) -> Rect {
    match one.pose {
        Pose::Sitting => {
            let drawn = rows::park_seat::drawn(one.way);
            Rect::at(one.at + drawn.position, drawn.size)
        }
        Pose::Standing => Rect::standing_on(one.at, Vec2::new(18.0, 38.0)),
        Pose::Child | Pose::ChildSwinging | Pose::ChildPushing => {
            Rect::standing_on(one.at, Playground::CHILDS_ROOM)
        }
    }
}

#[test]
fn a_park_has_the_same_people_every_time_it_is_asked_and_one_without_open_ground_none() {
    for (map, block, there) in parks() {
        assert_eq!(people(&map, block, &[]), there);
        assert!(there.iter().any(|one| !is_a_child(one)));
        assert!(there.iter().any(is_a_child));
    }
    let map = city(1);
    assert!(placed(&map, SMALL, &BlockLayout::new(), &[]).is_empty());
    // A layout with no playground of its own has no child, whatever the park lays.
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(map.layout_of(SMALL).expect("a park").open_ground());
    let there = placed(&map, SMALL, &layout, &[]);
    assert!(!there.is_empty());
    assert!(!there.iter().any(is_a_child));
}

#[test]
fn each_figure_stands_on_its_own_ground_clear_of_every_other_and_of_what_stands() {
    for (map, block, there) in parks() {
        let layout = map.layout_of(block).expect("a park");
        let park = map.park_layout(block).expect("its layout");
        let lawn = map.grid().rect_of(layout.open_ground());
        let things = map.park_furniture(block).expect("its things").pictures();
        for (number, one) in there.iter().enumerate() {
            let tile = map.grid().tile_at(one.at);
            if is_a_child(one) {
                assert!(layout.playground_rect().has_cell(tile));
            } else {
                assert!(lawn.encloses(room(one)), "{:?}", one.at);
                assert!(!layout.playground_rect().has_cell(tile));
            }
            if one.pose == Pose::Standing {
                let feet = Rect::at(one.at - Vec2::new(6.0, 4.0), Vec2::new(12.0, 8.0));
                assert!(park.is_clear(feet));
                assert!(
                    !things
                        .iter()
                        .any(|thing| room(one).grow(4.0).intersects(*thing))
                );
            }
            for other in &there[..number] {
                let at_the_swings =
                    one.pose == Pose::ChildPushing && other.pose == Pose::ChildSwinging;
                assert!(at_the_swings || !room(one).grow(4.0).intersects(room(other)));
            }
        }
    }
}

#[test]
fn where_the_days_animals_are_nobody_is_placed() {
    for (map, block, there) in parks() {
        let lawn = map
            .grid()
            .rect_of(map.layout_of(block).expect("a park").open_ground());
        let middle = Rect::at(lawn.position + lawn.size * 0.25, lawn.size * 0.5);
        for one in people(&map, block, &[middle]) {
            assert!(!room(&one).grow(4.0).intersects(middle), "{:?}", one.at);
        }
        // Ground over one of those placed moves or empties that place alone.
        let kept = Rect::at(there[0].at, Vec2::new(1.0, 1.0));
        assert!(
            people(&map, block, &[kept])
                .iter()
                .all(|one| one.at != there[0].at)
        );
    }
}

#[test]
fn who_sits_has_a_bench_of_their_own_and_who_stands_a_reason_to() {
    for (map, block, there) in parks() {
        let furniture = map.park_furniture(block).expect("its things");
        let park = map.park_layout(block).expect("its layout");
        let mut free: Vec<(Vec2, &str)> = furniture
            .benches()
            .iter()
            .map(|bench| (bench.at(), bench.way().expect("a bench faces")))
            .collect();
        for one in &there {
            if one.pose == Pose::Sitting {
                let at = free.iter().position(|&bench| bench == (one.at, one.way));
                free.remove(at.expect("a bench of their own, facing as it does"));
            } else if one.pose == Pose::Standing {
                let from = park.clear_round(one.at);
                assert!(from > 0.0 && from <= 40.0, "{from}");
                assert_ne!(one.way, NORTH, "nobody who stands shows their back");
            }
        }
    }
}

/// How many stand or sit in a park of so many grown-ups, and how many of them sit.
fn grown(there: &[Placed]) -> (usize, usize) {
    let sits = there.iter().filter(|one| one.pose == Pose::Sitting).count();
    (there.iter().filter(|one| !is_a_child(one)).count(), sits)
}

#[test]
fn three_grown_ups_to_a_blocks_worth_of_lawn_and_half_of_them_sit() {
    let map = city(0);
    let size = map.lattice().block_size();
    let lots = map.layout_of(LARGE).expect("a park").open_ground().area() as f64
        / f64::from(size.x * size.y);
    let adults = (3.0 * lots).round() as usize;
    assert!(adults > 6, "a large park: {adults}");
    let mut most = 0;
    for (map, block, there) in parks() {
        let owed = if block == SMALL { 3 } else { adults };
        let benches = map
            .park_furniture(block)
            .expect("its things")
            .benches()
            .len();
        let (all, sits) = grown(&there);
        assert!(all <= owed, "{all} of {owed}");
        // Half of them, the odd one too, where there are benches for them.
        assert_eq!(sits, owed.div_ceil(2).min(benches), "of {benches} benches");
        most = most.max(all);
    }
    assert_eq!(most, adults);
}

#[test]
fn two_or_three_kneel_and_the_two_at_the_swings_share_one_time() {
    let mut kneeling = BTreeSet::new();
    let mut plays = BTreeSet::new();
    for (map, block, there) in parks() {
        let furniture = map.park_furniture(block).expect("its things");
        let playground = furniture.playground().expect("a playground");
        let sand = playground.children();
        let swings = playground.at_the_swings();
        let mut count = 0;
        let mut shared = Vec::new();
        for one in there.iter().filter(|one| is_a_child(one)) {
            let (spot, together) = match one.pose {
                Pose::Child => {
                    count += 1;
                    plays.insert(one.play);
                    (sand.iter().find(|spot| spot.at() == one.at), 0)
                }
                Pose::ChildSwinging => (Some(&swings[0]), one.together),
                Pose::ChildPushing => (Some(&swings[1]), one.together),
                Pose::Sitting | Pose::Standing => panic!("a child sits or stands"),
            };
            let spot = spot.expect("a place of the playground");
            assert_eq!((spot.at(), spot.way()), (one.at, one.way));
            assert_eq!(one.together, together);
            if one.pose != Pose::Child {
                shared.push(one.together);
            }
        }
        kneeling.insert(count);
        assert_eq!(shared.len(), 2);
        assert_eq!(shared[0], shared[1]);
        assert_ne!(shared[0], 0);
    }
    assert_eq!(kneeling.into_iter().collect::<Vec<_>>(), [2, 3]);
    assert_eq!(plays.len(), 2);
}

#[test]
fn ground_over_one_child_takes_that_place_and_over_a_swing_takes_both() {
    let map = city(3);
    let furniture = map.park_furniture(SMALL).expect("its things");
    let playground = furniture.playground().expect("a playground");
    let at_the_swings = |there: &[Placed]| {
        let of = there.iter();
        of.filter(|one| matches!(one.pose, Pose::ChildSwinging | Pose::ChildPushing))
            .count()
    };
    for spot in playground.at_the_swings() {
        let kept = Rect::at(spot.at(), Vec2::new(1.0, 1.0));
        assert_eq!(at_the_swings(&people(&map, SMALL, &[kept])), 0);
    }
    let sand = playground.children();
    let kept = Rect::at(sand[0].at() - Vec2::new(0.0, 20.0), Vec2::new(1.0, 1.0));
    let there = people(&map, SMALL, &[kept]);
    assert!(there.iter().all(|one| one.at != sand[0].at()));
}

#[test]
fn every_piece_of_ground_the_dawn_keeps_is_kept_and_not_the_first_alone() {
    let nowhere = Rect::new(-9_000.0, -9_000.0, 2.0, 2.0);
    for (map, block, there) in parks().take(8) {
        for one in &there {
            let kept = [nowhere, Rect::at(one.at, Vec2::new(1.0, 1.0))];
            let left = people(&map, block, &kept);
            assert!(left.iter().all(|other| other.at != one.at), "{one:?}");
        }
    }
}

#[test]
fn somebody_is_still_found_a_place_where_only_three_rolls_in_a_hundred_would_do() {
    let map = city(2);
    let park = map.park_layout(LARGE).expect("a park");
    let lawn = park.lawn();
    // A ground 200 px by 100 on the grass, where 24 px of the side above it are free.
    let free_at = |corner: Vec2| {
        [0.0, 8.0, 16.0, 24.0].iter().all(|&along| {
            [8.0, 14.0]
                .iter()
                .all(|&off| may_stand(park, corner + Vec2::new(80.0 + along, -off), &[]))
        })
    };
    let corner = (0..40)
        .flat_map(|row| (0..80).map(move |column| (column, row)))
        .map(|(column, row)| {
            lawn.position + Vec2::new(f64::from(column) * 8.0, f64::from(row) * 8.0)
        })
        .find(|&corner| free_at(corner))
        .expect("free grass somewhere in a large park");
    let ground = Rect::at(corner, Vec2::new(200.0, 100.0));
    // Everything left and right of those 24 px is taken, and everything from the middle of the ground down.
    let (x, y) = (corner.x(), corner.y());
    let taken = vec![
        Rect::new(x - 2_000.0, y - 2_000.0, 2_000.0 + 67.0, 4_000.0),
        Rect::new(x + 104.0 + 13.0, y - 2_000.0, 2_000.0, 4_000.0),
        Rect::new(x - 2_000.0, y + 50.0, 4_000.0, 2_000.0),
    ];
    for seed in 0..40 {
        let (mut taken, mut stood) = (taken.clone(), Vec::new());
        let mut rng = Random::new(seed);
        assert!(
            stand_beside(&mut rng, park, &[ground], 1, &mut taken, &mut stood),
            "{seed}"
        );
        let at = stood[0].at;
        assert!(
            (x + 79.0..=x + 105.0).contains(&at.x()) && at.y() < y,
            "{at:?}"
        );
    }
}

/// What a park may already hold: nothing, or one thing two tiles wide at each of six by six spots over it.
fn clearings(map: &CityMap, block: Cell) -> Vec<Vec<Rect>> {
    let lawn = map
        .grid()
        .rect_of(map.layout_of(block).expect("a park").open_ground());
    let mut found = vec![Vec::new()];
    for row in 0..6 {
        for column in 0..6 {
            let share = Vec2::new(
                (f64::from(column) + 0.5) / 6.0,
                (f64::from(row) + 0.5) / 6.0,
            );
            let at = lawn.position + lawn.size * share;
            found.push(vec![Rect::at(at, Vec2::ZERO).grow(32.0)]);
        }
    }
    found
}

#[test]
fn nobodys_nearest_neighbor_is_their_own_double_and_everybody_is_there_once_before_twice() {
    let mut neighbors = 0;
    for seed in 0..6 {
        let map = city(seed);
        for block in [SMALL, LARGE] {
            for kept in clearings(&map, block) {
                let all = people(&map, block, &kept);
                for children in [false, true] {
                    let kind: Vec<&Placed> = all
                        .iter()
                        .filter(|one| is_a_child(one) == children)
                        .collect();
                    let spots: Vec<Vec2> = kind.iter().map(|one| one.at).collect();
                    for (number, one) in kind.iter().enumerate() {
                        if let Some(nearest) = nearest_to(&spots, number) {
                            neighbors += 1;
                            assert_ne!(kind[nearest].who, one.who, "at {:?}", one.at);
                        }
                    }
                    let models = if children { 2 } else { 4 };
                    let there: BTreeSet<&str> = kind.iter().map(|one| one.who).collect();
                    assert!(there.len() >= kind.len().min(models), "{there:?}");
                }
            }
        }
    }
    assert!(neighbors > 500, "{neighbors}");
}

#[test]
fn who_they_are_is_dealt_from_their_places_and_each_park_begins_elsewhere() {
    let spots = [
        Vec2::new(0.0, 0.0),
        Vec2::new(10.0, 0.0),
        Vec2::new(500.0, 0.0),
    ];
    let models = ["a", "b", "c"];
    assert_eq!(dealt(&spots, &models, 0), ["b", "a", "c"]);
    assert_eq!(dealt(&spots, &models, 1), ["c", "b", "a"]);
    // With fewer models than people the one there twice is the farthest from its like.
    let line = [0.0, 10.0, 30.0, 70.0].map(|x| Vec2::new(x, 0.0));
    assert_eq!(dealt(&line, &["a", "b"], 0), ["b", "a", "b", "a"]);
    assert_eq!(nearest_to(&line, 0), Some(1));
    assert_eq!(nearest_to(&line, 2), Some(1));
    assert_eq!(nearest_to(&line, 3), Some(2));
    assert_eq!(nearest_to(&line[..1], 0), None);
    let starts: BTreeSet<i64> = (0..40)
        .map(|x| first_dealt(4242, Cell::new(x, 0)))
        .collect();
    assert_eq!(starts.into_iter().collect::<Vec<_>>(), [0, 1, 2, 3]);
}

#[test]
fn no_two_people_of_a_city_run_by_one_clock_and_coats_are_the_crowds() {
    let mut coats = Vec::new();
    for seed in 0..CITIES {
        let map = city(seed);
        let mut rolls = BTreeSet::new();
        for block in [SMALL, LARGE] {
            for one in people(&map, block, &[]) {
                assert!(rolls.insert(one.roll), "{:?}", one.at);
                assert!(palette::COATS.contains(&one.coat));
                if !coats.contains(&one.coat) {
                    coats.push(one.coat);
                }
            }
        }
    }
    assert_eq!(coats.len(), palette::COATS.len());
    // The city's seed and the place, so another city's person at one place has another clock.
    let at = Vec2::new(100.0, 200.0);
    assert_ne!(roll_of(1, at), roll_of(2, at));
    assert_ne!(roll_of(1, at), roll_of(1, at + Vec2::new(0.0, 1.0)));
}

/// A patch of the large park's lawn with nothing on it or round it for 60 px.
fn clear_patch(park: &ParkLayout, size: Vec2) -> Rect {
    let lawn = park.lawn();
    let mut y = lawn.position.y() + 70.0;
    while y + size.y() + 70.0 < lawn.end().y() {
        let mut x = lawn.position.x() + 70.0;
        while x + size.x() + 70.0 < lawn.end().x() {
            let patch = Rect::at(Vec2::new(x, y), size);
            if park.is_clear(patch.grow(60.0)) {
                return patch;
            }
            x += 8.0;
        }
        y += 8.0;
    }
    panic!("no patch of clear lawn");
}

#[test]
fn who_stands_beside_something_is_8_to_14_px_off_one_of_its_four_sides_and_looks_to_it() {
    let map = city(2);
    let park = map.park_layout(LARGE).expect("a park");
    let ground = clear_patch(park, Vec2::new(40.0, 10.0));
    let mut rng = Random::new(5);
    let mut offs = [Vec::new(), Vec::new(), Vec::new(), Vec::new()];
    let mut ways_below = BTreeSet::new();
    for _ in 0..1200 {
        let mut stood = Vec::new();
        assert!(stand_beside(
            &mut rng,
            park,
            &[ground],
            1,
            &mut Vec::new(),
            &mut stood
        ));
        let at = stood[0].at;
        assert_eq!(at, at.round());
        assert_eq!(stood[0].pose, Pose::Standing);
        let across = (ground.position.x() - 0.5..=ground.end().x() + 0.5).contains(&at.x());
        let down = (ground.position.y() - 0.5..=ground.end().y() + 0.5).contains(&at.y());
        let (side, off) = if across && at.y() < ground.position.y() {
            assert_eq!(stood[0].way, SOUTH);
            (0, ground.position.y() - at.y())
        } else if across && at.y() > ground.end().y() {
            let middle = ground.center().x();
            if (at.x() - middle).abs() > 1.0 {
                assert_eq!(stood[0].way, if at.x() < middle { EAST } else { WEST });
            }
            ways_below.insert(stood[0].way);
            (1, at.y() - ground.end().y())
        } else if down && at.x() < ground.position.x() {
            assert_eq!(stood[0].way, EAST);
            (2, ground.position.x() - at.x())
        } else {
            assert!(down && at.x() > ground.end().x(), "{at:?} by {ground:?}");
            assert_eq!(stood[0].way, WEST);
            (3, at.x() - ground.end().x())
        };
        offs[side].push(off);
    }
    assert_eq!(ways_below.len(), 2);
    for of_a_side in offs {
        assert!(of_a_side.len() > 200);
        let least = of_a_side.iter().copied().fold(f64::INFINITY, f64::min);
        let most = of_a_side.iter().copied().fold(0.0, f64::max);
        // Rounded to a whole px, so half a px past either end at the most.
        assert!(
            (7.5..9.0).contains(&least) && most > 13.0 && most <= 14.5,
            "{least} {most}"
        );
    }
}

#[test]
fn two_who_talk_stand_22_px_apart_facing_each_other_and_take_both_rooms() {
    let map = city(2);
    let park = map.park_layout(LARGE).expect("a park");
    let ground = clear_patch(park, Vec2::new(40.0, 10.0));
    let mut rng = Random::new(9);
    let (mut taken, mut stood) = (Vec::new(), Vec::new());
    assert!(stand_beside(
        &mut rng,
        park,
        &[ground],
        2,
        &mut taken,
        &mut stood
    ));
    assert_eq!(stood.len(), 2);
    assert_eq!(stood[1].at, stood[0].at + Vec2::new(22.0, 0.0));
    assert_eq!((stood[0].way, stood[1].way), (EAST, WEST));
    let rooms: Vec<Rect> = stood
        .iter()
        .map(|one| Rect::standing_on(one.at, Vec2::new(18.0, 38.0)))
        .collect();
    assert_eq!(taken, rooms);
    // No room, no one, and nothing taken; no ground, no draw.
    let mut full = vec![ground.grow(100.0)];
    assert!(!stand_beside(
        &mut rng,
        park,
        &[ground],
        2,
        &mut full,
        &mut stood
    ));
    assert_eq!((full.len(), stood.len()), (1, 2));
    let before = rng.state();
    assert!(!stand_beside(
        &mut rng,
        park,
        &[],
        1,
        &mut taken,
        &mut stood
    ));
    assert_eq!(rng.state(), before);
}

#[test]
fn a_grown_up_stands_with_their_whole_room_on_the_lawn_and_their_feet_off_the_gravel() {
    let map = city(2);
    let park = map.park_layout(LARGE).expect("a park");
    let lawn = park.lawn();
    let patch = clear_patch(park, Vec2::new(20.0, 20.0));
    assert!(may_stand(park, patch.position, &[]));
    // Each side of the lawn: 9 px of their width, 38 of their height up, 4 of their feet down.
    let along = |fits: &dyn Fn(f64) -> Vec2, inward: f64| {
        let found = (0..2000).map(|step| fits(f64::from(step) * 4.0 + 40.0));
        let mut found = found.filter(|at| may_stand(park, *at, &[]));
        let at = found.next().expect("somewhere along the side");
        let out = Vec2::new(at.x(), at.y());
        (out, inward)
    };
    let left = along(
        &|y| Vec2::new(lawn.position.x() + 9.0, lawn.position.y() + y),
        -1.0,
    )
    .0;
    assert!(!may_stand(park, left - Vec2::new(0.5, 0.0), &[]));
    let right = along(
        &|y| Vec2::new(lawn.end().x() - 9.0, lawn.position.y() + y),
        1.0,
    )
    .0;
    assert!(!may_stand(park, right + Vec2::new(0.5, 0.0), &[]));
    let top = along(
        &|x| Vec2::new(lawn.position.x() + x, lawn.position.y() + 38.0),
        -1.0,
    )
    .0;
    assert!(!may_stand(park, top - Vec2::new(0.0, 0.5), &[]));
    let bottom = along(
        &|x| Vec2::new(lawn.position.x() + x, lawn.end().y() - 4.0),
        1.0,
    )
    .0;
    assert!(!may_stand(park, bottom + Vec2::new(0.0, 0.5), &[]));
    // Their feet are 12 by 8 round the place, and keep off the gravel: somewhere above a stretch of it.
    let feet = |at: Vec2| Rect::at(at - Vec2::new(6.0, 4.0), Vec2::new(12.0, 8.0));
    let stretches = park.paths().runs().iter().flat_map(|way| way.straights());
    let mut edges = 0;
    for gravel in stretches {
        assert!(!may_stand(park, gravel.center(), &[]));
        let mut off = gravel.center();
        while !park.is_clear(feet(off)) {
            off -= Vec2::new(0.0, 0.5);
        }
        if may_stand(park, off, &[]) {
            assert!(!may_stand(park, off + Vec2::new(0.0, 0.5), &[]));
            edges += 1;
        }
    }
    assert!(edges > 0);
}

#[test]
fn what_is_taken_is_kept_4_px_from_each_way() {
    let room = Rect::new(100.0, 100.0, 10.0, 10.0);
    for (beside, crowds_it) in [
        (Rect::new(113.5, 100.0, 5.0, 10.0), true),
        (Rect::new(114.0, 100.0, 5.0, 10.0), false),
        (Rect::new(81.5, 100.0, 15.0, 10.0), true),
        (Rect::new(81.0, 100.0, 15.0, 10.0), false),
        (Rect::new(100.0, 113.5, 10.0, 5.0), true),
        (Rect::new(100.0, 114.0, 10.0, 5.0), false),
        (Rect::new(100.0, 81.5, 10.0, 15.0), true),
        (Rect::new(100.0, 81.0, 10.0, 15.0), false),
    ] {
        assert_eq!(crowds(room, &[beside]), crowds_it, "{beside:?}");
    }
    assert!(!crowds(room, &[]));
}

#[test]
fn a_bench_the_days_animals_are_at_stays_empty_and_each_bench_seats_one() {
    let map = city(4);
    let furniture = map.park_furniture(LARGE).expect("its things");
    let benches = furniture.benches();
    assert!(benches.len() > 3);
    let mut rng = Random::new(1);
    let all = seated(&mut rng, benches, 100, &[]);
    assert_eq!(all.len(), benches.len());
    let places: BTreeSet<String> = all.iter().map(|one| format!("{:?}", one.at)).collect();
    assert_eq!(places.len(), all.len());
    assert_eq!(seated(&mut rng, benches, 2, &[]).len(), 2);
    let kept = [benches[0].drawn()];
    let left = seated(&mut rng, benches, 100, &kept);
    assert!(left.iter().all(|one| one.at != benches[0].at()));
    assert!(left.len() < all.len());
}

#[test]
fn a_talking_pair_stands_only_where_there_are_two_grown_ups_left() {
    let map = city(2);
    let park = map.park_layout(LARGE).expect("a park");
    for adults in 0..7 {
        let (mut taken, mut stood) = (Vec::new(), Vec::new());
        let mut rng = Random::new(11);
        let grounds = Grounds::of(park);
        stand_the_others(
            &mut rng, park, &grounds, adults, 2.5, &mut taken, &mut stood,
        );
        assert_eq!(stood.len(), adults, "{adults}");
    }
    // Two parents at the playground of a larger park, one of a park of one block's.
    let beside_the_playground = |lots: f64| {
        let (mut taken, mut stood) = (Vec::new(), Vec::new());
        let grounds = Grounds::of(park);
        let mut rng = Random::new(11);
        stand_the_others(&mut rng, park, &grounds, 2, lots, &mut taken, &mut stood);
        let near = park.play_ground().grow(15.0);
        stood.iter().filter(|one| near.has_point(one.at)).count()
    };
    assert_eq!(beside_the_playground(1.6), 2);
    assert_eq!(beside_the_playground(1.5), 1);
    // Who is left over after the pairs stands alone at the open place, two at the most.
    let open = park.paths().meets();
    let (mut taken, mut stood) = (Vec::new(), Vec::new());
    let grounds = Grounds::of(park);
    let mut rng = Random::new(11);
    stand_the_others(&mut rng, park, &grounds, 1000, 1.0, &mut taken, &mut stood);
    assert!(
        stood.len() < 1000,
        "a park with too few reasons to stand holds fewer"
    );
    assert!(stood.iter().any(|one| one.at.distance_to(open) < 90.0));
}

#[test]
fn parents_stand_at_the_playground_pairs_beside_the_paths_and_two_alone_at_the_open_place() {
    let map = city(2);
    let park = map.park_layout(LARGE).expect("a park");
    let patch = clear_patch(park, Vec2::new(40.0, 10.0));
    let count = |playground: bool, runs: bool, place: bool, lots: f64| {
        let only = |is: bool| if is { vec![patch] } else { Vec::new() };
        let grounds = Grounds {
            playground: only(playground),
            runs: only(runs),
            place: only(place),
        };
        let (mut taken, mut stood) = (Vec::new(), Vec::new());
        stand_the_others(
            &mut Random::new(3),
            park,
            &grounds,
            5,
            lots,
            &mut taken,
            &mut stood,
        );
        stood.len()
    };
    assert_eq!(count(true, false, false, 1.0), 1);
    assert_eq!(count(true, false, false, 2.0), 2);
    assert_eq!(count(false, true, false, 1.0), 4);
    assert_eq!(count(false, false, true, 1.0), 2);

    // The open place is as wide round the meeting of the paths as its kind.
    let grounds = Grounds::of(park);
    let kind = ParkPaths::PLACES
        .iter()
        .find(|(name, _)| *name == park.paths().place());
    let rim = kind.expect("the large park has an open place").1;
    assert_eq!(
        grounds.place,
        [Rect::at(park.paths().meets() - rim, rim * 2.0)]
    );
    assert_eq!(grounds.playground, [park.play_ground()]);
    assert!(!grounds.runs.is_empty());
}

#[test]
fn the_grown_ups_are_rounded_from_the_lawn_and_the_odd_one_sits() {
    for (lots, adults, sits) in [(1.1, 3, 2), (1.2, 4, 2), (2.34, 7, 4)] {
        let (mut most, mut seen) = (0, 0);
        for seed in 0..12 {
            let map = city(seed);
            let furniture = map.park_furniture(LARGE).expect("its things");
            let park = Park {
                city_seed: seed,
                block: LARGE,
                park: map.park_layout(LARGE).expect("a park"),
                furniture,
                lots,
                playground: None,
            };
            let (all, sitting) = grown(&park.people(&[]));
            assert_eq!(sitting, sits.min(furniture.benches().len()), "lots {lots}");
            seen = seen.max(sitting);
            most = most.max(all);
        }
        assert_eq!((most, seen), (adults, sits), "lots {lots}");
    }
}

#[test]
fn grown_ups_and_children_wear_many_coats() {
    let (mut grown_ups, mut children) = (BTreeSet::new(), BTreeSet::new());
    for (_, _, there) in parks() {
        for one in there {
            let coat = format!("{:?}", one.coat);
            if is_a_child(&one) {
                children.insert(coat);
            } else {
                grown_ups.insert(coat);
            }
        }
    }
    assert!(grown_ups.len() > 4 && children.len() > 4);
}

#[test]
fn who_is_placed_on_no_ground_at_all_is_nobody() {
    let map = city(1);
    let mut layout = BlockLayout::new();
    layout.carve_open_ground(CellRect::default());
    assert!(placed(&map, SMALL, &layout, &[]).is_empty());
}
