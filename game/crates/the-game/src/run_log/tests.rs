//! The log over a real play, with every part in its place: that it changes nothing, and that what it is lent is the play's.
//! What the log makes of it is `the-run-log`'s own suite's.

use crate::play::tests::{excite, play_with, plays, put, tell_the_log, told_of_a_bump, walk};
use crate::{Play, RunLog};
use base::Vec2;
use facts::WorldMap as _;
use ports::Told;

fn everything(play: &mut Play) -> String {
    let people = play.counted();
    let day = play.day();
    let (her, baby) = (day.her().now().clone(), day.baby().now().clone());
    let left = day.seconds_left();
    let told = play.told().to_vec();
    let orders = play.carried_out().to_vec();
    let events: Vec<_> = {
        use ports::LiveEvents as _;
        let living = play.events().living();
        let all = living.ids().iter().filter_map(|id| living.now(*id));
        all.map(|event| (event.id, event.place, event.phase))
            .collect()
    };
    let list = play.draw(1.0);
    list.sort();
    let drawn = list.drawn().to_vec();
    format!("{her:?} {baby:?} {left} {people:?} {told:?} {orders:?} {events:?} {drawn:?}")
}

#[test]
fn a_day_with_the_log_open_is_the_day_without() {
    let query = "day=6&meters=20,60";
    let (mut open, mut closed) = (
        play_with(plays(), query),
        play_with(
            crate::Plays {
                log: RunLog::default(),
                ..plays()
            },
            query,
        ),
    );
    let ways = [Vec2::DOWN, Vec2::RIGHT, Vec2::LEFT, Vec2::UP, Vec2::ZERO];
    let mut lines = 0;
    for step in 0..200 {
        let way = ways[step / 40];
        walk(&mut open, way, 1);
        walk(&mut closed, way, 1);
        assert!(
            everything(&mut open) == everything(&mut closed),
            "in step {step}"
        );
        lines += open.take_lines().len();
        assert!(closed.take_lines().is_empty());
    }
    assert!(lines > 20, "it is written meanwhile: {lines}");
}

/// What a part tells stands above what a later part of the same step notes, and below what it noted itself.
#[test]
fn the_lines_of_a_step_stand_in_the_order_of_its_parts() {
    let mut play = play_with(plays(), "day=1&meters=80,0");
    let city = play.city();
    let lesson = play.day().lesson_walked().expect("the first day's");
    let block = lesson.park_block();
    let calm = city
        .now()
        .tile_rect_to_world(city.map.calm_area_rect(block))
        .center();
    put(&mut play, calm);
    // What an earlier step told is not taken for this one's.
    tell_the_log(&mut play, &[const { Told::CityWentQuiet }; 9]);
    let mut lines = Vec::new();
    for step in 0..240 {
        let way = if step % 20 < 10 {
            Vec2::LEFT
        } else {
            Vec2::RIGHT
        };
        walk(&mut play, way, 1);
        lines.append(&mut play.take_lines());
    }
    let at = |what: &str| {
        let found = lines.iter().position(|line| line.contains(what));
        found.unwrap_or_else(|| panic!("no {what:?} in {lines:#?}"))
    };
    let (settled, asleep) = (
        at("settled in the calm block"),
        at("  asleep   asleep after"),
    );
    assert!(settled < asleep && asleep < at("thought bubble: head_home"));
}

/// She walks from her door to the mark: what her meters are fed by, how near she came, and all her time in the streets.
#[test]
fn the_log_is_lent_the_crowd_the_mark_and_the_day_from_its_first_moment() {
    let mut play = play_with(plays(), "day=6&tasks=0");
    let head = play.take_lines();
    assert!(head[2].ends_with("length 180.0s"), "{}", head[2]);
    walk(&mut play, Vec2::DOWN, 30);
    let mark = play.events().mark_on_offer().expect("the day has one");
    put(&mut play, mark + Vec2::new(60.0, 0.0));
    walk(&mut play, Vec2::ZERO, 30);
    let mut lines = play.take_lines();
    assert!(
        lines
            .iter()
            .any(|line| line.contains("of the chalk mark at")),
        "{lines:#?}"
    );
    tell_the_log(&mut play, &[Told::CarStruck(22.5)]);
    walk(&mut play, Vec2::ZERO, 1);
    // She goes to and fro, and it cries sooner or later.
    for step in 0..3000 {
        if play.end().is_some() {
            break;
        }
        if play.day().baby().now().excitement < 95.0 {
            excite(&mut play);
        }
        let way = if step % 20 < 10 {
            Vec2::LEFT
        } else {
            Vec2::RIGHT
        };
        walk(&mut play, way, 1);
    }
    lines = play.take_lines();
    let lost = lines
        .iter()
        .find(|line| line.contains("  lost     lost_"))
        .expect("the day is lost");
    assert!(
        !lost.contains("crowd 22.5"),
        "the strike ended nothing: {lost}"
    );
    // The window of a street before her door, from the first moment to the last.
    let share = lines
        .iter()
        .find(|line| line.contains("street time"))
        .expect("said at the end");
    let numbers: Vec<f64> = share
        .split(['(', 's', ' '])
        .filter_map(|word| word.parse().ok())
        .collect();
    let [ends, .., on, off, away] = numbers[..] else {
        panic!("{share}")
    };
    assert!((on + off + away - ends).abs() < 0.11, "{share}");
}

#[test]
fn a_day_on_which_a_house_may_burn_says_on_how_many_streets() {
    let says = |query: &str| {
        let lines = play_with(plays(), query).take_lines();
        lines
            .iter()
            .any(|line| line.contains("a house may burn on"))
    };
    assert!(says("day=3") && !says("day=1"));
}

/// The line of a bump says what the crowd gives her, whoever bumped her: an event cannot ask the crowd.
#[test]
fn an_events_bump_says_what_the_crowd_gives_her() {
    let mut play = play_with(plays(), "day=5");
    put(&mut play, Vec2::new(700.0, 1000.0));
    let told = told_of_a_bump(&mut play);
    let given = told.iter().find_map(|told| match told {
        Told::CrowdBumped(_, given) => Some(*given),
        _ => None,
    });
    assert!(matches!(given, Some(Some(_))), "{told:?}");
}
