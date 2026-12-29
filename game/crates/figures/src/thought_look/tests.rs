//! The bubble over her head: the thing's sign and the action's beside it, each at its own size in the cloud that fits, the
//! arrow pointing where it says; a thing as the street draws it in the small cloud; and how it leaves.

use super::*;
use paint::FakePictures;

/// The size each drawing has, twice that of the world.
fn table() -> FakePictures {
    let signs = ThingSign::ALL.map(|sign| (sign.picture(), 88.0, 88.0));
    let others = [
        (CLOUD_OF_ONE, 148.0, 134.0),
        (CLOUD_OF_TWO, 228.0, 134.0),
        (DOT, 24.0, 24.0),
        (SMALL_DOT, 20.0, 20.0),
        (GO_ON, 72.0, 72.0),
        (TURN_BACK, 72.0, 72.0),
        (TAKE_THE_TURN, 72.0, 72.0),
        (LOOK, 72.0, 72.0),
        (CLOUD_OF_A_PICTURE, 66.0, 46.0),
        (MARK_GO_ON, 18.0, 8.0),
        (MARK_TURN_BACK, 14.0, 14.0),
        (MARK_NOISE, 12.0, 20.0),
        ("van", 150.0, 98.0),
        ("wheels", 150.0, 98.0),
    ];
    FakePictures(
        others
            .into_iter()
            .chain(signs)
            .map(|(name, wide, high)| (name.to_owned(), Vec2::new(wide, high)))
            .collect(),
    )
}

fn about(sign: ThingSign, action: Option<ActionSign>) -> ThoughtSeen {
    ThoughtSeen {
        thing: ThingSeen::Sign(sign),
        action,
        strength: 1.0,
    }
}

fn a_van(action: Option<ActionSign>) -> ThoughtSeen {
    let layers: &'static [String] = vec!["van".to_owned(), "wheels".to_owned()].leak();
    ThoughtSeen {
        thing: ThingSeen::FromTheStreet {
            layers,
            size: Vec2::new(150.0, 98.0),
        },
        action,
        strength: 1.0,
    }
}

fn her() -> HerSeen {
    HerSeen {
        place_before: Vec2::ZERO,
        place: Vec2::ZERO,
        way: 0,
        facing: Vec2::RIGHT,
        gait: 0.0,
        is_running: false,
        stride: 0.0,
        covered_last_step: 0.0,
        goes_in_a_cycle: Vec2::ZERO,
        rolled: 0.0,
        is_the_father: false,
        is_carrying: false,
        is_shown: true,
        cue: ports::BabyCue::None,
        alert: ports::Alert::None,
        alert_phase: 0.0,
        in_the_dark: 0.0,
        doorway: None,
    }
}

/// A picture of the game's size with her in its middle, who stands at (0, 0).
fn around_her() -> Rect {
    Rect::at(Vec2::new(-320.0, -180.0), Vec2::new(640.0, 360.0))
}

/// What is laid, but for the cloud's dots: each picture's name, the box it is laid in before it is turned, how it is turned, and its tint.
fn laid(her: &HerSeen, thought: &ThoughtSeen) -> Vec<(String, Rect, Turn, Color)> {
    let mut laid = laid_in(
        around_her(),
        stands_at(CloudSide::Right, 0.0),
        1.0,
        her,
        thought,
    );
    laid.retain(|one| one.0 != DOT && one.0 != SMALL_DOT);
    laid
}

/// A cloud that is `down` px lower than over her head, or on its way beside her to that side.
fn stands_at(side: CloudSide, down: f64) -> CloudStand {
    let down = [down, down];
    CloudStand { side, down }
}

/// All that is laid `between` two steps in a picture that shows `view`.
fn laid_in(
    view: Rect,
    stands: CloudStand,
    between: f64,
    her: &HerSeen,
    thought: &ThoughtSeen,
) -> Vec<(String, Rect, Turn, Color)> {
    let pictures = table();
    let mut list = DrawList::default();
    let over = ThoughtOverHer {
        her,
        thought,
        view,
        stands,
    };
    ThoughtLook.draw(&over, between, &pictures, &mut list);
    list.drawn()
        .iter()
        .map(|drawn| {
            assert_eq!(drawn.layer, Layer::Warning);
            let Shape::Picture { picture, on, turn } = drawn.what else {
                panic!("a picture");
            };
            (pictures.name(picture).to_owned(), on, turn, drawn.tint)
        })
        .collect()
}

fn names(drawn: &[(String, Rect, Turn, Color)]) -> Vec<&str> {
    drawn.iter().map(|one| one.0.as_str()).collect()
}

/// Where a step on the drawing lies once it is laid: mirrored first, then turned.
fn seen(step: Vec2, turn: Turn) -> Cell {
    let x = if turn.is_mirrored {
        -step.x()
    } else {
        step.x()
    };
    let quarters = (turn.angle / std::f64::consts::FRAC_PI_2).round() as usize;
    let start = Cell::new(x as i32, step.y() as i32);
    let at = CLOCKWISE.iter().position(|one| *one == start);
    CLOCKWISE[(at.expect("a step") + quarters) % 4]
}

const STEPS: [Cell; 4] = [Cell::RIGHT, Cell::DOWN, Cell::LEFT, Cell::UP];

#[test]
fn a_sign_alone_stands_in_the_middle_of_the_small_cloud_at_half_its_drawings_size() {
    for sign in ThingSign::ALL {
        let drawn = laid(&her(), &about(sign, None));
        assert_eq!(names(&drawn), [CLOUD_OF_ONE, sign.picture()]);
        let (cloud, sign) = (drawn[0].1, drawn[1].1);
        assert_eq!(cloud.size, Vec2::new(74.0, 67.0));
        assert_eq!(cloud.center().x(), 0.0);
        assert_eq!(sign.size, Vec2::new(44.0, 44.0));
        assert_eq!(sign.center(), cloud.center());
    }
}

/// Beside it and never on it, to the left where the arrow points left, the pair in the middle of the wide cloud.
#[test]
fn what_to_do_stands_beside_the_thing_on_the_side_it_points_to() {
    let turn = |way_on: Cell| {
        let came = if way_on.x == 0 { Cell::RIGHT } else { Cell::UP };
        ActionSign::TakeTheTurn { came, way_on }
    };
    let mut actions = vec![(ActionSign::Look, false)];
    for step in STEPS {
        for action in [
            ActionSign::GoOn(step),
            ActionSign::TurnBack(step),
            turn(step),
        ] {
            actions.push((action, step == Cell::LEFT));
        }
    }
    for (action, is_left) in actions {
        let drawn = laid(&her(), &about(ThingSign::Crosswalk, Some(action)));
        assert_eq!(drawn[0].0, CLOUD_OF_TWO, "{action:?}");
        let (left, right) = (drawn[1].1, drawn[2].1);
        assert_eq!(drawn[1].0 != "ui/thought_crossing", is_left, "{action:?}");
        assert_eq!(right.position.x() - left.end().x(), SIGN_GAP, "{action:?}");
        assert_eq!(left.position.x() + right.end().x(), 0.0, "{action:?}");
        assert_eq!(left.center().y(), right.center().y());
        let cloud = drawn[0].1;
        assert!(left.position.x() > cloud.position.x() && right.end().x() < cloud.end().x());
    }
}

/// The head of the arrow on is drawn at the right, that of the one back at the left, and the turn comes up from below and
/// leaves to the right.
#[test]
fn each_arrow_points_where_it_says_all_four_ways() {
    let arrow = |action| {
        let drawn = laid(&her(), &about(ThingSign::Park, Some(action)));
        let it = drawn
            .into_iter()
            .find(|one| one.0 != "ui/thought_park" && one.0 != CLOUD_OF_TWO);
        let (name, _, turn, _) = it.expect("an arrow");
        (name, turn)
    };
    let (up, right, left) = (Vec2::UP, Vec2::RIGHT, Vec2::LEFT);
    for way in STEPS {
        let (name, turn) = arrow(ActionSign::GoOn(way));
        assert_eq!((name.as_str(), seen(right, turn)), (GO_ON, way));
        let (name, turn) = arrow(ActionSign::TurnBack(way));
        assert_eq!((name.as_str(), seen(left, turn)), (TURN_BACK, way));
        for came in STEPS {
            if (came.x == 0) == (way.x == 0) {
                continue;
            }
            let (name, turn) = arrow(ActionSign::TakeTheTurn { came, way_on: way });
            assert_eq!(name, TAKE_THE_TURN);
            assert_eq!((seen(up, turn), seen(right, turn)), (came, way), "{came:?}");
        }
    }
    assert_eq!(arrow(ActionSign::Look), (LOOK.to_owned(), Turn::default()));
}

/// A loud van as the street draws it, its wheels over its body, in the small old cloud with the small mark it had.
#[test]
fn a_thing_with_no_sign_is_drawn_as_the_street_draws_it_beside_its_small_mark() {
    for (action, mark, is_left) in [
        (None, MARK_NOISE, false),
        (Some(ActionSign::GoOn(Cell::DOWN)), MARK_GO_ON, false),
        (Some(ActionSign::GoOn(Cell::LEFT)), MARK_GO_ON, true),
        (Some(ActionSign::TurnBack(Cell::UP)), MARK_TURN_BACK, false),
    ] {
        let drawn = laid(&her(), &a_van(action));
        assert_eq!(names(&drawn), [CLOUD_OF_A_PICTURE, "van", "wheels", mark]);
        let paper = Rect::at(Vec2::new(-22.0, -88.0), PAPER);
        let (van, small) = (drawn[1].1, drawn[3].1);
        assert_eq!(van, drawn[2].1, "over one canvas");
        assert!((van.size.x() / van.size.y() - 150.0 / 98.0).abs() < 1e-3);
        assert!(paper.grow(0.01).has_point(van.position) && paper.grow(0.01).has_point(van.end()));
        assert_eq!(small.center().x() < van.center().x(), is_left, "{action:?}");
    }
    // One smaller than the paper is not enlarged.
    let mut small = a_van(None);
    small.thing = ThingSeen::FromTheStreet {
        layers: vec!["van".to_owned()].leak(),
        size: Vec2::new(15.0, 10.0),
    };
    assert_eq!(laid(&her(), &small)[1].1.size, Vec2::new(15.0, 10.0));
}

/// How high her head reaches over where she stands, and how far she reaches to either side, in her pictures.
const HER_HEAD: f64 = 46.0;
const HER_SIDE: f64 = 10.0;

/// She, in her pictures.
fn her_box() -> Rect {
    Rect::at(
        Vec2::new(-HER_SIDE, -HER_HEAD),
        Vec2::new(2.0 * HER_SIDE, HER_HEAD),
    )
}

/// The picture with her `led` px over its middle.
fn led(led: f64) -> Rect {
    let mut view = around_her();
    view.position += Vec2::new(0.0, led);
    view
}

/// With her higher and higher in the picture, as the camera leads her down the screen, the cloud stays whole in it and
/// under the clock, never lies over her, moves without a jump, and its dots lead from it to her head.
#[test]
fn a_cloud_with_no_room_over_her_slides_down_beside_her() {
    let her_box = her_box();
    // Her head is narrower than she is with her arms at the handle.
    let her_head = her_box.grow_individual(-3.0, 0.0, -3.0, 0.0);
    for (action, side) in [
        (None, CloudSide::Right),
        (Some(ActionSign::Look), CloudSide::Right),
        (None, CloudSide::Left),
        (Some(ActionSign::Look), CloudSide::Left),
    ] {
        let mut before: Option<Vec2> = None;
        let mut last = Rect::default();
        // From the middle of the picture to where the longest walk down leaves her, 78 px over it.
        for quarter in 0..=4 * 78 {
            let led = f64::from(quarter) / 4.0;
            let view = self::led(led);
            let stands = stands_at(side, pushed_down(Vec2::ZERO, view));
            let drawn = laid_in(view, stands, 1.0, &her(), &about(ThingSign::Park, action));
            let of = |name: &str| drawn.iter().find(|one| one.0 == name).expect("laid").1;
            let cloud = of(if action.is_some() {
                CLOUD_OF_TWO
            } else {
                CLOUD_OF_ONE
            });
            assert!(
                cloud.position.y() >= view.position.y() + 22.0 - 1e-9,
                "{led}: the clock"
            );
            // Its corners are round, so it is a little less than its box.
            assert!(!cloud.grow(-3.0).intersects(her_box), "{led}: {cloud:?}");
            let (dot, small) = (of(DOT), of(SMALL_DOT));
            assert!(small.grow(-1.0).intersects(dot.grow(-1.0)) || led > 0.0);
            assert!(!small.grow(-1.0).intersects(her_head), "{led}: {small:?}");
            if let Some(before) = before {
                assert!(cloud.center().distance_to(before) < 3.0, "{led}: a jump");
            }
            before = Some(cloud.center());
            last = cloud;
            if led == 0.0 {
                assert_eq!(cloud.center().x(), 0.0, "over her");
            }
        }
        let is_left = side == CloudSide::Left;
        assert_eq!(last.end().x() < -HER_SIDE, is_left);
        assert_eq!(last.position.x() > HER_SIDE, !is_left);
    }
}

/// She turns off a long walk down the screen and the camera is over her again in four steps. The cloud goes back over her head
/// on the side it was, a little in each step, never under the clock nor over her, and is there within the second.
#[test]
fn a_cloud_beside_her_goes_back_over_her_head_softly() {
    const STEP: f64 = 1.0 / 30.0;
    /// About the most a cloud goes in a step as it comes down with the camera on a walk.
    const SOFT: f64 = 6.5;
    let (her, two) = (her(), about(ThingSign::Park, Some(ActionSign::Look)));
    for (side, sign) in [(CloudSide::Right, 1.0), (CloudSide::Left, -1.0)] {
        let cloud = |stands, between, view| laid_in(view, stands, between, &her, &two)[2].1;
        let mut stands = stands_at(side, pushed_down(Vec2::ZERO, led(60.0)));
        let mut before = cloud(stands, 1.0, led(60.0));
        for step in 1..=30 {
            let view = led(floats::maxf(60.0 - 15.0 * f64::from(step), 0.0));
            stands.stands_on(&her, view, STEP);
            let now = cloud(stands, 1.0, view);
            let across = (now.center().x() - before.center().x()).abs();
            assert!(across < SOFT, "{step}: {across} px across in one step");
            assert!(now.center().x() * sign >= 0.0, "{step}: the other side");
            assert!(
                now.position.y() >= view.position.y() + 22.0 - 1e-9,
                "{step}"
            );
            assert!(!now.grow(-3.0).intersects(her_box()), "{step}: {now:?}");
            let half = cloud(stands, 0.5, view).center();
            let ends = [before.center().x() * sign, now.center().x() * sign];
            assert!(
                ends[1] <= half.x() * sign && half.x() * sign <= ends[0],
                "{step}"
            );
            before = now;
        }
        assert_eq!(before.center().x(), 0.0, "over her head again");
        // The clock is over her in one step, and the cloud is clear of it in the same one.
        stands.stands_on(&her, led(60.0), STEP);
        let now = cloud(stands, 1.0, led(60.0));
        assert!(now.position.y() >= led(60.0).position.y() + 22.0 - 1e-9);
    }
}

/// Behind her as she walks across, so that it covers neither the stroller nor what she walks to, unless there is no room.
#[test]
fn the_cloud_goes_to_the_side_she_comes_from() {
    let mut her = her();
    let view = around_her();
    for (facing, side) in [
        (Vec2::RIGHT, CloudSide::Left),
        (Vec2::LEFT, CloudSide::Right),
        (Vec2::DOWN, CloudSide::Right),
        (Vec2::UP, CloudSide::Right),
    ] {
        her.facing = facing;
        assert_eq!(CloudSide::for_her(&her, view), side, "{facing:?}");
    }
    // At the city's right edge, where the pause button is.
    (her.facing, her.place) = (Vec2::DOWN, Vec2::new(200.0, 0.0));
    assert_eq!(CloudSide::for_her(&her, view), CloudSide::Left);
    // And at its left one, under the meters.
    (her.facing, her.place) = (Vec2::RIGHT, Vec2::new(-150.0, 0.0));
    assert_eq!(CloudSide::for_her(&her, view), CloudSide::Right);
}

#[test]
fn it_leaves_by_fading_goes_dark_with_her_and_is_not_over_who_is_not_shown() {
    let mut faded = about(ThingSign::Dog, Some(ActionSign::GoOn(Cell::UP)));
    faded.strength = 0.25;
    let mut seen = her();
    assert!(laid(&seen, &faded).iter().all(|one| one.3.a == 0.25));
    faded.strength = -1.0;
    assert!(laid(&seen, &faded).iter().all(|one| one.3.a == 0.0));
    faded.strength = 1.0;
    seen.in_the_dark = 0.5;
    let half = Color::with_alpha(0.5, 0.5, 0.5, 0.5);
    assert!(laid(&seen, &faded).iter().all(|one| one.3 == half));
    // Past full dark it is gone and no darker.
    seen.in_the_dark = 1.5;
    let gone = Color::with_alpha(0.0, 0.0, 0.0, 0.0);
    assert!(laid(&seen, &faded).iter().all(|one| one.3 == gone));
    seen.is_shown = false;
    assert!(laid(&seen, &faded).is_empty());
}

#[test]
fn between_two_steps_the_bubble_is_over_where_she_is_drawn() {
    let pictures = table();
    let mut her = her();
    (her.place_before, her.place) = (Vec2::new(0.0, 100.0), Vec2::new(10.0, 120.0));
    let thought = about(ThingSign::Home, None);
    let mut list = DrawList::default();
    let over = ThoughtOverHer {
        her: &her,
        thought: &thought,
        view: around_her(),
        stands: stands_at(CloudSide::Right, 0.0),
    };
    ThoughtLook.draw(&over, 0.5, &pictures, &mut list);
    let Shape::Picture { on, .. } = list.drawn()[0].what else {
        panic!("the cloud");
    };
    // The lowest dot is right over her, who is halfway, at (5, 110).
    assert_eq!(on.center().x(), 5.0);
    assert!(on.end().y() < 110.0 - HER_HEAD);
    assert!(list.drawn().iter().all(|drawn| drawn.feet == 110.0));
}

#[test]
fn a_picture_no_sheet_has_is_named() {
    assert_eq!(ThoughtLook::missing(&table()).count(), 0);
    let mut table = table();
    table
        .0
        .retain(|(name, _)| name != "ui/thought_dog" && name != GO_ON);
    let missing: Vec<_> = ThoughtLook::missing(&table).collect();
    assert_eq!(missing, [GO_ON, "ui/thought_dog"]);
}
