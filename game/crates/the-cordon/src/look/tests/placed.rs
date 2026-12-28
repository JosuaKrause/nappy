//! Where everything is laid, which row it sorts by and what of it is left out of a picture, with every number written
//! out: a rule that reckons with the look's own constants moves along with them.

use super::*;
use paint::Turn;

/// The officers', the poles' and the tape's pictures at their real sizes, with a look that has the made-up table of hands.
struct Real {
    pictures: FakePictures,
    look: CordonLook,
    sizes: rows::PictureSizes,
}

fn real() -> Real {
    let json = Json::parse(&file("../rows/data/picture_sizes.json")).expect("JSON");
    let sizes = rows::PictureSizes::read(&json).expect("the pictures' sizes");
    let mut pictures = Vec::new();
    for (name, size) in json
        .get("pictures")
        .expect("them")
        .as_record()
        .expect("by name")
        .iter()
    {
        if !name.contains("policeman") && !name.contains("cordon") {
            continue;
        }
        let size = size.as_list().expect("six numbers");
        let side = |n: usize| size[n].as_f64().expect("a number");
        pictures.push((name.clone(), Vec2::new(side(0), side(1))));
    }
    let pictures = FakePictures(pictures);
    let asked = Asked::default();
    let look = CordonLook::new(
        Box::new(FakeHands::default()),
        Box::new(GrownUps(asked.clone())),
        Box::new(Children(asked)),
        &pictures,
    );
    Real {
        pictures,
        look,
        sizes,
    }
}

/// Everything drawn of `seen` at `between`, with real pictures and the made-up table of hands, in the picture `view`.
fn in_view(seen: &CordonSeen, between: f64, view: Rect, real: &Real) -> Vec<Drawn> {
    let mut list = DrawList::default();
    list.begin(PictureNow {
        view,
        ..PictureNow::default()
    });
    real.look.draw(seen, between, &real.pictures, &mut list);
    list.drawn().to_vec()
}

fn everywhere() -> Rect {
    Rect::new(-1.0e5, -1.0e5, 2.0e5, 2.0e5)
}

/// Pictures of 600 px that reach `by` px over each of the four sides of `what`, or lie as far off it for `by` below 0.
fn views_over(what: Rect, by: f64) -> [Rect; 4] {
    let (from, to, size) = (what.position, what.end(), 600.0);
    let middle = what.center() - Vec2::new(300.0, 300.0);
    [
        Rect::new(from.x() - size + by, middle.y(), size, size),
        Rect::new(to.x() - by, middle.y(), size, size),
        Rect::new(middle.x(), from.y() - size + by, size, size),
        Rect::new(middle.x(), to.y() - by, size, size),
    ]
}

fn seen_with(officers: &[CordonOfficerSeen]) -> CordonSeen {
    CordonSeen {
        officers: officers.to_vec(),
        ..CordonSeen::default()
    }
}

fn pole(at: Vec2) -> CordonPoleSeen {
    CordonPoleSeen {
        place: at,
        falls: None,
    }
}

#[test]
fn a_pole_and_a_tape_are_drawn_where_they_stand_while_any_of_them_is_in_the_picture_and_not_beyond()
{
    let real = real();
    let (left, down) = (Vec2::new(500.0, 300.0), Vec2::new(0.0, 32.0));
    let of = |tapes: Vec<(Vec2, Vec2)>, poles| CordonSeen {
        tapes,
        poles,
        ..CordonSeen::default()
    };
    for (seen, on, feet) in [
        // A pole of 12 by 22 stands on its foot.
        (
            of(vec![], vec![pole(left)]),
            Rect::new(494.0, 278.0, 12.0, 22.0),
            300.0,
        ),
        // Tape across the screen stands on its line, 22 high.
        (
            of(vec![(left, left + Vec2::new(30.0, 0.0))], vec![]),
            Rect::new(500.0, 278.0, 30.0, 22.0),
            300.0,
        ),
        // Tape up the screen lies 13.6 above the ground it runs over and sorts by its near end, whichever way it was taped.
        (
            of(vec![(left, left + down)], vec![]),
            Rect::new(497.0, 286.4, 6.0, 32.0),
            332.0,
        ),
        (
            of(vec![(left + down, left)], vec![]),
            Rect::new(497.0, 286.4, 6.0, 32.0),
            332.0,
        ),
    ] {
        let drawn = in_view(&seen, 1.0, everywhere(), &real);
        assert_eq!(drawn.len(), 1);
        let Shape::Picture { on: found, .. } = drawn[0].what else {
            panic!("{drawn:?}");
        };
        assert!(
            found.position.distance_to(on.position) < 0.01,
            "{found:?} {on:?}"
        );
        assert_eq!((found.size, drawn[0].feet), (on.size, feet));
        for view in views_over(on, 1.0) {
            assert_eq!(
                in_view(&seen, 1.0, view, &real).len(),
                1,
                "{on:?} just in {view:?}"
            );
        }
        for view in views_over(on, -1.0) {
            assert!(
                in_view(&seen, 1.0, view, &real).is_empty(),
                "{on:?} just out of {view:?}"
            );
        }
    }
}

/// An officer who walked from (30, 200) to (40, 200) in the last step, or stands there.
fn man(way: u8, arm: Option<u8>, stands: bool) -> CordonOfficerSeen {
    CordonOfficerSeen {
        place_before: Vec2::new(30.0, 200.0),
        place: Vec2::new(40.0, 200.0),
        way,
        travelled: 100.0,
        covered_last_step: 40.0,
        ..officer(arm, stands)
    }
}

#[test]
fn an_officer_and_his_shadow_are_drawn_while_any_of_either_is_in_the_picture_and_not_from_far_beside()
 {
    let real = real();
    let sizes = &real.sizes;
    let figure = ModelledFigure::Policeman;
    let all_of_him = figure
        .box_about(sizes)
        .merge(figure.shadow_box_about(sizes));
    for arm in [None, Some(6)] {
        for way in [0, 2, 4, 6] {
            let seen = seen_with(&[man(way, arm, false)]);
            let whole = in_view(&seen, 1.0, everywhere(), &real).len();
            assert_eq!(whole, if arm.is_some() { 3 } else { 2 });
            let on = Rect::at(
                all_of_him.position + Vec2::new(40.0, 200.0),
                all_of_him.size,
            );
            for view in views_over(on, 1.0) {
                assert_eq!(
                    in_view(&seen, 1.0, view, &real).len(),
                    whole,
                    "{way} {view:?}"
                );
            }
            for view in views_over(on, -60.0) {
                assert!(
                    in_view(&seen, 1.0, view, &real).is_empty(),
                    "{way} {view:?}"
                );
            }
        }
    }
}

/// The pictures on `drawn` that are no shadow: their names, where they lie, whether they are turned round, their rows.
fn standing(drawn: &[Drawn], pictures: &FakePictures) -> Vec<(String, Rect, bool, f64)> {
    let of = |one: &Drawn| match &one.what {
        Shape::Picture { picture, on, turn } if one.layer == Layer::Entities => {
            let turn: &Turn = turn;
            Some((
                pictures.name(*picture).to_string(),
                *on,
                turn.is_mirrored,
                one.feet,
            ))
        }
        _ => None,
    };
    drawn.iter().filter_map(of).collect()
}

#[test]
fn between_two_steps_an_officer_is_drawn_on_his_way_in_the_picture_of_the_ground_he_has_covered_by_then()
 {
    let real = real();
    let figure = ModelledFigure::Policeman;
    let walking = FigurePose::Walking;
    // A quarter into the step from 30 to 40, which covered the ground from 60 to 100.
    let (at, covered) = (Vec2::new(32.5, 200.0), 70.0);
    let frame = figure.frame(walking, covered);
    assert_ne!(
        frame,
        figure.frame(walking, 100.0),
        "another picture than at the step's end"
    );
    let foot = at + figure.off_his_ground(walking, 0, covered) + figure.foot();

    let seen = seen_with(&[man(0, Some(6), false)]);
    let found = standing(&in_view(&seen, 0.25, everywhere(), &real), &real.pictures);
    assert!(
        found[0].0.ends_with(&format!("right_east_{frame}")),
        "{found:?}"
    );
    let feet = found[0].1.position + Vec2::new(found[0].1.size.x() / 2.0, found[0].1.size.y());
    assert!(feet.distance_to(foot) < 0.01, "{feet:?} {foot:?}");
    assert!(
        found[1].0.ends_with(&format!("held000_{frame}")),
        "{found:?}"
    );
    assert!(
        found[1]
            .1
            .position
            .distance_to(foot - figure.foot() + CORNER)
            < 0.01
    );

    // His shadow goes with him, laid at its own corner from his place.
    let (_, corner) = figure.shadow(walking, 0, covered);
    let drawn = in_view(&seen, 0.25, everywhere(), &real);
    let shadow = drawn
        .iter()
        .find(|one| one.layer != Layer::Entities)
        .expect("a shadow");
    let Shape::Picture { on, .. } = shadow.what else {
        panic!("{shadow:?}");
    };
    assert!(
        corner.length() > 1.0 && on.position.distance_to(at + corner) < 0.01,
        "{on:?}"
    );

    // So does the tape in his hand.
    let mut seen = loose(CordonRibbonEnd::Hand(0), 1.0, 0.0);
    seen.officers.push(man(0, Some(0), false));
    let last = |between| {
        let drawn = in_view(&seen, between, everywhere(), &real);
        let mut pieces = drawn.into_iter().filter_map(|one| match one.what {
            Shape::Slanted {
                at, right, down, ..
            } => Some((at, right, down)),
            _ => None,
        });
        pieces.next_back().expect("a piece")
    };
    let (at_last, _, down) = last(0.25);
    // To his hand from the row above it: the tape goes down the screen here, 3 px to each side of its middle.
    let hand = foot - figure.foot() + HAND;
    let end = at_last + down + Vec2::new(3.0, 0.0);
    assert!(end.distance_to(hand) < 0.1, "{end:?} {hand:?}");
}

/// Looks that write down which share of the step they are asked for.
#[derive(Clone, Default)]
struct Shares(Rc<RefCell<Vec<f64>>>);

impl<T> Look<T> for Shares {
    fn draw(&self, _: &T, between: f64, _: &dyn Pictures, _: &mut DrawList) {
        self.0.borrow_mut().push(between);
    }
}

#[test]
fn those_who_walk_out_are_drawn_as_far_into_the_step_as_the_officers() {
    let shares = Shares::default();
    let pictures = baked();
    let look = CordonLook::new(
        Box::new(FakeHands::default()),
        Box::new(shares.clone()),
        Box::new(shares.clone()),
        &pictures,
    );
    let leaver = |is_a_child| CordonLeaverSeen {
        who: ParkPersonSeen {
            place_before: Vec2::ZERO,
            place: Vec2::new(1.0, 0.0),
            facing: Vec2::new(1.0, 0.0),
            figure: "one",
            is_a_child,
            coat: base::Color {
                r: 1.0,
                g: 1.0,
                b: 1.0,
                a: 1.0,
            },
            doing: "walks",
            clock: 1.0,
        },
        dress: 1,
    };
    let seen = CordonSeen {
        leavers: vec![leaver(false), leaver(true)],
        ..CordonSeen::default()
    };
    let mut list = DrawList::default();
    list.begin(PictureNow::default());
    look.draw(&seen, 0.5, &pictures, &mut list);
    assert_eq!(*shares.0.borrow(), [0.5, 0.5]);
}

#[test]
fn he_is_drawn_from_the_side_he_faces_with_his_arm_before_him_in_his_own_row() {
    let real = real();
    let mut turned = [false, false];
    for stands in [false, true] {
        for way in 0..8 {
            let seen = seen_with(&[man(way, None, stands)]);
            let found = standing(&in_view(&seen, 1.0, everywhere(), &real), &real.pictures);
            let pose = if stands {
                FigurePose::Standing
            } else {
                FigurePose::Walking
            };
            let is_turned = ModelledFigure::Policeman.is_mirrored(pose, way);
            assert_eq!(
                (found.len(), found[0].2, found[0].3),
                (1, is_turned, 200.0),
                "{way}"
            );
            turned[usize::from(is_turned)] = true;
        }
    }
    assert!(turned[0], "some are their own picture");
    for way in [0, 2, 4, 6] {
        for arm in 0..7 {
            let seen = seen_with(&[man(way, Some(arm), true)]);
            let found = standing(&in_view(&seen, 1.0, everywhere(), &real), &real.pictures);
            assert_eq!(found.len(), 2);
            assert!(
                !found[0].0.contains("empty") && !found[0].0.contains("held"),
                "him first"
            );
            // From the fifth state on there is a pole in his hand.
            assert_eq!(found[1].0.contains("held"), arm >= 4, "{arm} {found:?}");
            assert_eq!((found[0].3, found[1].3), (200.0, 200.0), "one row");
        }
    }
}

/// The pieces of the loose tape as they lie: the part of the picture, the corner, the way along and down, and the row.
fn laid(seen: &CordonSeen) -> Vec<(PictureId, Rect, Vec2, Vec2, Vec2, f64)> {
    let of = |one: Drawn| match one.what {
        Shape::Slanted {
            picture,
            part,
            at,
            right,
            down,
        } => Some((picture, part, at, right, down, one.feet)),
        _ => None,
    };
    let drawn = all_drawn(seen, &FakeHands::default());
    drawn.into_iter().filter_map(of).collect()
}

fn between_poles(a: (f64, f64), b: (f64, f64), sunk: f64) -> CordonSeen {
    let mut seen = loose(CordonRibbonEnd::Pole(1), 1.0, sunk);
    seen.poles = vec![pole(Vec2::new(a.0, a.1)), pole(Vec2::new(b.0, b.1))];
    seen
}

#[test]
fn the_loose_tapes_picture_runs_on_along_it_in_bands_of_a_tile() {
    let pictures = baked();
    let right = laid(&between_poles((0.0, 0.0), (64.0, 0.0), 0.0));
    let left = laid(&between_poles((64.0, 0.0), (0.0, 0.0), 0.0));
    let up = laid(&between_poles((0.0, 64.0), (0.0, 0.0), 0.0));
    let down = laid(&between_poles((0.0, 0.0), (0.0, 64.0), 0.0));
    let there = [0.0, 4.0, 8.0, 12.0, 16.0, 20.0, 24.0, 28.0, 0.0, 4.0];
    let back = [28.0, 24.0, 20.0, 16.0, 12.0, 8.0, 4.0, 0.0, 28.0, 24.0];
    for (pieces, starts, is_across) in [
        (&right, there, true),
        (&left, back, true),
        (&down, there, false),
        (&up, back, false),
    ] {
        assert_eq!(pieces.len(), 16, "64 px in pieces of 4");
        for (piece, start) in pieces.iter().zip(starts) {
            let (picture, part, at, along, deep, _) = piece;
            let name = pictures.name(*picture);
            if is_across {
                assert_eq!(name, "closures/cordon_tape_across");
                assert_eq!((part.position, part.size.y()), (Vec2::new(start, 0.0), 9.0));
                assert_eq!((along.x(), *deep), (4.0, Vec2::new(0.0, 9.0)));
            } else {
                assert_eq!(name, "closures/cordon_tape_along");
                assert_eq!((part.position, part.size.x()), (Vec2::new(0.0, start), 6.0));
                assert!((deep.y() - 4.0).abs() < 0.5 && *along == Vec2::new(6.0, 0.0));
                assert_eq!(at.x(), -3.0, "3 px to each side of its line");
            }
        }
    }
    // It is fastened 15.3 above a pole's foot, and its middle lies 6.7 down its picture.
    assert!(
        right[0].2.distance_to(Vec2::new(0.0, -22.0)) < 0.05,
        "{:?}",
        right[0]
    );
    assert!((down[0].2.y() - -15.3).abs() < 0.05, "{:?}", down[0]);
    // It sags by 1.5 in its middle.
    assert!(
        (right[8].2.y() - (-22.0 + 1.5)).abs() < 0.05,
        "{:?}",
        right[8]
    );
    // Sunk, it comes down by 2.2 for each px from its end, to the ground 15.3 below.
    let sunk = laid(&between_poles((0.0, 0.0), (64.0, 0.0), 1.0));
    assert!(
        (sunk[1].2.y() - (-22.0 + 8.8)).abs() < 0.05,
        "{:?}",
        sunk[1]
    );
    assert!(
        (sunk[8].2.y() - (-22.0 + 15.3)).abs() < 0.05,
        "{:?}",
        sunk[8]
    );
}

#[test]
fn an_end_handed_across_the_gap_lies_on_the_ground_until_it_is_there() {
    // Half way over to the other pole, sunk: one end is fastened, the other drags behind.
    let mut seen = between_poles((0.0, 0.0), (64.0, 0.0), 1.0);
    seen.ribbons[0].out = 0.5;
    let end = |seen: &CordonSeen| {
        let pieces = laid(seen);
        let (_, _, at, along, _, _) = pieces[pieces.len() - 1];
        at + along
    };
    assert!(end(&seen).distance_to(Vec2::new(32.0, -22.0)) < 0.05);
    seen.ribbons[0].lies = true;
    assert!(end(&seen).distance_to(Vec2::new(32.0, -22.0 + 15.3)) < 0.05);
    seen.ribbons[0].out = 1.0;
    assert!(end(&seen).distance_to(Vec2::new(64.0, -22.0)) < 0.05);
}

/// The row the loose tape sorts by.
fn row_of(seen: &CordonSeen) -> f64 {
    let pieces = laid(seen);
    assert!(pieces.iter().all(|piece| piece.5 == pieces[0].5));
    pieces[0].5
}

#[test]
fn the_loose_tape_stands_behind_who_is_at_its_nearer_pole_and_sunk_under_her_and_her_wheels() {
    let near = |found: f64, wanted: f64| assert!((found - wanted).abs() < 0.01, "{found} {wanted}");
    near(row_of(&between_poles((0.0, 0.0), (64.0, 10.0), 0.0)), 9.95);
    near(row_of(&between_poles((0.0, 10.0), (64.0, 0.0), 0.0)), 9.95);
    near(row_of(&between_poles((0.0, 10.0), (64.0, 0.0), 0.4)), 9.95);
    // Sunk half way and more she walks over it: the row is as far behind it as she and the pram reach, 14 + 8 px, the
    // tape's half depth and a margin of 2.
    near(row_of(&between_poles((0.0, 0.0), (64.0, 0.0), 0.5)), -28.05);
    near(row_of(&between_poles((0.0, 0.0), (64.0, 0.0), 1.0)), -28.05);
    near(
        row_of(&between_poles((0.0, 50.0), (64.0, 10.0), 1.0)),
        10.0 - 28.05,
    );

    let in_hand = |way: u8, arm: u8, is_across: bool| {
        let mut seen = loose(CordonRibbonEnd::Hand(0), 1.0, 0.0);
        seen.ribbons[0].is_across = is_across;
        seen.officers.push(man(way, Some(arm), true));
        row_of(&seen)
    };
    // To a hand: on a side that goes up the screen just behind the officer, who stands at 200; across it, by the pole.
    near(in_hand(2, 0, false), 199.95);
    near(in_hand(2, 0, true), -0.05);
    // Going up the screen his arm is hidden behind him while it is between its ends, and the tape with it.
    for arm in 1..6 {
        near(in_hand(6, arm, true), 199.85);
        near(in_hand(2, arm, true), -0.05);
    }
    near(in_hand(6, 0, true), -0.05);
    near(in_hand(6, 6, true), -0.05);
}

#[test]
fn the_tape_in_a_hand_with_a_pole_in_it_is_fastened_above_the_hand_as_the_pole_is_held_out() {
    // The housing is 5.9 above the grip; the pole stands on end only with the hand at his side.
    for (arm, above) in [(0, 0.0), (3, 0.0), (4, 1.947), (5, 3.953), (6, 5.9)] {
        let mut seen = loose(CordonRibbonEnd::Hand(0), 1.0, 0.0);
        seen.poles[0] = pole(Vec2::new(-200.0, 0.0));
        seen.officers.push(officer(Some(arm), true));
        let pieces = laid(&seen);
        let (_, _, at, along, _, _) = pieces[pieces.len() - 1];
        let end = at + along + Vec2::new(0.0, 6.7);
        let wanted = Vec2::new(40.0, -above) + HAND;
        assert!(end.distance_to(wanted) < 0.05, "{arm}: {end:?} {wanted:?}");
    }
}

#[test]
fn a_pole_falls_from_the_hand_in_a_low_arc_and_bounces_a_little_where_it_lands() {
    let from = CordonHandSeen {
        place: Vec2::new(100.0, 0.0),
        carries: ports::CordonCarries {
            is_right: true,
            arm: 6,
        },
        way: 0,
        walked: None,
    };
    let foot = |since: f64| {
        let mut seen = CordonSeen::default();
        seen.poles.push(CordonPoleSeen {
            place: Vec2::new(130.0, 40.0),
            falls: Some(CordonFall {
                lasts: 0.3,
                since,
                from,
            }),
        });
        let drawn = all_drawn(&seen, &FakeHands::default());
        let Shape::Picture { on, .. } = drawn[0].what else {
            panic!("{drawn:?}");
        };
        on.position + Vec2::new(4.0, 8.0)
    };
    let near = |found: Vec2, wanted: (f64, f64)| {
        let wanted = Vec2::new(wanted.0, wanted.1);
        assert!(found.distance_to(wanted) < 0.01, "{found:?} {wanted:?}");
    };
    // His hand is at (105, -12) and grips the pole 9.4 above its foot.
    near(foot(0.0), (105.0, -2.6));
    // Half way along, the way there and 7 px of lift that have shrunk to a quarter less.
    near(foot(0.15), (117.5, (-2.6 + 7.0 + 40.0) / 2.0 - 5.25));
    near(foot(0.35), (130.0, 39.2));
}
