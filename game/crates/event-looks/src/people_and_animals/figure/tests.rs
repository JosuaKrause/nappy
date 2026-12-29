//! The looks of one figure or thing: each in its own row's pictures, what a state changes of them, the pack and the chase
//! along the ground they covered, the mast's lamp and what lies flat.

use super::{FigureLook, PartLayer};
use crate::common::picture_of;
use crate::people_and_animals::testing::{
    Every, Picture, Shot, list, near, place, seen, size, standing_at,
};
use base::{Color, Rect, Vec2, palette};
use facts::BodyStance;
use paint::{Drawn, Look, PartOf};
use ports::{EventSeen, FigurePose, ModelledFigure};
use rows::event_pictures;
use std::cell::RefCell;
use std::rc::Rc;

fn whole() -> FigureLook {
    FigureLook::new(&|_| Vec::new())
}

fn drawn(one: &EventSeen) -> Shot {
    Shot::of(&whole(), one)
}

fn side(table: &[(&str, &'static str)]) -> String {
    picture_of(table, "side").expect("a side view").to_owned()
}

#[test]
fn each_row_is_drawn_in_its_own_pictures_in_the_view_it_faces() {
    for (id, table) in [
        ("cat_dash", event_pictures::CAT_RUNNING_BY_VIEW),
        ("alley_mouse", event_pictures::MOUSE_BY_VIEW),
        ("neighbor", event_pictures::NEIGHBOR_BY_VIEW),
        ("busker", event_pictures::BUSKER_BY_VIEW),
        ("cyclist", event_pictures::CYCLIST_BY_VIEW),
        (
            "chatting_mother",
            event_pictures::CHATTING_MOTHER_WALKING_BY_VIEW,
        ),
        ("poster_crew", event_pictures::POSTER_CREW_BY_VIEW),
        (
            "poster_crew_square",
            event_pictures::POSTER_CREW_SQUARE_BY_VIEW,
        ),
    ] {
        for (way, view) in event_pictures::EIGHT_VIEW_BY_SECTOR.iter().enumerate() {
            let mut one = seen(id);
            one.way = way as u8;
            let shot = drawn(&one);
            let name = picture_of(table, view).expect("a view");
            let expected = Picture {
                name: name.to_owned(),
                on: standing_at(place()),
                is_mirrored: base::eight_direction::is_mirrored(way as i64),
                tint: Color::WHITE,
            };
            assert_eq!(shot.pictures(), [expected], "{id} going {way}");
            assert_eq!(shot.shadows().len(), 1, "{id} stands on its shadow");
        }
    }
}

#[test]
fn a_stride_a_crouch_a_chat_and_a_rider_change_the_table() {
    let mut cat = seen("cat_dash");
    cat.covered_last_step = 1.0;
    cat.carried.gait_phase = 0.5;
    assert_eq!(
        drawn(&cat).names(),
        [side(event_pictures::CAT_RUNNING_BY_VIEW_B)]
    );
    cat.is_telegraphing = true;
    assert_eq!(
        drawn(&cat).names(),
        [side(event_pictures::CAT_CROUCHED_BY_VIEW)]
    );
    for (id, second) in [
        ("alley_mouse", event_pictures::MOUSE_BY_VIEW_B),
        ("neighbor", event_pictures::NEIGHBOR_BY_VIEW_B),
        ("cyclist", event_pictures::CYCLIST_BY_VIEW_B),
    ] {
        let mut one = seen(id);
        one.covered_last_step = 1.0;
        one.carried.gait_phase = 0.5;
        assert_eq!(drawn(&one).names(), [side(second)], "{id}");
    }
    let mut mother = seen("chatting_mother");
    mother.covered_last_step = 1.0;
    mother.carried.gait_phase = 0.5;
    assert_eq!(
        drawn(&mother).names(),
        [side(event_pictures::CHATTING_MOTHER_WALKING_BY_VIEW_B)]
    );
    let chats = |is_chatting| ports::GuardNow {
        is_chatting,
        is_a_boom: false,
        is_raised: false,
        moved_at: 0.0,
        detains_her: false,
        detains_again: false,
        inspects_her: false,
        has_chatted: false,
        is_warning: false,
        is_gone: false,
        detain_distance: 0.0,
        detains_for: 0.0,
        feet: Vec2::ZERO,
    };
    mother.guard = Some(chats(true));
    assert_eq!(
        drawn(&mother).names(),
        [side(event_pictures::CHATTING_MOTHER_TALKING_BY_VIEW)]
    );
    mother.guard = Some(chats(false));
    assert_eq!(
        drawn(&mother).names(),
        [side(event_pictures::CHATTING_MOTHER_WALKING_BY_VIEW_B)]
    );
    let mut rider = seen("cyclist");
    rider.is_the_pelican = true;
    assert_eq!(
        drawn(&rider).names(),
        [side(event_pictures::PELICAN_BY_VIEW)]
    );
}

#[test]
fn layers_are_cut_once_and_only_of_a_picture_whose_second_frame_differs() {
    let asked = RefCell::new(Vec::new());
    FigureLook::new(&|picture| {
        asked.borrow_mut().push(picture.to_owned());
        Vec::new()
    });
    let mut expected = Vec::new();
    for (first, second) in [
        (
            event_pictures::BUSKER_BY_VIEW,
            event_pictures::BUSKER_BY_VIEW_B,
        ),
        (
            event_pictures::POSTER_CREW_BY_VIEW,
            event_pictures::POSTER_CREW_BY_VIEW_B,
        ),
    ] {
        for &(view, name) in first {
            if picture_of(second, view) != Some(name) {
                expected.push(name.to_owned());
            }
        }
    }
    assert_eq!(asked.into_inner(), expected);
}

#[test]
fn a_busker_or_poster_crew_with_no_layers_shows_its_whole_picture_of_the_frame() {
    for (id, second, period) in [
        (
            "busker",
            event_pictures::BUSKER_BY_VIEW_B,
            event_pictures::BUSKER_STRUM_PERIOD,
        ),
        (
            "poster_crew",
            event_pictures::POSTER_CREW_BY_VIEW_B,
            event_pictures::POSTER_CREW_PASTE_PERIOD,
        ),
    ] {
        // The view the camera sees from behind is one of those whose two frames differ for both.
        let way = 6;
        let view = event_pictures::EIGHT_VIEW_BY_SECTOR[way];
        let mut one = seen(id);
        one.way = way as u8;
        one.clock = period * 0.75;
        let name = picture_of(second, view).expect("a view");
        assert_eq!(drawn(&one).names(), [name], "{id}");
    }
}

#[test]
fn a_layer_with_one_frame_stays_and_a_crew_swaps_in_its_own_time() {
    let look = FigureLook::new(&|picture| {
        vec![
            PartLayer {
                picture: format!("{picture} still"),
                picture_b: None,
                rect: Rect::new(-10.0, -30.0, 20.0, 30.0),
            },
            PartLayer {
                picture: format!("{picture} arm"),
                picture_b: Some(format!("{picture} arm up")),
                rect: Rect::new(2.0, -20.0, 6.0, 8.0),
            },
        ]
    });
    let way = 6;
    let name = picture_of(
        event_pictures::POSTER_CREW_BY_VIEW,
        event_pictures::EIGHT_VIEW_BY_SECTOR[way],
    )
    .expect("a view");
    let mut one = seen("poster_crew");
    one.way = way as u8;
    one.clock = event_pictures::POSTER_CREW_PASTE_PERIOD * 0.75;
    let shot = Shot::of(&look, &one);
    assert_eq!(
        shot.names(),
        [format!("{name} still"), format!("{name} arm up")]
    );
    assert_eq!(shot.shadows().len(), 1);
    let still = shot.pictures()[0].on;
    assert_eq!(still, Rect::new(90.0, 70.0, 20.0, 30.0));
}

#[test]
fn a_food_cart_lies_along_the_curb_of_its_street_and_faces_west_turned_over() {
    let mut cart = seen("food_cart");
    assert_eq!(drawn(&cart).names(), [event_pictures::FOOD_CART_END]);
    assert!(!drawn(&cart).pictures()[0].is_mirrored);
    cart.axis = Vec2::DOWN;
    cart.facing = Vec2::LEFT;
    let shot = drawn(&cart);
    assert_eq!(shot.names(), [event_pictures::FOOD_CART]);
    assert!(shot.pictures()[0].is_mirrored);
    assert_eq!(shot.pictures()[0].on, standing_at(place()));
    assert!(!shot.shadows().is_empty());
}

/// The way its street lies and not the way its long side runs: seen from its end, a cart's long side is the one that leads
/// away.
#[test]
fn a_food_cart_that_stands_goes_by_its_street() {
    for (lies_up, long_side, name) in [
        (true, Vec2::RIGHT, event_pictures::FOOD_CART),
        (false, Vec2::DOWN, event_pictures::FOOD_CART_END),
    ] {
        let mut cart = seen("food_cart");
        cart.axis = long_side;
        let stance = BodyStance::new(
            &cart.row,
            cart.place,
            lies_up,
            false,
            cart.facing,
            None,
            None,
        );
        cart.stance = Some(Rc::new(stance));
        assert_eq!(drawn(&cart).names(), [name]);
    }
}

#[test]
fn a_crater_lies_flat_round_its_middle_with_no_shadow() {
    for (id, name, anchor) in [
        (
            "impact_crater",
            event_pictures::IMPACT_CRATER,
            event_pictures::CRATER_ANCHOR,
        ),
        (
            "lane_crater",
            event_pictures::LANE_CRATER,
            event_pictures::LANE_CRATER_ANCHOR,
        ),
    ] {
        let shot = drawn(&seen(id));
        assert_eq!(shot.names(), [name]);
        assert_eq!(
            shot.pictures()[0].on,
            Rect::at(place() - anchor, size()),
            "{id}"
        );
        assert!(shot.shadows().is_empty());
    }
}

#[test]
fn a_mast_shows_amber_as_a_broadcast_is_coming_green_with_its_pulse_and_no_lamp_once_silenced() {
    let mut mast = seen("loudspeaker");
    let (every, warns) = (mast.row.pulses_every(), mast.row.telegraphs_for());
    assert!(warns > 0.0 && warns < every);
    let of = |one: &EventSeen| {
        let shot = drawn(one);
        let lamp = shot
            .pictures()
            .into_iter()
            .find(|p| p.name == event_pictures::MAST_LAMP);
        (shot.names(), lamp.map(|p| (p.tint, p.on)))
    };
    let amber = Some((
        palette::SIGNAL_AMBER,
        standing_at(place() + event_pictures::MAST_LAMP_AT),
    ));
    let green = Some((
        palette::SIGNAL_GREEN,
        standing_at(place() + event_pictures::MAST_LAMP_AT),
    ));
    let speaking = [
        event_pictures::MAST,
        event_pictures::MAST_LAMP,
        event_pictures::SOUND_PULSE,
    ];
    for age in [0.0, warns * 0.99, every + 0.1] {
        mast.age = age;
        assert_eq!(of(&mast).1, amber, "at {age}");
        assert_eq!(of(&mast).0, speaking[..2], "at {age}");
    }
    for age in [warns * 1.01, every - 0.1] {
        mast.age = age;
        assert_eq!(of(&mast).1, green, "at {age}");
        assert_eq!(of(&mast).0, speaking, "at {age}");
    }
    let pulse = drawn(&mast).pictures()[2].on;
    assert_eq!(pulse, standing_at(place() + event_pictures::MAST_PULSE_AT));
    mast.is_silenced = true;
    assert_eq!(of(&mast).0, [event_pictures::MAST]);
}

#[test]
fn the_shouter_walks_between_two_steps_and_rants_on_its_own_ground() {
    let mut man = seen("homeless_yeller");
    man.travelled = 40.0;
    man.covered_last_step = 3.0;
    let figure = ModelledFigure::Shouter;
    let at = |between: f64| {
        let shot = Shot::between(&whole(), &man, between);
        (shot.pictures()[0].name.clone(), shot.pictures()[0].on)
    };
    let drawn_ground = |between: f64| base::DrawnStep::between_ticks(40.0, 3.0, between);
    for between in [0.0, 1.0] {
        let ground = drawn_ground(between);
        let pose = FigurePose::Walking;
        let (name, on) = at(between);
        assert_eq!(name, figure.picture(pose, 0, ground, None));
        let foot = place() + figure.off_his_ground(pose, 0, ground) + figure.foot();
        assert!(near(on.position, standing_at(foot).position), "{on:?}");
    }
    assert_ne!(at(0.0).1, at(1.0).1);
    man.carried.is_ranting = true;
    man.carried.rant_ground = 17.0;
    // As far on from the step's ground as the walk is drawn.
    let ground = 17.0 + (drawn_ground(0.0) - 40.0);
    let shot = Shot::between(&whole(), &man, 0.0);
    assert_eq!(
        shot.names(),
        [figure.picture(FigurePose::Ranting, 0, ground, None)]
    );
    assert_eq!(shot.shadows().len(), 1);
    assert_eq!(
        shot.shadows()[0].name,
        figure.shadow(FigurePose::Ranting, 0, ground).0
    );
}

#[test]
fn a_modelled_man_does_not_hop_as_he_leaves() {
    let mut man = seen("homeless_yeller");
    man.travelled = 4.0 / event_pictures::BOB_PER_PX;
    let stands = drawn(&man).pictures()[0].on;
    man.phase = ports::EventPhase::Leaving;
    assert!(near(drawn(&man).pictures()[0].on.position, stands.position));
}

/// Where each child of a pack with no way behind it stands: straight back, across by its place and its weave.
fn straight_back(covered: f64) -> Vec<Vec2> {
    let slots: [(f64, f64); 5] = [
        (0.0, 0.0),
        (13.0, 10.0),
        (21.0, -9.0),
        (31.0, 4.0),
        (40.0, -12.0),
    ];
    let weave = |i: usize| {
        let turn = std::f64::consts::TAU * covered / 40.0 + i as f64 * 1.7;
        if i == 0 {
            0.0
        } else {
            3.0 * base::angles::sin(turn)
        }
    };
    let at =
        |(i, (back, across)): (usize, (f64, f64))| place() + Vec2::new(-back, -(across + weave(i)));
    slots.into_iter().enumerate().map(at).collect()
}

#[test]
fn five_children_run_in_a_pack_farthest_first_each_in_its_slot() {
    for covered in [0.0, 25.0] {
        let mut pack = seen("schoolchildren");
        pack.travelled = covered;
        let shot = drawn(&pack);
        let places = straight_back(covered);
        let mut order: Vec<usize> = (0..5).collect();
        order.sort_by(|a, b| places[*a].y().total_cmp(&places[*b].y()));
        // Its step is a share of 16 px on from the child before, and the two kinds take turns down the pack.
        let name = |i: usize| {
            let second = ((covered / 16.0 + i as f64 * 0.37).floor() as i64) % 2 == 1;
            side(match (i % 2 == 0, second) {
                (true, false) => event_pictures::SCHOOLCHILD_A_BY_VIEW,
                (true, true) => event_pictures::SCHOOLCHILD_A_BY_VIEW_B,
                (false, false) => event_pictures::SCHOOLCHILD_B_BY_VIEW,
                (false, true) => event_pictures::SCHOOLCHILD_B_BY_VIEW_B,
            })
        };
        assert_eq!(
            shot.names(),
            order.iter().map(|i| name(*i)).collect::<Vec<_>>()
        );
        for (picture, i) in shot.pictures().iter().zip(&order) {
            assert!(
                near(picture.on.position, standing_at(places[*i]).position),
                "{i}"
            );
        }
        // The pack's row casts no shadow of a body; each child stands on an oval of its own.
        let ovals = shot.shadows();
        assert_eq!(ovals.len(), 5);
        for (oval, i) in ovals.iter().zip(&order) {
            assert!(near(oval.on.center(), places[*i] + oval_off()), "{i}");
            assert!(oval.on.size.x() >= 8.0 && oval.on.size.x() < 16.0);
        }
    }
}

/// How far the middle of a round shadow lies from the feet it is under.
fn oval_off() -> Vec2 {
    base::GroundShape::point(4.0).shadow_ovals(Vec2::ZERO)[0].center()
}

#[test]
fn a_child_still_short_of_a_corner_faces_the_way_the_leader_went_there() {
    let mut pack = seen("schoolchildren");
    // The leader came down the screen for 30 px and has run 100 px east since.
    pack.trail = vec![Vec2::new(0.0, 70.0), Vec2::new(0.0, 100.0), place()];
    pack.trail_covered = 0.0;
    let mut straight = pack.clone();
    straight.trail = vec![Vec2::new(0.0, 100.0), place()];
    let of_view = |view: &str, one: &EventSeen| {
        let tables = [
            event_pictures::SCHOOLCHILD_A_BY_VIEW,
            event_pictures::SCHOOLCHILD_A_BY_VIEW_B,
            event_pictures::SCHOOLCHILD_B_BY_VIEW,
            event_pictures::SCHOOLCHILD_B_BY_VIEW_B,
        ];
        let names: Vec<&str> = tables
            .iter()
            .map(|table| picture_of(table, view).expect("a view"))
            .collect();
        let shot = drawn(one);
        shot.names()
            .iter()
            .filter(|name| names.contains(&name.as_str()))
            .count()
    };
    assert_eq!(of_view("side", &straight), 5);
    pack.trail = vec![Vec2::new(95.0, 0.0), Vec2::new(95.0, 100.0), place()];
    // The leader, round the corner, faces the way it goes; those whose ground runs down the screen face down.
    assert!(of_view("front", &pack) >= 3, "{:?}", drawn(&pack).names());
    assert!(of_view("side", &pack) >= 1);
}

#[test]
fn the_policeman_runs_his_reach_behind_the_robber_and_the_nearer_of_the_two_is_drawn_last() {
    let mut chase = seen("street_chase");
    let back = chase.row.look().trails_behind();
    let (robber, policeman) = (ModelledFigure::Robber, ModelledFigure::Policeman);
    let (fleeing, running) = (FigurePose::Fleeing, FigurePose::Running);
    chase.travelled = 100.0;
    let his = |way: u8| {
        (
            robber.picture(fleeing, way, 100.0, None),
            policeman.picture(running, way, 100.0 - back, None),
        )
    };
    // Straight back behind the way he faces: level, so the policeman first and the robber over him.
    let shot = drawn(&chase);
    let (the_robber, the_policeman) = his(0);
    assert_eq!(shot.names(), [the_policeman.clone(), the_robber.clone()]);
    assert_eq!(shot.loud(), [the_robber], "the policeman costs her nothing");
    let is_his = |line: &&Drawn| line.of == PartOf::ItsCompany;
    assert_eq!(shot.lines.iter().filter(is_his).count(), 1);
    let foot = place() + Vec2::new(-back, 0.0) + policeman.off_his_ground(running, 0, 100.0 - back);
    assert!(near(
        shot.pictures()[0].on.position,
        standing_at(foot + policeman.foot()).position
    ));
    assert_eq!(shot.shadows().len(), 2);
    // Running up the screen the policeman is nearer, so he is drawn over the robber.
    chase.facing = Vec2::UP;
    chase.way = 6;
    let (the_robber, the_policeman) = his(6);
    assert_eq!(drawn(&chase).names(), [the_robber, the_policeman]);
    chase.facing = Vec2::DOWN;
    chase.way = 2;
    let (the_robber, the_policeman) = his(2);
    assert_eq!(drawn(&chase).names(), [the_policeman, the_robber]);
}

#[test]
fn the_policeman_faces_the_way_the_ground_he_is_on_runs() {
    let mut chase = seen("street_chase");
    let back = chase.row.look().trails_behind();
    // The robber came down the screen and turned east 10 px ago: the policeman is still coming down.
    chase.trail = vec![Vec2::new(90.0, 0.0), Vec2::new(90.0, 100.0), place()];
    chase.trail_covered = 500.0;
    let shot = drawn(&chase);
    let running = FigurePose::Running;
    let name = ModelledFigure::Policeman.picture(running, 2, 500.0 - back, None);
    assert!(shot.names().contains(&name), "{:?}", shot.names());
    let robber = ModelledFigure::Robber.picture(FigurePose::Fleeing, 0, 500.0, None);
    assert_eq!(shot.names()[1], robber);
}

#[test]
fn the_caret_is_over_a_figure_after_its_picture() {
    let mut cat = seen("cat_dash");
    cat.caret = Some(ports::Caret {
        is_lethal: false,
        is_hollow: false,
        strength: 1.0,
    });
    let (table, mut all) = (Every::default(), list());
    whole().draw(&cat, 1.0, &table, &mut all);
    let lines = all.drawn();
    let picture = lines
        .iter()
        .position(|line| matches!(line.what, paint::Shape::Picture { .. } if line.layer == paint::Layer::Entities))
        .expect("the cat");
    let mark = lines
        .iter()
        .position(|line| matches!(line.what, paint::Shape::Outline(_)))
        .expect("its caret");
    assert!(picture < mark);
}

#[test]
fn a_follower_takes_a_corner_over_24_px_of_ground_either_side() {
    let mut chase = seen("street_chase");
    let back = chase.row.look().trails_behind();
    // The robber turned east 6 px of ground nearer to himself than where the policeman runs now.
    let corner = Vec2::new(place().x() - (back - 6.0), place().y());
    chase.trail = vec![Vec2::new(corner.x(), 0.0), corner, place()];
    chase.trail_covered = 500.0;
    let running = FigurePose::Running;
    let turning = ModelledFigure::Policeman.picture(running, 1, 500.0 - back, None);
    let names = drawn(&chase).names();
    assert!(
        names.contains(&turning),
        "he is on the slant already: {names:?}"
    );
}
