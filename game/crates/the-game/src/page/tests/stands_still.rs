//! What stands still where nothing steps: a screen that draws more often than the city steps shows pictures between two
//! steps, and one that shows a stopped world shows the same picture again and again.

use super::*;
use crate::play::tests::whole_days::comes;
use ports::LiveEvents;

/// How far into a step the pictures of a fast screen come.
const BETWEEN: [f64; 4] = [0.0, 0.33, 0.5, 0.9];

/// Everything in the next picture, `into` a step that is not due yet.
fn picture(page: &mut Page, desk: &mut Desk, into: f64) -> Vec<paint::Drawn> {
    desk.show(page, 0, into, &[]);
    play_of(page).last_drawn().drawn().to_vec()
}

/// How many lines of the picture are others than those of the first, where it is drawn `BETWEEN` two steps.
fn trembles(page: &mut Page, desk: &mut Desk) -> usize {
    let [first, others @ ..] = BETWEEN.map(|into| picture(page, desk, into));
    let differs = |other: &Vec<paint::Drawn>| {
        let pairs = other.iter().zip(&first).filter(|(one, two)| one != two);
        pairs.count() + other.len().abs_diff(first.len())
    };
    others.iter().map(differs).sum()
}

/// She walks to the left on a street with cars, a dog comes for her, and the glow round a man who blows leaves beside her is
/// coming up: all that a picture shows between two steps is under way.
fn walking() -> (Page, Desk) {
    let (mut page, mut desk) = Desk::walked("day=5&tile=60,20&invincible", WIDE, false);
    desk.show(&mut page, 1, 0.0, &[key(Key::Left, true)]);
    let at = her(&page) + Vec2::new(200.0, 0.0);
    let dog = comes(play_in(&mut page), "charging_dog", at);
    let runs = |page: &Page| {
        let living = play_of(page).events().living();
        living
            .seen(dog)
            .is_some_and(|dog| dog.place_before != dog.place)
    };
    desk.until(&mut page, 90, runs);
    let at = her(&page) + Vec2::new(64.0, 0.0);
    comes(play_in(&mut page), "leaf_blower", at);
    desk.show(&mut page, 1, 0.0, &[]);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(runs(&page));
    let play = play_of(&page);
    let she = play.day().her().seen();
    assert_ne!(she.place_before, she.place);
    assert_ne!(play.view(0.0), play.view(1.0));
    assert!(!play.rims_now().is_empty());
    assert!(play.counted()[1].cars > 0, "a car drives by");
    (page, desk)
}

#[test]
fn nothing_trembles_under_a_pause() {
    let (mut page, mut desk) = walking();
    let glowed = play_of(&page).rims_now();
    desk.show(&mut page, 1, 0.0, &[key(Key::Escape, true)]);
    assert_eq!(page.front.stands(), Stands::Pause);
    assert_eq!(play_of(&page).rims_now(), glowed);
    for _ in 0..3 {
        assert_eq!(trembles(&mut page, &mut desk), 0);
        desk.show(&mut page, 1, 0.0, &[]);
    }
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 30, |page| page.front.stands() == Stands::Nothing);
    desk.pace(&mut page, 3);
    assert!(trembles(&mut page, &mut desk) > 0, "it goes on");
}

#[test]
fn a_pause_the_left_window_opened_stands_still_too() {
    let (mut page, mut desk) = walking();
    desk.show(&mut page, 1, 0.0, &[ScreenInput::Hidden]);
    assert_eq!(page.front.stands(), Stands::Pause);
    assert_eq!(trembles(&mut page, &mut desk), 0);
}

/// The people, the cars and the one that struck her stand from the step after it, while the view still waits; behind the
/// evening's screen all of it stands.
#[test]
fn nothing_trembles_in_the_beat_on_a_loss_nor_behind_the_evening() {
    let (mut page, mut desk) = Desk::walked("day=5", WIDE, false);
    crate::people::tests::before_a_car(play_in(&mut page), 2.0);
    desk.until(&mut page, 60, |page| play_of(page).end().is_some());
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(play_of(&page).day().flow().loss_hold().is_some());
    assert_eq!(trembles(&mut page, &mut desk), 0);
    desk.until(&mut page, 300, |page| {
        page.front.stands() == Stands::Summary
    });
    assert_eq!(trembles(&mut page, &mut desk), 0);
}

/// Dusk ends the day before anybody has taken that step: nobody is drawn as if they had.
#[test]
fn whoever_the_end_kept_from_the_step_stands_in_its_first_picture() {
    let (mut page, mut desk) = Desk::walked("day=5&daylight=0.005", WIDE, false);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(trembles(&mut page, &mut desk) > 0);
    desk.until(&mut page, 300, |page| play_of(page).end().is_some());
    assert_eq!(trembles(&mut page, &mut desk), 0);
}

/// Before her first step, with the city laid and nothing stepped yet, and on a won day's evening.
#[test]
fn nothing_trembles_before_the_first_step_nor_once_the_day_is_won() {
    let (mut page, mut desk) = Desk::walked("day=5&meters=100,0", WIDE, false);
    assert_eq!(trembles(&mut page, &mut desk), 0);
    desk.until(&mut page, 300, |page| {
        page.front.stands() == Stands::Summary
    });
    assert_eq!(trembles(&mut page, &mut desk), 0);
}

/// What moves is drawn on its way from the one step to the next, each by itself: she, her view, the dog, the crowd.
#[test]
fn what_moves_is_drawn_between_two_steps() {
    let (mut page, mut desk) = walking();
    let mut on_the_way = |into: f64| {
        desk.show(&mut page, 0, into, &[]);
        ["mother", "dogs_charging", "crowd"].map(|sheet| {
            let drawn = play_of(&page).last_drawn().drawn().iter();
            let its = drawn.filter_map(|drawn| match &drawn.what {
                paint::Shape::Picture { picture, on, .. } => {
                    let lies_on = page.made.pictures().region(*picture).sheet;
                    (page.made.sheet(lies_on) == Some(sheet)).then_some(on.position)
                }
                _ => None,
            });
            its.collect::<Vec<Vec2>>()
        })
    };
    let (before, after) = (on_the_way(0.0), on_the_way(0.9));
    for (one, other) in before.iter().zip(&after) {
        assert!(!one.is_empty() && one != other, "{before:?}");
    }
}
