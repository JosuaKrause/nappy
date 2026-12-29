//! What she thinks, as the root alone can hold it: when her thoughts are asked at all, that the cloud stands over her in the
//! picture, that the run counts what it has shown, and what the controls hide from her. What each thought is about is `hints`'.

use super::*;
use day_flow::Step;

/// The clouds round one sign and round two.
const CLOUDS: [&str; 2] = ["ui/thought_cloud_one", "ui/thought_cloud_pair"];
/// The first thought of the first day: the way to the park.
const TO_THE_PARK: &str = "way_to_park";

/// Where a cloud is in the picture.
fn cloud(play: &mut Play) -> Option<Rect> {
    let list = picture(play, 1.0);
    let found = CLOUDS.map(|cloud| places_of(play, &list, cloud));
    found.concat().first().copied()
}

fn is_the_cloud_drawn(play: &mut Play) -> bool {
    cloud(play).is_some()
}

fn shows_left(play: &Play) -> i64 {
    play.run().hints().shows_left(TO_THE_PARK, 10)
}

/// Steps until a thought is told, `most` steps at the most, with nobody at the keys. The thought, and how many steps it took.
fn thinks(play: &mut Play, most: u32) -> Option<(String, u32)> {
    (1..=most).find_map(|steps| {
        play.step(STEP, HerKeys::default());
        let thought = play.told().iter().find_map(|told| match told {
            Told::ThoughtPutUp(thought) => Some(thought.hint.to_owned()),
            _ => None,
        });
        thought.map(|thought| (thought, steps))
    })
}

/// Nobody walks yet behind the title and at her door, so nobody thinks there, however long it lasts; and it counts for
/// nothing in the run. The thought comes as soon as she is the player's.
#[test]
fn she_thinks_nothing_before_the_day_is_hers() {
    let mut play = behind_the_title("");
    let before = shows_left(&play);
    assert_eq!(thinks(&mut play, 300), None);
    play.leave_the_title();
    while !play.advance_the_fade(STEP) {}
    while !play.is_she_walked() {
        assert!(!is_the_cloud_drawn(&mut play), "at her door");
        assert_eq!(shows_left(&play), before);
        play.step(STEP, HerKeys::default());
    }
    let first = thinks(&mut play, 300);
    let (thought, _) = first.expect("she stands before her door and thinks of the park");
    assert_eq!(thought, TO_THE_PARK);
    assert_eq!(shows_left(&play), before - 1);
}

/// The cloud stands over her in the picture, goes where she goes, and is gone with the thought.
#[test]
fn the_cloud_stands_over_her_as_long_as_she_thinks() {
    let mut play = play("");
    assert!(!is_the_cloud_drawn(&mut play));
    thinks(&mut play, 300).expect("the first day has a first thought");
    let cloud = cloud(&mut play).expect("it stands over her");
    let her = place(&play);
    assert!((cloud.center().x() - her.x()).abs() < 1.0 && cloud.end().y() < her.y());
    let mut steps = 0;
    while !play.told().contains(&Told::ThoughtTakenDown) {
        assert!(steps < 400, "it stands for ever");
        play.step(STEP, HerKeys::default());
        steps += 1;
    }
    assert!(!is_the_cloud_drawn(&mut play));
}

/// How far to her right the cloud's middle is after each step of that walk in which one is up, and whether a thought was told in
/// the step: one that takes the place of another may have a cloud of another width.
fn walks_with_a_cloud(play: &mut Play, way: Vec2, steps: u32) -> Vec<(f64, bool)> {
    let mut seen = Vec::new();
    for _ in 0..steps {
        walk(play, way, 1);
        let is_told = |told: &Told| matches!(told, Told::ThoughtPutUp(_));
        let is_told = play.told().iter().any(is_told);
        let her = place(play);
        seen.extend(cloud(play).map(|cloud| (cloud.center().x() - her.x(), is_told)));
    }
    seen
}

/// A walk down the screen leaves no room over her, so the cloud goes beside her. She turns off, the camera is over her again in a
/// moment and another thought takes the place of the first: the cloud goes back over her head on the side it was, a little in each
/// step.
#[test]
fn the_cloud_goes_beside_her_and_back_without_a_jump() {
    let mut play = play("day=1&invincible&at=2768,2514");
    let mut seen = walks_with_a_cloud(&mut play, Vec2::DOWN, 60);
    let beside = seen.last().expect("she thinks").0;
    assert!(beside > 60.0, "{beside} px beside her");
    let back = walks_with_a_cloud(&mut play, Vec2::RIGHT, 50);
    let is_another = |now: &(f64, bool)| now.1 && now.0 > 20.0;
    assert!(back.iter().any(is_another), "no thought changes beside her");
    assert_eq!(back.last().expect("she thinks").0, 0.0, "over her head");
    seen.extend(back);
    for pair in seen.windows(2) {
        let ((before, _), (now, is_told)) = (pair[0], pair[1]);
        assert!(now >= 0.0, "from {before} to {now}: her other side");
        assert!(is_told || (now - before).abs() < 8.0, "{before} to {now}");
    }
}

/// The side is the one behind her as the cloud goes up: she walks to the right then, and it goes to her left as she walks down.
#[test]
fn the_cloud_goes_to_the_side_that_was_behind_her_as_it_went_up() {
    let mut play = play("day=1&invincible&at=2768,2514");
    let over = walks_with_a_cloud(&mut play, Vec2::RIGHT, 15);
    assert!(!over.is_empty() && over.iter().all(|now| now.0 == 0.0));
    let down = walks_with_a_cloud(&mut play, Vec2::DOWN, 60);
    assert!(down.iter().all(|now| now.0 <= 0.0), "{down:?}");
    assert!(down.iter().any(|now| now.0 < -10.0), "{down:?}");
}

/// A day that is over takes its thought with it, and her thoughts begin anew with the next one: they are about its lesson, and
/// what day 1 has shown is still counted.
#[test]
fn a_thought_ends_with_its_day_and_the_run_remembers_it() {
    let mut play = play("");
    thinks(&mut play, 300).expect("the first day has a first thought");
    let after_one = shows_left(&play);
    let home = play
        .city()
        .map
        .grid()
        .middle_of(play.city().map.home_tile());
    play.put_her(home);
    let mut told = Vec::new();
    play.day.baby.fall_asleep(&mut told);
    let city = play.city.now();
    play.day.hear(&told, city, &mut play.run, &mut play.trace);
    play.settle_the_day();
    let raised_in = play.flow().mode().number();
    assert_eq!(play.go_on_from(raised_in), Step::NextDay);
    assert!(!is_the_cloud_drawn(&mut play), "yesterday's thought");
    assert_eq!(shows_left(&play), after_one);
    while !play.is_she_walked() {
        play.step(STEP, HerKeys::default());
    }
    // Day 2 says nothing before her door: its park is thought of as she comes to see it.
    let lesson = play.day.lesson_walked().expect("day 2 walks one too");
    let park = play
        .city()
        .now()
        .tile_rect_to_world(play.city().map.calm_area_rect(lesson.park_block()));
    put(
        &mut play,
        Vec2::new(park.position.x() - 16.0, park.center().y()),
    );
    let next = thinks(&mut play, 60).expect("the park is in sight");
    assert_eq!(next.0, TO_THE_PARK);
    assert_eq!(shows_left(&play), after_one - 1);
}

/// What lies under the stick and the run's disc she cannot see: the corners the layout names are laid on her picture by its
/// own size, and none are where the tap steers her.
#[test]
fn the_controls_cover_two_corners_of_what_she_sees() {
    use ports::InView as _;
    let mut play = play("");
    let screen = DESIGN_SIZE;
    let left = Rect::new(0.0, screen.y() - 144.0, 256.0, 144.0);
    let right = Rect::new(screen.x() - 256.0, screen.y() - 144.0, 256.0, 144.0);
    let picture = play.day.view().picture;
    let low = |across: f64| {
        picture.position + Vec2::new(picture.size.x() * across, picture.size.y() * 0.95)
    };
    let sees = |play: &Play| [0.1, 0.5, 0.9].map(|across| play.day.view().sees(low(across)));
    assert_eq!(sees(&play), [true; 3]);
    play.cover(&[left, right]);
    assert_eq!(sees(&play), [false, true, false]);
    let share = 256.0 / screen.x();
    let ends = [share - 0.01, share + 0.01].map(|across| play.day.view().sees(low(across)));
    assert_eq!(ends, [false, true]);
    play.cover(&[]);
    assert_eq!(sees(&play), [true; 3]);
}

fn place(play: &Play) -> Vec2 {
    play.day().her().now().place
}
