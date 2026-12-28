//! What lasts: the marks and badges, sleep frozen, standing still, being stuck, running, doubling back and bumps.

use super::Walk;
use super::near::Sights;
use crate::Book;
use crate::session::{tenth, whole};
use base::{OrderedMap, Vec2, floats, run_trace, tuning};
use facts::Tile;
use ports::{Alert, Page};

const TURN_ANGLE_DEGREES: f64 = 120.0;
const TURN_COMMIT_TIME: f64 = 1.0;
const TURN_HOLD_TIME: f64 = 0.4;
const TURN_FOLLOW_RATE: f64 = 1.5;
const CLOSURE_TURN_WINDOW: f64 = 6.0;
const RUN_MIN_TIME: f64 = 0.25;
const IDLE_MIN_TIME: f64 = 2.0;
const BUMP_QUIET_TIME: f64 = 1.5;
const BLOCKED_HOLD_TIME: f64 = 1.0;
const BLOCKED_DRIFT: f64 = 6.0;
const BLOCKED_REPORT_INTERVAL: f64 = 3.0;

/// The mark over her head and the badges at the screen's edge, each written as it ends.
#[derive(Clone, Debug, Default)]
pub(super) struct Cues {
    mark: Alert,
    since: f64,
    on_road: f64,
    why: String,
    badges: OrderedMap<String, f64>,
}

fn is_on_the_road(walk: &Walk<'_>) -> bool {
    walk.city
        .is_some_and(|city| Tile::is_road(city.tile_type_at_world(walk.her.place)))
}

impl Cues {
    pub(super) fn watch(
        &mut self,
        book: &mut Book,
        walk: &Walk<'_>,
        delta: f64,
        page: &mut dyn Page,
    ) {
        let level = walk.her.alert;
        if level != Alert::None && is_on_the_road(walk) {
            self.on_road += delta;
        }
        if level != self.mark {
            let name = match self.mark {
                Alert::None => None,
                Alert::Soon => Some("soon"),
                Alert::Now => Some("now"),
            };
            if let Some(name) = name {
                let text = format!(
                    "the mark over her head: {name} for {}s ({}s of it on the road){}",
                    tenth(book.clock() - self.since),
                    tenth(self.on_road),
                    self.why
                );
                book.note("cue", &text);
            }
            if level != Alert::None {
                self.since = book.clock();
                self.on_road = 0.0;
                self.why = format!(" | {}", what_raised_the_mark(walk));
                if level == Alert::Now {
                    page.keep_the_picture(&format!("mark-now-attempt{}", book.attempt()));
                }
            }
            self.mark = level;
        }
        self.badges(book, walk);
    }

    fn badges(&mut self, book: &mut Book, walk: &Walk<'_>) {
        for badge in walk.badges {
            let name = &badge.logged_name;
            if self.badges.has(name) {
                continue;
            }
            self.badges.insert(name.clone(), book.clock());
            let text = format!(
                "edge badge: {name} at {}px, closing {}px/s",
                whole(badge.distance),
                whole(badge.approach)
            );
            book.note("cue", &text);
        }
        let gone: Vec<(String, f64)> = self
            .badges
            .iter()
            .filter(|(name, _)| !walk.badges.iter().any(|badge| badge.logged_name == **name))
            .map(|(name, &since)| (name.clone(), since))
            .collect();
        for (name, since) in gone {
            let mut nearest: Option<f64> = None;
            for event in walk.live().filter(|event| event.logged_name == name) {
                let far = walk.distance(event.place);
                nearest = Some(nearest.map_or(far, |best| floats::minf(best, far)));
            }
            let place = nearest.map_or_else(
                || "no longer in the world".to_owned(),
                |far| format!("now {}px away", whole(far)),
            );
            let after = tenth(book.clock() - since);
            book.note(
                "cue",
                &format!("edge badge gone: {name} after {after}s, {place}"),
            );
            self.badges.erase(&name);
        }
    }
}

/// What raised the mark, rather than what happened to be nearest.
fn what_raised_the_mark(walk: &Walk<'_>) -> String {
    let here = walk.her.place;
    for event in walk.live() {
        let named = || {
            format!(
                "{} {}px",
                event.logged_name,
                whole(walk.distance(event.place))
            )
        };
        if event.row.drives() {
            let closes = walk
                .events
                .is_some_and(|(events, _)| events.closes_on(event.id, walk.world, walk.her));
            if closes {
                return named();
            }
            continue;
        }
        if event.is.ending_the_day && walk.field_reaches(event, here) {
            return named();
        }
    }
    if is_on_the_road(walk) {
        return "a car, and she is in the road".to_owned();
    }
    "nothing in reach".to_owned()
}

#[derive(Clone, Copy, Debug)]
struct Idle {
    since: f64,
    excitement: f64,
    sleepiness: f64,
}

#[derive(Clone, Debug)]
struct Run {
    since: f64,
    excitement: f64,
    nearest: String,
}

#[derive(Clone, Copy, Debug)]
struct Held {
    since: f64,
    from: Vec2,
}

/// The watches of one state of hers that has a beginning and an end.
#[derive(Clone, Debug, Default)]
pub(super) struct Spans {
    was_frozen: bool,
    idle: Option<Idle>,
    run: Option<Run>,
    held: Option<Held>,
    blocked_reported: Option<f64>,
    committed: Vec2,
    committed_for: f64,
    against: f64,
    last_bump: Option<f64>,
    bumps_dropped: u32,
}

/// Whether she stands, as the baby asks it.
fn is_idle(walk: &Walk<'_>) -> bool {
    let speed = walk.world.ground_rule().travel().length(walk.her.velocity);
    speed < tuning::IDLE_SPEED_THRESHOLD
}

impl Spans {
    /// Sleep frozen, running, standing and being stuck, in the old game's order.
    pub(super) fn watch(&mut self, book: &mut Book, walk: &Walk<'_>) {
        self.meters(book, walk);
        self.running(book, walk);
        self.idling(book, walk);
        self.blocked(book, walk);
    }

    fn meters(&mut self, book: &mut Book, walk: &Walk<'_>) {
        let frozen =
            !walk.baby.is_asleep && walk.baby.excitement >= tuning::EXCITEMENT_CALM_THRESHOLD;
        if frozen == self.was_frozen {
            return;
        }
        self.was_frozen = frozen;
        if frozen {
            let text = format!(
                "sleep stopped filling | {} | near: {}",
                walk.meters(),
                walk.nearest()
            );
            book.note("freeze", &text);
        } else {
            book.note("thaw", &format!("settling again | {}", walk.meters()));
        }
    }

    fn running(&mut self, book: &mut Book, walk: &Walk<'_>) {
        let running = walk.her.run_excess > 0.0;
        if running == self.run.is_some() {
            return;
        }
        if running {
            self.run = Some(Run {
                since: book.clock(),
                excitement: walk.baby.excitement,
                nearest: walk.nearest(),
            });
            return;
        }
        let Some(run) = self.run.take() else { return };
        let duration = book.clock() - run.since;
        if duration < RUN_MIN_TIME {
            return;
        }
        let text = format!(
            "ran {}s, exc {} -> {}, nearest when it started: {}",
            tenth(duration),
            whole(run.excitement),
            whole(walk.baby.excitement),
            run.nearest
        );
        book.note("run", &text);
    }

    fn idling(&mut self, book: &mut Book, walk: &Walk<'_>) {
        let idle = is_idle(walk);
        if idle == self.idle.is_some() {
            return;
        }
        if idle {
            self.idle = Some(Idle {
                since: book.clock(),
                excitement: walk.baby.excitement,
                sleepiness: walk.baby.sleepiness,
            });
            return;
        }
        let Some(stood) = self.idle.take() else {
            return;
        };
        let duration = book.clock() - stood.since;
        if duration < IDLE_MIN_TIME {
            return;
        }
        let ground = walk.city.map_or("the building's floor", |city| {
            run_trace::tile_type(city.tile_type_at_world(walk.her.place))
        });
        let text = format!(
            "stood still {}s on {ground}, exc {} -> {}, sleep {} -> {}",
            tenth(duration),
            whole(stood.excitement),
            whole(walk.baby.excitement),
            whole(stood.sleepiness),
            whole(walk.baby.sleepiness)
        );
        book.note("idle", &text);
    }

    /// Keys held while she goes nowhere.
    fn blocked(&mut self, book: &mut Book, walk: &Walk<'_>) {
        // A hut or a conversation holds her keys as a wall does, and has its own line.
        let way = walk.her.steering;
        if walk.her.hold.detained_for > 0.0 || way == Vec2::ZERO {
            self.held = None;
            return;
        }
        let now = book.clock();
        let here = walk.her.place;
        let held = match self.held {
            Some(held) if here.distance_to(held.from) <= BLOCKED_DRIFT => held,
            Some(_) | None => {
                self.held = Some(Held {
                    since: now,
                    from: here,
                });
                return;
            }
        };
        let long = now - held.since;
        // Never reported is long ago.
        let is_told_lately = self
            .blocked_reported
            .is_some_and(|last| now - last < BLOCKED_REPORT_INTERVAL);
        if long < BLOCKED_HOLD_TIME || is_told_lately {
            return;
        }
        self.blocked_reported = Some(now);
        let text = format!(
            "pressed {} for {}s at {} without moving",
            run_trace::compass(way),
            tenth(long),
            walk.tile(here)
        );
        book.note("blocked", &text);
    }

    /// Doubling back, of the tick's own length.
    pub(super) fn turn(&mut self, book: &mut Book, walk: &Walk<'_>, delta: f64, sights: &Sights) {
        if is_idle(walk) {
            return;
        }
        let heading = walk.her.velocity.normalized();
        if self.committed == Vec2::ZERO {
            self.committed = heading;
            return;
        }
        if self.committed.angle_to(heading).abs() < floats::deg_to_rad(TURN_ANGLE_DEGREES) {
            self.committed_for += delta;
            let share = floats::clampf(delta * TURN_FOLLOW_RATE, 0.0, 1.0);
            self.committed = self.committed.lerp(heading, share);
            if self.committed != Vec2::ZERO {
                self.committed = self.committed.normalized();
            }
            self.against = 0.0;
            return;
        }
        self.against += delta;
        if self.against < TURN_HOLD_TIME || self.committed_for < TURN_COMMIT_TIME {
            return;
        }
        let because = sights
            .last_closure()
            .filter(|(_, at)| book.clock() - at <= CLOSURE_TURN_WINDOW)
            .map(|(name, at)| format!(", {}s after seeing the {name}", tenth(book.clock() - at)))
            .unwrap_or_default();
        let way = run_trace::compass(heading);
        book.note("turn", &format!("doubled back {way}{because}"));
        self.committed = heading;
        self.committed_for = 0.0;
        self.against = 0.0;
    }

    /// She walked into somebody: a line at most every so often, with how many went unwritten.
    pub(super) fn bumped(
        &mut self,
        book: &mut Book,
        walk: &Walk<'_>,
        (at, from_the_crowd): (Vec2, Option<f64>),
    ) {
        let now = book.clock();
        if self
            .last_bump
            .is_some_and(|last| now - last < BUMP_QUIET_TIME)
        {
            self.bumps_dropped += 1;
            return;
        }
        let also = match self.last_bump {
            Some(last) if self.bumps_dropped > 0 => {
                let since = tenth(now - last);
                format!(" (+{} in the last {since}s)", self.bumps_dropped)
            }
            Some(_) | None => String::new(),
        };
        self.last_bump = Some(now);
        self.bumps_dropped = 0;
        let text = format!(
            "walked into somebody at {}{also} | {}",
            walk.tile(at),
            walk.meters_with(from_the_crowd)
        );
        book.note("crowd", &text);
    }
}
