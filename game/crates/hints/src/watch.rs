//! Asks the hints' watchers every step and puts the winner in the bubble over her.
//!
//! Replaces `src/player/hints/hint_watch.gd`, and the order of the watchers that
//! `src/simulation_builder.gd` listed.

use crate::{
    Around, HintKind,
    frame::HintFrame,
    nearest_crossing::NearestCrossing,
    pictures::{Picture, picture_of},
    seen::SeenThings,
    sign::sign_of,
    watcher::{Ask, Watcher},
    watchers::{
        BackToRoute, ChalkMark, CrossStreet, HeadHome, SeenThingWatcher, TurnBack, TurnHere,
        UseZebra, WalkThroughHut, WayToPark,
    },
    way::Way,
};
use base::{Cell, RunTrace, Vec2, floats::clampf};
use facts::HintLedger;
use ports::{Alert, HerNow, Thought, ThoughtSeen, Told};
use std::borrow::Cow;

/// How long a bubble stays up, in seconds.
const SHOW_SECONDS: f64 = 4.0;
/// How long a standing bubble stands before another thought replaces it, unless the new one pre-empts: a thought
/// replaced within a fraction of a second is a flood.
const STAND_SECONDS: f64 = 1.0;
/// How long a bubble that is taken down early must have stood to count as a show.
const COUNTED_AFTER_SECONDS: f64 = 1.0;
/// How long a bubble stands once it is obsolete: she does what it asks, or its arrow is no longer true.
const OBSOLETE_SECONDS: f64 = 1.0;
/// How long the end of every bubble's time is a fade.
const FADE_SECONDS: f64 = 0.4;

/// What the watch writes on, lent for one call: the run's count of shows, the run log and the list of what
/// happened.
pub struct Says<'a> {
    pub ledger: &'a mut HintLedger,
    pub trace: &'a mut RunTrace,
    pub told: &'a mut Vec<Told>,
}

/// The winner of a step: which watcher, and what its bubble holds.
struct Winner {
    place: usize,
    picture: Picture,
    way: Way,
}

/// The bubble that stands.
struct Showing {
    place: usize,
    /// The way its watcher stated as the cloud went up, or when it asked again under its own cloud, and the
    /// direction the arrow points now: the way's while the watcher says it is true, zero once it has stopped being.
    way: Way,
    direction: Cell,
    left: f64,
    /// How long it has been obsolete, `None` while it is not.
    obsolete_for: Option<f64>,
    /// How long it had stood when it last became obsolete.
    stood_when_obsolete: f64,
    leaving_reported: bool,
    waits_under_the_mark: bool,
    /// The id its show is counted under, and whether that show is in the ledger: from the moment it goes up, or,
    /// for a lesson whose show stays through a lost day, from the moment she has seen it.
    counted: Cow<'static, str>,
    is_counted: bool,
}

/// **The watchers, one list in one order, and the one bubble.** The order is the priority: a hint that loses is
/// neither shown nor counted, and a higher hint that comes to apply replaces a lower one that is up once that one
/// has stood a second, or at once when the higher one pre-empts. The exclamation mark wins over every bubble. A
/// bubble leaves by fading, never by a cut, and a show she barely saw is not counted. What the run has been shown
/// is counted in the ledger and nowhere else.
pub struct HintWatch {
    watchers: Vec<Box<dyn Watcher>>,
    things: SeenThings,
    crossings: NearestCrossing,
    showing: Option<Showing>,
    /// The bubble as it is drawn, and whether it is up: the exclamation mark takes it down while it goes on
    /// standing.
    bubble: ThoughtSeen,
    is_up: bool,
    /// What the cloud was last reported to say, `None` while it is down.
    reported: Option<Thought>,
    tick: u64,
}

impl Default for HintWatch {
    fn default() -> Self {
        Self::new()
    }
}

impl HintWatch {
    /// The watch with the ten watchers in their order of priority.
    pub fn new() -> Self {
        Self::of(vec![
            Box::new(TurnBack::default()),
            Box::new(BackToRoute::default()),
            Box::new(UseZebra::default()),
            Box::new(TurnHere::default()),
            Box::new(SeenThingWatcher::default()),
            Box::new(CrossStreet::default()),
            Box::new(HeadHome::default()),
            Box::new(WayToPark::default()),
            Box::new(ChalkMark::default()),
            Box::new(WalkThroughHut::default()),
        ])
    }

    fn of(watchers: Vec<Box<dyn Watcher>>) -> Self {
        Self {
            watchers,
            things: SeenThings::default(),
            crossings: NearestCrossing::default(),
            showing: None,
            bubble: ThoughtSeen {
                layers: Vec::new(),
                size: Vec2::ZERO,
                sign: None,
                strength: 1.0,
            },
            is_up: false,
            reported: None,
            tick: 0,
        }
    }

    /// The bubble over her as it is to be drawn, `None` while there is none.
    pub fn bubble(&self) -> Option<&ThoughtSeen> {
        self.is_up.then_some(&self.bubble)
    }

    /// **Starts a walk**: every watcher armed afresh, the bubble down, and the shows each hint has left said in the
    /// run log. The day calls it at each walk's start, a retry included.
    pub fn begin_walk(&mut self, around: &Around<'_>, says: &mut Says<'_>) {
        self.crossings.forget();
        let mut ask = Ask {
            around,
            things: &mut self.things,
            crossings: &mut self.crossings,
        };
        for watcher in &mut self.watchers {
            watcher.begin_walk(&mut ask);
        }
        self.take_down(says.told);
        says.trace.note(
            "plan",
            format!("hint shows left: {}", self.shows_left_summary(says.ledger)),
        );
    }

    /// Has every watcher work out now what its first question of the walk needs, the day being planned.
    pub fn get_ready(&mut self, around: &Around<'_>) {
        let mut ask = Ask {
            around,
            things: &mut self.things,
            crossings: &mut self.crossings,
        };
        for watcher in &mut self.watchers {
            watcher.get_ready(&mut ask);
        }
    }

    /// **The world she walks is left**: a cloud that stands comes down and is reported down, so that none hangs
    /// over her where no step of the hints runs, the escape's building.
    pub fn leave(&mut self, told: &mut Vec<Told>) {
        self.take_down(told);
    }

    /// What each watcher's hint has left to show, in their order: a number of shows, `every time`, or for a hint
    /// counted per thing what is spent so far.
    fn shows_left_summary(&self, ledger: &HintLedger) -> String {
        let mut listed: Vec<HintKind> = Vec::new();
        let mut parts = Vec::new();
        for watcher in &self.watchers {
            if listed.contains(&watcher.kind()) {
                continue;
            }
            listed.push(watcher.kind());
            let id = watcher.kind().id();
            parts.push(if watcher.counts_per_thing() {
                format!("{id} {}", spent_under(ledger, id))
            } else if watcher.every_time() {
                format!("{id} every time")
            } else {
                format!("{id} {}", ledger.shows_left(id, watcher.shows_a_run()))
            });
        }
        parts.join(", ")
    }

    /// **One step**: asks every watcher, puts up or keeps the bubble, and reports what the cloud says.
    pub fn step(&mut self, around: &Around<'_>, her: &HerNow, delta: f64, says: &mut Says<'_>) {
        self.tick += 1;
        let frame = HintFrame {
            tick: self.tick,
            position: her.place,
            heading: her.facing,
            delta,
            walking: her.steering != Vec2::ZERO,
            led: her.hold.led.is_some(),
            asleep: !her.baby_is_awake,
        };
        let (winner, asked_again) = self.ask_in_order(around, &frame, says.ledger);
        self.follow_its_own_new_ask(asked_again);
        if her.alert != Alert::None {
            self.lower_the_bubble(says.told);
            if let Some(showing) = &mut self.showing {
                showing.waits_under_the_mark = true;
            }
            return;
        }
        if self.came_down_under_the_mark(around, &frame, says) {
            return;
        }
        match (&self.showing, winner) {
            (Some(showing), Some(winner))
                if winner.place < showing.place && !self.must_wait(showing, winner.place) =>
            {
                self.put_up(around, winner, says);
            }
            (Some(_), _) => self.keep_showing(around, &frame, says),
            (None, Some(winner)) => self.put_up(around, winner, says),
            (None, None) => {}
        }
    }

    /// The first watcher whose hint applies this step, has shows left and has a picture to show, and the way the
    /// standing watcher states if it asks again under its own cloud. **Every watcher is asked each step**, so one
    /// that tracks a moment keeps its own count.
    fn ask_in_order(
        &mut self,
        around: &Around<'_>,
        frame: &HintFrame,
        ledger: &HintLedger,
    ) -> (Option<Winner>, Option<Way>) {
        let standing = self.showing.as_ref().map(|showing| showing.place);
        let mut winner: Option<Winner> = None;
        let mut asked_again = None;
        let mut ask = Ask {
            around,
            things: &mut self.things,
            crossings: &mut self.crossings,
        };
        for (place, watcher) in self.watchers.iter_mut().enumerate() {
            let applies = watcher.asks(&mut ask, frame);
            if applies && standing == Some(place) {
                asked_again = Some(watcher.way(&ask));
            }
            if applies && winner.is_none() && has_shows_left(watcher.as_ref(), ledger) {
                let picture = picture_of(
                    around,
                    watcher.kind(),
                    watcher.subject(),
                    watcher.across_the_street(),
                );
                if let Some(picture) = picture {
                    winner = Some(Winner {
                        place,
                        picture,
                        way: watcher.way(&ask),
                    });
                }
            }
        }
        (winner, asked_again)
    }

    /// The standing watcher asked again: where it answers that the cloud's way moves with its asking, the cloud
    /// carries the way it states now.
    fn follow_its_own_new_ask(&mut self, asked_again: Option<Way>) {
        let (Some(way), Some(showing)) = (asked_again, &mut self.showing) else {
            return;
        };
        if self.watchers[showing.place].stands_again() {
            showing.way = way;
        }
    }

    /// The mark has just come down: a bubble that waited under it and may not come back is taken down. Answers
    /// whether this step ends there.
    fn came_down_under_the_mark(
        &mut self,
        around: &Around<'_>,
        frame: &HintFrame,
        says: &mut Says<'_>,
    ) -> bool {
        let Some(showing) = &mut self.showing else {
            return false;
        };
        if !showing.waits_under_the_mark {
            return false;
        }
        showing.waits_under_the_mark = false;
        let mut ask = Ask {
            around,
            things: &mut self.things,
            crossings: &mut self.crossings,
        };
        let watcher = &mut self.watchers[showing.place];
        if watcher.comes_back(&mut ask, frame) {
            return false;
        }
        if watcher.is_obsolete(&mut ask, frame) {
            showing.stood_when_obsolete = SHOW_SECONDS - showing.left;
            self.end_early(says);
        } else {
            self.give_back_if_barely_seen(around, "withheld", says);
            self.take_down(says.told);
        }
        true
    }

    /// Whether the standing bubble has stood too short a time for the hint at `winner` to replace it.
    fn must_wait(&self, showing: &Showing, winner: usize) -> bool {
        !self.watchers[winner].pre_empts() && SHOW_SECONDS - showing.left < STAND_SECONDS
    }

    fn put_up(&mut self, around: &Around<'_>, winner: Winner, says: &mut Says<'_>) {
        if self.showing.is_some() {
            self.give_back_if_barely_seen(around, "replaced", says);
        }
        if let Some(replaced) = self.showing.take() {
            self.watchers[replaced.place].cloud_down();
        }
        let watcher = &mut self.watchers[winner.place];
        let counted = watcher.counted_as();
        let is_counted = !watcher.stays_through_a_lost_day();
        let shows = if is_counted {
            says.ledger.record_show(&counted, false)
        } else {
            0
        };
        let mut ask = Ask {
            around,
            things: &mut self.things,
            crossings: &mut self.crossings,
        };
        watcher.shown(&mut ask);
        let direction = winner.way.direction();
        self.bubble.layers = winner.picture.layers;
        self.bubble.size = winner.picture.size;
        self.bubble.sign = sign_of(watcher.kind(), winner.way);
        let about = watcher.about();
        let how = if is_counted {
            format!("show {shows}")
        } else {
            "counted once seen".to_owned()
        };
        let case = if about.is_empty() {
            String::new()
        } else {
            format!(", case {about}")
        };
        self.showing = Some(Showing {
            place: winner.place,
            way: winner.way,
            direction,
            left: SHOW_SECONDS,
            obsolete_for: None,
            stood_when_obsolete: 0.0,
            leaving_reported: false,
            waits_under_the_mark: false,
            counted: counted.clone(),
            is_counted,
        });
        self.raise_the_bubble(around, says.told);
        says.trace
            .note("cue", format!("thought bubble: {counted} ({how}){case}"));
    }

    /// Stands the bubble on: down when its time is out or, once it is obsolete, its second is; with the arrow of
    /// the way it stands with, off while the watcher says it is untrue; fading over the last of its time.
    fn keep_showing(&mut self, around: &Around<'_>, frame: &HintFrame, says: &mut Says<'_>) {
        let Some(showing) = &mut self.showing else {
            return;
        };
        showing.left -= frame.delta;
        if showing.left <= 0.0 {
            self.take_down(says.told);
            return;
        }
        let mut ask = Ask {
            around,
            things: &mut self.things,
            crossings: &mut self.crossings,
        };
        let watcher = &mut self.watchers[showing.place];
        let arrow_untrue = watcher.is_over(&mut ask, frame);
        let obsolete = arrow_untrue || watcher.is_obsolete(&mut ask, frame);
        follow_the_obsolescence(showing, watcher.kind(), obsolete, frame.delta, says.trace);
        count_once_seen(showing, says);
        let left = time_left(showing);
        if left <= 0.0 {
            self.end_early(says);
            return;
        }
        let way = if arrow_untrue { Way::NONE } else { showing.way };
        if way.direction() != showing.direction {
            showing.direction = way.direction();
            self.bubble.sign = sign_of(watcher.kind(), way);
        }
        self.raise_the_bubble(around, says.told);
        self.fade(left, says.told);
    }

    /// Fades the cloud over the last of its time, and says once that it is leaving.
    fn fade(&mut self, left: f64, told: &mut Vec<Told>) {
        if left > FADE_SECONDS {
            return;
        }
        self.bubble.strength = clampf(left / FADE_SECONDS, 0.0, 1.0);
        let Some(showing) = &mut self.showing else {
            return;
        };
        if showing.leaving_reported {
            return;
        }
        showing.leaving_reported = true;
        told.push(Told::ThoughtLeaving { seconds: left });
    }

    /// Takes down a bubble whose obsolete second is out; one she barely saw gives its show back, but is not given
    /// back to its watcher: she did what it asked.
    fn end_early(&mut self, says: &mut Says<'_>) {
        if let Some(showing) = &self.showing
            && showing.stood_when_obsolete < COUNTED_AFTER_SECONDS
        {
            says.trace.note(
                "cue",
                format!(
                    "thought bubble: {} taken down after {:.2} s, {}",
                    showing.counted,
                    showing.stood_when_obsolete,
                    what_became_of(showing)
                ),
            );
            give_the_show_back(showing, says.ledger);
        }
        self.take_down(says.told);
    }

    /// Gives the showing bubble's show back, and its thing back to its watcher, if it goes before it has stood long
    /// enough to count.
    fn give_back_if_barely_seen(&mut self, around: &Around<'_>, how: &str, says: &mut Says<'_>) {
        let Some(showing) = &self.showing else {
            return;
        };
        let stood = SHOW_SECONDS - showing.left;
        if stood >= COUNTED_AFTER_SECONDS {
            return;
        }
        says.trace.note(
            "cue",
            format!(
                "thought bubble: {} {how} after {stood:.2} s, {}",
                showing.counted,
                what_became_of(showing)
            ),
        );
        give_the_show_back(showing, says.ledger);
        let mut ask = Ask {
            around,
            things: &mut self.things,
            crossings: &mut self.crossings,
        };
        self.watchers[showing.place].show_given_back(&mut ask);
    }

    fn take_down(&mut self, told: &mut Vec<Told>) {
        if let Some(showing) = self.showing.take() {
            self.watchers[showing.place].cloud_down();
        }
        self.lower_the_bubble(told);
    }

    /// Stands the bubble up whole and reports the hint and its arrow if either is not what was last reported.
    fn raise_the_bubble(&mut self, around: &Around<'_>, told: &mut Vec<Told>) {
        let Some(showing) = &self.showing else {
            return;
        };
        self.is_up = true;
        self.bubble.strength = 1.0;
        let ask = Ask {
            around,
            things: &mut self.things,
            crossings: &mut self.crossings,
        };
        let watcher = &self.watchers[showing.place];
        let thought = Thought {
            hint: watcher.kind().id(),
            arrow: showing.direction,
            about: watcher.about(),
            thing: watcher.thing(&ask),
            called: watcher.called(),
        };
        if self.reported.as_ref() == Some(&thought) {
            return;
        }
        self.reported = Some(thought.clone());
        told.push(Told::ThoughtPutUp(thought));
    }

    fn lower_the_bubble(&mut self, told: &mut Vec<Told>) {
        self.is_up = false;
        self.report_down(told);
    }

    fn report_down(&mut self, told: &mut Vec<Told>) {
        if self.reported.take().is_none() {
            return;
        }
        if let Some(showing) = &mut self.showing {
            showing.leaving_reported = false;
        }
        told.push(Told::ThoughtTakenDown);
    }
}

fn has_shows_left(watcher: &dyn Watcher, ledger: &HintLedger) -> bool {
    watcher.every_time() || ledger.has_shows_left(&watcher.counted_as(), watcher.shows_a_run())
}

fn spent_under(ledger: &HintLedger, hint: &str) -> String {
    let spent = ledger.shown_under(hint);
    if spent.is_empty() {
        return "spent none".to_owned();
    }
    let mut names: Vec<String> = spent
        .iter()
        .map(|(thing, shows)| format!("{thing} {shows}"))
        .collect();
    base::sort::sort_custom(&mut names, |a, b| a < b);
    format!("spent {}", names.join(", "))
}

/// Starts the bubble's obsolete second when she does what it asks, gives its time back when she stops doing it
/// before the fade has begun, and counts the second on.
fn follow_the_obsolescence(
    showing: &mut Showing,
    kind: HintKind,
    obsolete: bool,
    seconds: f64,
    trace: &mut RunTrace,
) {
    if let Some(so_far) = showing.obsolete_for {
        showing.obsolete_for = if !obsolete && OBSOLETE_SECONDS - so_far > FADE_SECONDS {
            None
        } else {
            Some(so_far + seconds)
        };
    } else if obsolete {
        showing.obsolete_for = Some(0.0);
        showing.stood_when_obsolete = SHOW_SECONDS - showing.left;
        trace.note(
            "cue",
            format!(
                "thought bubble: {} obsolete after {:.2} s",
                kind.id(),
                SHOW_SECONDS - showing.left
            ),
        );
    }
}

/// Counts the show of a lesson that is counted only once seen, when its bubble has stood long enough; one that
/// became obsolete first is not seen, unless it stops being obsolete again.
fn count_once_seen(showing: &mut Showing, says: &mut Says<'_>) {
    if showing.is_counted
        || showing.obsolete_for.is_some()
        || SHOW_SECONDS - showing.left < COUNTED_AFTER_SECONDS
    {
        return;
    }
    showing.is_counted = true;
    let shows = says.ledger.record_show(&showing.counted, true);
    says.trace.note(
        "cue",
        format!("thought bubble: {} seen (show {shows})", showing.counted),
    );
}

/// How long the showing bubble has left: its show's time, or its obsolete second's if that is less.
fn time_left(showing: &Showing) -> f64 {
    showing.obsolete_for.map_or(showing.left, |so_far| {
        showing.left.min(OBSOLETE_SECONDS - so_far)
    })
}

fn what_became_of(showing: &Showing) -> &'static str {
    if showing.is_counted {
        "its show given back"
    } else {
        "not counted"
    }
}

fn give_the_show_back(showing: &Showing, ledger: &mut HintLedger) {
    if showing.is_counted {
        ledger.refund_show(&showing.counted);
    }
}

#[cfg(test)]
mod tests;
