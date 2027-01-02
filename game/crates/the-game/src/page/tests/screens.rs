//! The screens before and over her walk, as the page joins them to the game: the title, the view that follows it on the
//! first day, and the pause.

use super::*;
use ports::CrowdId;

/// The title is left by the space key, and the opening it leads to runs until no screen stands.
fn leave_the_title(page: &mut Page, desk: &mut Desk) {
    desk.press(page, Key::Space);
    desk.until(page, 90, |page| page.front.stands() == Stands::Nothing);
}

/// The button pressed on the title is how she is steered from then on and what her first lesson says of it, and the box
/// ticked beside it is the run's mode.
#[test]
fn what_is_chosen_on_the_title_is_how_the_run_is_played() {
    let (mut page, mut desk) = at_the_title("");
    let stick = base::screen::FOCUS_RIGHT;
    desk.press(&mut page, Key::Sign('H'));
    desk.show(&mut page, 1, 0.0, &click(stick));
    desk.until(&mut page, 90, |page| page.front.stands() == Stands::Nothing);
    assert!(play_of(&page).run().in_hard_mode());
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 300, is_walked);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(is_said(&page, "Tap to walk, hold"));
    // Held beside the ring's middle she walks that way. A tap there would send her to that spot, down the screen.
    let right_of_it = ScreenInput::Down(Pointer::Mouse, stick + Vec2::RIGHT * 90.0);
    desk.show(&mut page, 1, 0.0, &[right_of_it]);
    desk.pace(&mut page, 10);
    let walks = desk.pace(&mut page, 10);
    assert!(
        walks.x() > 0.9 * tuning::WALK_SPEED && walks.y().abs() < 1.0,
        "{walks:?}"
    );
}

/// The box for Hard Mode pressed the way the page is given a press, by a mouse and by a finger on a phone held upright,
/// and then the button that begins: the run is in hard mode. The box is pressed where it is seen, beside its words.
#[test]
fn a_press_on_the_box_begins_the_run_in_hard_mode() {
    let on_the_box = Vec2::new(574.0, 655.0);
    let button = base::screen::DESIGN_SIZE * 0.5 + Vec2::DOWN * 120.0;
    for (window, has_touch) in [(WIDE, false), (base::screen::ROTATED_SIZE, true)] {
        let (mut page, mut desk) = Desk::open_at(table(), "", window, has_touch);
        desk.until(&mut page, 1000, |page| {
            matches!(page.stage, Some(Stage::Walked(_)))
        });
        assert_eq!(page.front.stands(), Stands::Title);
        for at in [on_the_box, button] {
            // Held upright, the window shows the game's picture a quarter turn round.
            let (at, by) = if has_touch {
                (Vec2::new(window.x() - at.y(), at.x()), Pointer::Finger(1))
            } else {
                (at, Pointer::Mouse)
            };
            desk.show(&mut page, 1, 0.0, &[ScreenInput::Down(by, at)]);
            desk.show(&mut page, 1, 0.0, &[ScreenInput::Up(by, at)]);
        }
        desk.until(&mut page, 300, |page| {
            page.front.stands() == Stands::Nothing
        });
        assert!(play_of(&page).run().in_hard_mode(), "touch: {has_touch}");
    }
}

#[test]
fn she_is_not_in_the_picture_before_the_title_is_left() {
    let (mut page, mut desk) = at_the_title("day=5");
    let hers = "mother".to_owned();
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(!sheets_read(&page, desk.last()).contains(&hers));
    leave_the_title(&mut page, &mut desk);
    desk.until(&mut page, 300, is_walked);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(sheets_read(&page, desk.last()).contains(&hers));
}

/// The view comes back from the park to a door with no car in front of it, and none is there as she steps out.
#[test]
fn the_view_from_the_park_arrives_at_a_street_without_a_car() {
    let (mut page, mut desk) = at_the_title("");
    let door = her(&page);
    leave_the_title(&mut page, &mut desk);
    desk.until(&mut page, 900, |page| {
        play_of(page).view(1.0).center.distance_to(door) < 100.0
    });
    assert!(
        play_of(&page).day().flow().shot().is_some(),
        "still the view's"
    );
    let mut walked_for = 0;
    while walked_for < 10 {
        assert_eq!(play_of(&page).counted()[1].cars, 0, "{walked_for}");
        walked_for += u32::from(is_walked(&page));
        desk.show(&mut page, 1, 0.0, &[]);
    }
}

fn walkers(page: &Page) -> Vec<(CrowdId, Vec2)> {
    let bodies = play_of(page).people().crowd().everybody();
    let bodies = bodies.map(|body| (body.now().id, body.now().place));
    bodies
        .filter(|(id, _)| matches!(id, CrowdId::Walker(_)))
        .collect()
}

/// A press cuts to her door, and the street of that picture is not left to whoever was round the view before: everybody
/// has a new place at once, as under any cut.
#[test]
fn a_cut_to_her_door_gives_everybody_a_new_place() {
    let (mut page, mut desk) = at_the_title("");
    leave_the_title(&mut page, &mut desk);
    for _ in 0..30 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    let before = walkers(&page);
    desk.show(&mut page, 0, 0.0, &[key(Key::Space, true)]);
    let after = walkers(&page);
    let stayed = before.iter().filter(|walker| after.contains(walker));
    let (stayed, all) = (stayed.count(), before.len());
    assert!(
        stayed * 10 < all,
        "{stayed} of {all} stayed where they were"
    );
}

/// The opening view over, the crowd is hers: wherever she goes, the people of the street she left come round her again.
#[test]
fn after_the_view_the_walkers_come_with_her() {
    let (mut page, mut desk) = at_the_title("");
    leave_the_title(&mut page, &mut desk);
    desk.until(&mut page, 900, is_walked);
    play_in(&mut page).put_her(Vec2::new(1952.0, 1952.0));
    for _ in 0..100 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    let at = her(&page);
    let left_behind = walkers(&page);
    let left_behind = left_behind
        .iter()
        .filter(|(_, place)| place.distance_to(at) > 2000.0);
    assert_eq!(left_behind.count(), 0);
}

/// Walking by the stick with a finger on the ring, she walks on by the same way once the pause is closed.
#[test]
fn a_pause_with_the_stick_gives_her_her_way_back() {
    let (mut page, mut desk) = Desk::walked("?tile=60,20&controls=joystick", WIDE, true);
    let right = base::screen::FOCUS_LEFT + Vec2::RIGHT * 90.0;
    let finger = Pointer::Finger(1);
    desk.show(&mut page, 1, 0.0, &[ScreenInput::Down(finger, right)]);
    desk.pace(&mut page, 10);
    desk.press(&mut page, Key::Escape);
    assert_eq!(page.front.stands(), Stands::Pause);
    desk.show(&mut page, 1, 0.0, &[ScreenInput::Up(finger, right)]);
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 60, |page| page.front.stands() == Stands::Nothing);
    desk.pace(&mut page, 10);
    let walks = desk.pace(&mut page, 10).x();
    assert!(walks > 0.9 * tuning::WALK_SPEED, "{walks} px a second");
}

/// The press that brings the window back is often on the pause's own screen: it closes nothing until the page has been
/// back for half a second.
#[test]
fn a_pause_is_not_closed_by_the_press_that_brought_the_window_back() {
    let (mut page, mut desk) = Desk::walked("day=5", WIDE, false);
    desk.show(&mut page, 1, 0.0, &[ScreenInput::Hidden]);
    assert_eq!(page.front.stands(), Stands::Pause);
    desk.show(&mut page, 1, 0.0, &[ScreenInput::CameBack]);
    desk.press(&mut page, Key::Space);
    for _ in 0..10 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    assert_eq!(page.front.stands(), Stands::Pause, "too soon to be heard");
    desk.now += 1000.0;
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 30, |page| page.front.stands() == Stands::Nothing);
}

/// How solid the last veil over the whole screen is: the pause's lies over all the others.
fn last_veil(page: &Page) -> f32 {
    let all = Rect::at(Vec2::ZERO, base::screen::DESIGN_SIZE);
    let mut veils = page
        .over
        .drawn()
        .iter()
        .filter(|drawn| matches!(&drawn.what, paint::Shape::Filled(on) if *on == all));
    veils.next_back().expect("a veil").tint.a
}

/// Over the evening's screen nothing of it shows through the pause; over her walk the street does.
#[test]
fn the_pause_is_black_behind_over_the_evening_and_not_over_her_walk() {
    let (mut page, mut desk) = Desk::walked("day=5", WIDE, false);
    desk.press(&mut page, Key::Escape);
    assert!(last_veil(&page) < 1.0);
    let (mut page, mut desk) = Desk::walked("day=5&meters=100,0", WIDE, false);
    desk.until(&mut page, 300, |page| {
        page.front.stands() == Stands::Summary
    });
    desk.press(&mut page, Key::Escape);
    assert_eq!(page.front.stands(), Stands::Pause);
    assert_eq!(last_veil(&page), 1.0);
}

/// Over the title there is nothing to pause: Escape leaves it as it is.
#[test]
fn escape_opens_no_pause_over_the_title() {
    let (mut page, mut desk) = at_the_title("day=5");
    desk.press(&mut page, Key::Escape);
    desk.show(&mut page, 1, 0.0, &[]);
    assert_eq!(page.front.stands(), Stands::Title);
}

#[test]
fn the_pause_says_where_the_run_stands() {
    let (mut page, mut desk) = Desk::walked("day=5", WIDE, false);
    desk.press(&mut page, Key::Escape);
    let mut said = page
        .over
        .drawn()
        .iter()
        .filter_map(|drawn| match &drawn.what {
            paint::Shape::Text { words, .. } => Some(words.as_str()),
            _ => None,
        });
    assert!(said.any(|words| words.contains("Day 5 ")));
}

/// What no sheet has is named once in the log a player sends, not in every picture that would draw it.
#[test]
fn a_picture_no_sheet_has_is_named_once() {
    let is_lost = |line: &str| line.contains("/park_lamp");
    let (mut page, mut desk) = Desk::open_with(without(is_lost), "", WIDE, false);
    while !matches!(page.stage, Some(Stage::Walked(_))) {
        assert!(desk.picture < 1000, "it never comes to a start");
        desk.show(&mut page, 0, 0.0, &[]);
    }
    for _ in 0..10 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    let lines = desk.page.lines.iter();
    let named: Vec<&String> = lines.filter(|line| line.contains("park_lamp")).collect();
    let once: BTreeSet<&&String> = named.iter().collect();
    assert!(!named.is_empty() && once.len() == named.len(), "{named:?}");
}

/// The view from the park ends where her own camera draws, so that handing it over moves nothing. Carries over the last
/// frame of `tests/test_opening_shot.gd`; the city holds her camera within no limits.
#[test]
fn the_view_from_the_park_ends_on_the_picture_her_camera_draws() {
    let (mut page, mut desk) = at_the_title("");
    leave_the_title(&mut page, &mut desk);
    let mut last = None;
    let mut pictures = 0;
    while let Some(center) = (play_of(&page).day().flow().shot())
        .is_some()
        .then(|| play_of(&page).view(1.0).center)
    {
        assert!(pictures < 900, "the view never comes home");
        last = Some(center);
        desk.show(&mut page, 1, 0.0, &[]);
        pictures += 1;
    }
    let last = last.expect("there is a view from the park");
    let hers = play_of(&page).view(1.0).center;
    assert!(last.distance_to(hers) < 1.0, "{last:?} then {hers:?}");
}

/// The page's two links lie over the picture, so they are offered on the title alone: not before there are streets to draw
/// it over, and not from the picture that leaves it, through her door and her walk. The pause offers them for as long as
/// it stands.
#[test]
fn the_links_are_offered_on_the_title_and_in_the_pause_and_not_on_her_walk() {
    let (mut page, mut desk) = Desk::open_at(table(), "", WIDE, false);
    while !matches!(page.stage, Some(Stage::Waiting(_) | Stage::Walked(_))) {
        assert!(!page.offers_the_links(), "no screen is drawn yet");
        desk.show(&mut page, 0, 0.0, &[]);
    }
    let (mut page, mut desk) = at_the_title("");
    assert!(page.offers_the_links());
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 90, |page| page.front.stands() == Stands::Nothing);
    assert!(!page.offers_the_links(), "the view over the park");
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 300, is_walked);
    assert!(!page.offers_the_links(), "she walks");
    desk.press(&mut page, Key::Escape);
    assert_eq!(page.front.stands(), Stands::Pause);
    assert!(page.offers_the_links());
    desk.press(&mut page, Key::Space);
    assert!(!page.offers_the_links(), "she walks on");
}

/// The screen over a day is no pause, though the pause that may lie over a won one is.
#[test]
fn the_links_are_offered_in_the_pause_over_a_days_summary_and_not_on_the_summary() {
    let (mut page, mut desk) = Desk::walked("day=5&meters=100,0", WIDE, false);
    desk.until(&mut page, 300, |page| {
        page.front.stands() == Stands::Summary
    });
    assert!(!page.offers_the_links());
    desk.press(&mut page, Key::Escape);
    assert_eq!(page.front.stands(), Stands::Pause);
    assert!(page.offers_the_links());
    desk.press(&mut page, Key::Escape);
    assert_eq!(page.front.stands(), Stands::Summary);
    assert!(!page.offers_the_links());
}
