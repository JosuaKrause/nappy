//! Both lesson walks laid on streets drawn by hand, with the ground the generator sets aside for them: which sidewalk her line
//! keeps to, what opens onto a walk, what is kept for it, and the branch of a day's tree that is the walk.

use super::*;
use crate::drawn::{lay_a_park, on, painted, streets, wall_off};
use crate::{LaidWalks, routes_for_day};
use base::BlockPurpose;
use facts::{BlockLayout, BlockPlan, CityDraft, Today, TutorialGround};
use ports::LessonRoutes;
use rows::{
    day_spec::TutorialWalk,
    tutorial_lessons::{NamedMouth, Slot, layout_for},
};

const HOME: Cell = Cell::new(5, 5);
/// Every way the ground can lie: which way along her street she sets off, and which way the walk then turns.
const LIES: [(bool, bool); 4] = [(true, true), (true, false), (false, true), (false, false)];

/// Streets with the walks' two parks and one more in a corner, for the other branches of a tree.
fn drawn(east: bool, south: bool) -> CityDraft {
    drawn_with(east, south, &[Cell::ZERO])
}

fn drawn_with(east: bool, south: bool, more_parks: &[Cell]) -> CityDraft {
    let mut draft = streets(if east { 2 } else { 9 }, HOME);
    let ground = TutorialGround::new(east, south, HOME, draft.laid().lattice());
    let parks = ground.park_blocks().into_iter();
    for park in parks.chain(more_parks.iter().copied()) {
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

/// The walk is the ground's: its streets and junctions in her order and its park, with the street at her door leading to
/// the first junction and the last junction a corner of the park.
#[test]
fn the_walk_is_read_from_the_ground_laid_for_it() {
    with_both(|map, _, first, second| {
        for (route, walk) in [first, second].into_iter().zip(walks_of(map)) {
            let laid = route.found();
            assert_eq!(laid.junctions, walk.junctions());
            assert_eq!(laid.lesson_streets, walk.lesson_street_keys());
            assert_eq!(laid.park_block, walk.park_block());
            assert_eq!(laid.park_street, Some(walk.park_street_key()));
            let home = map.home_street();
            assert_eq!(laid.doorstep_street, home.key());
            assert!([home.a(), home.b()].contains(&laid.junctions[0]));
            let last = *laid.junctions.last().expect("a walk has junctions");
            let apart = last - laid.park_block;
            assert!((0..=1).contains(&apart.x) && (0..=1).contains(&apart.y));
        }
        assert_eq!(first.found().lesson_streets.len(), 4);
        assert_eq!(second.found().lesson_streets.len(), 5);
    });
}

/// A walk touches its park at its end and nowhere before it, and no street of it runs beside a park: the end is one cell of
/// the park's own street, beside the last box.
#[test]
fn a_walk_touches_a_park_at_its_end_cell_alone() {
    with_both(|map, _, first, second| {
        let parks = [first, second].map(|route| {
            map.calm_edge(route.park_block())
                .expect("a park has an edge")
        });
        for route in [first, second] {
            let laid = route.found();
            for key in &laid.lesson_streets {
                let street = map.street_network().by_key(*key).expect("a street");
                for tile in street.tile_rect().cells() {
                    assert!(parks.iter().all(|park| !park.touches(tile)), "{key:?}");
                }
            }
            let end = laid.units.last().expect("a walk").rect;
            assert_eq!(end.size, Cell::new(2, 2));
            let last = *laid.junctions.last().expect("a walk has junctions");
            assert!(map.lattice().box_rect(last).grow(2).encloses(end));
        }
    });
}

/// The second walk passes the first park's street as well as its own: both are left open, each with the box at its far
/// end, and what meets those far boxes opens onto the walk too.
#[test]
fn a_street_left_open_is_left_with_its_far_box_and_the_mouths_that_meet_it() {
    with_both(|map, _, first, second| {
        let laid = second.found();
        let street = |key: StreetId| map.street_network().by_key(key).expect("a street");
        let own = street(laid.park_street.expect("a park's street"));
        let spur = street(first.found().park_street.expect("a park's street"));
        let far = |of: &Segment| {
            if laid.junctions.contains(&of.a()) {
                of.b()
            } else {
                of.a()
            }
        };
        let left = [own, spur]
            .into_iter()
            .flat_map(|of| [of.tile_rect(), map.lattice().box_rect(far(of))]);
        assert_eq!(laid.left_open, left.collect::<Vec<_>>());
        for of in [own, spur] {
            let junction = far(of);
            for arm in map.street_network().at_junction(junction) {
                let is_own = laid.lesson_streets.contains(&arm.key())
                    || [own.key(), spur.key()].contains(&arm.key());
                let mouth = LessonMouth {
                    street: arm.key(),
                    opens_at_a: arm.a() == junction,
                };
                assert_eq!(laid.side_street_mouths.contains(&mouth), !is_own);
            }
        }
    });
}

/// No other branch may use the walk's streets or what it leaves open, its first box excepted, where she may still turn off;
/// the second walk keeps its own park and not the one of the day before.
#[test]
fn a_walks_streets_are_kept_and_its_first_box_is_not() {
    with_both(|map, _, first, second| {
        for route in [first, second] {
            let laid = route.found();
            let streets = laid.lesson_streets.iter().map(|key| {
                let street = map.street_network().by_key(*key).expect("a street");
                street.tile_rect()
            });
            for rect in streets.chain(laid.left_open.iter().copied()) {
                assert!(rect.cells().all(|tile| laid.kept_ground.has(&tile)));
            }
            let first_box = map.lattice().box_rect(laid.junctions[0]);
            assert!(!first_box.cells().any(|tile| laid.kept_ground.has(&tile)));
        }
        let kept = &second.found().kept_ground;
        assert!(kept.has(&second.found().park_rect.center()));
        assert!(!kept.has(&first.found().park_rect.center()));
    });
}

/// The lessons and the rows are the layout's, by the number of the street on the walk. A walk of five streets under the
/// first day's layout leaves its fifth without a lesson.
#[test]
fn the_lessons_stand_on_the_streets_the_layout_names() {
    with_both(|map, today, first, second| {
        for (route, which) in [(first, TutorialWalk::First), (second, TutorialWalk::Second)] {
            let layout = layout_for(which);
            let named: Vec<(Lesson, i64)> = LESSONS
                .into_iter()
                .map(|lesson| (lesson, layout.street_of(lesson)))
                .filter(|(_, street)| *street >= 0)
                .collect();
            let laid = route.found();
            assert!(!named.is_empty());
            assert_eq!(
                laid.lessons
                    .iter()
                    .map(|(of, at)| (*of, *at))
                    .collect::<Vec<_>>(),
                named
            );
            let slots = |of: &[Slot]| {
                of.iter()
                    .map(|slot| (slot.row_id(), slot.street(), slot.sidewalk(), slot.from()))
                    .collect::<Vec<_>>()
            };
            assert_eq!(slots(&laid.slots), slots(layout.slots()));
        }
        let layout = layout_for(TutorialWalk::First);
        let longer = lesson_route(on(map, today), &walks_of(map)[1], &layout).expect("it stands");
        let lessons = &longer.found().lessons;
        assert_eq!(lessons.get(&Lesson::TimingTheYeller), Some(&3));
        assert!(lessons.iter().all(|(_, street)| *street < 4));
    });
}

/// The turn she is told of: the two corners past the crossing street, the near ends of the sidewalks straight on, and as
/// ground past it the street she takes with everything after it.
#[test]
fn the_bend_names_the_far_corners_and_the_sidewalks_straight_on() {
    with_both(|map, _, first, _| {
        let laid = first.found();
        let bend = laid.bend.as_ref().expect("the first walk turns");
        let at = laid
            .junctions
            .windows(3)
            .position(|at| at[1] - at[0] != at[2] - at[1])
            .expect("the walk turns");
        let junction = laid.junctions[at + 1];
        assert_eq!(bend.came, junction - laid.junctions[at]);
        assert_eq!(bend.way_on, laid.junctions[at + 2] - junction);
        let straight_on = map
            .street_network()
            .at_junction(junction)
            .into_iter()
            .find(|arm| arm.other_end(junction) - junction == bend.came)
            .expect("a street straight on");
        let middle = map.lattice().box_rect(junction).center();
        let past = |rect: CellRect| {
            let apart = rect.center() - middle;
            apart.x * bend.came.x + apart.y * bend.came.y > 0
        };
        assert_eq!(bend.corners.len(), 2);
        assert!(bend.corners.iter().all(|corner| past(*corner)));
        for ahead in &bend.ahead {
            assert!(straight_on.tile_rect().encloses(*ahead) && ahead.has_area());
        }
        let taken = laid.lesson_streets[at + 1];
        let taken = map.street_network().by_key(taken).expect("a street");
        assert_eq!(
            bend.ground,
            [map.lattice().box_rect(junction), taken.tile_rect()]
        );
        assert!(bend.is_past(taken.tile_rect().center()));
        assert!(bend.is_past(laid.park_rect.center()));
        assert!(!bend.is_past(middle) && !bend.is_past(straight_on.tile_rect().center()));
    });
}

/// A picture is named for the street straight on at a junction of the walk. At the first junction, past the walk's end and
/// where the walk itself goes straight on, there is none to name.
#[test]
fn no_mouth_is_named_where_the_walk_has_no_side_street_straight_on() {
    with_both(|map, today, _, _| {
        let walk = &walks_of(map)[1];
        let named_at = |at: i64| {
            let layout = Layout::new(&OrderedMap::new(), &[], &[NamedMouth::new(at, "a_picture")]);
            let route = lesson_route(on(map, today), walk, &layout).expect("it stands");
            route.found().named_mouths.len()
        };
        let junctions = walk.junctions();
        let straight = junctions
            .windows(3)
            .position(|at| at[1] - at[0] == at[2] - at[1])
            .expect("the walk goes straight on somewhere") as i64;
        assert_eq!(named_at(1), 1);
        assert_eq!(named_at(straight + 1), 0);
        assert_eq!(named_at(0), 0);
        assert_eq!(named_at(junctions.len() as i64), 0);
        assert_eq!(named_at(-1), 0);
    });
}

/// The generator refuses a city on which the walk past the closed park reaches no other calm ground: with the walks' two
/// parks alone, the second walk, which shuts the first park, reaches none, and the first reaches the second.
#[test]
fn a_second_area_is_reached_only_where_one_stands_past_the_walk() {
    for (east, south) in LIES {
        for (parks, second_reaches) in [(&[Cell::ZERO][..], true), (&[], false)] {
            let map = drawn_with(east, south, parks).finish();
            let today = painted(&map, 1, &[]);
            let now = on(&map, &today);
            let laid = LaidWalks::on(now);
            let reaches = |walk| {
                let route = laid.route_for(walk).expect("a walk");
                route.reaches_a_second_area(now)
            };
            assert!(reaches(TutorialWalk::First));
            assert_eq!(reaches(TutorialWalk::Second), second_reaches);
        }
    }
}

/// An alley that opens onto a walk is listed with the mouth that does. One whose ground the day does not paint as an
/// alley, as a block that changed its purpose can leave it, is none.
#[test]
fn the_alleys_opening_onto_a_walk_are_those_still_alleys() {
    for is_still_one in [true, false] {
        let mut draft = drawn(true, true);
        let walk = &walks_of(draft.laid())[0];
        let network = draft.laid().street_network();
        let street = *network
            .by_key(walk.lesson_street_keys()[0])
            .expect("a street");
        // Across the block above or left of the street, so that the alley's far mouth, at its lower or right end, is the one
        // on this street.
        let step = if street.is_horizontal() {
            Cell::UP
        } else {
            Cell::LEFT
        };
        let block = street.a() + step;
        let lot = draft.laid().lattice().block_rect(block);
        let alley = if street.is_horizontal() {
            CellRect::new(lot.position.x + 4, lot.position.y, 2, lot.size.y)
        } else {
            CellRect::new(lot.position.x, lot.position.y + 4, lot.size.x, 2)
        };
        draft.fill_rect(alley, TileType::Alley);
        draft.add_alley(alley);
        // A dawn paints a block over and then what its own layout holds.
        if is_still_one {
            let mut layout = BlockLayout::new();
            layout.carve_passage(alley);
            draft.plan_block(block, BlockPlan::of(BlockPurpose::Residential));
            draft.carve_block(block, layout);
        }
        let map = draft.finish();
        let today = painted(&map, 1, &[]);
        let laid = LaidWalks::on(on(&map, &today));
        let first = laid.route_for(TutorialWalk::First).expect("a walk");
        let mouth = AlleyMouth {
            alley,
            at_start: false,
        };
        assert_eq!(first.found().alley_mouths.contains(&mouth), is_still_one);
    }
}
