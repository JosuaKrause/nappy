//! What the old game answered, asked of this crate: every save it wrote read back and written again, and every name its
//! counter sent. `game/recordings/saves-and-counts/ask.sh` writes the answers; the small set stands beside this file and
//! `OLD_GAME_ANSWERS` names the folder of a larger one.
//!
//! The saves ask the run's parts too, which `facts` owns: a text that comes out otherwise may be either's.

use crate::{Counted, Gate, Resumed, VisitCounter, Walk, file_text, read, take_up};
use base::{CityExit, DayResult, Ending, Json, RunTrace};
use facts::{EventId, RunState, WalkPlace};
use ports::{FakePage, Told};
use std::path::PathBuf;

/// The answers of one file, one value a line.
fn answers(name: &str) -> Vec<Json> {
    let folder = std::env::var_os("OLD_GAME_ANSWERS").map_or_else(
        || PathBuf::from(env!("CARGO_MANIFEST_DIR")).join("src/old_game"),
        PathBuf::from,
    );
    let path = folder.join(name);
    let text =
        std::fs::read_to_string(&path).unwrap_or_else(|why| panic!("{}: {why}", path.display()));
    text.lines()
        .map(|line| Json::parse(line).expect("a line of answers is JSON"))
        .collect()
}

fn text<'a>(of: &'a Json, key: &str) -> &'a str {
    of.get(key).and_then(Json::as_str).expect("a text")
}

#[test]
fn every_save_is_read_and_written_as_the_old_game_does() {
    let lines = answers("saves.answers");
    let (first, cases) = lines.split_first().expect("the build's line");
    let build = text(first, "build");
    assert!(cases.len() >= 100, "{} saves", cases.len());
    let (mut resumed_under_way, mut refused) = (0, 0);
    for (nth, case) in cases.iter().enumerate() {
        let given = text(case, "in");
        let mut run = RunState::new();
        run.start_run(1);
        let got = read(&mut run, given);
        let wanted = case
            .get("read")
            .and_then(Json::as_record)
            .expect("what was read");
        let wanted = wanted
            .get(&"day_under_way".to_owned())
            .map(|under_way| Resumed {
                day_under_way: under_way.as_bool().expect("yes or no"),
            });
        assert_eq!(got, wanted, "save {nth}: {given}");
        assert_eq!(
            file_text(&run, Walk::Nothing, build),
            text(case, "again"),
            "save {nth}, written again after: {given}"
        );
        refused += u32::from(got.is_none());
        let Some(under_way) = got.filter(|resumed| resumed.day_under_way) else {
            continue;
        };
        resumed_under_way += 1;
        let taken = take_up(&mut run, under_way, &mut Vec::new(), &mut RunTrace::new());
        assert_eq!(
            Some(taken.went_back_to_the_checkpoint),
            case.get("back").and_then(Json::as_bool),
            "save {nth}: {given}"
        );
        assert_eq!(
            file_text(&run, Walk::Nothing, build),
            text(case, "charged"),
            "save {nth}, after the charge: {given}"
        );
    }
    assert!(
        resumed_under_way > 10 && refused > 20,
        "{resumed_under_way} {refused}"
    );
}

const ROWS: [&str; 9] = [
    "charging_dog",
    "charging_dog_tutorial",
    "alley_robbery",
    "task_guard",
    "burning_building",
    "dog_walker",
    "chatting_mother",
    "checkpoint_hut",
    "cyclist",
];

const EVENT: EventId = EventId {
    seat: 0,
    filling: 1,
};

/// One recorded telling: its name and the words behind it.
struct Words<'a>(&'a [Json]);

impl Words<'_> {
    fn name(&self) -> &str {
        self.0[0].as_str().expect("a name")
    }

    fn number(&self, at: usize) -> u32 {
        u32::try_from(self.0[at].as_i64().expect("a number")).expect("not below 0")
    }

    fn yes(&self, at: usize) -> bool {
        self.0[at].as_bool().expect("yes or no")
    }

    fn word(&self, at: usize) -> &str {
        self.0[at].as_str().expect("a word")
    }

    fn row(&self, at: usize) -> &'static str {
        ROWS.iter()
            .find(|row| **row == self.word(at))
            .expect("a row of the recorder's")
    }

    fn told(&self) -> Told {
        let result = |number| {
            [
                DayResult::Won,
                DayResult::LostCrying,
                DayResult::LostTimeout,
                DayResult::LostHardFail,
            ][number as usize]
        };
        match self.name() {
            "run_begun" => Told::RunBegun {
                day: self.number(1),
                resumed: self.yes(2),
            },
            "day_ended" => Told::DayEnded {
                day: self.number(1),
                result: result(self.number(2)),
                cause: self.word(3).to_owned(),
                elapsed: 12.0,
            },
            "run_restarted" => Told::RunRestarted {
                day: self.number(1),
            },
            "run_ended" => Told::RunEnded(
                [Ending::None, Ending::Bad, Ending::Neutral, Ending::Good][self.number(1) as usize],
            ),
            "resistance_contact_available" => Told::ResistanceContactAvailable(self.number(1)),
            "resistance_step_completed" => Told::ResistanceStepCompleted(self.number(1)),
            "resistance_step_failed" => Told::ResistanceStepFailed(self.number(1)),
            "resistance_mark_seen" => Told::ResistanceMarkSeen(self.number(1)),
            "event_sighted" => Told::EventSighted(self.row(1)),
            "event_lit_unmet" => Told::EventLitUnmet(self.row(1)),
            "city_gone_dark" => Told::CityWentDark,
            "pursuit_warned" => Told::PursuitWarned(self.row(1)),
            "pursuit_began" => Told::PursuitBegan(self.row(1)),
            "pursuit_caught" => Told::PursuitCaught(self.row(1)),
            "pursuit_cut_short" => Told::PursuitCutShort(self.row(1)),
            "pursuit_ended" => Told::PursuitEnded {
                row: self.row(1),
                shaken_off: self.yes(2),
            },
            "encounter_seen" => Told::EncounterSeen {
                day: self.number(1),
                name: self.word(2).to_owned(),
            },
            "encounter_influenced" => Told::EncounterInfluenced {
                day: self.number(1),
                name: self.word(2).to_owned(),
                seen: self.yes(3),
            },
            "encounter_passed" => Told::EncounterPassed {
                day: self.number(1),
                name: self.word(2).to_owned(),
            },
            "run_bout_began" => Told::RunBoutBegan {
                day: self.number(1),
            },
            "pelican_spawned" => Told::PelicanSpawned(EVENT, "cyclist"),
            "pelican_sighted" => Told::PelicanSighted(EVENT, "cyclist"),
            "pelican_excited_her" => Told::PelicanExcitedHer(EVENT, "cyclist"),
            "pelican_struck_her" => Told::PelicanStruckHer(EVENT, "cyclist"),
            "poster_torn" => Told::PosterTorn,
            "poster_pursuit_sent" => Told::PosterPursuitSent,
            "passer_by_taken" => Told::PasserByTaken,
            "player_detained" => Told::PlayerDetained(self.row(1)),
            "escape_begun" => Told::EscapeBegun,
            "escape_city_entered" => Told::EscapeCityEntered,
            "escape_lost" => Told::EscapeLost {
                section: 1,
                result: DayResult::LostCrying,
            },
            "escape_out" => Told::EscapeOut(CityExit::Tunnel),
            "controls_chosen" => Told::ControlsChosen {
                joystick: self.yes(1),
                by_key: self.yes(2),
            },
            "road_entered" => Told::RoadEntered,
            "calm_ground_entered" => Told::CalmGroundEntered,
            "tutorial_place_entered" => Told::TutorialPlaceEntered(match self.word(1) {
                "REMEMBERED_PARK_JUNCTION" => WalkPlace::RememberedParkJunction,
                "REMEMBERED_PARK" => WalkPlace::RememberedPark,
                "DEAD_END" => WalkPlace::DeadEnd,
                "PARK" => WalkPlace::Park,
                "NONE" => WalkPlace::None,
                other => panic!("no place {other}"),
            }),
            "return_phase_started" => Told::ReturnBegan,
            "run_mode_chosen" => Told::RunModeChosen {
                hard: self.yes(1),
                day: self.number(2),
            },
            "went_back_to_a_checkpoint" => Told::WentBackToACheckpoint {
                day: self.number(1),
                lost_day: self.number(2),
            },
            "day_started" => Told::DayStarted,
            other => panic!("the recorder told {other}, which nothing here makes"),
        }
    }
}

#[test]
fn every_name_is_sent_as_the_old_counter_sends_it() {
    let lines = answers("counts.answers");
    let mut counter = VisitCounter::new(Gate::open());
    let mut page = FakePage::default();
    let (mut told, mut sent) = (0, 0);
    for (nth, line) in lines.iter().enumerate() {
        if line.get("new").is_some() {
            counter = VisitCounter::new(Gate::open());
            page = FakePage::default();
            continue;
        }
        if let Some(options) = line.get("options") {
            // What the shell sends each name with: itself as path and title, an event, out of the visit's session.
            assert_eq!(options.get("event"), Some(&Json::Bool(true)));
            assert_eq!(options.get("no_session"), Some(&Json::Bool(true)));
            assert_eq!(options.get("path"), options.get("title"));
            assert_eq!(options.as_record().expect("options").len(), 4);
            continue;
        }
        let words = Words(line.get("tell").and_then(Json::as_list).expect("a telling"));
        let at = line.get("at").and_then(Json::as_list).expect("where");
        let walk_day = if words.name() == "day_started" {
            i64::from(words.number(1))
        } else {
            0
        };
        let counted = Counted {
            run_day: at[0].as_i64().expect("a day"),
            hard: at[1].as_bool().expect("a mode"),
            walk_day,
        };
        page.counter_is_missing = !at[2].as_bool().expect("there or not");
        counter.hear(&words.told(), counted, &mut page);
        let wanted: Vec<&str> = line
            .get("sent")
            .and_then(Json::as_list)
            .expect("what was sent")
            .iter()
            .map(|name| name.as_str().expect("a name"))
            .collect();
        assert_eq!(
            std::mem::take(&mut page.counts),
            wanted,
            "line {nth}: {}",
            line.write("", false)
        );
        told += 1;
        sent += wanted.len();
    }
    assert!(told >= 500 && sent >= 200, "{told} told, {sent} sent");
}
