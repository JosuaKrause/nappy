//! How she goes, turns, is held, led, pushed and put down, with a slide that goes the whole way or none. Carries the rules
//! of `tests/test_stroller.gd` and `tests/test_stroller_ground.gd` that are hers and not her look's.

use super::*;
use base::{Cell, GroundRule, TileGrid};
use facts::BlockedLayer;
use facts::map::fixtures::CityFixtures;
use facts::map::world_map::OpenGround;
use ports::{FakeSlide, Solid, SolidOf, SolidShape};

const STEP: f64 = 1.0 / 30.0;
const HOME: Vec2 = Vec2::new(500.0, 400.0);
const EAST: Vec2 = Vec2::new(1.0, 0.0);
const SOUTH: Vec2 = Vec2::new(0.0, 1.0);

fn made(is_carrying: bool) -> Her {
    stepping(is_carrying, Vec2::new(1.0, 1.0))
}
fn stepping(is_carrying: bool, step_rate: Vec2) -> Her {
    let makeup = HerMakeup {
        figure: HerFigure {
            is_the_father: false,
            is_carrying,
        },
        step_rate,
        lead_grows: Vec2::ZERO,
    };
    Her::new(makeup, HOME, SOUTH)
}
fn street() -> OpenGround {
    OpenGround::new(GroundRule::shipped())
}
fn keys(way: Vec2) -> HerKeys {
    HerKeys { way, runs: false }
}
fn run(way: Vec2) -> HerKeys {
    HerKeys { way, runs: true }
}

fn go(her: &mut Her, keys: HerKeys, steps: usize, solid: &SolidNearHer) -> HerNow {
    let street = street();
    for _ in 0..steps {
        her.step(STEP, &keys, &street, &FakeSlide, solid);
    }
    her.now().clone()
}
fn free(her: &mut Her, keys: HerKeys, steps: usize) -> HerNow {
    go(her, keys, steps, &Vec::new())
}

/// A thing she stands in whichever way she goes.
fn all_round() -> SolidNearHer {
    vec![Solid {
        at: HOME,
        axis: EAST,
        shape: SolidShape::Rectangle(Vec2::new(300.0, 300.0)),
        of: SolidOf::City,
    }]
}

#[test]
fn she_comes_to_her_pace_keeps_it_and_stops() {
    let mut her = made(false);
    let first = free(&mut her, keys(EAST), 1);
    assert!(first.velocity.x() > 0.0 && first.velocity.x() < tuning::WALK_SPEED);
    let walking = free(&mut her, keys(EAST), 60);
    assert_eq!(walking.velocity, EAST * tuning::WALK_SPEED);
    assert_eq!(walking.run_excess, 0.0);
    let running = free(&mut her, run(EAST), 60);
    assert_eq!(running.velocity, EAST * tuning::RUN_SPEED);
    assert_eq!(running.run_excess, 1.0);
    let stopped = free(&mut her, keys(Vec2::ZERO), 60);
    assert_eq!(stopped.velocity, Vec2::ZERO);
}

#[test]
fn whichever_way_she_walks_she_covers_the_same_ground_and_it_is_no_run() {
    for turn in 0..16 {
        let way = EAST.rotated(f64::from(turn) * std::f64::consts::TAU / 16.0);
        let mut her = made(false);
        let now = free(&mut her, keys(way), 60);
        let speed = street().ground_rule().travel().length(now.velocity);
        assert!((speed - tuning::WALK_SPEED).abs() < 0.01, "{way:?} {speed}");
        assert_eq!(now.run_excess, 0.0, "{way:?}");
    }
}

#[test]
fn what_is_pressed_for_a_way_on_the_screen_walks_her_that_way() {
    let way = Vec2::new(0.6, -0.8);
    let short = OpenGround::new(GroundRule::new(0.5, 1.0));
    // The keys are turned to the screen as they are read, and by nobody after that.
    let pressed = press_for(&short, way);
    let read = keys(short.ground_rule().travel().heading_seen(pressed));
    let mut her = made(false);
    for _ in 0..60 {
        her.step(STEP, &read, &short, &FakeSlide, &Vec::new());
    }
    assert!(her.now().velocity.normalized().distance_to(way) < 1e-5);
    assert_eq!(her.now().keys, read.way);
}

#[test]
fn she_turns_with_the_stroller_in_front_no_faster_than_she_may() {
    let mut her = made(false);
    let mut last = her.now().facing;
    for _ in 0..12 {
        let now = free(&mut her, keys(EAST), 1);
        assert!(last.angle_to(now.facing).abs() <= TURNS_AT * STEP + 1e-5);
        last = now.facing;
    }
    assert!(last.distance_to(EAST) < 1e-5);
    // Standing, she keeps the way she faces.
    assert_eq!(free(&mut her, keys(Vec2::ZERO), 30).facing, last);
}

#[test]
fn the_stroller_stands_on_the_edge_of_her_circle_and_none_with_the_baby_on_her_arm() {
    let now = free(&mut made(false), keys(EAST), 30);
    let at = now.place + now.facing * tuning::PLAYER_BODY_RADIUS;
    let ground = HerGround::with_stroller(now.place, at, PRAM_BODY_RADIUS);
    assert_eq!(now.ground, ground);
    let carrying = free(&mut made(true), keys(EAST), 30);
    assert_eq!(carrying.ground, HerGround::new(carrying.place));
    assert!(carrying.is_carrying && carrying.stroller.is_none());
}

#[test]
fn pressed_against_a_wall_she_turns_and_has_not_stepped() {
    let mut her = made(false);
    let now = go(&mut her, keys(EAST), 30, &all_round());
    assert_eq!((now.place, now.went), (HOME, Vec2::ZERO));
    assert_eq!(now.velocity, EAST * tuning::WALK_SPEED);
    assert!(now.facing.distance_to(EAST) < 1e-5 && !now.has_stepped);
    assert_eq!(her.seen().goes_in_a_cycle, Vec2::ZERO);
    assert!(her.seen().stride > 0.0);
    let met = her.met();
    assert_eq!((met.len(), met[0].of), (1, SolidOf::City));
    assert_eq!(met[0].normal, EAST * -1.0);
    assert!(free(&mut her, keys(EAST), 1).has_stepped);
    assert!(her.met().is_empty());
}

#[test]
fn held_she_hears_no_key_and_the_longest_hold_counts() {
    let mut her = made(false);
    free(&mut her, keys(EAST), 30);
    her.carry_out(&[HerOrder::Detain(1.0), HerOrder::Detain(0.2)]);
    let held = free(&mut her, run(EAST), 20);
    assert_eq!((held.velocity, held.steering), (Vec2::ZERO, Vec2::ZERO));
    assert_eq!(held.keys, EAST);
    let let_go = free(&mut her, keys(EAST), 12);
    assert!(let_go.hold.is_free() && let_go.velocity.x() > 0.0);
}

#[test]
fn led_she_goes_through_everything_and_stands_once_let_go() {
    let mut her = made(false);
    her.carry_out(&[HerOrder::Lead(SOUTH * 3.0, 60.0)]);
    let led = go(&mut her, keys(EAST), 60, &all_round());
    let ground = street().ground_rule().travel().length(led.velocity);
    assert!((ground - 60.0).abs() < 0.01 && led.place.y() > HOME.y() + 50.0);
    assert!(!led.has_stepped);
    let released = her.carry_out(&[HerOrder::Release]);
    assert_eq!((released.velocity, released.hold.led), (Vec2::ZERO, None));
    // Nobody led her: her own pace stays.
    free(&mut her, keys(EAST), 30);
    assert_ne!(her.carry_out(&[HerOrder::Release]).velocity, Vec2::ZERO);
    assert_eq!(
        her.carry_out(&[HerOrder::Lead(EAST, 0.0)]).velocity,
        Vec2::ZERO
    );
}

#[test]
fn the_strongest_push_wins_and_runs_out_soon() {
    let mut her = made(false);
    let pushes = [HerOrder::Shove(EAST * 60.0), HerOrder::Shove(SOUTH * 20.0)];
    her.carry_out(&pushes);
    let once = free(&mut her, keys(Vec2::ZERO), 1);
    assert_eq!(once.place, HOME + EAST * 60.0 * STEP);
    assert_eq!((once.velocity, once.run_excess), (Vec2::ZERO, 0.0));
    let end = free(&mut her, keys(Vec2::ZERO), 30).place;
    // 60, 30 and 0 px a second, a step each.
    assert!((end.x() - HOME.x() - 3.0).abs() < 1e-3, "{end:?}");
    assert_eq!(free(&mut her, keys(Vec2::ZERO), 10).place, end);
}

#[test]
fn on_a_flight_a_press_to_the_side_walks_the_slope() {
    let down = Vec2::new(1.0, 1.0).normalized();
    assert_eq!(along_a_flight(1, EAST), down);
    assert_eq!(along_a_flight(1, EAST * -0.5), down * -0.5);
    let west = Vec2::new(-1.0, 1.0).normalized();
    assert_eq!(along_a_flight(-1, EAST * -1.0), west);
    assert_eq!(along_a_flight(-1, EAST), west * -1.0);
    assert_eq!(along_a_flight(1, SOUTH), Vec2::ZERO);
    assert_eq!(along_a_flight(0, SOUTH), SOUTH);
}

/// Open ground that is one flight of stairs, down toward the east.
struct Stairs(OpenGround);

impl WorldMap for Stairs {
    fn blocked(&self) -> &BlockedLayer {
        self.0.blocked()
    }
    fn fixtures(&self) -> &CityFixtures {
        self.0.fixtures()
    }
    fn grid(&self) -> &TileGrid {
        self.0.grid()
    }
    fn ground_rule(&self) -> &GroundRule {
        self.0.ground_rule()
    }
    fn size_in_tiles(&self) -> Cell {
        self.0.size_in_tiles()
    }
    fn is_walkable(&self, tile: Cell) -> bool {
        self.0.is_walkable(tile)
    }
    fn walk_tiles(&self) -> &[u8] {
        self.0.walk_tiles()
    }
    fn walkable_lut(&self) -> &[u8] {
        self.0.walkable_lut()
    }
    fn ground_lets(&self, tile: Cell, layers: i64) -> bool {
        self.0.ground_lets(tile, layers)
    }
    fn is_open_to_sight(&self, x: i64, y: i64) -> bool {
        self.0.is_open_to_sight(x, y)
    }
    fn slope_dir_at(&self, _: Vec2) -> i64 {
        1
    }
}

#[test]
fn on_the_stairs_her_own_keys_are_turned_and_who_leads_her_is_not() {
    let stairs = Stairs(street());
    let mut her = made(false);
    let steps = |her: &mut Her| {
        for _ in 0..30 {
            her.step(STEP, &keys(EAST), &stairs, &FakeSlide, &Vec::new());
        }
        her.now().steering
    };
    assert_eq!(steps(&mut her), Vec2::new(1.0, 1.0).normalized());
    her.carry_out(&[HerOrder::Lead(EAST, 60.0)]);
    assert_eq!(steps(&mut her), EAST);
}

#[test]
fn the_louder_mark_stays_and_each_takes_down_its_own() {
    use {Alert::*, AlertSource::*};
    let mut her = made(false);
    let shown = |her: &mut Her, order| her.carry_out(&[order]).alert;
    assert_eq!(shown(&mut her, HerOrder::Warn(Now, 0.5, Crowd)), Now);
    assert_eq!(shown(&mut her, HerOrder::Warn(Soon, 9.0, Events)), Now);
    assert_eq!(shown(&mut her, HerOrder::StandDown(Events)), Now);
    assert_eq!(shown(&mut her, HerOrder::MuteAlert(true)), None);
    assert_eq!(shown(&mut her, HerOrder::MuteAlert(false)), Now);
    assert_eq!(shown(&mut her, HerOrder::StandDown(Crowd)), None);
    // The same level again takes the longer hold, a louder one its own.
    her.carry_out(&[HerOrder::Warn(Soon, 1.0, Events)]);
    her.carry_out(&[HerOrder::Warn(Soon, 0.1, Crowd)]);
    assert_eq!(free(&mut her, keys(Vec2::ZERO), 20).alert, Soon);
    her.carry_out(&[HerOrder::Warn(Now, 0.1, Crowd)]);
    assert_eq!(free(&mut her, keys(Vec2::ZERO), 6).alert, None);
}

#[test]
fn put_somewhere_at_once_she_stands_there_and_no_picture_glides() {
    let mut her = made(false);
    free(&mut her, keys(EAST), 30);
    her.carry_out(&[HerOrder::Shove(EAST * 90.0), HerOrder::HideForInspection]);
    assert!(!her.seen().is_shown);
    let there = HOME + Vec2::new(0.0, 300.0);
    let orders = [HerOrder::TeleportTo(there), HerOrder::ShowAfterInspection];
    let now = her.carry_out(&orders);
    assert_eq!(
        (now.place, now.velocity, now.times_put_down),
        (there, Vec2::ZERO, 1)
    );
    assert_eq!(her.seen().place_before, there);
    assert!(her.seen().is_shown && now.has_stepped);
    assert_eq!(free(&mut her, keys(Vec2::ZERO), 5).place, there);
}

#[test]
fn let_out_of_a_hut_she_stands() {
    let mut her = made(false);
    free(&mut her, keys(EAST), 30);
    let out = her.carry_out(&[HerOrder::HideForInspection, HerOrder::ShowAfterInspection]);
    assert_eq!((out.velocity, out.place.y()), (Vec2::ZERO, HOME.y()));
}

#[test]
fn a_day_begins_with_nothing_held_over() {
    let mut her = made(false);
    free(&mut her, run(EAST), 30);
    her.carry_out(&[
        HerOrder::Detain(5.0),
        HerOrder::HideForInspection,
        HerOrder::Warn(Alert::Now, 5.0, AlertSource::Events),
        HerOrder::GoIntoTheDark(0.7),
        HerOrder::ResetAt(HOME, EAST * 2.0),
    ]);
    let now = her.now();
    assert_eq!(
        (now.place, now.facing, now.velocity),
        (HOME, EAST, Vec2::ZERO)
    );
    assert!(now.hold.is_free() && !now.hold.is_hidden && !now.has_stepped);
    assert_eq!((now.alert, now.run_excess), (Alert::None, 0.0));
    let seen = her.seen();
    assert_eq!(
        (seen.stride, seen.rolled, seen.in_the_dark),
        (0.0, 0.0, 0.0)
    );
    assert_eq!(her.camera().place(), HOME);
}

#[test]
fn she_is_seen_in_the_doorway_until_both_ends_of_her_step_are_past_the_walls_foot() {
    let mut her = made(false);
    let doorway = Rect::new(HOME.x() - 15.0, HOME.y() - 40.0, 30.0, 42.0);
    let inside = HOME - SOUTH * 10.0;
    her.carry_out(&[HerOrder::HideForInspection]);
    her.carry_out(&[HerOrder::ComeFromBehind { doorway, inside }]);
    assert!(her.seen().is_shown);
    her.carry_out(&[HerOrder::Lead(SOUTH, 60.0)]);
    while her.seen().doorway.is_some() {
        free(&mut her, keys(Vec2::ZERO), 1);
        assert!(her.now().place.y() < HOME.y() + 40.0);
    }
    assert!(her.seen().place_before.y() > doorway.end().y());
    // Put down past the foot, she is through at once.
    her.carry_out(&[
        HerOrder::ComeFromBehind { doorway, inside },
        HerOrder::ResetAt(HOME + SOUTH * 10.0, SOUTH),
    ]);
    assert_eq!(her.seen().doorway, None);
}

#[test]
fn her_steps_go_by_the_ground_her_legs_cover_and_the_wheels_by_the_same() {
    let mut her = made(false);
    free(&mut her, keys(EAST), 60);
    let (stride, rolled) = (her.seen().stride, her.seen().rolled);
    free(&mut her, keys(EAST), 1);
    let covered = tuning::WALK_SPEED * STEP;
    let seen = her.seen();
    let cycle = her.makeup.figure.cycle(false);
    assert!((seen.stride - stride - covered / cycle).abs() < 1e-6);
    assert!((fposmod(seen.rolled - rolled, rolling_wheels::CYCLE) - covered).abs() < 1e-5);
    assert!((seen.goes_in_a_cycle.x() - cycle).abs() < 1e-3);
    assert!(!seen.is_running && (seen.gait - 1.0).abs() < 1e-6);
    free(&mut her, run(EAST), 60);
    // A run is 1.8 times a walk, and her look has steps for 1.6 of one at most.
    assert!(her.seen().is_running);
    assert_eq!(her.seen().gait, 1.6);
}

#[test]
fn what_makes_her_step_quicker_does_so_at_a_walk_alone() {
    let steps = |rate: f64, keys: HerKeys| {
        let mut her = stepping(false, Vec2::new(rate, 1.0));
        free(&mut her, keys, 60);
        her.seen().covered_last_step
    };
    assert!((steps(1.5, keys(EAST)) / steps(1.0, keys(EAST)) - 1.5).abs() < 1e-6);
    assert_eq!(steps(1.5, run(EAST)), steps(1.0, run(EAST)));
}

#[test]
fn a_push_carries_her_on_and_makes_no_step_of_hers_longer() {
    let mut her = made(false);
    free(&mut her, keys(EAST), 60);
    her.carry_out(&[HerOrder::Shove(EAST * 200.0)]);
    let before = her.now().place;
    let pushed = free(&mut her, keys(EAST), 1).place.x() - before.x();
    assert!(pushed > 2.0 * tuning::WALK_SPEED * STEP, "{pushed}");
    let cycle = her.makeup.figure.cycle(false);
    assert!((her.seen().goes_in_a_cycle.x() - cycle).abs() < 1e-3);
}

#[test]
fn the_mark_over_her_blinks_once_a_second() {
    let mut her = made(false);
    free(&mut her, keys(Vec2::ZERO), 45);
    assert!((her.seen().alert_phase - 0.5).abs() < 1e-6);
}

#[test]
fn the_babys_state_and_its_mark_are_hers_to_show() {
    let mut her = made(false);
    assert!(!her.hear_of_the_baby(false, BabyCue::Asleep).baby_is_awake);
    assert_eq!(her.seen().cue, BabyCue::Asleep);
}

#[test]
fn who_is_led_goes_no_way_of_her_own_for_the_lead_that_grows() {
    let led_with = |lead_grows: Vec2| {
        let mut her = made(false);
        her.camera = Camera::new(HOME, lead_grows);
        her.carry_out(&[HerOrder::Lead(EAST, tuning::WALK_SPEED)]);
        for _ in 0..90 {
            free(&mut her, keys(Vec2::ZERO), 1);
            her.note_the_camera();
            her.end_the_step();
        }
        her.camera().place()
    };
    assert_eq!(led_with(Vec2::new(60.0, 40.0)), led_with(Vec2::ZERO));
}

/// Where a recording has her: nothing like where `keys` would take her from [`HOME`].
fn there() -> HerPlaced {
    HerPlaced {
        place: HOME + Vec2::new(-30.0, 20.0),
        facing: Vec2::new(-1.0, 0.0),
        velocity: Vec2::new(0.0, -100.0),
        run_excess: 0.25,
        stride: 7.5,
    }
}

fn put(her: &mut Her, keys: HerKeys, at: &HerPlaced) -> HerNow {
    her.step_to(STEP, &keys, &street(), at)
}

#[test]
fn put_somewhere_by_a_recording_she_is_as_it_says_and_not_as_her_keys_would_have_her() {
    let mut her = made(false);
    let at = there();
    let now = put(&mut her, keys(EAST), &at);
    assert_eq!(
        (now.place, now.facing, now.velocity),
        (at.place, at.facing, at.velocity)
    );
    assert_eq!((now.run_excess, her.now().run_excess), (0.25, 0.25));
    assert_eq!((now.keys, now.steering), (EAST, EAST));
    assert_eq!(now.went, (at.place - HOME) / STEP);
    assert!(now.has_stepped);
    let beside = at.place + at.facing * tuning::PLAYER_BODY_RADIUS;
    assert_eq!(
        now.ground,
        HerGround::with_stroller(at.place, beside, PRAM_BODY_RADIUS)
    );
    let seen = her.seen();
    assert_eq!((seen.place_before, seen.place), (HOME, at.place));
    assert_eq!((seen.facing, seen.stride), (at.facing, 7.5));
    assert_eq!(seen.way, her.makeup.figure.way_after(None, at.facing));
    // Her legs went by the pace she is given: 100 px a second, which is no run.
    let cycle = her.makeup.figure.cycle(false);
    let covered = street().ground_rule().travel().length(at.velocity * STEP) / cycle;
    assert!((seen.covered_last_step - covered).abs() < 1e-12);
}

#[test]
fn put_by_a_recording_she_has_stepped_only_by_keys_of_her_own_and_to_another_place() {
    let has_stepped = |way: Vec2, at: Vec2, is_led: bool| {
        let mut her = made(false);
        if is_led {
            her.carry_out(&[HerOrder::Lead(EAST, 60.0)]);
        }
        let at = HerPlaced {
            place: at,
            ..there()
        };
        put(&mut her, keys(way), &at).has_stepped
    };
    let away = HOME + EAST * 2.0;
    assert!(has_stepped(EAST, away, false));
    assert!(!has_stepped(Vec2::ZERO, away, false));
    assert!(!has_stepped(EAST, HOME, false));
    assert!(!has_stepped(EAST, away, true));
}

#[test]
fn put_by_a_recording_her_hold_the_shove_and_the_mark_over_her_run_down() {
    let mut her = made(false);
    her.carry_out(&[
        HerOrder::Detain(0.5),
        HerOrder::Shove(EAST * 90.0),
        HerOrder::Warn(Alert::Soon, 0.1, AlertSource::Events),
    ]);
    let still = HerPlaced {
        place: HOME,
        velocity: Vec2::ZERO,
        ..there()
    };
    let now = put(&mut her, keys(EAST), &still);
    assert_eq!((now.steering, now.alert), (Vec2::ZERO, Alert::Soon));
    assert_eq!(
        now.place, HOME,
        "what is left of a shove is in the place given"
    );
    assert!((her.seen().alert_phase - STEP).abs() < 1e-12);
    // 30 px a second of the shove ran out in that step, so her own next one is pushed by 60.
    let pushed = free(&mut her, keys(Vec2::ZERO), 1).place;
    assert_eq!(pushed, HOME + EAST * 60.0 * STEP);
    for _ in 0..3 {
        put(&mut her, keys(EAST), &still);
    }
    assert_eq!(
        (her.now().alert, her.seen().alert),
        (Alert::None, Alert::None)
    );
    assert!(!her.now().hold.is_free());
    for _ in 0..12 {
        put(&mut her, keys(EAST), &still);
    }
    assert!(her.now().hold.is_free());
}

/// Walks her by keys, with a wall, a shove, a hold and a mark on the way, and once more with each step's end handed in.
#[test]
fn a_walk_put_where_another_went_is_that_walk_in_all_but_how_far_she_got_under_a_push() {
    let (mut walked, mut given) = (made(false), made(false));
    let street = street();
    let mut was_pushed = false;
    for step in 0..120 {
        let orders: &[HerOrder] = match step {
            30 => &[HerOrder::Shove(SOUTH * 120.0)],
            50 => &[HerOrder::Detain(0.4)],
            80 => &[HerOrder::Warn(Alert::Now, 0.5, AlertSource::Crowd)],
            _ => &[],
        };
        walked.carry_out(orders);
        given.carry_out(orders);
        let keys = if step < 70 { keys(EAST) } else { run(SOUTH) };
        let solid = if step < 10 { all_round() } else { Vec::new() };
        let own = walked.step(STEP, &keys, &street, &FakeSlide, &solid);
        walked.note_the_camera();
        let at = HerPlaced {
            place: own.place,
            facing: own.facing,
            velocity: own.velocity,
            run_excess: own.run_excess,
            stride: walked.seen().stride,
        };
        let mut put = given.step_to(STEP, &keys, &street, &at);
        let camera = walked.camera();
        given.note_the_camera_at(camera.place(), camera.margin());
        was_pushed |= put.went != own.went;
        assert!(put.went == own.went || (30..34).contains(&step), "{step}");
        put.went = own.went;
        assert_eq!(put, own, "{step}");
        assert_eq!(given.seen(), walked.seen(), "{step}");
        assert_eq!(
            (given.camera().place(), given.camera().margin()),
            (camera.place(), camera.margin()),
        );
        walked.end_the_step();
        given.end_the_step();
    }
    assert!(
        was_pushed,
        "a recording has her place after the push, so it counts into how far she got"
    );
}

/// Down from her door she ends on the very line of the sidewalk, and nothing else of her changes.
#[test]
fn stood_level_with_a_place_she_goes_and_looks_as_before() {
    let mut her = made(false);
    let before = free(&mut her, keys(EAST), 10);
    let drawn_from = her.seen().place_before;
    assert_ne!(drawn_from, before.place);
    her.stand_level_with(HOME.y() + 3.5);
    assert_eq!(her.seen().place_before, drawn_from);
    let now = her.now();
    assert_eq!(now.place, Vec2::new(before.place.x(), HOME.y() + 3.5));
    assert_eq!((now.velocity, now.facing), (before.velocity, before.facing));
}
