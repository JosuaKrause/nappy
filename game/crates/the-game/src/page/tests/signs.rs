//! The signs over her walk, which the root hands from one part to another: the glow round what excites the baby, the
//! carets, the badges at the screen's edge, the arrow home and the lines she is taught.

use super::*;
use crate::play::tests::whole_days::comes;
use paint::{Pictures, Shine};
use ports::SourceId;

fn show_for(page: &mut Page, desk: &mut Desk, pictures: u32) {
    for _ in 0..pictures {
        desk.show(page, 1, 0.0, &[]);
    }
}

/// Whose rims the last picture draws.
fn glowing(page: &Page) -> Vec<SourceId> {
    let play = play_of(page);
    let rims = play.rims_now();
    let drawn = play.last_drawn().drawn().iter();
    let halos = drawn.filter_map(|drawn| match drawn.shine {
        Shine::Halo(number) => Some(rims[number as usize].0),
        _ => None,
    });
    halos.collect()
}

/// An event beside her and a car right before her both charge the meter, and each is drawn with its glow.
#[test]
fn what_excites_the_baby_is_drawn_glowing() {
    let (mut page, mut desk) = Desk::walked("day=5&invincible", WIDE, false);
    let play = play_in(&mut page);
    crate::people::tests::before_a_car(play, 90.0);
    let at = play.day().her().now().place + Vec2::new(64.0, 0.0);
    comes(play, "leaf_blower", at);
    let (mut of_an_event, mut of_the_crowd) = (false, false);
    for _ in 0..20 {
        desk.show(&mut page, 1, 0.0, &[]);
        let glow = glowing(&page);
        of_an_event |= glow.iter().any(|id| matches!(id, SourceId::Event(_)));
        of_the_crowd |= glow.iter().any(|id| matches!(id, SourceId::Crowd(_)));
    }
    assert!(of_an_event && of_the_crowd, "{of_an_event} {of_the_crowd}");
}

/// The carets over things, as many as the last picture has: the small triangles in the two marks' colors.
fn carets(page: &Page) -> usize {
    let drawn = play_of(page).last_drawn().drawn().iter();
    let carets = drawn.filter(|drawn| {
        let is_marked =
            [base::palette::MARK_COSTLY, base::palette::MARK_LETHAL].contains(&drawn.tint);
        is_marked && matches!(&drawn.what, paint::Shape::Outline(corners) if corners.len() == 3)
    });
    carets.count()
}

/// The beat on a loss shows what did it and nothing else to look at.
#[test]
fn no_caret_stays_in_the_beat_on_a_loss() {
    let (mut page, mut desk) = Desk::walked("day=5", WIDE, false);
    let play = play_in(&mut page);
    crate::people::tests::before_a_car(play, 8.0);
    let at = play.day().her().now().place + Vec2::new(0.0, 120.0);
    comes(play, "leaf_blower", at);
    show_for(&mut page, &mut desk, 2);
    assert!(carets(&page) > 0, "before it strikes her");
    desk.until(&mut page, 60, |page| play_of(page).end().is_some());
    show_for(&mut page, &mut desk, 2);
    assert_eq!(page.front.stands(), Stands::Nothing, "the beat");
    assert_eq!(carets(&page), 0);
}

/// The pictures of the badges at the screen's edge laid in the last picture over the world: the fire truck's pictogram, and
/// the yellow sign that flashes over it.
fn on_the_badges(page: &Page) -> (usize, usize) {
    let pictures = &play_of(page).made.pictures;
    let count = |name: &str| {
        let is_it = |drawn: &&paint::Drawn| matches!(&drawn.what, paint::Shape::Picture { picture, .. } if pictures.name(*picture) == name);
        page.over.drawn().iter().filter(is_it).count()
    };
    (count("ui/edge_fire_truck"), count("ui/edge_sign_solid"))
}

/// The yellow sign flashes with the play: in a pause it stands still, shown or gone.
#[test]
fn the_yellow_sign_flashes_and_stands_still_in_a_pause() {
    let (mut page, mut desk) = Desk::walked("day=5&invincible", WIDE, false);
    let at = her(&page) + Vec2::new(900.0, 0.0);
    comes(play_in(&mut page), "fire_truck", at);
    show_for(&mut page, &mut desk, 1);
    assert_eq!(on_the_badges(&page), (1, 1));
    desk.until(&mut page, 60, |page| on_the_badges(page) == (1, 0));
    desk.press(&mut page, Key::Escape);
    assert_eq!(page.front.stands(), Stands::Pause);
    for _ in 0..90 {
        desk.show(&mut page, 1, 0.0, &[]);
        assert_eq!(on_the_badges(&page).1, 0);
    }
    desk.press(&mut page, Key::Escape);
    desk.until(&mut page, 60, |page| on_the_badges(page) == (1, 1));
}

/// How many distances are said over the world, the arrow's alone.
fn distances(page: &Page) -> usize {
    let drawn = page.over.drawn().iter();
    let said = drawn.filter(
        |drawn| matches!(&drawn.what, paint::Shape::Text { words, .. } if words.ends_with(" m")),
    );
    said.count()
}

#[test]
fn what_is_warned_of_out_of_sight_has_its_badge_at_the_edge() {
    let (mut page, mut desk) = Desk::walked("day=5", WIDE, false);
    show_for(&mut page, &mut desk, 2);
    assert_eq!(on_the_badges(&page).0, 0);
    let at = her(&page) + Vec2::new(900.0, 0.0);
    comes(play_in(&mut page), "fire_truck", at);
    show_for(&mut page, &mut desk, 2);
    assert_eq!(on_the_badges(&page).0, 1);
    assert_eq!(distances(&page), 0, "a badge says no distance");
}

/// A thing under the stick's run button is not seen, though the camera's picture holds it: its badge says it is there.
/// Without the buttons it is in sight and has none.
#[test]
fn what_lies_under_the_controls_has_its_badge() {
    for (query, has_touch, is_hidden) in [("controls=joystick", true, true), ("", false, false)] {
        let (mut page, mut desk) = Desk::walked(&format!("day=5&{query}"), WIDE, has_touch);
        show_for(&mut page, &mut desk, 40);
        assert_eq!(on_the_badges(&page).0, 0);
        // The lower right corner of the layout, well inside the picture.
        let under_the_thumb = Vec2::new(1225.0, 665.0);
        let camera = play_of(&page).view(1.0);
        let at = camera.center + (under_the_thumb - WIDE * 0.5) / camera.zoom;
        comes(play_in(&mut page), "fire_truck", at);
        show_for(&mut page, &mut desk, 1);
        assert_eq!(on_the_badges(&page).0 > 0, is_hidden, "{query}");
    }
}

/// With a sleeping baby and far from home the arrow says which way it is, and how far from where she stands.
#[test]
fn the_way_home_is_pointed_out_once_the_baby_sleeps() {
    let (mut page, mut desk) = Desk::walked("day=5&tile=60,20", WIDE, false);
    show_for(&mut page, &mut desk, 3);
    assert_eq!(distances(&page), 0);
    let (mut page, mut desk) = Desk::walked("day=5&meters=100,0&tile=60,20", WIDE, false);
    show_for(&mut page, &mut desk, 3);
    assert_eq!(distances(&page), 1);
    assert!(!is_said(&page, "0 m"));
}

/// The pause is named the first time she stops of her own accord, which the lines over her can only know from her.
#[test]
fn she_is_told_of_the_pause_when_she_stops_after_walking() {
    let (mut page, mut desk) = Desk::walked("day=5&invincible&tile=60,20", WIDE, false);
    let is_told = |page: &Page| is_said(page, "Press ");
    desk.show(&mut page, 1, 0.0, &[key(Key::Right, true)]);
    show_for(&mut page, &mut desk, 30);
    assert!(!is_told(&page));
    desk.show(&mut page, 1, 0.0, &[key(Key::Right, false)]);
    desk.until(&mut page, 400, is_told);
}

/// The third day's dog is sent after her in one of her steps, once she has walked a while, and the lines over her hear
/// of it: how to run is said.
#[test]
fn the_run_is_taught_as_the_dog_sets_out_after_her() {
    let (mut page, mut desk) = Desk::walked("day=3&invincible&tile=60,20", WIDE, false);
    let is_taught = |page: &Page| is_said(page, "Double tap to run");
    assert!(!is_taught(&page));
    desk.show(&mut page, 0, 0.0, &[key(Key::Right, true)]);
    desk.until(&mut page, 400, is_taught);
}

/// In the beat on a loss only what did it is lit: the badges, her mark and every other glow come down, and the car that
/// struck her glows full and white. Carries over `tests/test_loss_focus.gd` on the game.
#[test]
fn the_beat_on_a_loss_takes_down_the_badges_her_mark_and_every_glow_but_the_causes() {
    let (mut page, mut desk) = Desk::walked("day=5", WIDE, false);
    let play = play_in(&mut page);
    crate::people::tests::before_a_car(play, 90.0);
    let at = play.day().her().now().place;
    comes(play, "leaf_blower", at + Vec2::new(64.0, 0.0));
    comes(play, "fire_truck", at + Vec2::new(900.0, 0.0));
    desk.until(&mut page, 30, |page| play_of(page).rims_now().len() > 1);
    let alert = |page: &Page| play_of(page).day().her().seen().alert;
    assert!(on_the_badges(&page).0 > 0 && alert(&page) != ports::Alert::None);
    desk.until(&mut page, 60, |page| play_of(page).end().is_some());
    show_for(&mut page, &mut desk, 2);
    assert_eq!(page.front.stands(), Stands::Nothing, "the beat");
    assert_eq!(
        (on_the_badges(&page).0, alert(&page)),
        (0, ports::Alert::None)
    );
    let rims = play_of(&page).rims_now();
    let [(cause, glow)] = rims[..] else {
        panic!("the cause alone: {rims:?}");
    };
    assert!(matches!(cause, SourceId::Crowd(_)), "{cause:?}");
    assert_eq!((glow.color, glow.strength), (base::Color::WHITE, 1.0));
}
