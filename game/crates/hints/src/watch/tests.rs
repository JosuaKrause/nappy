//! The watch's own rules, on watchers that answer what a test sets and record what they are told.

use super::*;
use crate::testing::Ground;
use base::{Cell, Vec2};
use rows::{picture_names, tree_pictures};
use std::{cell::Cell as Switch, rc::Rc};

#[derive(Default)]
struct Script {
    applies: Switch<bool>,
    over: Switch<bool>,
    obsolete: Switch<bool>,
    stays_away: Switch<bool>,
    pre_empts: Switch<bool>,
    every_time: Switch<bool>,
    once_a_run: Switch<bool>,
    counted_once_seen: Switch<bool>,
    again: Switch<bool>,
    turned: Switch<bool>,
    walks: Switch<bool>,
    about: Switch<&'static str>,
    called: Switch<&'static str>,
    thing: Switch<Option<facts::EventId>>,
    asked: Switch<u32>,
    shown: Switch<u32>,
    given_back: Switch<u32>,
    down: Switch<u32>,
}

struct Scripted(HintKind, Rc<Script>);

impl Watcher for Scripted {
    fn kind(&self) -> HintKind {
        self.0
    }
    fn begin_walk(&mut self, _ask: &mut Ask<'_, '_>) {
        self.1.walks.set(true);
    }
    fn asks(&mut self, _ask: &mut Ask<'_, '_>, _frame: &HintFrame) -> bool {
        self.1.asked.set(self.1.asked.get() + 1);
        self.1.applies.get()
    }
    fn shown(&mut self, _ask: &mut Ask<'_, '_>) {
        self.1.shown.set(self.1.shown.get() + 1);
    }
    fn way(&self, _ask: &Ask<'_, '_>) -> Way {
        if self.1.again.get() || self.1.turned.get() {
            Way::walk(Cell::LEFT)
        } else {
            Way::walk(Cell::RIGHT)
        }
    }
    fn is_over(&mut self, _ask: &mut Ask<'_, '_>, _frame: &HintFrame) -> bool {
        self.1.over.get()
    }
    fn is_obsolete(&mut self, _ask: &mut Ask<'_, '_>, _frame: &HintFrame) -> bool {
        self.1.obsolete.get()
    }
    fn comes_back(&mut self, _ask: &mut Ask<'_, '_>, _frame: &HintFrame) -> bool {
        !self.1.stays_away.get()
    }
    fn pre_empts(&self) -> bool {
        self.1.pre_empts.get()
    }
    fn every_time(&self) -> bool {
        self.1.every_time.get()
    }
    fn shows_a_run(&self) -> i64 {
        if self.1.once_a_run.get() { 1 } else { 3 }
    }
    fn stays_through_a_lost_day(&self) -> bool {
        self.1.counted_once_seen.get()
    }
    fn show_given_back(&mut self, _ask: &mut Ask<'_, '_>) {
        self.1.given_back.set(self.1.given_back.get() + 1);
    }
    fn cloud_down(&mut self) {
        self.1.down.set(self.1.down.get() + 1);
    }
    fn stands_again(&mut self) -> bool {
        self.1.again.get()
    }
    fn about(&self) -> &'static str {
        self.1.about.get()
    }
    fn called(&self) -> &'static str {
        self.1.called.get()
    }
    fn thing(&self, _ask: &Ask<'_, '_>) -> Option<facts::EventId> {
        self.1.thing.get()
    }
}

/// The watch over two scripted watchers, the first higher, and everything it writes on.
struct Stand {
    ground: Ground,
    watch: HintWatch,
    high: Rc<Script>,
    low: Rc<Script>,
    run: facts::RunState,
    trace: RunTrace,
    told: Vec<Told>,
    alert: Alert,
}

const HIGH: &str = "chalk_mark";
const LOW: &str = "way_to_park";

impl Stand {
    fn new() -> Self {
        let mut ground = Ground::new();
        ground.picture(picture_names::MARK, Vec2::new(32.0, 24.0));
        ground.picture(tree_pictures::region(0), Vec2::new(32.0, 40.0));
        let (high, low) = (Rc::<Script>::default(), Rc::<Script>::default());
        let watch = HintWatch::of(vec![
            Box::new(Scripted(HintKind::ChalkMark, Rc::clone(&high))),
            Box::new(Scripted(HintKind::WayToPark, Rc::clone(&low))),
        ]);
        Self {
            ground,
            watch,
            high,
            low,
            run: facts::RunState::new(),
            trace: RunTrace::new(),
            told: Vec::new(),
            alert: Alert::None,
        }
    }

    fn step(&mut self, seconds: f64) {
        let mut her = HerNow::standing(Vec2::ZERO, Vec2::DOWN);
        her.alert = self.alert;
        let around = self.ground.around();
        let mut says = Says {
            ledger: self.run.hints_mut(),
            trace: &mut self.trace,
            told: &mut self.told,
        };
        self.watch.step(&around, &her, seconds, &mut says);
    }

    fn steps(&mut self, count: usize) {
        for _ in 0..count {
            self.step(0.25);
        }
    }

    fn said(&mut self) -> Vec<Told> {
        std::mem::take(&mut self.told)
    }

    fn up(&self) -> Option<&'static str> {
        let bubble = self.watch.bubble()?;
        Some(if bubble.layers[0].0 == picture_names::MARK {
            HIGH
        } else {
            LOW
        })
    }

    fn shows(&self, hint: &str) -> i64 {
        3 - self.run.hints().shows_left(hint, 3)
    }
}

fn put_up(told: &[Told]) -> Vec<(&str, Cell)> {
    told.iter()
        .filter_map(|told| match told {
            Told::ThoughtPutUp(thought) => Some((thought.hint, thought.arrow)),
            _ => None,
        })
        .collect()
}

#[test]
fn the_higher_of_two_that_apply_goes_up_and_only_it_is_counted() {
    let mut stand = Stand::new();
    stand.high.applies.set(true);
    stand.low.applies.set(true);
    stand.step(0.25);
    assert_eq!(stand.up(), Some(HIGH));
    assert_eq!(put_up(&stand.said()), [(HIGH, Cell::RIGHT)]);
    assert_eq!((stand.shows(HIGH), stand.shows(LOW)), (1, 0));
    assert_eq!((stand.high.shown.get(), stand.low.shown.get()), (1, 0));
    stand.step(0.25);
    assert!(stand.said().is_empty(), "nothing is said twice");
}

#[test]
fn a_lower_hint_waits_and_a_higher_one_replaces_after_a_second() {
    let mut stand = Stand::new();
    stand.low.applies.set(true);
    stand.step(0.25);
    stand.low.applies.set(false);
    stand.high.applies.set(true);
    stand.steps(4);
    assert_eq!(stand.up(), Some(LOW), "not before a second");
    stand.step(0.25);
    assert_eq!(stand.up(), Some(HIGH));
    assert_eq!(
        stand.low.given_back.get(),
        0,
        "it stood long enough to count"
    );
    assert_eq!(stand.shows(LOW), 1);
    assert_eq!(stand.low.down.get(), 1);
    stand.high.applies.set(false);
    stand.low.applies.set(true);
    stand.steps(10);
    assert_eq!(stand.up(), Some(HIGH), "a lower one never replaces");
}

#[test]
fn one_that_pre_empts_replaces_at_once_and_the_barely_seen_one_gets_its_show_back() {
    let mut stand = Stand::new();
    stand.low.applies.set(true);
    stand.step(0.25);
    stand.high.pre_empts.set(true);
    stand.high.applies.set(true);
    stand.step(0.25);
    assert_eq!(stand.up(), Some(HIGH));
    assert_eq!(stand.shows(LOW), 0);
    assert_eq!(stand.low.given_back.get(), 1);
}

#[test]
fn a_bubble_stands_four_seconds_and_fades_over_the_last_of_them() {
    let mut stand = Stand::new();
    stand.high.applies.set(true);
    stand.step(0.5);
    stand.high.applies.set(false);
    stand.said();
    for _ in 0..7 {
        stand.step(0.5);
    }
    assert_eq!(stand.watch.bubble().expect("up").strength, 1.0);
    assert!(stand.said().is_empty());
    stand.step(0.3);
    let strength = stand.watch.bubble().expect("fading").strength;
    assert!(strength > 0.0 && strength < 1.0, "{strength}");
    let leaving = stand.said();
    assert!(
        matches!(leaving[..], [Told::ThoughtLeaving { seconds }] if seconds < 0.4 && seconds > 0.0)
    );
    stand.step(0.3);
    assert_eq!(stand.up(), None);
    assert_eq!(stand.said(), [Told::ThoughtTakenDown]);
    assert_eq!(stand.high.down.get(), 1);
}

#[test]
fn a_hint_is_shown_as_often_as_the_ledger_lets_it_and_every_time_ones_always() {
    for every_time in [false, true] {
        let mut stand = Stand::new();
        stand.high.every_time.set(every_time);
        for _ in 0..5 {
            stand.high.applies.set(true);
            stand.step(0.25);
            stand.high.applies.set(false);
            stand.steps(20);
        }
        assert_eq!(stand.high.shown.get(), if every_time { 5 } else { 3 });
    }
}

#[test]
fn an_obsolete_bubble_stands_a_second_more_and_has_its_time_back_if_she_stops() {
    let mut stand = Stand::new();
    stand.high.applies.set(true);
    stand.steps(6);
    stand.high.applies.set(false);
    stand.high.obsolete.set(true);
    stand.steps(2);
    stand.high.obsolete.set(false);
    stand.steps(4);
    assert_eq!(stand.up(), Some(HIGH), "she stopped before the fade began");
    stand.high.obsolete.set(true);
    stand.steps(3);
    assert_eq!(stand.up(), Some(HIGH));
    stand.steps(2);
    assert_eq!(stand.up(), None);
    assert_eq!(stand.shows(HIGH), 1, "it had stood its second");
}

#[test]
fn one_obsolete_before_it_was_seen_gives_its_show_back_but_not_its_moment() {
    let mut stand = Stand::new();
    stand.high.applies.set(true);
    stand.step(0.25);
    stand.high.applies.set(false);
    stand.high.obsolete.set(true);
    stand.steps(6);
    assert_eq!(stand.up(), None);
    assert_eq!(stand.shows(HIGH), 0);
    assert_eq!(stand.high.given_back.get(), 0);
}

#[test]
fn an_untrue_arrow_comes_off_at_once_and_the_bubble_goes() {
    let mut stand = Stand::new();
    stand.high.applies.set(true);
    stand.steps(5);
    stand.said();
    stand.high.applies.set(false);
    stand.high.over.set(true);
    stand.step(0.25);
    assert_eq!(put_up(&stand.said()), [(HIGH, Cell::ZERO)]);
    assert_eq!(
        stand
            .watch
            .bubble()
            .expect("up")
            .sign
            .as_ref()
            .map(|sign| sign.picture),
        Some(crate::sign::QUESTION),
        "the hint's own sign, no arrow"
    );
    stand.steps(5);
    assert_eq!(stand.up(), None);
}

#[test]
fn the_cloud_takes_a_new_way_only_where_its_watcher_says_the_way_moves() {
    let mut stand = Stand::new();
    stand.high.applies.set(true);
    stand.step(0.25);
    stand.said();
    stand.high.again.set(true);
    stand.step(0.25);
    assert_eq!(put_up(&stand.said()), [(HIGH, Cell::LEFT)]);
}

/// Both of the mark's levels.
const MARKS: [Alert; 2] = [Alert::Soon, Alert::Now];

#[test]
fn the_exclamation_mark_takes_the_bubble_down_and_it_comes_back_after() {
    for mark in MARKS {
        let mut stand = Stand::new();
        stand.high.applies.set(true);
        stand.steps(5);
        stand.said();
        stand.alert = mark;
        stand.step(0.25);
        assert_eq!(stand.up(), None, "{mark:?}");
        assert_eq!(stand.said(), [Told::ThoughtTakenDown]);
        stand.alert = Alert::None;
        stand.step(0.25);
        assert_eq!(stand.up(), Some(HIGH));
        assert_eq!(put_up(&stand.said()).len(), 1);
    }
}

#[test]
fn no_thought_goes_up_over_the_mark_and_the_watchers_are_asked_all_the_same() {
    for mark in MARKS {
        let mut stand = Stand::new();
        stand.high.applies.set(true);
        stand.alert = mark;
        stand.steps(3);
        assert_eq!(stand.up(), None, "{mark:?}");
        assert!(stand.said().is_empty());
        assert_eq!((stand.shows(HIGH), stand.high.shown.get()), (0, 0));
        assert_eq!(
            (stand.high.asked.get(), stand.low.asked.get()),
            (3, 3),
            "so that what a watcher counts, a doorstep's seconds, goes on"
        );
        stand.alert = Alert::None;
        stand.step(0.25);
        assert_eq!(stand.up(), Some(HIGH), "the one that waited goes up");
    }
}

#[test]
fn a_bubbles_time_stands_still_while_the_mark_hides_it() {
    let mut stand = Stand::new();
    stand.high.applies.set(true);
    stand.steps(5);
    stand.high.applies.set(false);
    stand.alert = Alert::Soon;
    stand.steps(40);
    stand.alert = Alert::None;
    stand.step(0.25);
    assert_eq!(stand.watch.bubble().expect("still its time").strength, 1.0);
}

#[test]
fn a_second_press_under_the_mark_is_the_one_the_cloud_comes_back_with() {
    let mut stand = Stand::new();
    stand.high.applies.set(true);
    stand.step(0.25);
    assert_eq!(put_up(&stand.said()), [(HIGH, Cell::RIGHT)]);
    stand.alert = Alert::Soon;
    stand.high.again.set(true);
    stand.step(0.25);
    stand.high.again.set(false);
    stand.high.applies.set(false);
    stand.step(0.25);
    stand.said();
    stand.alert = Alert::None;
    stand.step(0.25);
    assert_eq!(put_up(&stand.said()), [(HIGH, Cell::LEFT)]);
}

#[test]
fn one_done_with_as_the_mark_comes_down_stays_away_and_keeps_its_show_only_if_it_was_seen() {
    // (how long it stood before the mark, the shows it has left counted)
    for (stood, counted) in [(0, 0), (8, 1)] {
        let mut stand = Stand::new();
        stand.high.applies.set(true);
        stand.step(0.25);
        stand.high.applies.set(false);
        // It was obsolete for a moment at its start, which is not how long it had stood under the mark.
        if stood > 0 {
            stand.high.obsolete.set(true);
            stand.step(0.25);
            stand.high.obsolete.set(false);
            stand.steps(stood);
        }
        stand.alert = Alert::Soon;
        stand.step(0.25);
        stand.high.obsolete.set(true);
        stand.high.stays_away.set(true);
        stand.alert = Alert::None;
        stand.step(0.25);
        assert_eq!(stand.up(), None);
        assert_eq!(stand.shows(HIGH), counted, "stood {stood} steps");
        assert_eq!(
            stand.high.given_back.get(),
            0,
            "she did what it asked, so its moment is not offered again"
        );
        assert_eq!(stand.high.down.get(), 1);
    }
}

#[test]
fn one_about_her_comes_back_from_under_the_mark_though_she_already_does_it() {
    let mut stand = Stand::new();
    stand.high.applies.set(true);
    stand.step(0.25);
    stand.alert = Alert::Soon;
    stand.step(0.25);
    stand.high.obsolete.set(true);
    stand.alert = Alert::None;
    stand.step(0.25);
    assert_eq!(stand.up(), Some(HIGH));
}

#[test]
fn a_bubble_that_may_not_come_back_is_taken_down_and_a_barely_seen_show_given_back() {
    let mut stand = Stand::new();
    stand.high.applies.set(true);
    stand.step(0.25);
    stand.high.applies.set(false);
    stand.alert = Alert::Soon;
    stand.step(0.25);
    stand.high.stays_away.set(true);
    stand.alert = Alert::None;
    stand.step(0.25);
    assert_eq!(stand.up(), None);
    assert_eq!(stand.shows(HIGH), 0);
    assert_eq!(stand.high.given_back.get(), 1);
    assert_eq!(stand.high.down.get(), 1);
}

#[test]
fn a_show_that_stays_through_a_lost_day_is_counted_once_seen() {
    let mut stand = Stand::new();
    stand.high.counted_once_seen.set(true);
    stand.high.applies.set(true);
    stand.step(0.25);
    stand.steps(3);
    assert_eq!(stand.shows(HIGH), 0);
    stand.step(0.3);
    assert_eq!(stand.shows(HIGH), 1);
    stand.steps(4);
    assert_eq!(stand.shows(HIGH), 1, "and once");
    stand.run.hints_mut().give_back();
    assert_eq!(stand.shows(HIGH), 1, "a lost day does not take it back");
}

#[test]
fn a_walk_starts_with_every_watcher_armed_and_nothing_up_and_leaving_reports_down() {
    let mut stand = Stand::new();
    stand.high.applies.set(true);
    stand.step(0.25);
    stand.said();
    let around = stand.ground.around();
    let mut says = Says {
        ledger: stand.run.hints_mut(),
        trace: &mut stand.trace,
        told: &mut stand.told,
    };
    stand.watch.begin_walk(&around, &mut says);
    assert_eq!(stand.up(), None);
    assert!(stand.high.walks.get() && stand.low.walks.get());
    assert_eq!(stand.said(), [Told::ThoughtTakenDown]);
    stand.step(0.25);
    stand.said();
    stand.watch.leave(&mut stand.told);
    assert_eq!(stand.said(), [Told::ThoughtTakenDown]);
    assert_eq!(
        stand.up(),
        None,
        "nothing hangs over her where no step runs"
    );
    assert_eq!(stand.high.down.get(), 2);
}

#[test]
fn a_hint_with_no_picture_on_the_sheets_lets_the_next_one_speak() {
    let mut stand = Stand::new();
    stand
        .ground
        .pictures
        .0
        .retain(|(name, _)| name != picture_names::MARK);
    stand.high.applies.set(true);
    stand.low.applies.set(true);
    stand.step(0.25);
    assert_eq!(stand.up(), Some(LOW));
}

#[test]
fn the_ten_watchers_stand_in_their_order_of_priority() {
    use HintKind::*;
    let kinds: Vec<HintKind> = HintWatch::new()
        .watchers
        .iter()
        .map(|watcher| watcher.kind())
        .collect();
    assert_eq!(
        kinds,
        [
            TurnBack,
            BackToRoute,
            UseZebra,
            TurnHere,
            WalkWide,
            CrossStreet,
            HeadHome,
            WayToPark,
            ChalkMark,
            WalkThroughHut,
        ]
    );
}

#[test]
fn what_is_told_carries_the_case_the_thing_and_what_she_calls_it() {
    let mut stand = Stand::new();
    let thing = facts::EventId {
        seat: 7,
        filling: 1,
    };
    stand.high.about.set("cross");
    stand.high.called.set("dog");
    stand.high.thing.set(Some(thing));
    stand.high.applies.set(true);
    stand.step(0.25);
    let told = stand.said();
    let [Told::ThoughtPutUp(thought)] = &told[..] else {
        panic!("one thought put up, {told:?}");
    };
    assert_eq!(
        (thought.about, thought.called, thought.thing),
        ("cross", "dog", Some(thing))
    );
    assert_eq!(
        stand.trace.take()[0].text,
        "thought bubble: chalk_mark (show 1), case cross"
    );
}

#[test]
fn a_thought_whose_case_thing_or_name_changes_is_told_again() {
    let other = facts::EventId {
        seat: 8,
        filling: 1,
    };
    let changes: [&dyn Fn(&Script); 3] = [
        &|script| script.about.set("keep_away"),
        &|script| script.called.set("man"),
        &|script| script.thing.set(Some(other)),
    ];
    for change in changes {
        let mut stand = Stand::new();
        stand.high.applies.set(true);
        stand.step(0.25);
        stand.said();
        change(&stand.high);
        stand.step(0.25);
        assert_eq!(put_up(&stand.said()).len(), 1);
        stand.step(0.25);
        assert!(stand.said().is_empty(), "and then no more");
    }
}

/// A watcher that records what it is asked to make ready and whether a crosswalk is near her start.
struct Probe(Rc<Switch<(u32, bool)>>);

impl Watcher for Probe {
    fn kind(&self) -> HintKind {
        HintKind::UseZebra
    }
    fn begin_walk(&mut self, _ask: &mut Ask<'_, '_>) {}
    fn get_ready(&mut self, _ask: &mut Ask<'_, '_>) {
        self.0.set((self.0.get().0 + 1, self.0.get().1));
    }
    fn asks(&mut self, ask: &mut Ask<'_, '_>, _frame: &HintFrame) -> bool {
        let city = ask.around.city;
        let near = ask.crossings.is_near(
            &city,
            city.map.lattice().sidewalk_bands(
                city.map
                    .lattice()
                    .street_rect(crate::testing::JUNCTION, true),
                true,
            )[0]
            .position,
        );
        self.0.set((self.0.get().0, near));
        false
    }
    fn shown(&mut self, _ask: &mut Ask<'_, '_>) {}
}

#[test]
fn every_watcher_is_made_ready_and_a_new_walk_looks_for_the_crosswalk_afresh() {
    let seen = Rc::<Switch<(u32, bool)>>::default();
    let mut watch = HintWatch::of(vec![
        Box::new(Probe(Rc::clone(&seen))),
        Box::new(Probe(Rc::clone(&seen))),
    ]);
    let mut stand = Stand::new();
    watch.get_ready(&stand.ground.around());
    assert_eq!(seen.get().0, 2);
    stand.watch = watch;
    stand.step(0.1);
    assert!(seen.get().1);
    stand.ground = Ground::without_crossings();
    let around = stand.ground.around();
    let mut says = Says {
        ledger: stand.run.hints_mut(),
        trace: &mut stand.trace,
        told: &mut stand.told,
    };
    stand.watch.begin_walk(&around, &mut says);
    stand.step(0.1);
    assert!(!seen.get().1, "the last walk's answer is forgotten");
}

#[test]
fn a_bubble_that_came_back_from_under_the_mark_is_not_judged_again() {
    let mut stand = Stand::new();
    stand.high.applies.set(true);
    stand.step(0.25);
    stand.alert = Alert::Soon;
    stand.step(0.25);
    stand.alert = Alert::None;
    stand.step(0.25);
    stand.high.stays_away.set(true);
    stand.step(0.25);
    assert_eq!(stand.up(), Some(HIGH));
}

#[test]
fn a_cloud_the_mark_took_down_as_it_faded_says_again_that_it_is_leaving() {
    let mut stand = Stand::new();
    stand.high.applies.set(true);
    stand.step(0.25);
    stand.high.applies.set(false);
    for _ in 0..15 {
        stand.step(0.25);
    }
    let leaving = |told: &[Told]| {
        told.iter()
            .filter(|told| matches!(told, Told::ThoughtLeaving { .. }))
            .count()
    };
    assert_eq!(leaving(&stand.said()), 1);
    stand.alert = Alert::Soon;
    stand.step(0.05);
    stand.alert = Alert::None;
    stand.step(0.05);
    stand.step(0.05);
    assert_eq!(leaving(&stand.said()), 1);
}

/// A watcher that records the step it is asked against, and is counted under an id of its own.
struct Recording(Rc<Switch<HintFrame>>);

impl Watcher for Recording {
    fn kind(&self) -> HintKind {
        HintKind::WalkWide
    }
    fn begin_walk(&mut self, _ask: &mut Ask<'_, '_>) {}
    fn asks(&mut self, _ask: &mut Ask<'_, '_>, frame: &HintFrame) -> bool {
        self.0.set(*frame);
        true
    }
    fn shown(&mut self, _ask: &mut Ask<'_, '_>) {}
    fn counted_as(&self) -> std::borrow::Cow<'static, str> {
        "walk_wide/dog".into()
    }
    fn counts_per_thing(&self) -> bool {
        true
    }
    fn subject(&self) -> Option<crate::pictures::Subject> {
        Some(crate::pictures::Subject::ParksFence)
    }
}

fn recording() -> (Stand, Rc<Switch<HintFrame>>) {
    let seen = Rc::<Switch<HintFrame>>::default();
    let mut stand = Stand::new();
    for name in [picture_names::FENCE_ACROSS, picture_names::MOUNTED_SIGN] {
        stand.ground.picture(name, Vec2::new(10.0, 10.0));
    }
    stand.watch = HintWatch::of(vec![Box::new(Recording(Rc::clone(&seen)))]);
    (stand, seen)
}

#[test]
fn a_watcher_is_asked_against_her_own_step() {
    let (mut stand, seen) = recording();
    let mut her = HerNow::standing(Vec2::new(3.0, 4.0), Vec2::LEFT);
    let step = |stand: &mut Stand, her: &HerNow| {
        let around = stand.ground.around();
        let mut says = Says {
            ledger: stand.run.hints_mut(),
            trace: &mut stand.trace,
            told: &mut stand.told,
        };
        stand.watch.step(&around, her, 0.125, &mut says);
        seen.get()
    };
    let first = step(&mut stand, &her);
    assert_eq!(
        (first.position, first.heading, first.delta),
        (Vec2::new(3.0, 4.0), Vec2::LEFT, 0.125)
    );
    assert!(!first.walking && !first.led && first.asleep != her.baby_is_awake);
    her.steering = Vec2::LEFT;
    her.hold.led = Some((Vec2::ZERO, 1.0));
    her.baby_is_awake = !her.baby_is_awake;
    let second = step(&mut stand, &her);
    assert!(second.walking && second.led);
    assert_eq!(second.asleep, !her.baby_is_awake);
    assert_eq!(second.tick, first.tick + 1);
}

#[test]
fn a_hint_counted_under_its_own_id_is_given_back_under_it_and_said_as_spent_in_order() {
    let (mut stand, _seen) = recording();
    stand.step(0.25);
    assert_eq!(stand.shows("walk_wide/dog"), 1);
    assert_eq!(stand.shows("walk_wide"), 0);
    stand.run.hints_mut().record_show("walk_wide/cat", false);
    stand.run.hints_mut().record_show("walk_wide/cat", false);
    stand.trace.take();
    let around = stand.ground.around();
    let mut says = Says {
        ledger: stand.run.hints_mut(),
        trace: &mut stand.trace,
        told: &mut stand.told,
    };
    stand.watch.begin_walk(&around, &mut says);
    let said: Vec<String> = stand
        .trace
        .take()
        .into_iter()
        .map(|note| note.text)
        .collect();
    assert_eq!(
        said.last().map(String::as_str),
        Some("hint shows left: walk_wide spent cat 2, dog 1")
    );
}

#[test]
fn a_walk_says_the_shows_each_hint_has_left() {
    let mut stand = Stand::new();
    stand.high.every_time.set(true);
    let around = stand.ground.around();
    let mut says = Says {
        ledger: stand.run.hints_mut(),
        trace: &mut stand.trace,
        told: &mut stand.told,
    };
    stand.watch.begin_walk(&around, &mut says);
    let said = stand.trace.take().remove(0);
    assert_eq!(said.kind, "plan");
    assert_eq!(
        said.text,
        "hint shows left: chalk_mark every time, way_to_park 3"
    );
    let (mut stand, _seen) = recording();
    let around = stand.ground.around();
    let mut says = Says {
        ledger: stand.run.hints_mut(),
        trace: &mut stand.trace,
        told: &mut stand.told,
    };
    stand.watch.begin_walk(&around, &mut says);
    assert_eq!(
        stand.trace.take()[0].text,
        "hint shows left: walk_wide spent none"
    );
}

#[test]
fn what_becomes_of_a_bubble_is_said_in_the_run_log() {
    let said = |stand: &mut Stand| -> Vec<String> {
        stand
            .trace
            .take()
            .into_iter()
            .map(|note| note.text)
            .collect()
    };
    let mut stand = Stand::new();
    stand.low.applies.set(true);
    stand.step(0.25);
    stand.high.pre_empts.set(true);
    stand.high.applies.set(true);
    stand.step(0.25);
    assert_eq!(
        said(&mut stand),
        [
            "thought bubble: way_to_park (show 1)",
            "thought bubble: way_to_park replaced after 0.00 s, its show given back",
            "thought bubble: chalk_mark (show 1)",
        ]
    );
    stand.high.applies.set(false);
    stand.low.applies.set(false);
    stand.high.obsolete.set(true);
    stand.steps(6);
    assert_eq!(
        said(&mut stand),
        [
            "thought bubble: chalk_mark obsolete after 0.25 s",
            "thought bubble: chalk_mark taken down after 0.25 s, its show given back",
        ]
    );
    let mut stand = Stand::new();
    stand.high.counted_once_seen.set(true);
    stand.high.applies.set(true);
    stand.step(0.25);
    stand.steps(4);
    assert_eq!(
        said(&mut stand),
        [
            "thought bubble: chalk_mark (counted once seen)",
            "thought bubble: chalk_mark seen (show 1)",
        ]
    );
    let mut stand = Stand::new();
    stand.high.counted_once_seen.set(true);
    stand.high.applies.set(true);
    stand.step(0.25);
    stand.high.obsolete.set(true);
    stand.high.applies.set(false);
    stand.steps(6);
    assert_eq!(
        said(&mut stand).last().map(String::as_str),
        Some("thought bubble: chalk_mark taken down after 0.25 s, not counted")
    );
}

#[test]
fn the_bubble_holds_the_winners_picture_and_sign() {
    let mut stand = Stand::new();
    stand.high.applies.set(true);
    stand.step(0.25);
    let bubble = stand.watch.bubble().expect("up");
    assert_eq!(bubble.size, Vec2::new(26.0, 21.0));
    assert_eq!(bubble.layers.len(), 2);
    assert_eq!(bubble.strength, 1.0);
    let sign = bubble.sign.as_ref().expect("the way's arrow");
    assert_eq!((sign.picture, sign.quarter_turns), (crate::sign::MOVE, 0));
}

#[test]
fn a_walk_begun_under_the_mark_brings_nothing_back() {
    let mut stand = Stand::new();
    stand.high.applies.set(true);
    stand.step(0.25);
    stand.alert = Alert::Soon;
    stand.step(0.25);
    stand.high.applies.set(false);
    let around = stand.ground.around();
    let mut says = Says {
        ledger: stand.run.hints_mut(),
        trace: &mut stand.trace,
        told: &mut stand.told,
    };
    stand.watch.begin_walk(&around, &mut says);
    stand.alert = Alert::None;
    stand.step(0.25);
    assert_eq!(stand.up(), None);
}

#[test]
fn a_thought_that_replaces_a_fading_one_stands_whole() {
    let mut stand = Stand::new();
    stand.low.applies.set(true);
    stand.step(0.25);
    stand.low.applies.set(false);
    for _ in 0..15 {
        stand.step(0.25);
    }
    assert!(stand.watch.bubble().expect("fading").strength < 1.0);
    stand.high.applies.set(true);
    stand.step(0.01);
    assert_eq!(stand.up(), Some(HIGH));
    assert_eq!(stand.watch.bubble().expect("up").strength, 1.0);
}

#[test]
fn each_hint_has_its_own_id_in_the_ledger_and_the_log() {
    use HintKind::*;
    let ids = [
        BackToRoute,
        UseZebra,
        TurnBack,
        CrossStreet,
        WalkWide,
        WayToPark,
        ChalkMark,
        WalkThroughHut,
        TurnHere,
        HeadHome,
    ]
    .map(HintKind::id);
    assert_eq!(
        ids,
        [
            "back_to_route",
            "use_zebra",
            "turn_back",
            "cross_street",
            "walk_wide",
            "way_to_park",
            "chalk_mark",
            "walk_through_hut",
            "turn_here",
            "head_home",
        ]
    );
}

#[test]
fn the_fade_grows_with_what_is_left_of_it() {
    for (seconds, strength) in [(3.7, 0.75), (3.9, 0.25)] {
        let mut stand = Stand::new();
        stand.high.applies.set(true);
        stand.step(0.25);
        stand.high.applies.set(false);
        stand.step(seconds);
        let faded = stand.watch.bubble().expect("fading").strength;
        assert!((faded - strength).abs() < 1e-9, "{faded}");
    }
}

#[test]
fn an_obsolete_bubble_has_no_time_back_once_it_has_begun_to_fade() {
    // The first of the two is the moment the fade begins.
    for obsolete_for in [0.6, 0.7] {
        let mut stand = Stand::new();
        stand.high.applies.set(true);
        stand.steps(6);
        stand.high.applies.set(false);
        stand.high.obsolete.set(true);
        stand.step(0.25);
        stand.step(obsolete_for);
        stand.high.obsolete.set(false);
        stand.step(0.25);
        stand.step(0.25);
        assert_eq!(stand.up(), None, "obsolete for {obsolete_for}");
    }
}

#[test]
fn one_that_had_stood_just_a_second_as_she_did_what_it_asks_keeps_its_show_spent() {
    let mut stand = Stand::new();
    stand.high.applies.set(true);
    stand.step(0.25);
    stand.high.applies.set(false);
    stand.steps(3);
    stand.high.obsolete.set(true);
    stand.steps(6);
    assert_eq!(stand.up(), None);
    assert_eq!(stand.shows(HIGH), 1);
}

#[test]
fn the_cloud_keeps_the_way_it_went_up_with_though_its_watcher_states_another() {
    // Not asked under its own cloud, and asked with a cloud that stays as it is.
    for (applies, moves) in [(false, true), (true, false)] {
        let mut stand = Stand::new();
        stand.high.applies.set(true);
        stand.step(0.25);
        stand.said();
        stand.high.applies.set(applies);
        stand.high.again.set(moves);
        stand.high.turned.set(true);
        stand.step(0.25);
        assert!(stand.said().is_empty(), "applies {applies}, moves {moves}");
    }
}

#[test]
fn a_hint_shown_once_a_run_is_not_shown_again() {
    let mut stand = Stand::new();
    stand.high.once_a_run.set(true);
    stand.high.applies.set(true);
    stand.step(0.25);
    stand.high.applies.set(false);
    stand.steps(20);
    stand.high.applies.set(true);
    stand.step(0.25);
    assert_eq!((stand.up(), stand.high.shown.get()), (None, 1));
}

/// A watcher of the crosswalk that states the step across its street.
struct Crossing(Cell);

impl Watcher for Crossing {
    fn kind(&self) -> HintKind {
        HintKind::UseZebra
    }
    fn begin_walk(&mut self, _ask: &mut Ask<'_, '_>) {}
    fn asks(&mut self, _ask: &mut Ask<'_, '_>, _frame: &HintFrame) -> bool {
        true
    }
    fn shown(&mut self, _ask: &mut Ask<'_, '_>) {}
    fn across_the_street(&self) -> Cell {
        self.0
    }
}

#[test]
fn the_crosswalks_picture_is_laid_the_way_its_watcher_says_the_street_runs() {
    for across in [Cell::RIGHT, Cell::DOWN] {
        let mut stand = Stand::new();
        for name in [
            "ui/hint_crosswalk_upright",
            "ui/hint_crosswalk_stacked",
            "ui/hint_crosswalk_band_upright",
            "ui/hint_crosswalk_band_stacked",
        ] {
            stand.ground.picture(name, Vec2::new(30.0, 20.0));
        }
        for name in &crate::pictures::test_pram_names() {
            stand.ground.picture(name, Vec2::new(10.0, 10.0));
        }
        let expected = picture_of(&stand.ground.around(), HintKind::UseZebra, None, across)
            .expect("the crosswalk");
        stand.watch = HintWatch::of(vec![Box::new(Crossing(across))]);
        stand.step(0.25);
        assert_eq!(stand.watch.bubble().expect("up").layers, expected.layers);
    }
}

#[test]
fn a_hint_counted_under_an_id_of_its_own_stops_at_that_ids_shows() {
    let (mut stand, _seen) = recording();
    for _ in 0..3 {
        stand.run.hints_mut().record_show("walk_wide/dog", false);
    }
    stand.step(0.25);
    assert!(stand.watch.bubble().is_none());
}
