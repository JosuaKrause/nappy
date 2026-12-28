//! Day 12's park in the joined day: the police come once she has sat on its swing, what they put up is there for everybody, and
//! nothing of it is left the next morning.

use super::*;
use ports::Cordon as _;

/// Day 12 of `query` with its mark read and her at the swing, before she touches it.
fn at_the_swing(query: &str) -> (Play, Vec2) {
    let mut play = play(query);
    let mark = play.events().mark_on_offer().expect("the day has a mark");
    put(&mut play, mark);
    walk(&mut play, Vec2::ZERO, 1);
    let swing = play
        .events()
        .arrow_points_at()
        .expect("the task is a swing");
    put(&mut play, swing + Vec2::new(0.0, 24.0));
    (play, swing)
}

/// She sits down on it, and `seconds` go by with her where `then` puts her.
fn after_the_swing(query: &str, seconds: u32, then: impl Fn(&Play) -> Vec2) -> Play {
    let (mut play, _) = at_the_swing(query);
    walk(&mut play, Vec2::ZERO, 1);
    let at = then(&play);
    put(&mut play, at);
    walk(&mut play, Vec2::ZERO, seconds * 30);
    play
}

/// Outside the park, on the ground before the middle of its first taped stretch.
fn before_the_tape(play: &Play) -> (Vec2, Vec2) {
    let (from, to) = play.city().cordon.seen().tapes[0];
    let middle = (from + to) * 0.5;
    let map = &play.city().map;
    let park = map.calm_area_rect(map.swing_park().expect("the city has a swing"));
    let inside = play.city.now().tile_rect_to_world(park).center();
    let across = if from.x == to.x {
        Vec2::RIGHT
    } else {
        Vec2::DOWN
    };
    let out = across * base::floats::signf(across.dot(middle - inside));
    (middle + out * 40.0, -out)
}

/// Out in front of her door, far from the park.
fn at_home(play: &Play) -> Vec2 {
    play.city().map.stepping_out_position()
}

/// Nobody is there to close it before she sat down, and on a day she never does nobody comes at all.
#[test]
fn the_police_come_once_she_has_sat_on_the_swing_and_not_before() {
    let (mut play, _) = at_the_swing("day=12");
    let nobody = ports::CordonSeen::default();
    assert_eq!(*play.city().cordon.seen(), nobody);
    let progress = play.run().resistance().progress();
    walk(&mut play, Vec2::ZERO, 3);
    assert_eq!(play.run().resistance().progress(), progress + 1);
    let seen = play.city().cordon.seen();
    assert!(!seen.officers.is_empty() && !seen.leavers.is_empty());
    let home = at_home(&play);
    let mut other = super::play("day=12");
    put(&mut other, home);
    walk(&mut other, Vec2::ZERO, 60);
    assert_eq!(*other.city().cordon.seen(), nobody);
}

/// The officers with the poles, the poles, the tape and who is walked out are all in the picture, and none lacks one.
#[test]
fn everything_of_the_cordon_is_drawn_where_it_stands() {
    let mut play = after_the_swing("day=12&invincible", 8, |play| play.day.her.now().place);
    let mut drawn = Vec::new();
    for _ in 0..8 {
        let officers = play.city().cordon.seen().officers.iter();
        let at = officers
            .map(|one| one.place)
            .next()
            .expect("they are at work");
        put(&mut play, at + Vec2::new(0.0, 60.0));
        walk(&mut play, Vec2::ZERO, 10);
        let list = picture(&mut play, 1.0);
        for name in ["illustrated/policeman-carrying/", "closures/cordon_post"] {
            if !names(&play, &list, name).is_empty() {
                drawn.push(name);
            }
        }
    }
    drawn.dedup();
    assert!(
        drawn.contains(&"illustrated/policeman-carrying/"),
        "{drawn:?}"
    );
    assert!(drawn.contains(&"closures/cordon_post"), "{drawn:?}");
}

/// Between two steps an officer is drawn between where he was and where he is, and once a screen stands over the game where he is.
#[test]
fn an_officer_is_drawn_between_the_last_two_steps() {
    let mut play = after_the_swing("day=12&invincible", 8, |play| play.day.her.now().place);
    let walks = |play: &Play| {
        let seen = play.city().cordon.seen();
        let officers = seen.officers.iter();
        officers
            .copied()
            .find(|one| one.place_before.distance_to(one.place) > 0.5)
    };
    while walks(&play).is_none() {
        walk(&mut play, Vec2::ZERO, 1);
    }
    let one = walks(&play).expect("one walks");
    put(&mut play, one.place + Vec2::new(0.0, 60.0));
    play.day.her.note_the_camera();
    let his = |play: &mut Play, between: f64| {
        let list = picture(play, between);
        places_of(play, &list, "illustrated/policeman-carrying/")
    };
    let (before, after) = (his(&mut play, 0.0), his(&mut play, 1.0));
    assert!(!after.is_empty());
    assert_ne!(before, after);
    play.stand_still();
    assert_eq!(his(&mut play, 0.0), after);
}

/// The tape stops her, from without as from within.
#[test]
fn she_does_not_walk_through_the_tape() {
    let mut play = after_the_swing("day=12", 30, at_home);
    let (outside, way) = before_the_tape(&play);
    put(&mut play, outside);
    walk(&mut play, way, 60);
    let gone = (play.day.her.now().place - outside).dot(way);
    assert!((0.0..40.0).contains(&gone), "she went {gone} px");
}

/// What is taped is shut for everybody, and what was open to somebody on foot is open again the next morning.
#[test]
fn the_ground_under_the_tape_is_shut_for_the_crowd_as_well() {
    let play = after_the_swing("day=12", 30, at_home);
    let now = play.city.now();
    let tapes = &play.city().cordon.seen().tapes;
    assert!(!tapes.is_empty());
    for (from, to) in tapes {
        let tile = now.world_to_tile((*from + *to) * 0.5);
        assert!(now.is_obstructed(tile), "{tile:?} is open");
    }
}

/// Out in time she goes on with her day; taped in with everybody gone, she has lost it, and the evening says why.
#[test]
fn she_loses_the_day_shut_in_the_park_and_goes_on_with_it_outside() {
    let out = after_the_swing("day=12", 30, at_home);
    assert!(out.end().is_none());
    // Away from the man who comes after her for it, and back before the last gap is taped.
    let mut within = after_the_swing("day=12", 23, at_home);
    let map = &within.city().map;
    let swing = map.swing_position(map.swing_park().expect("a swing"));
    put(&mut within, swing + Vec2::new(0.0, 24.0));
    walk(&mut within, Vec2::ZERO, 60);
    let end = within.end().expect("she is shut in");
    assert_eq!(
        end.loss_reason(),
        "They taped the park shut with me inside."
    );
    let said = within.evening().expect("the evening has come");
    assert!(said.tells_of_a_loss);
}

/// The baby falls asleep where she stands, and the day hears of it.
fn falls_asleep(play: &mut Play) {
    let mut told = Vec::new();
    play.day.baby.fall_asleep(&mut told);
    let city = play.city.now();
    play.day.hear(&told, city, &mut play.run, &mut play.trace);
}

/// A sleeping baby changes nothing of it: taped in with one, she has lost the day to the cordon; outside the tape with one as
/// the last gap closes, the day goes on and home wins it.
#[test]
fn with_the_baby_asleep_she_is_shut_in_all_the_same_and_wins_from_outside() {
    for is_shut_in in [true, false] {
        // Away from the man who comes after her for it, and back before the last gap is taped.
        let mut play = after_the_swing("day=12", 23, at_home);
        let map = &play.city().map;
        let swing = map.swing_position(map.swing_park().expect("a swing"));
        let at = if is_shut_in {
            swing + Vec2::new(0.0, 24.0)
        } else {
            before_the_tape(&play).0
        };
        put(&mut play, at);
        falls_asleep(&mut play);
        walk(&mut play, Vec2::ZERO, 60);
        if is_shut_in {
            let end = play.end().expect("she is shut in");
            assert_eq!(end.cause, "park_cordon");
            assert_eq!(end.result, base::DayResult::LostHardFail);
        } else {
            walk(&mut play, Vec2::ZERO, 90);
            assert!(play.end().is_none(), "the day goes on");
            let map = &play.city().map;
            let home = map.grid().middle_of(map.home_tile());
            put(&mut play, home);
            walk(&mut play, Vec2::ZERO, 1);
            let end = play.end().expect("she is home");
            assert_eq!(end.result, base::DayResult::Won);
        }
    }
}

/// The next morning nothing of it is there: not on the ground, not on the list of who stands where, not in the picture. After a
/// day that is won and after one that is lost, on which the park is there to be sat in again.
#[test]
fn nothing_of_the_cordon_is_left_the_next_morning() {
    for is_won in [true, false] {
        let mut play = after_the_swing("day=12", 10, at_home);
        let bodies = |play: &mut Play| {
            let moves = play.people.lent_to_the_events().moves;
            moves.proposed.all().len()
        };
        let officers = play.city().cordon.seen().officers.len();
        assert!(officers > 0);
        let (taped, _) = play.city().cordon.seen().tapes[0];
        if is_won {
            win(&mut play);
        } else {
            let lost = [Told::HardFail("park_cordon".into())];
            let city = play.city.now();
            play.day.hear(&lost, city, &mut play.run, &mut play.trace);
            play.settle_the_day();
        }
        // It stands behind the evening's screen until the next day dawns.
        assert!(!play.city().cordon.seen().tapes.is_empty());
        let with_them = bodies(&mut play);
        assert!(play.dawn_behind_the_evening());
        assert_eq!(bodies(&mut play), with_them - officers);
        assert_eq!(*play.city().cordon.seen(), ports::CordonSeen::default());
        while play.dawn_behind_the_evening() {}
        play.go_on_from(play.flow().mode().number());
        assert_eq!(play.run().day(), if is_won { 13 } else { 12 });
        let tile = play.city.now().world_to_tile(taped);
        assert!(!play.city.now().is_obstructed(tile));
        assert!(!play.city.cordon.has_handed_over());
    }
}

/// The walk home round the park is swept at dawn and handed over, so that no step of the walk waits for a sweep of the city.
#[test]
fn the_cordon_takes_over_the_walk_home_swept_at_dawn() {
    let (mut play, _) = at_the_swing("day=12");
    let mut fresh = the_cordon::ParkCordon::new();
    assert!(!fresh.is_up());
    let now = play.city.now();
    fresh.go_up(now, now.map.swing_park().expect("a swing"), &[]);
    assert!(fresh.is_up());
    assert!(!play.city.cordon.has_handed_over());
    play.take_the_part(StepPart::Contact, STEP, (HerKeys::default(), None));
    play.take_the_part(StepPart::TaskDone, STEP, (HerKeys::default(), None));
    assert!(play.city.cordon.has_handed_over());
}

/// The police set out out of her sight, and their sheet is asked for from then on, whether one of them is in the picture or not.
#[test]
fn the_sheet_of_the_officers_is_asked_for_before_one_is_seen() {
    let (mut play, _) = at_the_swing("day=12&invincible");
    walk(&mut play, Vec2::ZERO, 2);
    let names = |play: &Play, sheets: &[SheetId]| {
        let named = sheets.iter().filter_map(|sheet| play.made.sheet(*sheet));
        named.map(str::to_owned).collect::<Vec<_>>()
    };
    let shown = picture(&mut play, 1.0).sheets(&play.made.pictures);
    assert!(!names(&play, &shown).contains(&"cordon_men".to_owned()));
    let live = play.sheets_of_the_events();
    assert!(names(&play, &live).contains(&"cordon_men".to_owned()));
}

/// **What every pass reads as a mover's move is where the mover stands**: at the end of each step of the day, while the
/// police close the park, every move on the day's list is shut and stands where somebody does, and every walker, car,
/// officer and event has one.
#[test]
fn every_movers_move_stands_where_the_mover_does() {
    let mut play = after_the_swing("day=12", 0, at_home);
    let (mut officers_seen, mut most) = (0, 0);
    for step in 0..1500 {
        walk(&mut play, Vec2::ZERO, 1);
        let crowd = play.people.crowd().everybody();
        let mut each: Vec<Vec2> = crowd.map(|body| body.now().place).collect();
        let officers = &play.city().cordon.seen().officers;
        officers_seen = officers.len();
        most = most.max(officers_seen);
        each.extend(officers.iter().map(|officer| officer.place));
        let living = play.events().living();
        let events = living.ids().iter().filter_map(|id| living.now(*id));
        let events: Vec<Vec2> = events.map(|event| event.place).collect();
        let moves = play.people.lent_to_the_events().moves;
        let listed = moves.proposed.all().iter();
        let listed: Vec<(Vec2, Vec2)> = listed
            .map(|(_, one)| (one.stands_at(), one.steps_to()))
            .collect();
        for (from, to) in &listed {
            assert_eq!(from, to, "a move stays open after step {step}");
            let is_somebodys = each.iter().chain(&events).any(|at| at == from);
            assert!(
                is_somebodys,
                "step {step}: a move at {from:?}, nobody there"
            );
        }
        for at in each.iter().chain(&events) {
            let has_one = listed.iter().any(|(from, _)| from == at);
            assert!(has_one, "step {step}: nobody's move is at {at:?}");
        }
    }
    assert!(
        officers_seen < most,
        "one of the {most} has gone, his move with him"
    );
}
