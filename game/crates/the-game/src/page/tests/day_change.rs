//! What goes over from a day that ends to the one that begins, and what does not: the press that left a screen, the glow,
//! the loss's own words and the last day's length.

use super::*;
use crate::play::tests::whole_days::comes;

fn to_the_evening(page: &mut Page, desk: &mut Desk) {
    desk.until(page, 900, |page| page.front.stands() == Stands::Summary);
}

/// Right of her as she stands at her door: a finger down there walks her to the right, as far as her stoop lets her.
fn right_of_her() -> ScreenInput {
    ScreenInput::Down(Pointer::Mouse, WIDE * 0.5 + Vec2::RIGHT * 400.0)
}

/// A finger laid down while her door brings her out walks her as soon as she is the player's, and not before.
#[test]
fn a_finger_held_at_her_door_walks_her_once_she_is_out() {
    let (mut page, mut desk) = at_the_title("day=5");
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 90, |page| page.front.stands() == Stands::Nothing);
    desk.show(&mut page, 1, 0.0, &[right_of_her()]);
    assert!(!is_walked(&page));
    desk.until(&mut page, 300, is_walked);
    let out_at = her(&page);
    desk.pace(&mut page, 10);
    assert!(her(&page).x() > out_at.x() + 5.0);
}

/// The press that has her out of her door at once is not one that says where to walk.
#[test]
fn the_press_that_has_her_out_at_once_does_not_walk_her() {
    let (mut page, mut desk) = at_the_title("");
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 90, |page| page.front.stands() == Stands::Nothing);
    // The first press cuts the view to her door, which then stands open for the next one to have her out.
    desk.press(&mut page, Key::Space);
    for _ in 0..8 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    assert!(!is_walked(&page));
    desk.show(&mut page, 1, 0.0, &[right_of_her()]);
    assert!(is_walked(&page), "that press had her out");
    let out_at = her(&page);
    desk.pace(&mut page, 10);
    assert_eq!(her(&page).x(), out_at.x());
}

/// The beat on a loss says in words what happened, where the evening's screen will say it.
#[test]
fn the_beat_on_a_loss_says_what_happened() {
    let (mut page, mut desk) = Desk::walked("day=5", WIDE, false);
    crate::people::tests::before_a_car(play_in(&mut page), 2.0);
    desk.until(&mut page, 60, |page| play_of(page).end().is_some());
    let said = play_of(&page).evening().expect("the day is over");
    let words: String = said.title.chars().take(12).collect();
    assert!(!is_said(&page, &words), "the view closes in on it first");
    let as_she_walks = play_of(&page).view(1.0).zoom;
    desk.until(&mut page, 300, |page| {
        assert_eq!(page.front.stands(), Stands::Nothing, "not said in the beat");
        is_said(page, &words)
    });
    to_the_evening(&mut page, &mut desk);
    let zoom = play_of(&page).view(1.0).zoom;
    assert!(zoom > 1.2 * as_she_walks, "{zoom} from {as_she_walks}");
}

/// How strong each rim of the last picture is.
fn rims(page: &Page) -> Vec<f64> {
    let rims = play_of(page).rims_now();
    rims.iter().map(|(_, glow)| glow.strength).collect()
}

/// A man with a leaf blower comes beside her on an open sidewalk, and `pictures` go by.
fn beside_a_leaf_blower(query: &str, pictures: u32) -> (Page, Desk) {
    let (mut page, mut desk) = Desk::walked(query, WIDE, false);
    let at = her(&page) + Vec2::new(64.0, 0.0);
    comes(play_in(&mut page), "leaf_blower", at);
    for _ in 0..pictures {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    (page, desk)
}

/// Nothing of the world goes on behind a screen: a glow that was coming up stands as it was.
#[test]
fn a_glow_stands_still_behind_the_pause() {
    let (mut page, mut desk) = beside_a_leaf_blower("day=5&tile=60,20", 8);
    desk.press(&mut page, Key::Escape);
    let stood = rims(&page);
    assert!(!stood.is_empty());
    for _ in 0..10 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    assert_eq!(rims(&page), stood);
}

/// Behind the title and at her door nothing glows, however loud the street: the glow is for a day that is walked.
#[test]
fn nothing_glows_before_she_walks() {
    let (mut page, mut desk) = at_the_title("day=5");
    let at = her(&page) + Vec2::new(0.0, 80.0);
    comes(play_in(&mut page), "leaf_blower", at);
    for _ in 0..30 {
        desk.show(&mut page, 1, 0.0, &[]);
        assert_eq!(rims(&page), [0.0; 0], "behind the title");
    }
    desk.press(&mut page, Key::Space);
    let mut pictures = 0;
    while !is_walked(&page) {
        assert!(pictures < 300, "it never comes to that");
        assert_eq!(rims(&page), [0.0; 0], "at her door");
        desk.show(&mut page, 1, 0.0, &[]);
        pictures += 1;
    }
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(!rims(&page).is_empty(), "the same man, once she walks");
}

#[test]
fn no_glow_of_yesterday_is_in_the_next_morning() {
    let (mut page, mut desk) = beside_a_leaf_blower("day=5&tile=60,20&daylight=0.02", 100);
    assert!(!rims(&page).is_empty(), "the day ends with a glow up");
    to_the_evening(&mut page, &mut desk);
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 60, |page| page.front.stands() == Stands::Nothing);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(!is_walked(&page), "she is at her door again");
    assert_eq!(rims(&page), [0.0; 0]);
}

/// The run's last screen says how long the last day was.
#[test]
fn the_ending_says_how_long_the_last_day_was() {
    let (mut page, mut desk) = Desk::walked("day=14&meters=100,0", WIDE, false);
    to_the_evening(&mut page, &mut desk);
    for _ in 0..30 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 60, |page| is_said(page, "The last day: "));
}

/// The evening's screen is seen before the city under it is made anew for the next day, which holds a picture up.
#[test]
fn the_evening_is_seen_before_the_next_day_is_made() {
    let (mut page, mut desk) = Desk::walked("day=5&meters=100,0", WIDE, false);
    to_the_evening(&mut page, &mut desk);
    let is_making = |desk: &Desk| {
        let file = desk.figures.text("a test");
        file.contains("a_piece_of_a_dawn_ms")
    };
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(!is_making(&desk));
    for _ in 0..10 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    assert!(is_making(&desk));
}

/// The screen before the run-over screen: a hard run's last nerve is gone with the day's light.
fn before_the_run_is_over() -> (Page, Desk) {
    let query = "hard&day=11&nerves=1&daylight=0.002";
    let (mut page, mut desk) = Desk::walked(query, WIDE, false);
    to_the_evening(&mut page, &mut desk);
    for _ in 0..20 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    assert!(
        !is_said(&page, "GAME OVER"),
        "the screen before it, which goes on"
    );
    (page, desk)
}

/// A tap on the screen holds the button's look for two pictures before it goes on, and a key goes on at once. A key
/// inside those two pictures goes on, and the tap's own continue is dropped: from a hard run's last nerve the ending is
/// seen and not passed. Carries over the case of `tests/test_run_flow.gd` on the run-over screen.
#[test]
fn a_tap_and_then_a_key_show_the_ending_and_go_no_further() {
    let tap = click(Vec2::new(640.0, 60.0));
    // The tap lands: it goes on by itself.
    let (mut page, mut desk) = before_the_run_is_over();
    desk.show(&mut page, 1, 0.0, &tap);
    for _ in 0..60 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    assert!(is_said(&page, "GAME OVER"), "the tap alone goes on");

    let (mut page, mut desk) = before_the_run_is_over();
    desk.show(&mut page, 1, 0.0, &tap);
    desk.press(&mut page, Key::Space);
    for _ in 0..60 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    assert_eq!(page.front.stands(), Stands::Summary);
    assert!(is_said(&page, "GAME OVER"), "the run's last screen");
    assert_eq!(play_of(&page).run().header().ending(), base::Ending::Bad);
}

/// `?blackout` holds on a city made a piece at a picture, which is how a page makes its first.
#[test]
fn a_blackout_asked_for_holds_on_a_city_made_in_pieces() {
    for (asked, is_lit) in [("day=5", true), ("day=5&blackout", false)] {
        let (mut page, mut desk) = Desk::walked(asked, WIDE, false);
        desk.show(&mut page, 1, 0.0, &[]);
        assert_eq!(play_of(&page).city().has_power(), is_lit, "{asked}");
    }
}
