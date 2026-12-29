//! The rules of what every look shares and of the looks of people and animals, on a made-up table of pictures.

use crate::common::Stage;
use crate::{DogWalkerLook, FigureLook, FlockLook, PartLayer, RankLook, SpreadLook};
use base::{CitySizes, Color, Rect, StreetLattice, Vec2};
use paint::{DrawList, Drawn, FakePictures, Layer, Look, Overhangs, PictureNow, Pictures, Shape};
use ports::{Caret, EventNow, EventPhase, EventSeen};
use rows::event_def::HEAT_HUNTS_LEVEL;
use rows::{EventCatalogue, EventDef, event_pictures};
use std::rc::Rc;

pub(crate) fn seen(id: &str) -> EventSeen {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let row = rows.by_id(id).expect("a row");
    let mut seen = EventSeen::of(&EventNow::standing(&row, Vec2::new(100.0, 100.0)));
    seen.facing = Vec2::RIGHT;
    seen.axis = Vec2::RIGHT;
    seen
}

/// The row as it is once the streets hunt her, where alone a roadblock's man comes after her.
pub(crate) fn hunting(id: &str) -> Rc<EventDef> {
    let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
    let rows = EventCatalogue::new(&EventCatalogue::shipped_charger_timing(), &lattice);
    let row = rows.by_id(id).expect("a row");
    rows.heated(&row, HEAT_HUNTS_LEVEL)
}

fn table(names: &[&str]) -> FakePictures {
    let sized = |name: &&str| ((*name).to_owned(), Vec2::new(20.0, 30.0));
    FakePictures(names.iter().map(sized).collect())
}

fn list() -> DrawList {
    let mut list = DrawList::default();
    list.begin(PictureNow {
        view: Rect::new(-1000.0, -1000.0, 3000.0, 3000.0),
        ..PictureNow::default()
    });
    list
}

/// The names of the pictures on the list, in the order added.
fn names(list: &DrawList, pictures: &FakePictures) -> Vec<String> {
    let name = |drawn: &Drawn| match drawn.what {
        Shape::Picture { picture, .. } | Shape::Part { picture, .. } => {
            Some(pictures.name(picture).to_owned())
        }
        _ => None,
    };
    list.drawn().iter().filter_map(name).collect()
}

fn figure() -> FigureLook {
    FigureLook::new(&|_| Vec::new())
}

#[test]
fn one_that_is_gone_or_out_of_the_view_is_not_drawn_and_one_between_two_steps_is_between() {
    let pictures = table(&[]);
    let mut list = list();
    let mut one = seen("cat_dash");
    one.place_before = Vec2::new(90.0, 100.0);
    let at = Stage::new(&one, 0.5, &pictures, &mut list).map(|stage| stage.at);
    assert_eq!(at, Some(Vec2::new(95.0, 100.0)));
    one.phase = EventPhase::Gone;
    assert!(Stage::new(&one, 1.0, &pictures, &mut list).is_none());
    one.phase = EventPhase::Running;
    (one.place, one.place_before) = (Vec2::new(5000.0, 0.0), Vec2::new(5000.0, 0.0));
    assert!(Stage::new(&one, 1.0, &pictures, &mut list).is_none());
}

#[test]
fn a_cat_crouches_while_it_warns_and_runs_after_in_the_view_it_faces() {
    let crouched = event_pictures::CAT_CROUCHED_BY_VIEW;
    let running = event_pictures::CAT_RUNNING_BY_VIEW;
    let of = |table: &[(&str, &'static str)], view: &str| {
        crate::common::picture_of(table, view).expect("a view")
    };
    let pictures = table(&[of(crouched, "side"), of(running, "side")]);
    let mut one = seen("cat_dash");
    one.is_telegraphing = true;
    let mut drawn = list();
    figure().draw(&one, 1.0, &pictures, &mut drawn);
    assert_eq!(names(&drawn, &pictures), [of(crouched, "side")]);
    one.is_telegraphing = false;
    let mut drawn = list();
    figure().draw(&one, 1.0, &pictures, &mut drawn);
    assert_eq!(names(&drawn, &pictures), [of(running, "side")]);
}

#[test]
fn a_part_of_a_busker_that_moves_shows_its_second_frame_half_of_each_round_and_is_turned_west() {
    let name = crate::common::picture_of(event_pictures::BUSKER_BY_VIEW, "side").expect("a view");
    let look = FigureLook::new(&|picture| {
        vec![PartLayer {
            picture: format!("{picture}+1"),
            picture_b: Some(format!("{picture}+2")),
            rect: Rect::new(2.0, -30.0, 10.0, 30.0),
        }]
    });
    let (first, second) = (format!("{name}+1"), format!("{name}+2"));
    let pictures = table(&[&first, &second]);
    let mut one = seen("busker");
    let mut drawn = list();
    look.draw(&one, 1.0, &pictures, &mut drawn);
    assert_eq!(names(&drawn, &pictures), [first]);
    one.clock = 0.25;
    one.way = 4;
    let mut drawn = list();
    look.draw(&one, 1.0, &pictures, &mut drawn);
    assert_eq!(names(&drawn, &pictures), [second]);
    let turned = drawn.drawn().iter().find_map(|line| match line.what {
        Shape::Picture { on, turn, .. } => Some((on, turn.is_mirrored)),
        _ => None,
    });
    assert_eq!(turned, Some((Rect::new(88.0, 70.0, 10.0, 30.0), true)));
}

#[test]
fn a_caret_flashes_while_it_warns_and_none_shows_under_what_hides_the_thing() {
    let pictures = table(&[]);
    let mut one = seen("cat_dash");
    one.caret = Some(Caret {
        is_lethal: false,
        is_hollow: false,
        strength: 1.0,
    });
    let lines = |one: &EventSeen, over: &Overhangs| {
        let mut drawn = list();
        drawn.lie_under(over);
        figure().draw(one, 1.0, &pictures, &mut drawn);
        drawn
            .drawn()
            .iter()
            .filter(|line| matches!(line.what, Shape::Outline(_)))
            .count()
    };
    let open = Overhangs::default();
    let shadow = lines(
        &EventSeen {
            caret: None,
            ..one.clone()
        },
        &open,
    );
    assert!(lines(&one, &open) > shadow);
    one.is_telegraphing = true;
    one.age = 0.2;
    assert_eq!(lines(&one, &open), shadow, "flashed off");
    one.is_telegraphing = false;
    let dark = Rect::new(0.0, 0.0, 400.0, 400.0);
    let over = Overhangs {
        areas: vec![(dark, dark)],
    };
    assert_eq!(lines(&one, &over), shadow);
}

#[test]
fn the_walked_dog_is_drawn_before_its_walker_where_it_is_farther_and_after_where_nearer() {
    use ports::{FigurePose, ModelledFigure};
    let walking = FigurePose::Walking;
    let man = ModelledFigure::DogWalker.picture(walking, 2, 0.0, None);
    let dog = ModelledFigure::WalkedDog.picture(walking, 2, 0.0, None);
    let pictures = table(&[&man, &dog]);
    let mut one = seen("dog_walker");
    one.way = 2;
    one.carried.dog_way = 2;
    let order = |one: &EventSeen| {
        let mut drawn = list();
        DogWalkerLook.draw(one, 1.0, &pictures, &mut drawn);
        names(&drawn, &pictures)
    };
    one.carried.dog_at = Vec2::new(0.0, 27.0);
    assert_eq!(order(&one), [man.clone(), dog.clone()]);
    one.carried.dog_at = Vec2::new(0.0, -27.0);
    assert_eq!(order(&one), [dog, man]);
}

#[test]
fn pigeons_are_drawn_farthest_first_each_as_high_as_it_flies() {
    let down =
        crate::common::picture_of(event_pictures::PIGEON_DOWN_BY_VIEW, "side").expect("a view");
    let up = crate::common::picture_of(event_pictures::PIGEON_BY_VIEW, "side").expect("a view");
    let pictures = table(&[down, up]);
    let mut one = seen("pigeon_flock");
    let bird = |y: f64, lift: f64| ports::BirdSeen {
        place: Vec2::new(0.0, y),
        lift,
        heading: Vec2::RIGHT,
        ..ports::BirdSeen::default()
    };
    one.flock = vec![bird(5.0, 0.0), bird(-5.0, 20.0)];
    let mut drawn = list();
    FlockLook.draw(&one, 1.0, &pictures, &mut drawn);
    assert_eq!(names(&drawn, &pictures), [up, down]);
}

#[test]
fn a_long_row_stands_in_slices_at_their_own_feet_round_where_its_body_stands() {
    let pictures = table(&[event_pictures::GUNMAN, event_pictures::BARRICADE_PILE]);
    let feet = |look: &dyn Look<EventSeen>, one: &EventSeen| {
        let mut drawn = list();
        look.draw(one, 1.0, &pictures, &mut drawn);
        let stood = drawn.drawn().iter().filter(|line| {
            line.layer == Layer::Entities && matches!(line.what, Shape::Picture { .. })
        });
        stood.map(|line| line.feet).collect::<Vec<_>>()
    };
    let mut gunmen = seen("firefight");
    gunmen.body_place = Vec2::new(100.0, 140.0);
    assert_eq!(feet(&RankLook, &gunmen), [140.0, 140.0]);
    let mut wall = seen("barricade");
    wall.axis = Vec2::DOWN;
    let down = feet(&SpreadLook, &wall);
    assert!(down.len() > 1);
    assert!(down.windows(2).all(|pair| pair[0] < pair[1]), "{down:?}");
}

/// The old game raised the node of the event, not the things that stand beside it on nodes of their own.
#[test]
fn what_is_written_of_the_event_itself_is_over_the_street_while_he_stands_with_his_hand_up() {
    let pictures = table(&["man", "post"]);
    for (row, raises) in [("roadblock", true), ("alley_robbery", false)] {
        let mut one = seen(row);
        one.row = hunting(row);
        one.caret = Some(Caret {
            is_lethal: false,
            is_hollow: false,
            strength: 1.0,
        });
        for is_standing in [false, true] {
            one.is_standing_for_its_notice = is_standing;
            let mut list = list();
            let mut stage = Stage::new(&one, 1.0, &pictures, &mut list).expect("in view");
            stage.stand("man", Vec2::ZERO, None, false, Color::WHITE);
            stage.add(Shape::Filled(Rect::new(0.0, 0.0, 1.0, 1.0)), Color::WHITE);
            stage.caret();
            let of_itself = stage.list.drawn().len();
            stage.stand_from(
                Vec2::new(5.0, 5.0),
                "post",
                Vec2::ZERO,
                None,
                false,
                Color::WHITE,
            );
            let expected = if is_standing && raises {
                Layer::Warning
            } else {
                Layer::Entities
            };
            let (itself, beside) = list.drawn().split_at(of_itself);
            assert!(itself.len() > 2, "{itself:?}");
            for drawn in itself {
                assert_eq!(drawn.layer, expected, "{row} {is_standing}: {drawn:?}");
            }
            assert_eq!(beside.len(), 1);
            assert_eq!(beside[0].layer, Layer::Entities);
        }
    }
}
