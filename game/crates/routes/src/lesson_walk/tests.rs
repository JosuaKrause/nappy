//! Both lesson walks laid on streets drawn by hand, with the ground the generator sets aside for them: which sidewalk her line
//! keeps to, what opens onto a walk, what is kept for it, and the branch of a day's tree that is the walk.

use super::*;
use crate::drawn::{lay_a_park, on, painted, streets, wall_off};
use crate::{LaidWalks, routes_for_day};
use facts::{CityDraft, Today, TutorialGround};
use ports::LessonRoutes;
use rows::{day_spec::TutorialWalk, tutorial_lessons::layout_for};

const HOME: Cell = Cell::new(5, 5);
/// Every way the ground can lie: which way along her street she sets off, and which way the walk then turns.
const LIES: [(bool, bool); 4] = [(true, true), (true, false), (false, true), (false, false)];

/// Streets with the walks' two parks and one more in a corner, for the other branches of a tree.
fn drawn(east: bool, south: bool) -> CityDraft {
    let mut draft = streets(if east { 2 } else { 9 }, HOME);
    let ground = TutorialGround::new(east, south, HOME, draft.laid().lattice());
    for park in ground.park_blocks().into_iter().chain([Cell::ZERO]) {
        lay_a_park(&mut draft, CellRect::at(park, Cell::new(1, 1)));
    }
    draft.lay_tutorial(ground);
    draft
}

fn with_both(each: impl Fn(&CityMap, &Today, &TutorialRoute, &TutorialRoute)) {
    for (east, south) in LIES {
        let map = drawn(east, south).finish();
        let today = painted(&map, 1, &[]);
        let laid = LaidWalks::on(on(&map, &today));
        let of = |walk| laid.route_for(walk).expect("the ground has both walks");
        each(
            &map,
            &today,
            of(TutorialWalk::First),
            of(TutorialWalk::Second),
        );
    }
}

fn walks_of(map: &CityMap) -> Vec<LessonWalk> {
    map.tutorial_ground().expect("the ground is laid").walks()
}

#[test]
fn the_second_walk_is_the_first_as_far_as_its_park_and_leaves_that_parks_street_open() {
    with_both(|map, _, first, second| {
        let (first, second) = (first.found(), second.found());
        let shared = first.lesson_streets.len();
        assert!(second.lesson_streets.len() > first.lesson_streets.len() - 1);
        let common = first.lesson_streets.iter().zip(&second.lesson_streets);
        assert_eq!(
            common.filter(|(one, other)| one == other).count(),
            shared.min(second.lesson_streets.len() - 1)
        );
        assert_eq!(second.remembered_park, first.park_rect);
        assert!(!first.remembered_park.has_area());
        assert_eq!(second.also_open, Vec::from_iter(first.park_street));
        for laid in [first, second] {
            assert_eq!(laid.junctions.len(), laid.lesson_streets.len() + 1);
            assert_eq!(laid.park_rect, map.lattice().block_rect(laid.park_block));
        }
    });
}

/// Where a lesson takes the sidewalk she comes by, the line goes on across from it: she comes to the street on one side
/// of it and walks it on the other.
#[test]
fn the_line_crosses_every_street_whose_lesson_shuts_the_sidewalk_she_comes_by() {
    with_both(|map, _, first, second| {
        for (route, which) in [(first, TutorialWalk::First), (second, TutorialWalk::Second)] {
            let laid = route.found();
            let layout = layout_for(which);
            let mut crossed = 0;
            for (index, key) in laid.lesson_streets.iter().enumerate() {
                if !layout.is_crossed_onto(index as i64) {
                    continue;
                }
                crossed += 1;
                let street = map.street_network().by_key(*key).expect("a street");
                let junction = laid.junctions[index];
                let arriving = match index.checked_sub(1) {
                    Some(before) => {
                        let key = laid.lesson_streets[before];
                        let before_it = map.street_network().by_key(key).expect("a street");
                        before_it.corner_at(laid.sides[before], junction)
                    }
                    None => map
                        .home_street()
                        .corner_at(map.side_of_the_door(map.home_street()), junction),
                };
                let leaving = street.corner_at(laid.sides[index], junction);
                let across = leaving - arriving;
                let changes_side = if street.is_horizontal() {
                    across.y
                } else {
                    across.x
                };
                assert_ne!(changes_side, 0, "street {index}");
            }
            assert!(crossed > 0);
        }
    });
}

#[test]
fn the_second_walk_passes_the_first_park_on_the_far_side() {
    with_both(|map, today, _, second| {
        // Without its lessons too, whose vans would send her across by themselves.
        let none = Layout::new(&OrderedMap::new(), &[], &[]);
        let bare = lesson_route(on(map, today), &walks_of(map)[1], &none).expect("it stands");
        passes_on_the_far_side(map, second);
        passes_on_the_far_side(map, &bare);
    });
}

fn passes_on_the_far_side(map: &CityMap, second: &TutorialRoute) {
    let park = second.remembered_park();
    let round_it = map.lattice().with_the_streets_round(park);
    let laid = second.found();
    let mut passed = 0;
    for (key, arrives_at) in laid.lesson_streets.iter().zip(&laid.junctions[1..]) {
        if !round_it.intersects(map.lattice().box_rect(*arrives_at)) {
            continue;
        }
        passed += 1;
        let street = map.street_network().by_key(*key).expect("a street");
        let away = |walked: CellRect| {
            let apart = walked.center() - park.center();
            if street.is_horizontal() {
                apart.y.abs()
            } else {
                apart.x.abs()
            }
        };
        assert!(away(second.line_sidewalk(street)) > away(second.far_sidewalk(street)));
    }
    assert!(passed > 0);
}

#[test]
fn the_units_run_from_her_step_to_the_park_and_count_on_without_a_gap() {
    with_both(|map, _, first, second| {
        for laid in [first.found(), second.found()] {
            assert_eq!(laid.units[0].rect, map.home_tile_rect());
            assert_eq!(
                (laid.units[0].starts_after, laid.units[1].starts_after),
                (0, 0)
            );
            for pair in laid.units[1..].windows(2) {
                let long = if pair[0].step.x != 0 {
                    pair[0].rect.size.x
                } else {
                    pair[0].rect.size.y
                };
                let steps = if pair[0].is_street {
                    i64::from(long)
                } else {
                    1
                };
                assert_eq!(pair[1].starts_after - pair[0].starts_after, steps);
            }
            let end = laid.units.last().expect("a walk").rect;
            let edge = map.calm_edge(laid.park_block).expect("an edge");
            assert!(end.cells().all(|tile| edge.touches(tile)));
            let along = map
                .street_network()
                .by_key(laid.park_street.expect("a street"));
            assert!(along.expect("a street").tile_rect().encloses(end));
        }
    });
}

/// Every street of the city that meets a walk past its first street opens onto it, but the walk's own and those it leaves open.
#[test]
fn what_opens_onto_a_walk_is_every_other_street_that_meets_it() {
    with_both(|map, _, first, second| {
        for laid in [first.found(), second.found()] {
            let mouths = &laid.side_street_mouths;
            assert!(!mouths.is_empty());
            for junction in &laid.junctions[1..] {
                for arm in map.street_network().at_junction(*junction) {
                    let is_own = laid.lesson_streets.contains(&arm.key())
                        || laid.also_open.contains(&arm.key())
                        || laid.park_street == Some(arm.key());
                    let mouth = LessonMouth {
                        street: arm.key(),
                        opens_at_a: arm.a() == *junction,
                    };
                    assert_eq!(mouths.contains(&mouth), !is_own);
                }
            }
        }
    });
}

#[test]
fn the_ground_kept_is_the_walk_past_her_street_the_park_and_the_near_half_of_a_side_street() {
    with_both(|map, _, first, _| {
        let laid = first.found();
        let kept = &laid.kept_ground;
        let is_kept = |rect: CellRect| rect.cells().filter(|tile| kept.has(tile)).count();
        let whole = |rect: CellRect| rect.area() as usize;
        assert_eq!(is_kept(laid.park_rect), whole(laid.park_rect));
        assert_eq!(is_kept(map.home_street().tile_rect()), 0);
        for junction in &laid.junctions[1..] {
            let ground = map.lattice().box_rect(*junction);
            assert_eq!(is_kept(ground), whole(ground));
        }
        let side_street = laid.side_street_mouths.iter().find(|mouth| {
            laid.side_street_mouths
                .iter()
                .filter(|other| other.street == mouth.street)
                .count()
                == 1
        });
        let mouth = side_street.expect("a side street with one mouth");
        let street = map.street_network().by_key(mouth.street).expect("a street");
        assert_eq!(is_kept(street.tile_rect()), whole(street.tile_rect()) / 2);
        assert!(
            street
                .mouth_rect(mouth.opens_at_a)
                .cells()
                .all(|tile| kept.has(&tile))
        );
        assert!(
            !street
                .mouth_rect(!mouth.opens_at_a)
                .cells()
                .any(|tile| kept.has(&tile))
        );
    });
}

#[test]
fn she_is_told_to_turn_on_the_first_walk_alone_and_where_a_street_goes_straight_on() {
    with_both(|_, _, first, second| {
        let bend = first.bend().expect("the first walk turns");
        assert_ne!(bend.came_by(), bend.way_on());
        assert_eq!(bend.sidewalks_ahead().len(), 2);
        assert!(second.bend().is_none());
    });
    let mut draft = drawn(true, true);
    let laid = LaidWalks::on(on(draft.laid(), &painted(draft.laid(), 1, &[])));
    let first = laid
        .route_for(TutorialWalk::First)
        .expect("a walk")
        .found()
        .clone();
    let at = first
        .junctions
        .windows(3)
        .find(|at| at[1] - at[0] != at[2] - at[1]);
    let at = at.expect("the walk turns");
    let straight_on = draft.laid().street_network().at_junction(at[1]).into_iter();
    let straight_on = straight_on
        .map(|arm| (arm, arm.other_end(at[1])))
        .find(|(_, end)| *end - at[1] == at[1] - at[0]);
    let (arm, _) = straight_on.expect("a street goes straight on");
    wall_off(&mut draft, arm.key(), arm.a() == at[1]);
    let map = draft.finish();
    let laid = LaidWalks::on(on(&map, &painted(&map, 1, &[])));
    assert!(
        laid.route_for(TutorialWalk::First)
            .expect("a walk")
            .bend()
            .is_none()
    );
}

#[test]
fn a_named_mouth_is_the_street_straight_on_at_its_junction() {
    with_both(|map, _, _, second| {
        let laid = second.found();
        assert_eq!(laid.named_mouths.len(), 1);
        for (street, opens_at_a) in laid.named_mouths.keys() {
            let arm = map.street_network().by_key(*street).expect("a street");
            let near = if *opens_at_a { arm.a() } else { arm.b() };
            let at = laid
                .junctions
                .iter()
                .position(|junction| *junction == near)
                .expect("on the walk");
            assert_eq!(arm.other_end(near) - near, near - laid.junctions[at - 1]);
        }
    });
}

/// The generator refuses a city by it: a street or a park of a walk that is not there leaves that walk out and no other.
#[test]
fn a_walk_whose_ground_does_not_stand_is_none() {
    let plain = streets(2, HOME).finish();
    let laid = LaidWalks::on(on(&plain, &painted(&plain, 1, &[])));
    assert!(laid.walks().first.is_none() && laid.walks().second.is_none());

    let mut draft = drawn(true, true);
    let second_parks_street = walks_of(draft.laid())[1].park_street_key();
    draft.mark_street_absent(second_parks_street);
    let map = draft.finish();
    let laid = LaidWalks::on(on(&map, &painted(&map, 1, &[])));
    assert!(laid.route_for(TutorialWalk::First).is_some());
    assert!(laid.route_for(TutorialWalk::Second).is_none());

    let mut draft = drawn(true, true);
    let first_street = walks_of(draft.laid())[0].lesson_street_keys()[0];
    draft.mark_street_absent(first_street);
    let map = draft.finish();
    let laid = LaidWalks::on(on(&map, &painted(&map, 1, &[])));
    assert!(laid.walks().first.is_none() && laid.walks().second.is_none());
}

#[test]
fn the_generators_check_is_answered_without_lessons() {
    with_both(|map, today, first, _| {
        let none = Layout::new(&OrderedMap::new(), &[], &[]);
        let bare = lesson_route(on(map, today), &walks_of(map)[0], &none).expect("it stands");
        assert_eq!(bare.found().lesson_streets, first.found().lesson_streets);
        assert_eq!(bare.kept_ground(), first.kept_ground());
        assert!(bare.found().lessons.is_empty() && bare.lesson_slots().is_empty());
        assert!(bare.reaches_a_second_area(on(map, today)));
    });
}

/// The walk is the branch of its park, on the sidewalks of her line, and no other branch comes onto its ground.
#[test]
fn the_days_tree_has_the_walk_as_its_parks_only_route_and_nothing_else_on_its_ground() {
    with_both(|map, today, first, _| {
        let tree = routes_for_day(on(map, today), 1, Some(first));
        let tile_of = |cell: &Cell| map.route_cells().rect_of(*cell).position;
        let mut others = 0;
        for branch in tree.branches() {
            if branch.area == first.park_block() {
                assert_eq!(branch.routes.len(), 1);
                assert!(
                    branch.routes[0]
                        .iter()
                        .all(|cell| first.line_ground().has(&tile_of(cell)))
                );
            } else {
                others += 1;
                let ground = branch.routes.iter().flatten();
                assert!(
                    !ground
                        .into_iter()
                        .any(|cell| first.kept_ground().has(&tile_of(cell)))
                );
            }
        }
        assert!(others > 0, "no other branch grew");
    });
}

#[test]
fn a_walk_whose_park_is_used_up_is_no_branch() {
    let map = drawn(true, true).finish();
    let today = painted(&map, 1, &[]);
    let laid = LaidWalks::on(on(&map, &today));
    let first = laid.route_for(TutorialWalk::First).expect("a walk");
    let used = painted(&map, 1, &[first.park_block()]);
    assert_eq!(used.shut_calm(), [first.park_block()]);
    let tree = routes_for_day(on(&map, &used), 1, Some(first));
    assert!(!tree.branches().is_empty());
    assert!(
        tree.branches()
            .iter()
            .all(|branch| branch.area != first.park_block())
    );
}
