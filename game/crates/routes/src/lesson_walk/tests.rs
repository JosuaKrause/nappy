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
            // Her door is in the south front of her block, so she steps down onto her street.
            assert_eq!(laid.units[0].step, Cell::DOWN);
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
            // Every piece up to the last box points on to the next. The last box and the end cell point nowhere.
            let pointing = laid.units.len() - 2;
            assert!(
                laid.units[pointing..]
                    .iter()
                    .all(|unit| unit.step == Cell::ZERO)
            );
            for pair in laid.units[..=pointing].windows(2) {
                let on = pair[1].rect.center() - pair[0].rect.center();
                let step = pair[0].step;
                assert_eq!(step.x.abs() + step.y.abs(), 1);
                assert!(on.x * step.x + on.y * step.y > 0, "{:?}", pair[0]);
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

/// The first walk with none of the ways off it shut that its lessons name besides.
fn first_with_nothing_named(map: &CityMap, today: &Today) -> TutorialRoute {
    let layout = layout_for(TutorialWalk::First).shutting(&[]);
    lesson_route(on(map, today), &walks_of(map)[0], &layout).expect("it stands")
}

/// Every street of the city that meets a walk past its first street opens onto it, but the walk's own and those it leaves open.
#[test]
fn what_opens_onto_a_walk_is_every_other_street_that_meets_it() {
    with_both(|map, today, _, second| {
        let first = first_with_nothing_named(map, today);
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
        let nothing_named = first_with_nothing_named(map, today);
        assert_eq!(bare.kept_ground(), nothing_named.kept_ground());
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
                // The walk ends there as every route ends at its park.
                assert!(tree.end_tiles().has(&tile_of(&branch.routes[0][0])));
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
        // The two lists go by the sidewalk: each corner is at the near end of its own strip of ground straight on.
        let near_end = straight_on.mouth_rect(straight_on.a() == junction);
        for (corner, ahead) in bend.corners.iter().zip(&bend.ahead) {
            assert!(ahead.intersects(near_end));
            if straight_on.is_horizontal() {
                assert!(ahead.has_cell(Cell::new(ahead.position.x, corner.center().y)));
            } else {
                assert!(ahead.has_cell(Cell::new(corner.center().x, ahead.position.y)));
            }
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

/// Her line may cross a street's mouth only where there is a street: where the one straight up from the walk's first junction
/// is a dead end and the walk turns down, there is nothing to cross, and the second walk's line starts on the other sidewalk
/// of its first street than it would with that street there.
#[test]
fn a_dead_end_beside_the_walk_costs_her_line_no_crossing() {
    for east in [true, false] {
        for (is_gone, first_side) in [(false, 1), (true, 0)] {
            let mut draft = drawn(east, true);
            let junction = walks_of(draft.laid())[1].junctions()[0];
            let arms = draft.laid().street_network().at_junction(junction);
            let up = arms
                .into_iter()
                .find(|arm| arm.other_end(junction) - junction == Cell::UP)
                .expect("a street up from it");
            if is_gone {
                wall_off(&mut draft, up.key(), up.a() != junction);
            }
            let map = draft.finish();
            let laid = LaidWalks::on(on(&map, &painted(&map, 1, &[])));
            let second = laid.route_for(TutorialWalk::Second).expect("a walk");
            assert_eq!(second.found().sides[0], first_side, "{east} {is_gone}");
        }
    }
}

/// A side street's seal stands on the half at its mouth, whether the street runs across the screen or up it.
#[test]
fn the_near_half_of_a_street_is_the_half_at_that_end() {
    let map = streets(9, HOME).finish();
    for street in map.street_network().at_junction(Cell::new(3, 3)) {
        let whole = street.tile_rect();
        for at_a in [true, false] {
            let half = near_half_of(&street, at_a);
            assert!(whole.encloses(half));
            assert_eq!(half.area() * 2, whole.area());
            assert!(half.encloses(street.mouth_rect(at_a)));
            assert!(!half.intersects(street.mouth_rect(!at_a)));
        }
    }
}

/// The step out of her door leads toward the street, on whichever side of it the street lies.
#[test]
fn her_step_leads_from_her_door_to_the_street_beside_it() {
    let step = CellRect::new(10, 10, 2, 2);
    for (street, way) in [
        (CellRect::new(4, 12, 20, 6), Cell::DOWN),
        (CellRect::new(4, 4, 20, 6), Cell::UP),
        (CellRect::new(12, 4, 6, 20), Cell::RIGHT),
        (CellRect::new(4, 4, 6, 20), Cell::LEFT),
    ] {
        assert_eq!(step_toward(street, step), way);
    }
}

/// Another calm area may lie beside a street of the walk. The walk is laid ground and is walked all the same, being let
/// onto the streets beside parks, and no other branch is: away from the walk, none runs beside any calm area.
#[test]
fn only_the_walk_itself_goes_beside_a_park() {
    for (east, south) in LIES {
        let mut draft = drawn(east, south);
        let walk = &walks_of(draft.laid())[1];
        let network = draft.laid().street_network();
        let key = walk.lesson_street_keys()[1];
        let street = *network.by_key(key).expect("a street");
        // The block across the street from the sidewalk her line takes, so that the walk goes by on the far side of it.
        let bare = draft.laid().clone();
        let before = LaidWalks::on(on(&bare, &painted(&bare, 1, &[])));
        let line_side = before
            .route_for(TutorialWalk::Second)
            .expect("a walk")
            .found()
            .sides[1];
        let beside = if line_side == 1 {
            let step = if street.is_horizontal() {
                Cell::UP
            } else {
                Cell::LEFT
            };
            street.a() + step
        } else {
            street.a()
        };
        lay_a_park(&mut draft, CellRect::at(beside, Cell::new(1, 1)));
        let map = draft.finish();
        let today = painted(&map, 1, &[]);
        let now = on(&map, &today);
        let laid = LaidWalks::on(now);
        let second = laid.route_for(TutorialWalk::Second).expect("a walk");
        let tree = routes_for_day(now, 2, Some(second));
        let tile_of = |cell: &Cell| map.route_cells().rect_of(*cell).position;
        let branches = tree.branches();
        let taught = branches
            .iter()
            .find(|branch| branch.area == second.park_block())
            .expect("the walk's park has its branch");
        assert_eq!(taught.routes.len(), 1, "{east} {south}");
        let line = second.line_ground();
        let walked = &taught.routes[0];
        assert!(walked.iter().all(|cell| line.has(&tile_of(cell))));
        assert!(branches.iter().any(|branch| branch.area == beside));
        let areas = now.calm_areas();
        let edges = areas.iter().filter_map(|area| map.calm_edge(area.block));
        let beside_parks: Vec<StreetId> = edges.flat_map(|edge| edge.streets().to_vec()).collect();
        let others = branches.iter().filter(|branch| branch.area != taught.area);
        for cell in others
            .flat_map(|branch| &branch.routes)
            .flat_map(|route| &route[1..])
        {
            let street = map.street_network().segment_containing(tile_of(cell));
            let runs_beside = street.is_some_and(|street| beside_parks.contains(&street.key()));
            assert!(walked.contains(cell) || !runs_beside, "{cell:?}");
        }
        // And its own park's way does not join the walk where that runs along the park, on either sidewalk.
        let own = map.calm_edge(beside).expect("a park has an edge");
        for branch in branches.iter().filter(|branch| branch.area == beside) {
            for cell in branch.routes.iter().flat_map(|route| &route[1..]) {
                let street = map.street_network().segment_containing(tile_of(cell));
                assert!(!street.is_some_and(|street| own.streets().contains(&street.key())));
            }
        }
    }
}

/// Alleys are listed by every mouth of theirs that is on a lesson street, on a street left open or on the half of a side
/// street its seal stands on, and by no other: the upper or left mouth of an alley before its other one.
#[test]
fn an_alley_is_listed_by_each_mouth_that_is_on_the_walks_ground() {
    let mut draft = streets(9, HOME);
    let lattice = draft.laid().lattice().clone();
    // An alley across `block`, up the screen `along` tiles from its left, or across it `along` tiles from its top.
    let across = |block: Cell, runs_up: bool, along: i32| {
        let lot = lattice.block_rect(block);
        if runs_up {
            CellRect::new(lot.position.x + along, lot.position.y, 2, lot.size.y)
        } else {
            CellRect::new(lot.position.x, lot.position.y + along, lot.size.x, 2)
        }
    };
    // Between two of her streets that run across the screen, and between two that run up it.
    let between_two = across(Cell::new(3, 3), true, 4);
    let between_two_more = across(Cell::new(7, 3), false, 4);
    // Above the street left open, and above the two halves of a side street.
    let above_the_open_one = across(Cell::new(3, 6), true, 4);
    let above_the_near_half = across(Cell::new(7, 6), true, 0);
    let above_the_far_half = across(Cell::new(8, 6), true, 8);
    for alley in [
        between_two,
        between_two_more,
        above_the_open_one,
        above_the_near_half,
        above_the_far_half,
    ] {
        let mut layout = BlockLayout::new();
        layout.carve_passage(alley);
        let block = lattice.block_of(alley.position);
        draft.plan_block(block, BlockPlan::of(BlockPurpose::Residential));
        draft.carve_block(block, layout);
        draft.fill_rect(alley, TileType::Alley);
        draft.add_alley(alley);
    }
    let map = draft.finish();
    let today = painted(&map, 1, &[]);
    let street = |x, y, runs_up| {
        let found = map
            .street_network()
            .by_key(crate::drawn::key(x, y, runs_up));
        found.expect("a street")
    };
    let none = Layout::new(&OrderedMap::new(), &[], &[]);
    let laying = Laying {
        city: on(&map, &today),
        map: &map,
        home: map.home_street(),
        streets: vec![
            street(3, 3, false),
            street(3, 4, false),
            street(7, 3, true),
            street(8, 3, true),
        ],
        junctions: Vec::new(),
        park_block: Cell::ZERO,
        park_rect: CellRect::default(),
        park_street: None,
        also_open: vec![street(3, 7, false)],
        remembered_park: CellRect::default(),
        layout: &none,
        shut: Vec::new(),
    };
    // Two side streets, one opening at its left end and one at its right, so that each alley is over one half.
    let sides = [(*street(7, 7, false), true), (*street(8, 7, false), true)];
    let mouth = |alley, at_start| AlleyMouth { alley, at_start };
    assert_eq!(
        laying.alley_mouths(&sides),
        [
            mouth(between_two, true),
            mouth(between_two, false),
            mouth(between_two_more, true),
            mouth(between_two_more, false),
            mouth(above_the_open_one, false),
            mouth(above_the_near_half, false),
        ]
    );
}

/// A side street the city does not have opens onto nothing.
#[test]
fn a_street_that_is_gone_opens_onto_no_walk() {
    let mut draft = drawn(true, true);
    let bare = draft.laid().clone();
    let laid = LaidWalks::on(on(&bare, &painted(&bare, 1, &[])));
    let walk = laid
        .route_for(TutorialWalk::Second)
        .expect("a walk")
        .found();
    let is_once = |mouth: &LessonMouth| {
        let all = walk.side_street_mouths.iter();
        all.filter(|other| other.street == mouth.street).count() == 1
    };
    let mouth = walk.side_street_mouths.iter().find(|mouth| is_once(mouth));
    let mouth = mouth.expect("a side street with one mouth");
    wall_off(&mut draft, mouth.street, !mouth.opens_at_a);
    let map = draft.finish();
    let laid = LaidWalks::on(on(&map, &painted(&map, 1, &[])));
    let found = laid
        .route_for(TutorialWalk::Second)
        .expect("a walk")
        .found();
    assert!(
        found
            .side_street_mouths
            .iter()
            .all(|other| other.street != mouth.street)
    );
    assert_eq!(
        found.side_street_mouths.len(),
        walk.side_street_mouths.len() - 1
    );
}

/// A day that teaches nothing has no walk of its own.
#[test]
fn a_day_with_no_lesson_walk_has_no_route() {
    let map = drawn(true, true).finish();
    let laid = LaidWalks::on(on(&map, &painted(&map, 1, &[])));
    assert!(laid.route_for(TutorialWalk::None).is_none());
}

/// The street between two junctions.
fn between(map: &CityMap, from: Cell, to: Cell) -> Segment {
    let mut streets = map.street_network().segments().iter();
    let is_it =
        |street: &&Segment| [from, to].contains(&street.a()) && [from, to].contains(&street.b());
    *streets.find(is_it).expect("a street")
}

fn opens(street: &Segment, from: Cell) -> LessonMouth {
    LessonMouth {
        street: street.key(),
        opens_at_a: street.a() == from,
    }
}

/// On the first day a mouth is shut wherever an arrow points into one: at the first corner the straight way to the park from
/// house to house and the street away from it on its sidewalks, the way over to the straight one from house to house where the
/// second van stands, and on along the park. The second walk shuts nothing it did not shut before.
#[test]
fn the_first_walk_shuts_the_straight_way_and_whatever_else_an_arrow_points_into() {
    with_both(|map, today, first, second| {
        let laid = first.found();
        let at = &laid.junctions;
        let bend = first.bend().expect("the first walk turns");
        let (came, turn) = (bend.came_by(), bend.way_on());
        let straight = between(map, at[0], at[0] + turn);
        let away = between(map, at[0], at[0] - turn);
        let over = between(map, at[2], at[2] - came);
        let along = between(map, at[4], at[4] + turn);
        let mouths = [
            (straight, at[0]),
            (away, at[0]),
            (over, at[2]),
            (along, at[4]),
        ];
        for (street, from) in &mouths {
            let mouth = opens(street, *from);
            let there = laid.side_street_mouths.iter().filter(|one| **one == mouth);
            assert_eq!(there.count(), 1, "{:?}", street.key());
        }
        let across: Vec<_> = laid.shut_across.keys().copied().collect();
        let of = |(street, from): &(Segment, Cell)| (street.key(), street.a() == *from);
        assert_eq!(across, [of(&mouths[0]), of(&mouths[2])]);

        let nothing_named = first_with_nothing_named(map, today);
        let before = nothing_named.found().side_street_mouths.len();
        assert_eq!(laid.side_street_mouths.len(), before + 3);
        assert!(second.shut_across().is_empty() && second.roads_out().is_empty());
    });
}

/// The straight way is the walk's to the park's corner, so that no other way of the day runs down it. The others leave by the
/// road of the street away from the park, between the things on its sidewalks.
#[test]
fn no_other_way_runs_down_the_straight_one_and_one_leaves_past_the_things_across_from_it() {
    with_both(|map, today, first, _| {
        let (at, turn) = (first.junctions(), first.bend().expect("it turns").way_on());
        let tree = routes_for_day(on(map, today), 1, Some(first));
        let mut from = at[0];
        for _ in 0..3 {
            let street = between(map, from, from + turn);
            let mut ground = street.tile_rect().cells();
            assert!(ground.all(|tile| first.kept_ground().has(&tile)));
            assert!(!tree.walks_the_street(&street), "{:?}", street.key());
            from += turn;
        }
        assert!(
            map.calm_edge(first.park_block())
                .expect("a park")
                .junctions()
                .contains(&from)
        );

        let away = between(map, at[0], at[0] - turn);
        let out = WayOff {
            street: &away,
            opens_at_a: away.a() == at[0],
            at: 0,
            with: ShutWith::AThingOnEachSidewalk,
        };
        let near = stretch_of(&out, 1);
        let bands = map
            .lattice()
            .sidewalk_bands(away.tile_rect(), away.is_horizontal());
        for tile in near.cells() {
            let is_road = !bands.iter().any(|band| band.has_cell(tile));
            assert_eq!(first.roads_out().has(&tile), is_road);
            assert_eq!(first.kept_ground().has(&tile), !is_road);
            assert!(
                is_road || !tree.carries_a_route(tile),
                "a way on the sidewalk {tile:?}"
            );
        }
        for tile in away
            .tile_rect()
            .cells()
            .filter(|tile| tree.carries_a_route(*tile))
        {
            let is_a_sidewalk = bands.iter().any(|band| band.has_cell(tile));
            assert!(
                is_a_sidewalk || first.roads_out().has(&tile),
                "on the road at {tile:?}"
            );
        }
    });
}

/// With her own street's other end walled off, whoever goes to another park goes by that road.
#[test]
fn another_park_is_reached_by_the_road_alone() {
    let mut draft = drawn(true, true);
    let home = *draft.laid().home_street();
    let other_end = walks_of(draft.laid())[0].junctions()[0];
    let other_end = home.other_end(other_end);
    for arm in draft.laid().street_network().at_junction(other_end) {
        if arm.key() != home.key() {
            wall_off(&mut draft, arm.key(), arm.a() == other_end);
        }
    }
    let map = draft.finish();
    let today = painted(&map, 1, &[]);
    let laid = LaidWalks::on(on(&map, &today));
    let first = laid.route_for(TutorialWalk::First).expect("a walk");
    assert!(!first.shut_across().is_empty() && !first.roads_out().is_empty());
    let tree = routes_for_day(on(&map, &today), 1, Some(first));
    let mut others = tree
        .branches()
        .iter()
        .filter(|branch| branch.area != first.park_block());
    let other = others.next().expect("another park has a way");
    let runs_on_the_road = other.routes[0].iter().any(|cell| {
        first
            .roads_out()
            .has(&map.route_cells().rect_of(*cell).position)
    });
    assert!(runs_on_the_road);
}

/// A way is shut only where another park is still reached with it: here the only other one is come to by the straight way.
#[test]
fn a_way_by_which_alone_another_park_is_reached_stays_open() {
    let mut draft = drawn(true, true);
    let walk = walks_of(draft.laid())[0].clone();
    let corner = walk.junctions()[0];
    let home = *draft.laid().home_street();
    let away = between(draft.laid(), corner, corner - Cell::DOWN);
    for street in draft
        .laid()
        .street_network()
        .at_junction(home.other_end(corner))
    {
        if street.key() != home.key() {
            wall_off(
                &mut draft,
                street.key(),
                street.a() == home.other_end(corner),
            );
        }
    }
    wall_off(&mut draft, away.key(), away.a() != corner);
    let map = draft.finish();
    let laid = LaidWalks::on(on(&map, &painted(&map, 1, &[])));
    let first = laid.route_for(TutorialWalk::First).expect("a walk");
    let straight = between(&map, corner, corner + Cell::DOWN);
    let is_shut = |street: &Segment, from: Cell| {
        first
            .found()
            .side_street_mouths
            .contains(&opens(street, from))
    };
    assert!(!is_shut(&straight, corner));
    // The rest is, the dead end among it, which is no street of the city and yet an opening.
    assert!(!map.has_street(away.key()) && is_shut(&away, corner));
    assert!(first.reaches_a_second_area(on(&map, &painted(&map, 1, &[]))));
}
