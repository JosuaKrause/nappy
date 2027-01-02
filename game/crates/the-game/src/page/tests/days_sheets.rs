//! A day's pictures are asked for before it is walked, held over to the days after it, and waited for by the press that
//! begins it. What a day asks for is `play/days_sheets.rs`'s own suite; the recorded city there and the one the page makes
//! of its seed stand a crane in a street on the same days.

use super::kept::{a_run, closed_with, loses, to_the_title, walks_out};
use super::*;
use saves_and_counts::Walk;

/// The sheet of the hanging load of the crane that shuts a street, which stands on day 5 and not on day 4.
const CRANE: &str = "crane_load";
/// One that both days ask for and no first picture of these tests shows.
const UNSEEN: &str = "vehicle_repair_van";
/// The most a day waits for a line that sends nothing, in pictures of these tests, which are 20 ms apart.
const TWENTY_SECONDS: u32 = 1000;

/// The day is won at once: she is at her door with a sleeping baby.
const WON_AT_ONCE: &str = "day=4&meters=100,0";

fn is_needed(desk: &Desk, page: &Page, sheet: &str) -> bool {
    desk.sheets_needed(page).iter().any(|name| name == sheet)
}

fn sentence(desk: &Desk) -> Option<String> {
    desk.loading.sentence()
}

/// Day 4 walked to its evening's screen.
fn at_the_evening() -> (Page, Desk) {
    let (mut page, mut desk) = Desk::walked(WON_AT_ONCE, WIDE, false);
    desk.until(&mut page, 300, |page| {
        page.front.stands() == Stands::Summary
    });
    (page, desk)
}

/// The next day's pictures are asked for while the screen before it stands, with nothing pressed.
#[test]
fn the_next_days_sheets_are_asked_for_behind_the_screen_before_it() {
    let (mut page, mut desk) = at_the_evening();
    assert!(!is_needed(&desk, &page, CRANE), "day 4 has no crane");
    desk.until(&mut page, 600, |page| {
        play_of(page).day_to_walk().day_number() == 5
    });
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(is_needed(&desk, &page, CRANE));
    let asked = desk.sheets.needed.len();
    assert_eq!(desk.sheets.let_go_at.last(), Some(&asked), "the rest goes");
    assert_eq!(play_of(&page).run().day(), 5);
    assert_eq!(page.front.stands(), Stands::Summary);
}

/// The press that leaves the screen waits for the day's pictures.
#[test]
fn a_press_that_begins_a_day_waits_for_its_sheets() {
    let (mut page, mut desk) = at_the_evening();
    desk.sheets.ready = (0, 9);
    // Pressed at once: the day is dawned in the same picture, and its sheets are known.
    desk.press(&mut page, Key::Space);
    assert!(is_needed(&desk, &page, CRANE));
    wait_for(&mut page, &mut desk, 30);
    assert_eq!(page.front.stands(), Stands::Summary);
    assert_eq!(
        sentence(&desk).as_deref(),
        Some("Loading the pictures, 0 of 9")
    );
    assert!(is_dark(&page), "the screen went with the press");
    // Pressed again, it changes nothing.
    desk.press(&mut page, Key::Space);
    assert!(is_dark(&page));
    desk.sheets.ready = (9, 9);
    desk.show(&mut page, 1, 0.0, &[]);
    assert_eq!(page.front.stands(), Stands::Nothing);
    assert!(!is_dark(&page));
    desk.show(&mut page, 1, 0.0, &[]);
    assert_eq!((sentence(&desk), &desk.says), (None, &None));
}

fn wait_for(page: &mut Page, desk: &mut Desk, pictures: u32) {
    for _ in 0..pictures {
        desk.show(page, 1, 0.0, &[]);
    }
}

/// A line gone silent holds the day for so long and no longer, one sheet that is refused again and again among them; then it
/// is walked as it is, and the page says so until the sheet has come. While pieces come the wait goes on.
#[test]
fn a_press_waits_for_a_silent_line_no_longer_than_twenty_seconds() {
    let (mut page, mut desk) = at_the_evening();
    (desk.sheets.ready, desk.sheets.missing) = ((8, 9), 1);
    desk.press(&mut page, Key::Space);
    for _ in 0..20 {
        desk.sheets.pieces += 1;
        wait_for(&mut page, &mut desk, TWENTY_SECONDS / 15);
    }
    assert_eq!(page.front.stands(), Stands::Summary, "it still comes");
    wait_for(&mut page, &mut desk, TWENTY_SECONDS * 8 / 10);
    assert_eq!(page.front.stands(), Stands::Summary);
    assert!(sentence(&desk).is_some());
    wait_for(&mut page, &mut desk, TWENTY_SECONDS / 4);
    assert_eq!(page.front.stands(), Stands::Nothing);
    assert_eq!(sentence(&desk), None);
    assert_eq!(desk.says.as_deref(), Some(PICTURE_MISSING));
    desk.sheets.ready = (9, 9);
    desk.show(&mut page, 1, 0.0, &[]);
    assert_eq!(desk.says, None);
}

/// Two did not come in time, and one of them comes later: the page goes on saying that a picture is missing, after a pause
/// too, until the other is here as well.
#[test]
fn that_a_picture_is_missing_is_said_until_all_are_here() {
    let (mut page, mut desk) = at_the_evening();
    (desk.sheets.ready, desk.sheets.missing) = ((7, 9), 2);
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, TWENTY_SECONDS * 2, |page| {
        page.front.stands() == Stands::Nothing
    });
    let says_so = |desk: &Desk| desk.says.as_deref() == Some(PICTURE_MISSING);
    assert!(says_so(&desk));
    (desk.sheets.ready, desk.sheets.missing) = ((8, 9), 1);
    desk.sheets.pieces += 1;
    for _ in 0..30 {
        desk.show(&mut page, 1, 0.0, &[]);
        assert!(says_so(&desk));
    }
    desk.until(&mut page, 300, is_walked);
    desk.press(&mut page, Key::Escape);
    assert_eq!((page.front.stands(), &desk.says), (Stands::Pause, &None));
    desk.press(&mut page, Key::Escape);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(says_so(&desk));
    desk.sheets.ready = (9, 9);
    desk.show(&mut page, 1, 0.0, &[]);
    assert_eq!(desk.says, None);
}

/// Escape while a won day's press waits: the pause stands alone over the dark, and the day begins once the pause is closed and
/// not behind it.
#[test]
fn a_press_that_waits_waits_under_the_pause_too() {
    let (mut page, mut desk) = at_the_evening();
    desk.sheets.ready = (0, 9);
    desk.press(&mut page, Key::Space);
    desk.press(&mut page, Key::Escape);
    assert_eq!(page.front.stands(), Stands::Pause);
    assert!(is_dark(&page) && page.offers_the_links());
    assert_eq!(sentence(&desk), None);
    desk.sheets.ready = (9, 9);
    wait_for(&mut page, &mut desk, 30);
    assert_eq!(page.front.stands(), Stands::Pause);
    assert_eq!(
        play_of(&page).day().spec.day_number(),
        4,
        "it has not begun"
    );
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 30, |page| page.front.stands() == Stands::Nothing);
    assert_eq!(play_of(&page).day().spec.day_number(), 5);
}

/// A lost day dawns again with other things in its streets, and asks anew.
#[test]
fn a_day_that_begins_again_asks_again() {
    let (mut page, mut desk) = Desk::walked("day=5", WIDE, false);
    let asked = desk.sheets.needed.len();
    desk.show(&mut page, 1, 0.0, &[]);
    assert_eq!(desk.sheets.needed.len(), asked, "once a walk");
    crate::people::tests::before_a_car(play_in(&mut page), 2.0);
    desk.until(&mut page, 600, |page| {
        page.front.stands() == Stands::Summary
    });
    desk.until(&mut page, 600, |page| play_of(page).which_walk().0 == 1);
    desk.show(&mut page, 1, 0.0, &[]);
    assert_eq!(desk.sheets.needed.len(), asked + 1);
    assert_eq!(play_of(&page).day_to_walk().day_number(), 5);
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 300, is_walked);
    assert_eq!(
        desk.sheets.needed.len(),
        asked + 1,
        "its walk is the one asked for"
    );
}

/// What the day after needs too is needed from one walk to the next without a break, so that the browser never lets it
/// go.
#[test]
fn a_sheet_of_two_days_is_needed_all_the_way_between_them() {
    let (mut page, mut desk) = Desk::walked(WON_AT_ONCE, WIDE, false);
    let from = desk.sheets.needed.len() - 1;
    desk.until(&mut page, 300, |page| {
        page.front.stands() == Stands::Summary
    });
    desk.until(&mut page, 600, |page| {
        play_of(page).day_to_walk().day_number() == 5
    });
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 300, is_walked);
    let asked: Vec<BTreeSet<String>> = desk.sheets.needed[from..]
        .iter()
        .map(|(sheets, _)| names(&page, sheets).into_iter().collect())
        .collect();
    let (first, last) = (&asked[0], asked.last().expect("asked"));
    let both: BTreeSet<String> = first & last;
    assert!(both.contains(UNSEEN), "{both:?}");
    for needed in &asked {
        assert!(both.is_subset(needed), "{needed:?}");
    }
}

/// The title comes with what it shows alone, and where it leads to no shot of the park the press waits for the whole day.
#[test]
fn the_title_is_left_once_the_days_sheets_are_here() {
    let (mut page, mut desk) = to_the_first_picture("day=5");
    assert!(!is_needed(&desk, &page, CRANE) && !is_needed(&desk, &page, UNSEEN));
    desk.show(&mut page, 0, 0.0, &[]);
    assert!(is_needed(&desk, &page, CRANE) && is_needed(&desk, &page, UNSEEN));

    desk.sheets.ready = (0, 9);
    assert!(page.offers_the_links() && !is_dark(&page));
    desk.press(&mut page, Key::Sign('H'));
    desk.press(&mut page, Key::Space);
    wait_for(&mut page, &mut desk, 30);
    assert!(is_dark(&page) && !page.offers_the_links());
    assert_eq!(
        sentence(&desk).as_deref(),
        Some("Loading the pictures, 0 of 9")
    );
    // No title is there to be pressed.
    desk.press(&mut page, Key::Sign('H'));
    desk.sheets.ready = (9, 9);
    desk.until(&mut page, 90, |page| page.front.stands() != Stands::Title);
    assert!(play_of(&page).run().in_hard_mode());
    desk.show(&mut page, 1, 0.0, &[]);
    assert_eq!(sentence(&desk), None);
}

/// Up to the picture the page first draws, for which it waits.
fn to_the_first_picture(query: &str) -> (Page, Desk) {
    let (mut page, mut desk) = Desk::open_at(table(), query, WIDE, false);
    while !matches!(page.stage, Some(Stage::Waiting(_))) {
        assert!(desk.picture < 1000, "no city comes");
        desk.show(&mut page, 0, 0.0, &[]);
    }
    (page, desk)
}

/// A walk with no screen before it, an address's own: its first picture is the only place to wait in.
#[test]
fn a_walk_with_no_screen_before_it_waits_at_its_first_picture() {
    let (page, desk) = to_the_first_picture("day=5&no-title");
    assert!(is_needed(&desk, &page, CRANE) && is_needed(&desk, &page, UNSEEN));
}

/// Behind the title that is still to come the street is drawn from the first picture on and lives, with nothing over it that
/// says anything, and nobody presses anything. The title comes whole, and with it the page's links.
#[test]
fn the_street_fills_up_before_the_title_and_no_screen_is_there_until_all_of_it_can_be() {
    let (mut page, mut desk) = to_the_first_picture("");
    desk.sheets.ready = (0, 9);
    let mut seen = Vec::new();
    for here in 0..9 {
        desk.sheets.ready = (here, 9);
        desk.press(&mut page, Key::Space);
        desk.show(&mut page, 1, 0.0, &[]);
        assert!(matches!(page.stage, Some(Stage::Waiting(_))));
        assert!(page.over.drawn().is_empty(), "{here} are here");
        assert!(!page.offers_the_links() && desk.says.is_none());
        assert!(!play_of(&page).last_drawn().drawn().is_empty());
        seen.push(city_now(&page));
    }
    assert_eq!(desk.card.told.len(), 27, "each of them was drawn");
    seen.dedup();
    assert_eq!(seen.len(), 9, "the city lives");
    desk.sheets.ready = (9, 9);
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(!page.over.drawn().is_empty());
    wait_for(&mut page, &mut desk, 30);
    assert_eq!(page.front.stands(), Stands::Title, "no press was kept");
    assert!(page.offers_the_links());
}

/// Nobody can ask for play before the title, so an arrow pressed there does not end the start whose seconds the page shows.
#[test]
fn an_arrow_before_the_title_leaves_the_starts_seconds() {
    use StartMoment::{CityStands, SheCanWalkFromTheNextPicture};
    let (mut page, mut desk) = to_the_first_picture("starttimes=1");
    desk.sheets.ready = (0, 9);
    desk.show(&mut page, 1, 0.0, &[key(Key::Right, true)]);
    wait_for(&mut page, &mut desk, 5);
    desk.show(&mut page, 1, 0.0, &[key(Key::Right, false)]);
    assert_eq!(desk.page.start, []);
    desk.sheets.ready = (9, 9);
    wait_for(&mut page, &mut desk, 5);
    assert_eq!(page.front.stands(), Stands::Title);
    assert_eq!(desk.page.start, [CityStands, SheCanWalkFromTheNextPicture]);
}

/// Where nothing comes of what the title is drawn from it is there after the wait all the same, and the page says why it
/// looks as it does until the rest has come.
#[test]
fn a_title_that_came_without_its_pictures_says_so() {
    let (mut page, mut desk) = to_the_first_picture("");
    desk.sheets.ready = (0, 9);
    wait_for(&mut page, &mut desk, TWENTY_SECONDS * 11 / 10);
    assert!(matches!(page.stage, Some(Stage::Walked(_))));
    assert_eq!(desk.says.as_deref(), Some(PICTURE_MISSING));
    desk.sheets.ready = (9, 9);
    desk.show(&mut page, 1, 0.0, &[]);
    assert_eq!(desk.says, None);
}

/// From the press that gives a city up to the next one's first picture it is dark, and no button that answers nothing stands
/// on the black.
#[test]
fn it_is_dark_while_another_city_is_made() {
    let (mut page, mut desk) = Desk::walked("day=5", WIDE, false);
    desk.press(&mut page, Key::Escape);
    desk.press(&mut page, Key::Sign('R'));
    assert!(matches!(page.stage, Some(Stage::Told | Stage::Laying(_))));
    assert!(is_dark(&page));
    let last = page.over.drawn().last().expect("the dark is drawn");
    assert_eq!(last.tint, base::Color::BLACK, "nothing lies over it");
    assert!(matches!(last.what, paint::Shape::Filled(_)));
}

/// A sheet of the first day that neither its title nor its park shows: that of the dog walked down one of its streets.
const OF_THE_DAY: &str = "dogs";

/// Day 1 opens on the park: what its picture shows is asked for first, and the press is answered at once.
#[test]
fn the_park_is_shown_with_the_press_and_its_own_sheets_come_first() {
    let (mut page, mut desk) = to_the_first_picture("");
    assert!(!is_needed(&desk, &page, "park"));
    desk.show(&mut page, 0, 0.0, &[]);
    let of_the_park = desk.sheets_needed(&page);
    assert!(desk.sheets.let_go_at.is_empty(), "the day is not asked for");
    assert!(of_the_park.contains(&"park".to_owned()));
    assert!(!of_the_park.contains(&OF_THE_DAY.to_owned()));
    desk.sheets.ready = (0, 3);
    leave(&mut page, &mut desk);
    desk.until(&mut page, 90, |page| page.front.stands() == Stands::Nothing);
    assert!(play_of(&page).is_on_the_opening_shot());
    assert!(!is_dark(&page));
    assert_eq!(desk.sheets_needed(&page), of_the_park);
    assert_eq!(
        (sentence(&desk), &desk.says),
        (None, &None),
        "nobody waits yet"
    );
    desk.until(&mut page, 300, |page| page.rests);
    assert_eq!(desk.sheets_needed(&page), of_the_park);
    (desk.sheets.ready, desk.sheets.then) = ((3, 3), Some((3, 9)));
    desk.show(&mut page, 1, 0.0, &[]);
    assert!(
        is_needed(&desk, &page, OF_THE_DAY),
        "then the rest of the day"
    );
    wait_for(&mut page, &mut desk, 30);
    assert!(page.rests, "the way back shows more than the park");
    assert_eq!(desk.says, None);
}

/// The title's press, which begins the day's opening shot.
fn leave(page: &mut Page, desk: &mut Desk) {
    desk.press(page, Key::Space);
}

/// Everything that goes on in the city, as the bits of it: the view, she, the walkers and the cars.
fn city_now(page: &Page) -> String {
    let play = play_of(page);
    let bodies = play.people().crowd().everybody();
    let places: Vec<Vec2> = bodies.map(|body| body.now().place).collect();
    format!(
        "{:?} {:?} {:?} {:?}",
        play.view(1.0),
        her(page),
        play.day().flow().clock(),
        places
    )
}

/// The opening shot rests on the park until the rest of the day is here, while people and cars go on and nothing of the day is
/// spent; then the view goes to her door and she comes out, as soon after it as with everything there from the start.
#[test]
fn the_view_rests_on_a_living_park_until_the_whole_day_is_here() {
    let walked = |waits: u32| -> u32 {
        let (mut page, mut desk) = at_the_title("");
        leave(&mut page, &mut desk);
        let left = play_of(&page).day().seconds_left();
        desk.sheets.ready = if waits > 0 { (3, 9) } else { (9, 9) };
        let (mut rested, mut steps) = (0, 0);
        let mut at_rest = Vec::new();
        let cars = |page: &Page| play_of(page).counted()[0].cars;
        let mut most_cars = (0, 0);
        while !is_walked(&page) {
            assert!(steps < 1000, "she never comes out");
            let looks = play_of(&page).view(1.0);
            desk.show(&mut page, 1, 0.0, &[]);
            if !page.rests {
                most_cars.0 = if rested == 0 {
                    cars(&page)
                } else {
                    most_cars.0
                };
                steps += 1;
                continue;
            }
            assert_eq!(play_of(&page).view(1.0), looks);
            assert_eq!(
                sentence(&desk).as_deref(),
                Some("Loading the pictures, 3 of 9")
            );
            most_cars.1 = most_cars.1.max(cars(&page));
            at_rest.push(city_now(&page));
            rested += 1;
            if rested == waits {
                desk.sheets.ready = (9, 9);
            }
        }
        assert_eq!(rested, waits);
        at_rest.dedup();
        assert_eq!(at_rest.len(), waits as usize, "everybody goes on");
        assert!(
            waits == 0 || most_cars.1 > most_cars.0,
            "and more cars come by"
        );
        let spent = left - play_of(&page).day().seconds_left();
        assert!(spent < 0.1, "{spent} s of the day");
        steps
    };
    assert_eq!(walked(0), walked(150));
}

/// A press cuts the shot to her door, where the day begins: while pictures are still to come it waits as the shot does.
/// Escape is one like any other.
#[test]
fn a_press_at_the_park_brings_her_to_her_door_once_the_day_is_here() {
    for pressed in [Key::Space, Key::Escape] {
        let (mut page, mut desk) = at_the_title("");
        let door = her(&page);
        leave(&mut page, &mut desk);
        desk.until(&mut page, 90, |page| page.front.stands() == Stands::Nothing);
        desk.sheets.ready = (3, 9);
        desk.press(&mut page, pressed);
        let is_far = |page: &Page| play_of(page).view(1.0).center.distance_to(door) > 300.0;
        wait_for(&mut page, &mut desk, 30);
        assert!(is_far(&page), "{pressed:?}");
        assert_eq!(
            sentence(&desk).as_deref(),
            Some("Loading the pictures, 3 of 9")
        );
        desk.sheets.ready = (9, 9);
        desk.show(&mut page, 1, 0.0, &[]);
        assert!(!is_far(&page), "{pressed:?}");
        desk.show(&mut page, 1, 0.0, &[]);
        assert_eq!(sentence(&desk), None);
        assert_eq!(page.front.stands(), Stands::Nothing, "{pressed:?}");
    }
}

/// "She can walk" is said once a press waits for nothing more, and not as the title comes.
#[test]
fn she_can_walk_is_said_once_the_whole_day_is_here() {
    use StartMoment::{CityStands, SheCanWalkFromTheNextPicture};
    let (mut page, mut desk) = to_the_first_picture("starttimes=1");
    desk.show(&mut page, 0, 0.0, &[]);
    assert!(matches!(page.stage, Some(Stage::Walked(_))));
    desk.sheets.ready = (0, 3);
    wait_for(&mut page, &mut desk, 5);
    // The park's are here, and the day's are asked for in the same picture.
    (desk.sheets.ready, desk.sheets.then) = ((3, 3), Some((3, 9)));
    wait_for(&mut page, &mut desk, 5);
    assert_eq!(desk.page.start, [CityStands]);
    assert_eq!(desk.reached("she_can_walk"), None);
    desk.sheets.ready = (9, 9);
    desk.show(&mut page, 1, 0.0, &[]);
    assert_eq!(desk.reached("she_can_walk"), Some(desk.now));
    wait_for(&mut page, &mut desk, 5);
    assert_eq!(desk.page.start, [CityStands, SheCanWalkFromTheNextPicture]);
}

/// A saved run's title opens its brief at once, which needs no more than is in view; the press that leaves the brief
/// begins the day, and waits.
#[test]
fn a_saved_runs_brief_opens_at_once_and_is_left_once_the_sheets_are_here() {
    let browser = closed_with(&a_run(5, 2, false), Walk::Nothing);
    let (mut page, mut desk) = Desk::open_in(browser, table(), "", WIDE, false);
    to_the_title(&mut page, &mut desk);
    desk.sheets.ready = (0, 9);
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 90, |page| page.front.stands() == Stands::Summary);
    desk.press(&mut page, Key::Space);
    for _ in 0..30 {
        desk.show(&mut page, 1, 0.0, &[]);
    }
    assert_eq!(page.front.stands(), Stands::Summary);
    desk.sheets.ready = (9, 9);
    desk.show(&mut page, 1, 0.0, &[]);
    assert_eq!(page.front.stands(), Stands::Nothing);
}

/// A saved day 1 opens on the park as a new one does, so its brief is left at once and the view waits there.
#[test]
fn a_saved_first_days_brief_is_left_at_once_for_the_park() {
    let browser = closed_with(&a_run(1, 2, false), Walk::Nothing);
    let (mut page, mut desk) = Desk::open_in(browser, table(), "", WIDE, false);
    to_the_title(&mut page, &mut desk);
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 90, |page| page.front.stands() == Stands::Summary);
    desk.sheets.ready = (0, 9);
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, 10, |page| page.front.stands() == Stands::Nothing);
    assert!(play_of(&page).is_on_the_opening_shot() && !is_dark(&page));
    desk.until(&mut page, 300, |page| page.rests);
}

/// A run thrown away begins at a title again, which comes with what it shows alone.
#[test]
fn the_title_of_a_run_begun_anew_waits_for_what_it_shows_alone() {
    let (mut page, mut desk) = at_the_title("day=5");
    leave(&mut page, &mut desk);
    desk.until(&mut page, 300, is_walked);
    desk.press(&mut page, Key::Escape);
    let asked = desk.sheets.needed.len();
    desk.show(&mut page, 1, 0.0, &[key(Key::Sign('R'), true)]);
    desk.until(&mut page, 200, |page| {
        matches!(page.stage, Some(Stage::Waiting(_)))
    });
    let since = &desk.sheets.needed[asked..];
    let shown = names(&page, &since.last().expect("asked for").0);
    assert!(!shown.iter().any(|name| name == UNSEEN), "{shown:?}");
}

/// A run begun anew has a city of its own, and its first day is as much a day 1 as the last run's: its pictures are asked for and
/// waited for all the same, and what the last run went without is not said of it.
#[test]
fn the_first_day_of_another_city_is_asked_for_and_waited_for() {
    let (mut page, mut desk) = at_the_title("");
    let day = play_of(&page).which_walk();
    walks_out(&mut page, &mut desk);
    desk.sheets.ready = (8, 9);
    wait_for(&mut page, &mut desk, TWENTY_SECONDS + 1);
    assert_eq!(desk.says.as_deref(), Some(PICTURE_MISSING));
    desk.press(&mut page, Key::Escape);
    desk.chance.comes_to = CITY + 1;
    desk.press(&mut page, Key::Sign('R'));
    desk.sheets.ready = (3, 3);
    to_the_title(&mut page, &mut desk);
    assert_eq!(
        play_of(&page).run().header().run_seed(),
        i64::from(CITY) + 1
    );
    assert_eq!(play_of(&page).which_walk(), day);
    desk.sheets.then = Some((0, 9));
    // A title that follows a run hears no press for a moment.
    wait_for(&mut page, &mut desk, 100);
    // A burst water main may still come up on day 1, and none is seen at the title or at the park.
    let all_of_the_day = is_needed(&desk, &page, "burst_water_main_still");
    assert!(all_of_the_day);
    leave(&mut page, &mut desk);
    desk.until(&mut page, 90, |page| page.front.stands() == Stands::Nothing);
    desk.press(&mut page, Key::Space);
    wait_for(&mut page, &mut desk, 30);
    assert_eq!(
        sentence(&desk).as_deref(),
        Some("Loading the pictures, 0 of 9")
    );
    assert_eq!(desk.says, None);
}

/// A day that was walked without a picture has used up its own wait and not that of the day after.
#[test]
fn each_day_is_waited_for_anew() {
    let (mut page, mut desk) = at_the_evening();
    desk.sheets.ready = (8, 9);
    desk.press(&mut page, Key::Space);
    desk.until(&mut page, TWENTY_SECONDS * 2, |page| {
        page.front.stands() == Stands::Nothing
    });
    desk.until(&mut page, 300, is_walked);
    loses(&mut page, &mut desk);
    desk.press(&mut page, Key::Space);
    wait_for(&mut page, &mut desk, 30);
    assert_eq!(page.front.stands(), Stands::Summary);
    assert_eq!(
        sentence(&desk).as_deref(),
        Some("Loading the pictures, 8 of 9")
    );
}

/// The first picture waits for a silent line no longer than a day does, with a title before the day and without.
#[test]
fn the_first_picture_comes_without_what_never_arrives() {
    for query in ["day=5", "day=5&no-title"] {
        let (mut page, mut desk) = to_the_first_picture(query);
        desk.sheets.ready = (8, 9);
        wait_for(&mut page, &mut desk, TWENTY_SECONDS * 9 / 10);
        assert!(matches!(page.stage, Some(Stage::Waiting(_))), "{query}");
        wait_for(&mut page, &mut desk, TWENTY_SECONDS / 5);
        assert!(matches!(page.stage, Some(Stage::Walked(_))), "{query}");
    }
}

/// Who walks is the saved run's to say. Nobody walks behind the title, so it waits for neither.
#[test]
fn a_saved_run_fetches_the_pictures_of_the_one_who_walks_it() {
    for (is_he, walks, other) in [(true, "father", "mother"), (false, "mother", "father")] {
        let mut run = a_run(5, 2, false);
        run.header_mut().set_parent_is_father(is_he);
        let browser = closed_with(&run, Walk::Nothing);
        let (mut page, mut desk) = Desk::open_in(browser, table(), "", WIDE, false);
        to_the_title(&mut page, &mut desk);
        wait_for(&mut page, &mut desk, 3);
        let sheets = &desk.sheets;
        assert!(sheets.needed.len() > 2, "the first, the title's, the day's");
        for (asked, _) in sheets.needed.iter().chain(&sheets.named) {
            let asked = names(&page, asked);
            assert!(!asked.iter().any(|name| name == other), "{asked:?}");
        }
        let shown = sheets.needed[0].0.iter().chain(&sheets.needed[1].0);
        let shown: Vec<SheetId> = shown.copied().collect();
        assert!(!names(&page, &shown).contains(&walks.to_owned()));
        assert!(is_needed(&desk, &page, walks));
    }
}
