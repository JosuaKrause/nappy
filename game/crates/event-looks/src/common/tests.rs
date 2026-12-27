//! What every look shares: how far an event is drawn from the view, who bobs, the second pictures, the order of box and
//! lift, the shadows, the eight views and the caret over a thing.

use super::Stage;
use crate::people_and_animals::testing::{Every, list, near, place, seen, size, standing_at};
use base::{Rect, Vec2, angles, palette, wheel_bob};
use paint::{DrawList, Drawn, Layer, Overhangs, PictureNow, Shape, carets};
use ports::{Caret, EventPhase, EventSeen};
use rows::event_pictures;

/// A way covered at which the sine of a stride's hop is below zero: the bob takes its size alone.
fn below_zero() -> f64 {
    4.0 / event_pictures::BOB_PER_PX
}

fn bob(seen: &EventSeen) -> f64 {
    let (table, mut list) = (Every::default(), list());
    Stage::new(seen, 1.0, &table, &mut list)
        .expect("in view")
        .bob()
}

/// What `what` lays of `seen`.
fn laid(seen: &EventSeen, what: impl FnOnce(&mut Stage<'_>)) -> (Vec<Drawn>, Every) {
    let (table, mut list) = (Every::default(), list());
    what(&mut Stage::new(seen, 1.0, &table, &mut list).expect("in view"));
    (list.drawn().to_vec(), table)
}

fn pictures(lines: &[Drawn], table: &Every) -> Vec<(String, Rect, bool, Layer)> {
    use paint::Pictures;
    let one = |line: &Drawn| match line.what {
        Shape::Picture { picture, on, turn } => Some((
            table.name(picture).to_owned(),
            on,
            turn.is_mirrored,
            line.layer,
        )),
        _ => None,
    };
    lines.iter().filter_map(one).collect()
}

#[test]
fn a_thing_is_drawn_while_200_px_and_what_it_trails_reach_into_the_view_from_any_side() {
    let shown = |id: &str, at: (f64, f64)| {
        let mut one = seen(id);
        one.place = Vec2::new(at.0, at.1);
        one.place_before = one.place;
        let (table, mut list) = (Every::default(), DrawList::default());
        list.begin(PictureNow {
            view: Rect::new(0.0, 0.0, 100.0, 100.0),
            ..PictureNow::default()
        });
        Stage::new(&one, 1.0, &table, &mut list).is_some()
    };
    let trails = seen("loose_dog").row.look().trails_behind();
    assert!(trails > 0.0);
    for (id, reach) in [("cat_dash", 200.0), ("loose_dog", 200.0 + trails)] {
        for (inside, outside) in [
            ((1.0 - reach, 50.0), (-1.0 - reach, 50.0)),
            ((99.0 + reach, 50.0), (101.0 + reach, 50.0)),
            ((50.0, 1.0 - reach), (50.0, -1.0 - reach)),
            ((50.0, 99.0 + reach), (50.0, 101.0 + reach)),
        ] {
            assert!(shown(id, inside), "{id} at {inside:?}");
            assert!(!shown(id, outside), "{id} at {outside:?}");
        }
    }
}

#[test]
fn a_thing_on_its_way_hops_and_one_that_stands_or_comes_after_her_on_foot_does_not() {
    let travelled = below_zero();
    let of = |id: &str, set: &dyn Fn(&mut EventSeen)| {
        let mut one = seen(id);
        one.travelled = travelled;
        set(&mut one);
        bob(&one)
    };
    let hop =
        -angles::sin(travelled * event_pictures::BOB_PER_PX).abs() * event_pictures::BOB_HEIGHT;
    assert!(hop < -1.0);
    let on_a_way = |one: &mut EventSeen| one.has_a_way = true;
    let warns_on_a_way = |one: &mut EventSeen| {
        one.has_a_way = true;
        one.is_telegraphing = true;
    };
    let leaves = |one: &mut EventSeen| one.phase = EventPhase::Leaving;
    // On a way it has.
    assert_eq!(of("cat_dash", &on_a_way), hop);
    assert_eq!(of("chatting_mother", &on_a_way), hop);
    assert_eq!(of("cat_dash", &|_| {}), 0.0, "no way to go");
    // A row that holds still while it warns, and one that does not.
    assert_eq!(of("cat_dash", &warns_on_a_way), 0.0);
    assert_eq!(of("cyclist", &warns_on_a_way), hop);
    // A thing that never moves hops only as it leaves.
    assert_eq!(of("busker", &on_a_way), 0.0);
    assert_eq!(of("busker", &leaves), hop);
    // A chase hops with no way laid, but a man's feet are in his pictures.
    assert_eq!(of("charging_dog", &|_| {}), hop);
    assert_eq!(of("alley_robbery", &leaves), 0.0);
}

#[test]
fn a_vehicle_on_its_wheels_bobs_only_while_it_walks() {
    let mut van = seen("abduction");
    van.travelled = (1..200)
        .map(f64::from)
        .find(|covered| wheel_bob::lift(*covered, 1.0) != 0.0)
        .expect("a lifted step");
    assert_eq!(bob(&van), 0.0);
    van.is_walking = true;
    assert_eq!(bob(&van), wheel_bob::lift(van.travelled, 1.0));
}

#[test]
fn a_stride_shows_its_second_picture_while_it_covers_ground_and_its_sine_is_above_zero() {
    let steps = |covered: f64, phase: f64| {
        let mut one = seen("cat_dash");
        one.covered_last_step = covered;
        one.carried.gait_phase = phase;
        let (table, mut list) = (Every::default(), list());
        Stage::new(&one, 1.0, &table, &mut list)
            .expect("in view")
            .is_stepping()
    };
    assert!(steps(1.0, 0.5));
    assert!(!steps(1.0, 2.0), "the other half of the stride");
    assert!(!steps(0.0, 0.5), "he stands");
}

#[test]
fn what_one_does_standing_shows_its_second_picture_in_the_later_half_of_each_round() {
    let second = |clock: f64, offset: f64| {
        let mut one = seen("busker");
        one.clock = clock;
        one.carried.idle_offset = offset;
        let (table, mut list) = (Every::default(), list());
        Stage::new(&one, 1.0, &table, &mut list)
            .expect("in view")
            .is_idle_stepping(2.0)
    };
    assert!(!second(0.0, 0.0));
    assert!(!second(0.9, 0.0));
    assert!(second(1.0, 0.0));
    assert!(second(1.9, 0.0));
    assert!(!second(2.1, 0.0), "a new round");
    assert!(second(0.0, 0.6), "each starts where it was put down");
}

#[test]
fn a_thing_runs_down_the_screen_where_its_axis_lies_more_down_than_across() {
    let vertical = |x: f64, y: f64| {
        let mut one = seen("food_cart");
        one.axis = Vec2::new(x, y);
        let (table, mut list) = (Every::default(), list());
        Stage::new(&one, 1.0, &table, &mut list)
            .expect("in view")
            .runs_vertically()
    };
    assert!(vertical(0.0, 1.0));
    assert!(vertical(0.0, -1.0));
    assert!(!vertical(-1.0, 0.0));
    assert!(!vertical(0.7, 0.7), "level counts as across");
}

/// The same one where [`list`] shows it.
fn seen_near(one: &EventSeen) -> EventSeen {
    let mut near = one.clone();
    near.place = place();
    near.place_before = place();
    near
}

/// The old canvas laid a picture's box and moved it up after: far down a city the other order gives another last digit.
#[test]
fn a_pictures_box_is_laid_and_lifted_after() {
    let mut one = seen("cyclist");
    one.has_a_way = true;
    // Just past a power of two, where the box's corner and its foot are held on two grids of 32 bits.
    one.place = Vec2::new(100.0, 65546.0);
    one.place_before = one.place;
    let half = Vec2::new(size().x() * 0.5, size().y());
    let found = (1..4000).any(|k| {
        one.travelled = f64::from(k) * 0.137;
        // Where the sine is the same at both places, the bob is too.
        let lift = Vec2::new(0.0, bob(&seen_near(&one)));
        let lifted_after = one.place - half + lift;
        let lifted_first = one.place + lift - half;
        if lifted_after == lifted_first {
            return false;
        }
        let (table, mut far) = (Every::default(), DrawList::default());
        far.begin(PictureNow::default());
        Stage::new(&one, 1.0, &table, &mut far)
            .expect("in view")
            .stand_lifted("a", Vec2::ZERO, false);
        let lines = far.drawn().to_vec();
        assert_eq!(pictures(&lines, &table)[0].1.position, lifted_after);
        assert_eq!(
            lines[0].feet,
            one.place.y(),
            "it sorts at its feet, not lifted"
        );
        true
    });
    assert!(found, "no place where the two orders differ");
}

#[test]
fn an_oval_shadow_lies_under_what_is_round_hops_with_it_and_none_under_what_casts_none() {
    let mut one = seen("cyclist");
    let (still, table) = laid(&one, |stage| stage.body_shadow(Vec2::new(5.0, 0.0)));
    let still = pictures(&still, &table);
    assert_eq!(still.len(), 1);
    assert_eq!(still[0].3, Layer::Shadows);
    let shape = one.row.ground_shape().expect("a ground");
    let oval = shape.shadow_ovals(place() + Vec2::new(5.0, 0.0))[0];
    assert_eq!(still[0].1, oval);
    one.has_a_way = true;
    one.travelled = below_zero();
    let lift = bob(&one);
    let (lifted, table) = laid(&one, |stage| stage.body_shadow(Vec2::new(5.0, 0.0)));
    assert!(near(
        pictures(&lifted, &table)[0].1.position,
        oval.position + Vec2::new(0.0, lift)
    ));
    let none = seen("schoolchildren");
    assert!(!none.row.look().casts_a_shadow());
    assert!(
        laid(&none, |stage| stage.body_shadow(Vec2::ZERO))
            .0
            .is_empty()
    );
}

#[test]
fn the_eight_views_turn_west_over_and_take_the_second_table_only_while_it_steps() {
    let first: &[(&str, &'static str)] = &[("side", "one")];
    let second: &[(&str, &'static str)] = &[("side", "two")];
    let shown = |way: u8, stepping: bool, second: &[(&str, &'static str)], casts, west| {
        let mut one = seen("cyclist");
        one.way = way;
        one.covered_last_step = if stepping { 1.0 } else { 0.0 };
        one.carried.gait_phase = 0.5;
        let (lines, table) = laid(&one, |stage| {
            stage.eight_view(first, second, casts, Vec2::ZERO, west);
        });
        let all = pictures(&lines, &table);
        let stood = all.iter().find(|p| p.3 == Layer::Entities).expect("a view");
        let shadows = all.iter().filter(|p| p.3 == Layer::Shadows).count();
        (stood.0.clone(), stood.2, shadows)
    };
    assert_eq!(
        shown(0, false, second, true, false),
        ("one".into(), false, 1)
    );
    assert_eq!(
        shown(4, false, second, true, false),
        ("one".into(), true, 1)
    );
    assert_eq!(
        shown(0, true, second, true, false),
        ("two".into(), false, 1)
    );
    assert_eq!(shown(0, true, &[], true, false).0, "one", "no second table");
    assert_eq!(
        shown(0, false, second, false, false).2,
        0,
        "no shadow asked for"
    );
    // A side view drawn facing west is turned over the other way round, and no other view is.
    assert!(shown(0, false, second, true, true).1);
    assert!(!shown(4, false, second, true, true).1);
    let mut down = seen("cyclist");
    down.way = 2;
    let front: &[(&str, &'static str)] = &[("front", "one")];
    let (lines, table) = laid(&down, |stage| {
        stage.eight_view(front, &[], false, Vec2::ZERO, true);
    });
    assert!(!pictures(&lines, &table)[0].2);
}

#[test]
fn a_vans_wheels_stay_on_the_road_behind_or_before_its_body_as_its_view_asks() {
    let body: &[(&str, &'static str)] = &[("side", "body"), ("front", "body")];
    let shown = |way: u8| {
        let mut van = seen("abduction");
        van.way = way;
        van.is_walking = true;
        van.travelled = (1..200)
            .map(f64::from)
            .find(|covered| wheel_bob::lift(*covered, 1.0) != 0.0)
            .expect("a lifted step");
        let (lines, table) = laid(&van, |stage| {
            stage.eight_view(body, &[], false, Vec2::ZERO, false);
        });
        (pictures(&lines, &table), bob(&van))
    };
    let (side, lift) = shown(0);
    assert_eq!(side[0].0, "body");
    assert_eq!(side[1].0, "events/unmarked_van_wheels");
    assert_eq!(side[0].1, {
        let on = standing_at(place());
        Rect::at(on.position + Vec2::new(0.0, lift), on.size)
    });
    assert!(near(side[1].1.position, standing_at(place()).position));
    let (front, _) = shown(2);
    assert_eq!(front[0].0, "events/unmarked_van_front_wheels");
    assert_eq!(front[1].0, "body");
    assert!(
        near(front[0].1.position, standing_at(place()).position),
        "on the road"
    );
}

/// The lines [`carets`] lays for a mark whose foot is at `tip`.
fn mark(tip: Vec2, strength: f64, lethal: bool, hollow: bool) -> Vec<Drawn> {
    let mut list = list();
    let color = if lethal {
        palette::MARK_LETHAL
    } else {
        palette::MARK_COSTLY
    };
    let width = event_pictures::MARK_WIDTH * (0.55 + 0.45 * strength);
    carets(tip, width, color, hollow, lethal, place().y(), &mut list);
    list.drawn().to_vec()
}

#[test]
fn the_caret_grows_and_rises_with_what_it_costs_and_is_doubled_for_what_ends_the_day() {
    let mut one = seen("food_cart");
    for (strength, lethal, warns) in [
        (0.0, false, false),
        (1.0, false, false),
        (0.5, true, false),
        (1.0, false, true),
        (1.0, true, true),
    ] {
        one.caret = Some(Caret {
            is_lethal: lethal,
            is_hollow: warns,
            strength,
        });
        one.is_telegraphing = warns;
        let height = event_pictures::MARK_HEIGHT + 10.0 * strength;
        let tip = place() + Vec2::new(0.0, -height);
        assert_eq!(
            laid(&one, |stage| stage.caret()).0,
            mark(tip, strength, lethal, warns),
            "{strength} {lethal} {warns}"
        );
    }
    one.caret = None;
    assert!(laid(&one, |stage| stage.caret()).0.is_empty());
}

#[test]
fn the_caret_flashes_three_times_a_second_while_its_thing_warns() {
    let mut one = seen("food_cart");
    one.caret = Some(Caret {
        is_lethal: false,
        is_hollow: true,
        strength: 1.0,
    });
    one.is_telegraphing = true;
    let third = 1.0 / event_pictures::MARK_FLASHES_PER_SECOND;
    let shows = |age: f64| {
        let mut one = one.clone();
        one.age = age;
        !laid(&one, |stage| stage.caret()).0.is_empty()
    };
    assert!(shows(0.0));
    assert!(shows(0.54 * third));
    assert!(!shows(0.56 * third));
    assert!(!shows(0.99 * third));
    assert!(shows(1.01 * third));
    one.is_telegraphing = false;
    one.age = 0.9 * third;
    assert!(
        !laid(&one, |stage| stage.caret()).0.is_empty(),
        "no flash once it has started"
    );
}

#[test]
fn the_caret_of_a_car_stands_over_its_body_and_none_stands_where_what_hangs_hides_its_near_end() {
    let mut van = seen("abduction");
    van.caret = Some(Caret {
        is_lethal: false,
        is_hollow: false,
        strength: 1.0,
    });
    let (lines, _) = laid(&van, |stage| stage.caret());
    let (table, mut shown) = (Every::default(), list());
    let stage = Stage::new(&van, 1.0, &table, &mut shown).expect("in view");
    let drop = stage.body_anchor(stage.view().0).y();
    assert!(drop > 0.0);
    let height = event_pictures::MARK_HEIGHT + 10.0;
    assert_eq!(
        lines,
        mark(place() + Vec2::new(0.0, drop - height), 1.0, false, false)
    );

    let mut cart = seen("food_cart");
    cart.caret = van.caret;
    let south = cart.row.ground_shape().expect("a ground").reach();
    assert!(south > 5.0);
    let hidden_at = |foremost: Vec2| {
        let dark = Rect::new(foremost.x() - 1.0, foremost.y() - 1.0, 2.0, 2.0);
        let (table, mut list) = (Every::default(), list());
        list.lie_under(&Overhangs {
            areas: vec![(dark, dark)],
        });
        Stage::new(&cart, 1.0, &table, &mut list)
            .expect("in view")
            .caret();
        list.drawn().is_empty()
    };
    assert!(hidden_at(place() + Vec2::new(0.0, south)));
    assert!(!hidden_at(place()), "the near end is what has to be out");
}
