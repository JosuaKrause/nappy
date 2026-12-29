use super::*;
use crate::loss::{LossMarks, LossView};
use base::{CitySizes, StreetLattice};
use facts::map::city_draft::CityDraft;
use paint::DrawList;
use ports::CameraWay;
use rows::day_spec::DEFAULT_ESCAPE_BAG;
use std::rc::Rc;

/// A street with home at (10, 10), a road along row 14 and calm ground in the columns east of 20.
struct City {
    map: CityMap,
    today: Today,
}

impl City {
    fn new() -> Self {
        let rows: Vec<String> = (0..30)
            .map(|y| {
                (0..30)
                    .map(|x| match (x, y) {
                        (10, 10) => 'H',
                        (_, 14) => '=',
                        (x, _) if x >= 20 => ',',
                        _ => '.',
                    })
                    .collect()
            })
            .collect();
        let lines: Vec<&str> = rows.iter().map(String::as_str).collect();
        let lattice = Rc::new(StreetLattice::new(&CitySizes::of_the_game(), None));
        let map = CityDraft::drawn(&lattice, &lines)
            .expect("letters it knows")
            .finish();
        let today = Today::new(&map);
        Self { map, today }
    }

    fn ground(&self) -> Ground<'_> {
        Ground {
            home: Some(CityNow {
                map: &self.map,
                today: &self.today,
            }),
            route: None,
        }
    }

    fn at(&self, x: i32, y: i32) -> Vec2 {
        self.map.grid().middle_of(base::Cell::new(x, y))
    }
}

const RULES: DayRules = DayRules {
    is_invincible: false,
    daylight: 1.0,
};

/// A day walked, begun on the sidewalk.
fn walking(city: &City, rules: DayRules) -> Day {
    let spec = DaySpec::for_day(3, 100.0);
    let mut day = Day::new(spec, rules, city.at(5, 5), city.ground());
    day.engage(&mut Vec::new());
    day
}

fn hear(day: &mut Day, city: &City, told: Told, at: Vec2) {
    let (mut run, mut trace) = (RunState::new(), RunTrace::new());
    day.hear(&told, at, city.ground(), &mut run, &mut trace);
}

fn result(day: &Day) -> Option<DayResult> {
    day.over().map(|over| over.result)
}

#[test]
fn the_morning_holds_the_clock_until_she_is_the_players() {
    let city = City::new();
    let spec = DaySpec::for_day(3, 100.0);
    let mut day = Day::new(spec, RULES, city.at(5, 5), city.ground());
    assert_eq!(day.pause(), Pause::HerAndTheCity);
    assert!(day.is_running());
    day.tick(1000.0, city.at(5, 5), city.ground(), &mut Vec::new());
    assert_eq!(day.clock().seconds_left(), 100.0);
    assert!(!day.focus_lost() && !day.take_the_owed_pause(), "a title");
    day.fade_from_the_title();
    assert!(!day.focus_lost(), "it waits");
    let mut news = Vec::new();
    day.engage(&mut news);
    day.engage(&mut news);
    assert_eq!(news, [SceneNews::DayBegins]);
    assert!(day.take_the_owed_pause() && !day.take_the_owed_pause());
    assert_eq!(day.pause(), Pause::No);
    assert!(day.focus_lost() && !day.take_the_owed_pause());
}

#[test]
fn dusk_ends_the_day_once_and_an_invincible_day_has_none() {
    let city = City::new();
    let mut day = walking(&city, RULES);
    day.tick(101.0, city.at(5, 5), city.ground(), &mut Vec::new());
    assert_eq!(result(&day), Some(DayResult::LostTimeout));
    assert_eq!(day.over().unwrap().loss_reason(), texts::DAY_LOST_DUSK);
    hear(
        &mut day,
        &city,
        Told::HardFail("car_strike".into()),
        city.at(5, 5),
    );
    assert_eq!(
        result(&day),
        Some(DayResult::LostTimeout),
        "it stays as it ended"
    );
    let now = day.now(3);
    assert_eq!(
        (now.day, now.phase, now.is_running),
        (3, DayPhase::Over, false)
    );

    let mut day = walking(
        &city,
        DayRules {
            is_invincible: true,
            ..RULES
        },
    );
    day.tick(1000.0, city.at(5, 5), city.ground(), &mut Vec::new());
    hear(
        &mut day,
        &city,
        Told::BabyStateChanged(BabyState::Crying),
        city.at(5, 5),
    );
    hear(
        &mut day,
        &city,
        Told::HardFail("car_strike".into()),
        city.at(5, 5),
    );
    assert!(day.is_running());
}

#[test]
fn a_loss_says_its_own_cause() {
    let city = City::new();
    let line = |text: &str| text.to_owned();
    for (told, result, cause, says) in [
        (
            Told::BabyStateChanged(BabyState::Crying),
            DayResult::LostCrying,
            "",
            texts::crying_reason("").to_owned(),
        ),
        (
            Told::HardFail("car_strike".into()),
            DayResult::LostHardFail,
            "car_strike",
            line("It never slowed down. I was in the road."),
        ),
        (
            Told::HardFail("nothing".into()),
            DayResult::LostHardFail,
            "nothing",
            line(texts::DAY_LOST_DEFAULT),
        ),
    ] {
        let mut day = walking(&city, RULES);
        hear(&mut day, &city, told, city.at(5, 5));
        let over = day.over().expect("lost");
        assert_eq!((over.result, over.cause.as_str()), (result, cause));
        assert_eq!(over.loss_reason(), says);
    }
}

#[test]
fn home_ends_the_day_only_on_the_way_back() {
    let city = City::new();
    let mut day = walking(&city, RULES);
    let home = city.at(10, 10);
    day.tick(1.0, home, city.ground(), &mut Vec::new());
    assert!(day.is_running());
    hear(&mut day, &city, Told::ReturnBegan, city.at(5, 5));
    assert_eq!(day.phase(), DayPhase::Returning);
    hear(
        &mut day,
        &city,
        Told::BabyStateChanged(BabyState::Awake),
        home,
    );
    assert_eq!(day.phase(), DayPhase::Walking);
    hear(&mut day, &city, Told::ReturnBegan, city.at(5, 5));
    day.tick(1.0, home, city.ground(), &mut Vec::new());
    assert_eq!(result(&day), Some(DayResult::Won));

    // Asleep on the doorstep needs no lap of the block.
    let mut day = walking(&city, RULES);
    hear(&mut day, &city, Told::ReturnBegan, home);
    assert_eq!(result(&day), Some(DayResult::Won));
}

#[test]
fn the_calm_she_settled_in_is_remembered_and_a_sidewalk_is_not() {
    let city = City::new();
    for (at, remembered) in [(city.at(25, 5), true), (city.at(5, 5), false)] {
        let mut day = walking(&city, RULES);
        let (mut run, mut trace) = (RunState::new(), RunTrace::new());
        day.hear(&Told::ReturnBegan, at, city.ground(), &mut run, &mut trace);
        assert_eq!(!trace.take().is_empty(), remembered);
    }
}

#[test]
fn an_arrival_on_the_road_or_calm_ground_is_told_once() {
    let city = City::new();
    let mut day = walking(&city, RULES);
    let mut told = Vec::new();
    for at in [
        city.at(5, 14),
        city.at(5, 14),
        city.at(25, 5),
        city.at(25, 6),
        city.at(5, 14),
    ] {
        day.tick(1.0, at, city.ground(), &mut told);
    }
    assert_eq!(
        told,
        [
            Told::RoadEntered,
            Told::CalmGroundEntered,
            Told::RoadEntered
        ]
    );
    // What she stands on at dawn is no arrival.
    let spec = DaySpec::for_day(3, 100.0);
    let mut day = Day::new(spec, RULES, city.at(5, 14), city.ground());
    day.engage(&mut Vec::new());
    let mut told = Vec::new();
    day.tick(1.0, city.at(5, 14), city.ground(), &mut told);
    assert_eq!(told, []);
}

#[test]
fn the_buildings_exit_wins_its_walk_and_no_other() {
    let city = City::new();
    let mut day = walking(&city, RULES);
    day.reach_the_exit();
    assert!(day.is_running());
    let spec = DaySpec::for_section(1, 100.0, "", DEFAULT_ESCAPE_BAG);
    let mut day = Day::new(spec, RULES, city.at(5, 5), city.ground());
    day.engage(&mut Vec::new());
    day.reach_the_exit();
    assert_eq!(result(&day), Some(DayResult::Won));
}

#[test]
fn a_way_out_of_the_city_wins_and_she_is_walked_on_into_it() {
    let city = City::new();
    let mut spec = DaySpec::for_section(2, 100.0, "", DEFAULT_ESCAPE_BAG);
    let mut exits = base::OrderedMap::new();
    exits.insert(CityExit::Bridge, Vec2::new(500.0, 900.0));
    spec.use_exits(&exits, 100.0, 32.0);
    let mut day = Day::new(spec, RULES, city.at(5, 5), city.ground());
    day.engage(&mut Vec::new());
    for short in [Vec2::new(551.0, 900.0), Vec2::new(500.0, 883.0)] {
        day.tick(1.0, short, city.ground(), &mut Vec::new());
        assert!(day.is_running(), "{short:?}");
    }
    let threshold = Vec2::new(550.0, 884.0);
    day.tick(1.0, threshold, city.ground(), &mut Vec::new());
    assert_eq!(
        day.over().and_then(|over| over.exit),
        Some(CityExit::Bridge)
    );
    let her = HerNow::standing(threshold, Vec2::DOWN);
    let (mut orders, mut news) = (Vec::new(), Vec::new());
    day.settle();
    day.walk_into_the_way_out(&her, &mut orders);
    assert_eq!(day.pause(), Pause::SheAlone);
    assert!(!orders.is_empty() && !day.takes_a_pause());
    let there = HerNow::standing(Vec2::new(500.0, 2500.0), Vec2::DOWN);
    let mut told = Vec::new();
    day.lead(
        1.0,
        &there,
        city.ground(),
        &mut orders,
        &mut told,
        &mut news,
    );
    assert_eq!(news, [SceneNews::WalkedIn]);
    assert_eq!(day.pause(), Pause::Still);
}

#[test]
fn a_lost_day_is_held_then_over_with_its_view_kept() {
    let city = City::new();
    let mut day = walking(&city, RULES);
    let view = LossView {
        center: Vec2::ZERO,
        zoom: 1.0,
    };
    let framing = LossFraming {
        drawn: view,
        turned: 0.0,
        view_size: Vec2::new(1280.0, 720.0),
        her: Vec2::ZERO,
        cause: None,
        words_end: 0.0,
    };
    day.hold_the_loss(framing, None, &mut Vec::new());
    assert!(day.loss_hold().is_none(), "a day that runs is not held");
    day.tick(101.0, city.at(5, 5), city.ground(), &mut Vec::new());
    day.settle();
    day.hold_the_loss(framing, None, &mut Vec::new());
    assert_eq!(day.pause(), Pause::Still);
    assert!(!day.takes_a_pause() && day.loss_marks().is_some());
    let her = HerNow::standing(Vec2::ZERO, Vec2::DOWN);
    let (mut orders, mut fronts, mut news) = (Vec::new(), Vec::new(), Vec::new());
    day.press(&her, &mut orders, &mut fronts, &mut news);
    assert!(day.loss_hold().is_some(), "nothing skips it");
    day.scenes(3.0, &her, &mut orders, &mut fronts, &mut news);
    assert_eq!(news, [SceneNews::LossShown]);
    assert!(day.loss_marks().is_none() && !day.takes_a_pause());
    assert_eq!(day.framed(1.0).map(|framed| framed.zoom), Some(1.25));
}

fn waiting_walk() -> StepOut {
    let doorway = Rect::new(-10.0, 0.0, 20.0, 40.0);
    StepOut::wait_behind(doorway, Vec2::new(0.0, 100.0), Vec2::DOWN, &mut Vec::new())
}

#[test]
fn a_door_morning_ends_as_she_has_stepped_out() {
    let city = City::new();
    let spec = DaySpec::for_day(3, 100.0);
    let mut day = Day::new(spec, RULES, city.at(5, 5), city.ground());
    let (mut orders, mut fronts, mut news) = (Vec::new(), Vec::new(), Vec::new());
    let mut told = Vec::new();
    day.open_the_door(waiting_walk(), &mut fronts);
    let inside = HerNow::standing(Vec2::new(0.0, -32.0), Vec2::DOWN);
    day.press(&inside, &mut orders, &mut fronts, &mut news);
    assert_eq!(news, [], "no press skips the door");
    day.scenes(1.0, &inside, &mut orders, &mut fronts, &mut news);
    let down = HerNow::standing(Vec2::new(0.0, 99.6), Vec2::DOWN);
    let stand_at = day.lead(1.0, &down, city.ground(), &mut orders, &mut told, &mut news);
    assert_eq!(stand_at, Some(100.0));
    assert_eq!(news, [SceneNews::DayBegins]);
    assert_eq!(day.pause(), Pause::No);
    assert_eq!(
        day.clock().seconds_left(),
        99.0,
        "the step she is handed over in is the day's first"
    );
}

/// The day's first tick reads where she stands once she is set on the walk's end, not where her last step took her.
#[test]
fn the_first_tick_reads_the_height_she_is_set_on() {
    let city = City::new();
    let spec = DaySpec::for_day(3, 100.0);
    // The road's row begins at the height the walk ends at, and she stands a hair above it.
    let edge = city.at(5, 14).y() - 16.0;
    let mut day = Day::new(spec, RULES, city.at(5, 5), city.ground());
    let (mut orders, mut fronts, mut news) = (Vec::new(), Vec::new(), Vec::new());
    let mut told = Vec::new();
    let x = city.at(5, 5).x();
    let doorway = Rect::new(x - 10.0, edge - 100.0, 20.0, 40.0);
    let walk = StepOut::wait_behind(doorway, Vec2::new(x, edge), Vec2::DOWN, &mut orders);
    day.open_the_door(walk, &mut fronts);
    day.scenes(
        1.0,
        &HerNow::standing(Vec2::new(x, edge - 90.0), Vec2::DOWN),
        &mut orders,
        &mut fronts,
        &mut news,
    );
    let above = HerNow::standing(Vec2::new(x, edge - 0.4), Vec2::DOWN);
    day.lead(
        1.0,
        &above,
        city.ground(),
        &mut orders,
        &mut told,
        &mut news,
    );
    assert_eq!(told, [Told::RoadEntered]);
}

#[test]
fn a_shot_morning_holds_the_cars_off_cuts_to_the_door_and_hands_back() {
    let city = City::new();
    let spec = DaySpec::for_day(1, 100.0);
    let mut day = Day::new(spec, RULES, city.at(5, 5), city.ground());
    day.fade_from_the_title();
    let line = [Vec2::new(0.0, 0.0), Vec2::new(600.0, 0.0)];
    let her = HerNow::standing(Vec2::new(0.0, -32.0), Vec2::DOWN);
    let (mut orders, mut fronts, mut news) = (Vec::new(), Vec::new(), Vec::new());
    day.open_with_a_shot(
        waiting_walk(),
        &line,
        Vec2::new(600.0, 100.0),
        Rect::new(550.0, 50.0, 100.0, 100.0),
        &her,
        &mut news,
    );
    assert!(
        matches!(news[..], [SceneNews::HoldCarsOn(_)]),
        "held as it begins"
    );
    news.clear();
    let way = day.way_of_the_shot(&her).expect("a shot");
    assert_eq!((way.now(), way.point_at(0.0)), (0.0, line[0]));
    assert!(day.advance_the_fade(0.5), "black");
    // The fade's coming up, then the rest, before the view moves.
    day.scenes(3.1, &her, &mut orders, &mut fronts, &mut news);
    assert!(matches!(news[..], [SceneNews::HoldCarsOn(_)]));
    assert_eq!(day.shot().unwrap().looks_at(), Vec2::new(0.0, 0.0));
    news.clear();
    day.press(&her, &mut orders, &mut fronts, &mut news);
    assert_eq!(news, [SceneNews::ShotCutToHerDoor]);
    assert_eq!(fronts, [FrontOrder::HomeDoor { is_open: true }]);
    assert!(
        day.fade().is_none(),
        "a cut ends the fade on the normal picture"
    );
    news.clear();
    day.press(&her, &mut orders, &mut fronts, &mut news);
    assert_eq!(news, [SceneNews::ShotOver, SceneNews::DayBegins]);
    assert!(day.shot().is_none());
}

/// While the view stays at the park the day's cars may come in; the ground is held again with the next step, and before a cut
/// shows it.
#[test]
fn a_shot_that_stays_lets_cars_in_and_holds_them_off_again_before_her_door_is_seen() {
    let city = City::new();
    let her = HerNow::standing(Vec2::new(0.0, -32.0), Vec2::DOWN);
    let (mut orders, mut fronts) = (Vec::new(), Vec::new());
    let mut stays = |goes_on: &dyn Fn(&mut Day, &mut Vec<SceneNews>)| {
        let spec = DaySpec::for_day(1, 100.0);
        let mut day = Day::new(spec, RULES, city.at(5, 5), city.ground());
        let mut news = Vec::new();
        day.open_with_a_shot(
            waiting_walk(),
            &[Vec2::ZERO, Vec2::new(600.0, 0.0)],
            Vec2::new(600.0, 100.0),
            Rect::new(550.0, 50.0, 100.0, 100.0),
            &her,
            &mut news,
        );
        news.clear();
        for _ in 0..2 {
            day.stay_on_the_shot_for_a_step();
            day.scenes(3.1, &her, &mut orders, &mut fronts, &mut news);
            assert_eq!(day.shot().unwrap().looks_at(), Vec2::ZERO);
        }
        assert_eq!(news, [SceneNews::LetCarsIn; 2]);
        news.clear();
        goes_on(&mut day, &mut news);
        news
    };
    let on = stays(&|day, news| {
        day.scenes(3.1, &her, &mut Vec::new(), &mut Vec::new(), news);
    });
    assert!(matches!(on[..], [SceneNews::HoldCarsOn(_)]), "{on:?}");
    let cut = stays(&|day, news| day.press(&her, &mut Vec::new(), &mut Vec::new(), news));
    let is_held_first = matches!(
        cut[..],
        [SceneNews::HoldCarsOn(_), SceneNews::ShotCutToHerDoor]
    );
    assert!(is_held_first, "{cut:?}");
}

#[test]
fn a_shot_that_runs_out_opens_the_door_and_counts_it_from_the_next_step() {
    let city = City::new();
    let spec = DaySpec::for_day(1, 100.0);
    let mut day = Day::new(spec, RULES, city.at(5, 5), city.ground());
    let her = HerNow::standing(Vec2::new(0.0, -32.0), Vec2::DOWN);
    let (mut orders, mut fronts, mut news) = (Vec::new(), Vec::new(), Vec::new());
    day.open_with_a_shot(
        waiting_walk(),
        &[Vec2::ZERO],
        Vec2::new(0.0, 100.0),
        Rect::default(),
        &her,
        &mut news,
    );
    day.scenes(10.0, &her, &mut orders, &mut fronts, &mut news);
    assert_eq!((fronts.len(), orders.len(), news.len()), (1, 0, 0));
    day.scenes(10.0, &her, &mut orders, &mut fronts, &mut news);
    assert!(!orders.is_empty(), "she sets off");
}

#[test]
fn the_cars_ground_goes_by_what_her_door_has_left_as_the_step_begins() {
    let city = City::new();
    let spec = DaySpec::for_day(1, 100.0);
    let mut day = Day::new(spec, RULES, city.at(5, 5), city.ground());
    let her = HerNow::standing(Vec2::new(0.0, -32.0), Vec2::DOWN);
    let (mut orders, mut fronts, mut news) = (Vec::new(), Vec::new(), Vec::new());
    let picture = Rect::new(0.0, 0.0, 10.0, 10.0);
    day.open_with_a_shot(
        waiting_walk(),
        &[Vec2::ZERO],
        Vec2::ZERO,
        picture,
        &her,
        &mut news,
    );
    day.scenes(10.0, &her, &mut orders, &mut fronts, &mut news);
    let drive = |news: &[SceneNews]| match news {
        [SceneNews::HoldCarsOn(ground)] => ground.drive,
        other => panic!("{other:?}"),
    };
    news.clear();
    day.scenes(0.1, &her, &mut orders, &mut fronts, &mut news);
    let first = drive(&news);
    let speed = base::tuning::CAR_SPEED.y();
    let whole = DoorOpening::takes(&waiting_walk(), &her);
    assert!(
        (first - speed * whole).abs() < 65.0 && first > speed * whole,
        "nothing of the beat is gone yet"
    );
    news.clear();
    day.scenes(0.1, &her, &mut orders, &mut fronts, &mut news);
    assert!((first - drive(&news) - speed * 0.1).abs() < 1e-9);
    news.clear();
    // The step she is handed over in holds nothing: her camera has the view.
    day.scenes(10.0, &her, &mut orders, &mut fronts, &mut news);
    let down = HerNow::standing(Vec2::new(0.0, 500.0), Vec2::DOWN);
    day.lead(
        1.0 / 30.0,
        &down,
        city.ground(),
        &mut orders,
        &mut Vec::new(),
        &mut news,
    );
    news.clear();
    day.scenes(0.1, &down, &mut orders, &mut fronts, &mut news);
    assert!(
        !news
            .iter()
            .any(|one| matches!(one, SceneNews::HoldCarsOn(_)))
    );
}

#[test]
fn her_door_still_shuts_once_she_is_clear_after_the_day_has_begun() {
    let city = City::new();
    let spec = DaySpec::for_day(3, 100.0);
    let mut day = Day::new(spec, RULES, city.at(5, 5), city.ground());
    let (mut orders, mut fronts, mut news) = (Vec::new(), Vec::new(), Vec::new());
    day.open_the_door(waiting_walk(), &mut fronts);
    day.scenes(1.0, &inside(), &mut orders, &mut fronts, &mut news);
    let down = HerNow::standing(Vec2::new(0.0, 100.0), Vec2::DOWN);
    day.lead(
        0.1,
        &down,
        city.ground(),
        &mut orders,
        &mut Vec::new(),
        &mut news,
    );
    assert_eq!(news, [SceneNews::DayBegins]);
    fronts.clear();
    let picture = ports::FakeHerPicture(20.0);
    let doorway = Rect::new(-10.0, 0.0, 20.0, 40.0);
    day.watch_the_door(&seen_at(45.0), 1.0, &picture, doorway, &mut fronts);
    assert_eq!(fronts, [], "she stands before it");
    day.watch_the_door(&seen_at(90.0), 1.0, &picture, doorway, &mut fronts);
    assert_eq!(fronts, [FrontOrder::HomeDoor { is_open: false }]);
}

fn inside() -> HerNow {
    HerNow::standing(Vec2::new(0.0, -32.0), Vec2::DOWN)
}

fn seen_at(y: f64) -> HerSeen {
    let at = Vec2::new(0.0, y);
    HerSeen {
        place_before: at,
        place: at,
        way: 0,
        facing: Vec2::DOWN,
        gait: 0.0,
        is_running: false,
        stride: 0.0,
        covered_last_step: 0.0,
        goes_in_a_cycle: Vec2::ZERO,
        rolled: 0.0,
        is_the_father: false,
        is_carrying: false,
        is_shown: true,
        cue: ports::BabyCue::None,
        alert: ports::Alert::None,
        alert_phase: 0.0,
        in_the_dark: 0.0,
        doorway: None,
    }
}

#[test]
fn the_beats_marks_name_the_one_cause_and_go_with_the_beat() {
    let city = City::new();
    let cause = ports::SourceId::Crowd(ports::CrowdId::Car(ports::CarId(7)));
    for named in [Some(cause), None] {
        let mut day = walking(&city, RULES);
        day.tick(101.0, city.at(5, 5), city.ground(), &mut Vec::new());
        day.settle();
        assert_eq!(
            day.loss_marks(),
            None,
            "nothing is taken off before the beat"
        );
        let view = LossView {
            center: Vec2::ZERO,
            zoom: 1.0,
        };
        let framing = LossFraming {
            drawn: view,
            turned: 0.0,
            view_size: Vec2::new(1280.0, 720.0),
            her: Vec2::ZERO,
            cause: None,
            words_end: 0.0,
        };
        day.hold_the_loss(framing, named, &mut Vec::new());
        assert_eq!(day.loss_marks(), Some(LossMarks { cause: named }));
        let (mut orders, mut fronts, mut news) = (Vec::new(), Vec::new(), Vec::new());
        day.scenes(3.0, &inside(), &mut orders, &mut fronts, &mut news);
        assert_eq!(day.loss_marks(), None);
    }
}

#[test]
fn a_fade_that_is_done_is_dropped_from_the_morning() {
    let city = City::new();
    let spec = DaySpec::for_day(1, 100.0);
    let mut day = Day::new(spec, RULES, city.at(5, 5), city.ground());
    day.fade_from_the_title();
    assert!(day.advance_the_fade(1.0));
    assert!(day.fade().is_some());
    day.advance_the_fade(2.0);
    assert!(day.fade().is_none());
}

/// A walk whose park is the calm ground of columns 20 to 22 and whose park of the day before that of columns 25 to 27.
fn route(city: &City) -> TutorialRoute {
    let rect = |x| base::CellRect::new(x, 0, 3, 8);
    let laid = facts::LaidLessonWalk {
        doorstep_street: base::StreetId {
            junction: base::Cell::new(1, 1),
            runs_up: false,
        },
        junctions: Vec::new(),
        lesson_streets: Vec::new(),
        lessons: base::OrderedMap::new(),
        sides: Vec::new(),
        also_open: Vec::new(),
        left_open: Vec::new(),
        park_block: base::Cell::new(1, 0),
        park_rect: rect(20),
        park_street: None,
        remembered_park: rect(25),
        units: Vec::new(),
        slots: Vec::new(),
        bend: None,
        side_street_mouths: Vec::new(),
        alley_mouths: Vec::new(),
        named_mouths: base::OrderedMap::new(),
        kept_ground: Default::default(),
        shut_across: Default::default(),
        roads_out: Default::default(),
    };
    TutorialRoute::laid(laid, &city.map)
}

#[test]
fn an_arrival_in_a_place_of_the_route_is_told_once() {
    let city = City::new();
    let route = route(&city);
    let ground = Ground {
        route: Some(&route),
        ..city.ground()
    };
    let spec = DaySpec::for_day(3, 100.0);
    let mut day = Day::new(spec, RULES, city.at(21, 5), ground);
    day.engage(&mut Vec::new());
    let mut told = Vec::new();
    // In the park at dawn, then over no place, the other park twice, and back.
    for x in [21, 23, 26, 26, 21, 21] {
        day.tick(1.0, city.at(x, 5), ground, &mut told);
    }
    let places: Vec<_> = told
        .iter()
        .filter(|one| matches!(one, Told::TutorialPlaceEntered(_)))
        .cloned()
        .collect();
    assert_eq!(
        places,
        [
            Told::TutorialPlaceEntered(WalkPlace::RememberedPark),
            Told::TutorialPlaceEntered(WalkPlace::Park),
        ]
    );
}

#[test]
fn the_mornings_cover_and_the_beat_are_drawn_by_the_day() {
    let city = City::new();
    let screen = Rect::new(0.0, 0.0, 1280.0, 720.0);
    let drawn = |day: &Day| {
        let mut list = DrawList::default();
        day.draw(screen, screen, &mut list);
        list.drawn().len()
    };
    let spec = DaySpec::for_day(1, 100.0);
    let mut day = Day::new(spec, RULES, city.at(5, 5), city.ground());
    assert_eq!(drawn(&day), 0);
    day.fade_from_the_title();
    assert_eq!(drawn(&day), 1);
    let mut day = walking(&city, RULES);
    day.tick(101.0, city.at(5, 5), city.ground(), &mut Vec::new());
    day.settle();
    day.hold_the_loss(framing(), None, &mut Vec::new());
    assert_eq!(drawn(&day), 2);
}

#[test]
fn what_is_told_of_the_day_is_its_clock_and_the_way_taken() {
    let city = City::new();
    let mut day = walking(&city, RULES);
    day.tick(30.0, city.at(5, 5), city.ground(), &mut Vec::new());
    let now = day.now(4);
    assert_eq!((now.seconds_left, now.seconds_total), (70.0, 100.0));
    assert_eq!(
        (now.phase, now.is_running, now.exit_taken),
        (DayPhase::Walking, true, None)
    );
    let mut spec = DaySpec::for_section(2, 100.0, "", DEFAULT_ESCAPE_BAG);
    let mut exits = base::OrderedMap::new();
    exits.insert(CityExit::Bridge, city.at(5, 5));
    spec.use_exits(&exits, 100.0, 32.0);
    let mut day = Day::new(spec, RULES, city.at(5, 5), city.ground());
    day.engage(&mut Vec::new());
    day.tick(1.0, city.at(5, 5), city.ground(), &mut Vec::new());
    assert_eq!(day.now(15).exit_taken, Some(CityExit::Bridge));
}

#[test]
fn a_pause_owed_from_the_morning_is_not_forgotten_at_a_second_leaving() {
    let city = City::new();
    let spec = DaySpec::for_day(3, 100.0);
    let mut day = Day::new(spec, RULES, city.at(5, 5), city.ground());
    day.fade_from_the_title();
    day.focus_lost();
    day.advance_the_fade(1.0);
    day.advance_the_fade(2.0);
    day.focus_lost();
    assert!(day.take_the_owed_pause());
    // Under her door alone as under the fade.
    let mut day = Day::new(
        DaySpec::for_day(3, 100.0),
        RULES,
        city.at(5, 5),
        city.ground(),
    );
    day.open_the_door(waiting_walk(), &mut Vec::new());
    day.focus_lost();
    assert!(day.take_the_owed_pause());
}

#[test]
fn the_shots_way_is_told_with_its_time_and_her_doors() {
    let city = City::new();
    let spec = DaySpec::for_day(1, 100.0);
    let mut day = Day::new(spec, RULES, city.at(5, 5), city.ground());
    let her = inside();
    let line = [Vec2::ZERO, Vec2::new(6000.0, 0.0)];
    let picture = Rect::new(6000.0, 0.0, 10.0, 10.0);
    let (mut orders, mut fronts, mut news) = (Vec::new(), Vec::new(), Vec::new());
    day.open_with_a_shot(
        waiting_walk(),
        &line,
        Vec2::new(6000.0, 0.0),
        picture,
        &her,
        &mut news,
    );
    day.scenes(1.0, &her, &mut orders, &mut fronts, &mut news);
    let way = day.way_of_the_shot(&her).expect("a shot");
    assert_eq!(way.now(), 1.0);
    // The door's beat and her walk are still to come once the view is there.
    let whole = DoorOpening::takes(&waiting_walk(), &her);
    let reach = base::tuning::CAR_SPEED.y() * (way.ends_at() + whole * 0.5);
    let still = Vec2::new(6010.0 + reach + 64.0, 0.0);
    assert!(!way.lets_a_car_drive(still, Vec2::ZERO, 0.0, 0.0));
}

#[test]
fn a_section_is_told_under_its_own_number() {
    let city = City::new();
    let spec = DaySpec::for_section(2, 100.0, "", DEFAULT_ESCAPE_BAG);
    let number = spec.day_number();
    let mut day = Day::new(spec, RULES, city.at(5, 5), city.ground());
    day.engage(&mut Vec::new());
    day.tick(101.0, city.at(5, 5), city.ground(), &mut Vec::new());
    let mut told = Vec::new();
    crate::end::finish_day(
        &mut day,
        ("", None),
        city.at(5, 5),
        true,
        &mut RunState::new(),
        &mut ports::FakeEventsDay::default(),
        &mut Vec::new(),
        &mut told,
        &mut RunTrace::new(),
    );
    assert!(number != 1);
    assert!(
        matches!(told[..], [Told::DayEnded { day, .. }] if i64::from(day) == number),
        "{told:?}"
    );
}

#[test]
fn a_baby_put_to_sleep_before_the_day_begins_it_on_the_way_home() {
    let city = City::new();
    let spec = DaySpec::for_day(3, 100.0);
    let mut day = Day::new(spec, RULES, city.at(5, 5), city.ground());
    hear(&mut day, &city, Told::ReturnBegan, city.at(5, 5));
    day.engage(&mut Vec::new());
    assert_eq!(day.phase(), DayPhase::Returning);
}

#[test]
fn only_the_first_time_the_baby_goes_under_is_remembered() {
    let city = City::new();
    let mut day = walking(&city, RULES);
    let (mut run, mut trace) = (RunState::new(), RunTrace::new());
    day.hear(
        &Told::ReturnBegan,
        city.at(5, 5),
        city.ground(),
        &mut run,
        &mut trace,
    );
    trace.take();
    day.hear(
        &Told::ReturnBegan,
        city.at(25, 5),
        city.ground(),
        &mut run,
        &mut trace,
    );
    assert!(trace.take().is_empty());
}

#[test]
fn a_won_day_is_not_held_as_a_loss() {
    let city = City::new();
    let mut day = walking(&city, RULES);
    hear(&mut day, &city, Told::ReturnBegan, city.at(10, 10));
    day.settle();
    let mut orders = Vec::new();
    day.hold_the_loss(framing(), None, &mut orders);
    assert!(day.loss_hold().is_none() && orders.is_empty());
}

/// A beat framed on her alone, on a screen of 1280 by 720.
fn framing() -> LossFraming {
    LossFraming {
        drawn: LossView {
            center: Vec2::ZERO,
            zoom: 1.0,
        },
        turned: 0.0,
        view_size: Vec2::new(1280.0, 720.0),
        her: Vec2::ZERO,
        cause: None,
        words_end: 0.0,
    }
}

/// A day run out of time and settled.
fn lost(city: &City) -> Day {
    let mut day = walking(city, RULES);
    day.tick(101.0, city.at(5, 5), city.ground(), &mut Vec::new());
    day.settle().expect("an end to settle");
    day
}

/// The city's section won at its bridge and settled, her walk into it not yet begun.
fn won_at_a_way_out(city: &City) -> Day {
    let mut spec = DaySpec::for_section(2, 100.0, "", DEFAULT_ESCAPE_BAG);
    let mut exits = base::OrderedMap::new();
    exits.insert(CityExit::Bridge, city.at(5, 5));
    spec.use_exits(&exits, 100.0, 32.0);
    let mut day = Day::new(spec, RULES, city.at(5, 5), city.ground());
    day.engage(&mut Vec::new());
    day.tick(1.0, city.at(5, 5), city.ground(), &mut Vec::new());
    day.settle().expect("an end to settle");
    day
}

/// Steps the scenes long enough for any beat to run out, and says what they told.
fn run_out(day: &mut Day) -> Vec<SceneNews> {
    let mut news = Vec::new();
    day.scenes(3.0, &inside(), &mut Vec::new(), &mut Vec::new(), &mut news);
    news
}

#[test]
fn an_end_waits_to_be_settled_once() {
    let city = City::new();
    let mut day = walking(&city, RULES);
    assert!(day.end_to_settle().is_none() && day.settle().is_none());
    day.tick(101.0, city.at(5, 5), city.ground(), &mut Vec::new());
    assert_eq!(day.pause(), Pause::Still, "already in the step it ended in");
    // Nothing follows an end that is not settled.
    let mut orders = Vec::new();
    day.hold_the_loss(framing(), None, &mut orders);
    assert!(day.loss_hold().is_none() && orders.is_empty());
    assert_eq!(
        day.end_to_settle().map(|over| over.result),
        Some(DayResult::LostTimeout)
    );
    assert!(day.settle().is_some());
    assert!(day.end_to_settle().is_none() && day.settle().is_none());
    assert_eq!(result(&day), Some(DayResult::LostTimeout));
    assert_eq!(day.pause(), Pause::Still);
}

#[test]
fn a_beat_that_was_shown_is_not_held_again() {
    let city = City::new();
    let mut day = lost(&city);
    day.hold_the_loss(framing(), None, &mut Vec::new());
    assert_eq!(
        day.framed(1.0),
        Some(framing().drawn),
        "her own view at first"
    );
    assert_eq!(run_out(&mut day), [SceneNews::LossShown]);
    assert_eq!(
        (result(&day), day.pause()),
        (Some(DayResult::LostTimeout), Pause::Still)
    );
    let kept = day.framed(1.0);
    let mut orders = Vec::new();
    day.hold_the_loss(framing(), None, &mut orders);
    assert!(orders.is_empty() && day.loss_hold().is_none() && day.loss_marks().is_none());
    assert_eq!((day.framed(1.0), run_out(&mut day)), (kept, Vec::new()));
}

#[test]
fn she_is_walked_into_the_way_out_once_and_the_way_is_still_told() {
    let city = City::new();
    let mut day = won_at_a_way_out(&city);
    let at_the_end = HerNow::standing(Vec2::new(0.0, 100_000.0), Vec2::DOWN);
    let (mut orders, mut told, mut news) = (Vec::new(), Vec::new(), Vec::new());
    day.walk_into_the_way_out(&at_the_end, &mut orders);
    assert_eq!(day.pause(), Pause::SheAlone);
    day.lead(
        1.0,
        &at_the_end,
        city.ground(),
        &mut orders,
        &mut told,
        &mut news,
    );
    assert_eq!(news, [SceneNews::WalkedIn]);
    assert_eq!(day.now(15).exit_taken, Some(CityExit::Bridge));
    orders.clear();
    day.walk_into_the_way_out(&at_the_end, &mut orders);
    assert!(orders.is_empty());
    assert_eq!(day.pause(), Pause::Still);
    assert!(day.settle().is_none());
}

#[test]
fn a_morning_is_faded_opened_and_handed_over_once() {
    let city = City::new();
    let spec = DaySpec::for_day(1, 100.0);
    let mut day = Day::new(spec, RULES, city.at(5, 5), city.ground());
    day.fade_from_the_title();
    assert!(!day.advance_the_fade(0.3));
    // Pressed again while the title goes to black, and again in every third of a second after.
    day.fade_from_the_title();
    assert!(
        day.advance_the_fade(0.3),
        "black, counted from the first press"
    );
    day.advance_the_fade(2.0);
    day.fade_from_the_title();
    assert!(day.fade().is_none() && !day.advance_the_fade(9.0));

    let (mut fronts, mut news) = (Vec::new(), Vec::new());
    let mut day = Day::new(
        DaySpec::for_day(3, 100.0),
        RULES,
        city.at(5, 5),
        city.ground(),
    );
    day.open_the_door(waiting_walk(), &mut fronts);
    day.open_the_door(waiting_walk(), &mut fronts);
    day.open_with_a_shot(
        waiting_walk(),
        &[Vec2::ZERO],
        Vec2::ZERO,
        Rect::default(),
        &inside(),
        &mut news,
    );
    day.engage(&mut news);
    assert_eq!((fronts.len(), news.len()), (1, 0));
    assert!(day.shot().is_none());
    assert_eq!(day.pause(), Pause::HerAndTheCity, "her door hands her over");

    let mut day = Day::new(
        DaySpec::for_day(1, 100.0),
        RULES,
        city.at(5, 5),
        city.ground(),
    );
    let shot_to = |day: &mut Day, far: f64| {
        day.open_with_a_shot(
            waiting_walk(),
            &[Vec2::ZERO, Vec2::new(far, 0.0)],
            Vec2::new(far, 0.0),
            Rect::default(),
            &inside(),
            &mut Vec::new(),
        );
    };
    shot_to(&mut day, 600.0);
    shot_to(&mut day, 900.0);
    let mut fronts = Vec::new();
    day.open_the_door(waiting_walk(), &mut fronts);
    day.engage(&mut news);
    assert_eq!((fronts.len(), news.len()), (0, 0));
    let way = day.way_of_the_shot(&inside()).expect("the first shot");
    assert_eq!(way.point_at(1000.0), Vec2::new(600.0, 0.0));
}

#[test]
fn the_pause_opens_by_the_moment_the_day_is_in() {
    let city = City::new();
    let answers = |day: &mut Day| (day.takes_a_pause(), day.focus_lost());
    let fresh = || {
        Day::new(
            DaySpec::for_day(3, 100.0),
            RULES,
            city.at(5, 5),
            city.ground(),
        )
    };
    // A brief over a morning of which nothing is under way: Escape alone.
    assert_eq!(answers(&mut fresh()), (true, false));
    let mut day = fresh();
    day.fade_from_the_title();
    assert_eq!(answers(&mut day), (false, false), "under the fade");
    let mut day = fresh();
    day.open_the_door(waiting_walk(), &mut Vec::new());
    assert_eq!(answers(&mut day), (false, false), "at her door");
    let mut day = fresh();
    day.open_with_a_shot(
        waiting_walk(),
        &[Vec2::ZERO],
        Vec2::ZERO,
        Rect::default(),
        &inside(),
        &mut Vec::new(),
    );
    assert_eq!(answers(&mut day), (false, false), "in the shot");
    let mut day = walking(&city, RULES);
    assert_eq!(answers(&mut day), (true, true), "walking");
    hear(&mut day, &city, Told::ReturnBegan, city.at(5, 5));
    assert_eq!(answers(&mut day), (true, true), "on the way home");
    hear(&mut day, &city, Told::ReturnBegan, city.at(5, 5));
    day.tick(1.0, city.at(10, 10), city.ground(), &mut Vec::new());
    assert_eq!(answers(&mut day), (true, false), "a day just won");
    day.settle();
    assert_eq!(answers(&mut day), (true, false), "behind its summary");
    let mut day = lost(&city);
    assert_eq!(answers(&mut day), (false, false), "a loss");
    day.hold_the_loss(framing(), None, &mut Vec::new());
    assert_eq!(answers(&mut day), (false, false), "its beat");
    run_out(&mut day);
    assert_eq!(answers(&mut day), (false, false), "its summary");
    let mut day = won_at_a_way_out(&city);
    assert_eq!(answers(&mut day), (false, false), "won at a way out");
    let far = HerNow::standing(Vec2::new(0.0, 100_000.0), Vec2::DOWN);
    day.walk_into_the_way_out(&far, &mut Vec::new());
    assert_eq!(answers(&mut day), (false, false), "walking into it");
    day.lead(
        1.0,
        &far,
        city.ground(),
        &mut Vec::new(),
        &mut Vec::new(),
        &mut Vec::new(),
    );
    assert_eq!(answers(&mut day), (false, false), "behind the epilogue");
}

#[test]
fn a_window_left_in_the_shot_owes_a_pause_without_a_fade() {
    let city = City::new();
    let spec = DaySpec::for_day(1, 100.0);
    let mut day = Day::new(spec, RULES, city.at(5, 5), city.ground());
    day.fade_from_the_title();
    day.open_with_a_shot(
        waiting_walk(),
        &[Vec2::ZERO],
        Vec2::ZERO,
        Rect::default(),
        &inside(),
        &mut Vec::new(),
    );
    // The fade is over and only the shot runs.
    day.advance_the_fade(1.0);
    day.advance_the_fade(2.0);
    assert!(day.fade().is_none());
    day.focus_lost();
    assert!(day.take_the_owed_pause());
}

/// A resumed day's shot is put up behind no fade, so its rest is not counted from a fade's end.
#[test]
fn a_shot_rests_two_seconds_and_under_a_fade_the_fades_coming_up_longer() {
    let city = City::new();
    for (is_faded, still, moving) in [(false, 1.9, 0.2), (true, 3.1, 0.2)] {
        let spec = DaySpec::for_day(1, 100.0);
        let mut day = Day::new(spec, RULES, city.at(5, 5), city.ground());
        if is_faded {
            day.fade_from_the_title();
            day.advance_the_fade(1.0);
        }
        let (mut orders, mut fronts, mut news) = (Vec::new(), Vec::new(), Vec::new());
        day.open_with_a_shot(
            waiting_walk(),
            &[Vec2::ZERO, Vec2::new(600.0, 0.0)],
            Vec2::new(600.0, 0.0),
            Rect::default(),
            &inside(),
            &mut news,
        );
        day.scenes(still, &inside(), &mut orders, &mut fronts, &mut news);
        assert_eq!(day.shot().unwrap().looks_at(), Vec2::ZERO, "{is_faded}");
        day.scenes(moving, &inside(), &mut orders, &mut fronts, &mut news);
        assert!(day.shot().unwrap().looks_at().x() > 0.0, "{is_faded}");
    }
}

#[test]
fn a_turned_screen_is_framed_again_under_the_beat_and_behind_its_summary() {
    let city = City::new();
    let turned = Vec2::new(720.0, 1280.0);
    // Below the sentence, by a height of the screen.
    let below = LossFraming {
        words_end: 340.0,
        ..framing()
    };
    let shown = |turn_under: bool, turn_behind: bool| {
        let mut day = lost(&city);
        day.hold_the_loss(below, None, &mut Vec::new());
        if turn_under {
            day.screen_turned(0.0, turned);
        }
        run_out(&mut day);
        if turn_behind {
            day.screen_turned(0.0, turned);
        }
        day.framed(1.0).expect("the view behind the summary")
    };
    let straight = shown(false, false);
    assert_ne!(shown(true, false), straight);
    assert_eq!(shown(true, false), shown(false, true));
    // Turned back behind the summary, the first framing again.
    let mut day = lost(&city);
    day.hold_the_loss(below, None, &mut Vec::new());
    day.screen_turned(0.0, turned);
    run_out(&mut day);
    day.screen_turned(0.0, below.view_size);
    assert_eq!(day.framed(1.0), Some(straight));
}

#[test]
fn dusk_on_a_step_into_the_road_tells_no_arrival() {
    let city = City::new();
    let mut day = walking(&city, RULES);
    let mut told = Vec::new();
    day.tick(101.0, city.at(5, 14), city.ground(), &mut told);
    assert_eq!(
        (result(&day), told),
        (Some(DayResult::LostTimeout), Vec::new())
    );
}

#[test]
fn the_ground_before_her_door_is_kept_until_she_has_walked_off_it() {
    let City { map, mut today } = City::new();
    let kept = |today: &Today| today.blocked().todays_body_tiles().len();
    let spec = DaySpec::for_day(3, 100.0);
    let ground = Ground {
        home: None,
        route: None,
    };
    let mut day = Day::new(spec, RULES, Vec2::ZERO, ground);
    let tiles = map.doorstep_tiles();
    assert!(!tiles.is_empty(), "a door to come out of");
    day.hold_the_doorstep(&map, &mut today);
    day.hold_the_doorstep(&map, &mut today);
    assert_eq!(kept(&today), tiles.len());
    day.watch_the_doorstep(&map, &mut today, map.grid().middle_of(tiles[0]));
    assert_eq!(kept(&today), tiles.len());
    day.watch_the_doorstep(&map, &mut today, Vec2::new(-500.0, -500.0));
    assert_eq!(kept(&today), 0);
}
