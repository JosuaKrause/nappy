//! Which name is sent for what happens, once or each time.
//!
//! **It only listens**: it reads the lines told and what it is handed of the run, and changes nothing the game decides
//! by. Counts only: no seed, no position, no time and nothing that tells one visitor from another. Every name begins with
//! `nappy-`, the prefix the counts are read back by, and docs/TELEMETRY.md ("The page counts visits") has them.
//!
//! **One for as long as the page is open**, so what it knows of the run (the day, the open tasks, whether the run's
//! beginning was counted) outlives every restart of the scene.
//!
//! Replaces `src/autoload/visit_counter.gd`.

use crate::gate::{Gate, Outbox};
use base::{DayResult, Ending, OrderedMap};
use facts::WalkPlace;
use ports::{Page, Told};
use rows::resistance_steps;

/// What the counter is handed of the run and the day beside the line it hears.
#[derive(Clone, Copy, Debug, Default, PartialEq, Eq)]
pub struct Counted {
    /// The run's calendar day, which names what happens before any walk has begun.
    pub run_day: i64,
    /// Whether the run is a hard one.
    pub hard: bool,
    /// The day number of the walk the run flow holds (`DaySpec::day_number()`): 1 to 14, or a section of the escape.
    pub walk_day: i64,
}

/// What can go wrong with what a browser keeps. The old game says nothing of these but by its save's sign; here each is
/// counted, once for as long as the page is open.
#[derive(Clone, Copy, Debug, PartialEq, Eq)]
pub enum StoreFault {
    /// The browser did not hand over the old game's file: it has no database for the page, the database has another
    /// shape than the old game's, or no answer came.
    OldSaveDidNotCome,
    /// The old game's file came and is no save.
    OldSaveIsBroken,
    /// This page's own save is there and is no save.
    SaveIsBroken,
    /// The browser did not keep a write or a deletion of this page's save.
    SaveWasNotKept,
}

impl StoreFault {
    /// As a panic's count begins, so that every fault of ours stands together where the counts are read.
    fn name(self) -> &'static str {
        match self {
            Self::OldSaveDidNotCome => "nappy-fault-old-save-did-not-come",
            Self::OldSaveIsBroken => "nappy-fault-old-save-broken",
            Self::SaveIsBroken => "nappy-fault-save-broken",
            Self::SaveWasNotKept => "nappy-fault-save-not-kept",
        }
    }
}

#[derive(Clone, Debug)]
pub struct VisitCounter {
    gate: Gate,
    outbox: Outbox,
    /// Whether this page has counted a run's beginning. A second one that finds a save is the same run coming back after
    /// a reload this page made.
    reported_run_begun: bool,
    /// The day of the walk last begun, which everything counted while it is walked is named by. 0 before the first.
    day: i64,
    /// The milestones this attempt has sent; an attempt is one day started to the next.
    reached: Vec<String>,
    /// The day each step of the resistance was offered on, kept until it is done, failed or the day ends.
    open_tasks: OrderedMap<u32, i64>,
    /// The faults of the browser's store this page has counted.
    faults: Vec<StoreFault>,
}

impl VisitCounter {
    pub fn new(gate: Gate) -> Self {
        Self {
            gate,
            outbox: Outbox::default(),
            reported_run_begun: false,
            day: 0,
            reached: Vec::new(),
            open_tasks: OrderedMap::new(),
            faults: Vec::new(),
        }
    }

    /// Counts a fault of the browser's store that no line told says.
    pub fn hear_a_fault(&mut self, fault: StoreFault, page: &mut dyn Page) {
        for name in self.fault(fault) {
            self.send(&name, page);
        }
    }

    /// Counts what `told` stands for. The root hands it every line, in the order it was told.
    pub fn hear(&mut self, told: &Told, at: Counted, page: &mut dyn Page) {
        for name in self.names(told, at) {
            self.send(&name, page);
        }
    }

    fn send(&mut self, name: &str, page: &mut dyn Page) {
        if self.gate.may_send() {
            self.outbox.send(name, page);
        }
    }

    fn fault(&mut self, fault: StoreFault) -> Vec<String> {
        if self.faults.contains(&fault) {
            return Vec::new();
        }
        self.faults.push(fault);
        one(fault.name().to_owned())
    }

    /// The names `told` is counted under, and what it changes of what is known.
    fn names(&mut self, told: &Told, at: Counted) -> Vec<String> {
        let counted = if self.day > 0 { self.day } else { at.run_day };
        let today = |suffix: &str| one(day_event(counted, suffix));
        match told {
            &Told::RunBegun { day, resumed } => self.run_begun(day, resumed),
            Told::DayStarted => {
                self.day = at.walk_day;
                self.reached.clear();
                let mut names = one(day_event(self.day, "began"));
                if at.hard {
                    names.push(day_event(self.day, "began-hard"));
                }
                names
            }
            Told::DayEnded {
                day, result, cause, ..
            } => self.day_ended(i64::from(*day), *result, cause),
            &Told::RunRestarted { day } => one(day_event(i64::from(day), "restarted")),
            &Told::RunEnded(ending) => one(format!("nappy-ending-{}", ending_name(ending))),
            &Told::RunModeChosen { hard: false, .. } => one("nappy-mode-normal".to_owned()),
            // The day behind the title had already begun as a normal run, so a hard one sends its copy here.
            &Told::RunModeChosen { hard: true, day } => vec![
                "nappy-mode-hard".to_owned(),
                day_event(i64::from(day), "began-hard"),
            ],
            &Told::WentBackToACheckpoint { day, lost_day } => {
                one(format!("nappy-checkpoint-{day}-from-day-{lost_day}"))
            }
            &Told::ResistanceContactAvailable(step) => {
                self.open_tasks.insert(step, counted);
                Vec::new()
            }
            &Told::ResistanceStepCompleted(step) => {
                self.task_over(step, counted, ("mark-read", "task-done"))
            }
            &Told::ResistanceStepFailed(step) => {
                self.task_over(step, counted, ("mark-missed", "task-skipped"))
            }
            &Told::ResistanceMarkSeen(step) => {
                let day = self.open_tasks.get(&step).copied().unwrap_or(counted);
                one(day_event(day, "mark-seen"))
            }
            &Told::EventSighted("burning_building") => today("seen-fire"),
            &Told::EventLitUnmet("burning_building") => today("fire-unmet"),
            Told::CityWentDark => today("blackout"),
            &Told::PursuitWarned(row) => today(&format!("{}-warned", charger(row))),
            &Told::PursuitBegan(row) => today(&format!("{}-chased", charger(row))),
            &Told::PursuitCaught(row) => today(&format!("{}-caught", charger(row))),
            &Told::PursuitCutShort(row) => today(&format!("{}-ended", charger(row))),
            &Told::PursuitEnded { row, shaken_off } => {
                let how = if shaken_off { "shaken" } else { "outlasted" };
                today(&format!("{}-{how}", charger(row)))
            }
            Told::EncounterSeen { day, name } => one(encounter(*day, "seen", name)),
            Told::EncounterInfluenced { day, name, seen } => {
                let kind = if *seen {
                    "influenced"
                } else {
                    "influenced-unseen"
                };
                one(encounter(*day, kind, name))
            }
            Told::EncounterPassed { .. } => self.milestone(1, counted, "first-obstacle"),
            &Told::RunBoutBegan { day } => one(day_event(i64::from(day), "ran")),
            Told::PelicanSpawned(..) => today("pelican-spawned"),
            Told::PelicanSighted(..) => today("pelican-seen"),
            Told::PelicanExcitedHer(..) => today("pelican-excited"),
            Told::PelicanStruckHer(..) => today("pelican-hit"),
            Told::PosterTorn => today("poster-torn"),
            Told::PosterPursuitSent => today("poster-pursuit"),
            Told::PasserByTaken => today("van-took-a-passer-by"),
            &Told::PlayerDetained("chatting_mother") => today("chat"),
            Told::PlayerDetained(_) => today("checkpoint"),
            Told::EscapeBegun => one("nappy-escape-begun".to_owned()),
            Told::EscapeCityEntered => one("nappy-escape-city".to_owned()),
            Told::EscapeLost { .. } => one("nappy-escape-lost".to_owned()),
            Told::EscapeOut(_) => one("nappy-escape-out".to_owned()),
            &Told::ControlsChosen { joystick, by_key } => {
                let how = match (by_key, joystick) {
                    (true, _) => "keys",
                    (false, true) => "joystick",
                    (false, false) => "tap",
                };
                one(format!("nappy-controls-{how}"))
            }
            Told::RoadEntered => self.milestone(1, counted, "first-crossing"),
            Told::CalmGroundEntered => self.milestone(1, counted, "park-reached"),
            Told::ReturnBegan => {
                let mut names = self.milestone(1, counted, "asleep");
                names.extend(self.milestone(2, counted, "asleep"));
                names
            }
            &Told::TutorialPlaceEntered(place) => match place {
                WalkPlace::RememberedParkJunction => self.milestone(2, counted, "old-park-reached"),
                WalkPlace::RememberedPark => self.milestone(2, counted, "old-park-entered"),
                WalkPlace::DeadEnd => self.milestone(2, counted, "dead-end"),
                WalkPlace::Park => self.milestone(2, counted, "park-reached"),
                WalkPlace::None => Vec::new(),
            },
            Told::SaveSettled { kept: false, .. }
            | Told::SaveDeletionSettled { kept: false, .. } => {
                self.fault(StoreFault::SaveWasNotKept)
            }
            // Every other line is nobody's to count. Each is named, so that a new one is decided here.
            Told::EventSighted(_)
            | Told::EventLitUnmet(_)
            | Told::DayPlanned
            | Told::WorldStood { .. }
            | Told::BriefOpened
            | Told::NervesChanged(_)
            | Told::SaveWritten(_)
            | Told::SaveSettled { .. }
            | Told::SaveDeleted(_)
            | Told::SaveDeletionSettled { .. }
            | Told::BabyStateChanged(_)
            | Told::EventTelegraphed(..)
            | Told::EventActivated(..)
            | Told::HardFail(_)
            | Told::LetOutOfTheHold
            | Told::DoorCrossed { .. }
            | Told::PelicanDrawn
            | Told::ScarLeft(..)
            | Told::OneShotSpent(_)
            | Told::BangOutside
            | Told::CrowdBumped(..)
            | Told::CarNearMiss(..)
            | Told::CarStruck(_)
            | Told::ResistanceProgress(_)
            | Told::CityWentQuiet
            | Told::CameThroughADoor { .. }
            | Told::ReachedTheExit
            | Told::ThoughtPutUp(_)
            | Told::ThoughtTakenDown
            | Told::ThoughtLeaving { .. }
            | Told::Asked(_) => Vec::new(),
        }
    }

    /// A run begun fresh or resumed. The day-14 handover into the escape reloads the scene onto the save just written,
    /// which is the run going on and counts nothing; a held restart clears the save first, so it counts as new.
    fn run_begun(&mut self, day: u32, resumed: bool) -> Vec<String> {
        if resumed && self.reported_run_begun {
            return Vec::new();
        }
        self.reported_run_begun = true;
        one(if resumed {
            format!("nappy-run-resumed-day-{day}")
        } else {
            "nappy-run-fresh".to_owned()
        })
    }

    /// A day's end: its name, with what did it for the two results that have a cause, and every step of the resistance
    /// still open on that day.
    fn day_ended(&mut self, day: i64, result: DayResult, cause: &str) -> Vec<String> {
        let (kind, has_cause) = match result {
            DayResult::Won => ("won", false),
            DayResult::LostCrying => ("lost-crying", true),
            DayResult::LostTimeout => ("lost-timeout", false),
            DayResult::LostHardFail => ("lost-hard-fail", true),
        };
        let mut names = one(if has_cause && !cause.is_empty() {
            day_event(day, &format!("{kind}-{cause}"))
        } else {
            day_event(day, kind)
        });
        let open: Vec<u32> = self
            .open_tasks
            .iter()
            .filter(|&(_, &of)| of == day)
            .map(|(&step, _)| step)
            .collect();
        for step in open {
            self.open_tasks.erase(&step);
            let suffix = if is_pickup(step) {
                "mark-missed"
            } else {
                "task-skipped"
            };
            names.push(day_event(day, suffix));
        }
        names
    }

    /// A step done or expired, counted under the day that offered it: by `of_a_mark` where it is a chalk mark, by
    /// `of_a_task` where it is what the mark unlocked.
    fn task_over(
        &mut self,
        step: u32,
        counted: i64,
        (of_a_mark, of_a_task): (&str, &str),
    ) -> Vec<String> {
        let day = self.open_tasks.erase(&step).unwrap_or(counted);
        let suffix = if is_pickup(step) {
            of_a_mark
        } else {
            of_a_task
        };
        one(day_event(day, suffix))
    }

    /// A milestone of the walk of `day`, once an attempt.
    fn milestone(&mut self, day: i64, counted: i64, suffix: &str) -> Vec<String> {
        let name = day_event(day, suffix);
        if counted != day || self.reached.contains(&name) {
            return Vec::new();
        }
        self.reached.push(name.clone());
        one(name)
    }
}

fn one(name: String) -> Vec<String> {
    vec![name]
}

fn day_event(day: i64, suffix: &str) -> String {
    format!("nappy-day-{day}-{suffix}")
}

fn encounter(day: u32, kind: &str, row: &str) -> String {
    day_event(i64::from(day), &format!("{kind}-{}", row.replace('_', "-")))
}

fn ending_name(ending: Ending) -> &'static str {
    match ending {
        Ending::None => "none",
        Ending::Bad => "bad",
        Ending::Neutral => "neutral",
        Ending::Good => "good",
    }
}

/// A charger's name in its counter: the dog keeps the name its counts have had from the first, and the day-3 lesson's
/// dog counts apart from it.
fn charger(row: &str) -> String {
    match row {
        "charging_dog" => "dog".to_owned(),
        "charging_dog_tutorial" => "dog-tutorial".to_owned(),
        other => other.replace('_', "-"),
    }
}

/// Whether the step is a chalk mark rather than the task it unlocks. A step the calendar does not know reads as a task.
fn is_pickup(step: u32) -> bool {
    resistance_steps::by_index(i64::from(step), &[]).is_some_and(|step| step.is_pickup)
}

#[cfg(test)]
mod tests;
