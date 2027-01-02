//! What a dawn offers beside the old game's, to the bit: the step, its place and its guard, what was asked on the way and
//! in what order, what was told and written to the log, and where the day's stream of draws then stands.
//! `game/recordings/resistance/ask_dawns.sh` asks the old game and says how these are held to a larger set, with
//! `cargo test --release -p resistance --lib tasks::old_game`.
//!
//! **The robber of a mark is held to where the old game had him**, two thirds along his alley however far that is from the
//! mark: how far he may stand from it is handed in, and the game's own is [`super::MARK_GUARD_WITHIN`].
//!
//! What another part answers is taken from the recording, looked up by the question: whether a place is legal ground or
//! open, whether the walk reaches it and whether a way to it stands.

use super::ResistanceTasks;
use crate::testing::old_ground::{DAWNS, bits, cells, list, place, repainted, whole};
use crate::testing::{Siting, Stage};
use base::{Cell, Json, Vec2};
use facts::CityMap;
use ports::{AroundHer, ConfirmsAWay, StartRule, Told};
use rows::EventCatalogue;
use std::rc::Rc;

/// The ways the old game confirmed or refused, and those asked here.
struct Ways {
    answers: Vec<(Cell, bool)>,
    asked: Vec<Cell>,
}

impl ConfirmsAWay for Ways {
    fn a_way_stands(
        &mut self,
        tile: Cell,
        _: ports::WayOnFoot,
        _still_stands: &mut dyn FnMut(&mut AroundHer<'_>) -> bool,
        _around: &mut AroundHer<'_>,
    ) -> bool {
        self.asked.push(tile);
        let answer = self.answers.iter().find(|(of, _)| *of == tile);
        // A way the old game never asked about is none, and the test that holds what was asked names it.
        answer.is_some_and(|line| line.1)
    }
}

pub(super) fn of<'a>(value: &'a Json, name: &str) -> &'a Json {
    value
        .get(name)
        .unwrap_or_else(|| panic!("no field {name:?}"))
}

pub(super) fn tile(value: &Json) -> Cell {
    let parts = value.as_list().expect("a tile");
    Cell::new(whole(&parts[0]) as i32, whole(&parts[1]) as i32)
}

/// A place by its bits, as a figure that keeps 32 of them holds it.
pub(super) fn bits_of(at: Vec2) -> [u64; 2] {
    [at.x().to_bits(), at.y().to_bits()]
}

pub(super) fn maybe(value: &Json) -> Option<[u64; 2]> {
    (*value != Json::Null).then(|| bits_of(place(value)))
}

fn rules(word: &str) -> Vec<StartRule> {
    match word {
        "legal" => vec![StartRule::LegalGround],
        "held" => vec![StartRule::GroundEvenIfHeld],
        "open" => vec![StartRule::OpenToIt],
        "guard" => StartRule::CONTACT_GROUND.to_vec(),
        "before" => StartRule::HELD_CONTACT_GROUND.to_vec(),
        "unseen" => vec![StartRule::DrawingOffTheView],
        other => panic!("no rule {other:?}"),
    }
}

/// What the old director asked of one kind, in its order.
pub(super) struct Asked {
    pub(super) siting: Vec<(Vec<StartRule>, Vec2, bool)>,
    pub(super) ways: Vec<(Cell, bool)>,
    pub(super) unreached: Vec<Cell>,
    /// The places a guard has no clear line to his roadblock from.
    pub(super) hidden: Vec<Vec2>,
}

pub(super) fn asked(dawn: &Json) -> Asked {
    let mut asked = Asked {
        siting: Vec::new(),
        ways: Vec::new(),
        unreached: Vec::new(),
        hidden: Vec::new(),
    };
    for one in list(dawn, "asked") {
        let parts = one.as_list().expect("a question and its answer");
        let word = parts[0].as_str().expect("a word");
        let answer = parts[2].as_bool().expect("an answer");
        match word {
            "way" => asked.ways.push((tile(&parts[1]), answer)),
            "reach" => {
                if !answer {
                    asked.unreached.push(tile(&parts[1]));
                }
            }
            "line" => {
                if !answer {
                    asked.hidden.push(place(&parts[1]));
                }
            }
            // What whoever comes after her is asked by, which is not the tasks' own.
            "?" => {}
            _ => asked.siting.push((rules(word), place(&parts[1]), answer)),
        }
    }
    asked
}

fn stage_of(map: &CityMap, dawn: &Json, day: i64, label: &str) -> Stage {
    let mut stage = Stage::on(map.clone());
    stage.city.today = repainted(map, dawn, day, label);
    stage.rows = EventCatalogue::new(
        &EventCatalogue::shipped_charger_timing(),
        &Rc::new(map.lattice().clone()),
    );
    stage.run.start_run(
        of(dawn, "run_seed")
            .as_i64()
            .unwrap_or_else(|| panic!("{label}: a seed")),
    );
    stage.run.resistance_mut().restore(of(dawn, "run"));
    for used in cells(of(dawn, "used")) {
        stage.run.facts_mut().record_completed_alley_tile(used);
    }
    stage
}

/// The day begun as the old game began it, held to that.
pub(super) fn begun(map: &CityMap, dawn: &Json, day: i64, label: &str) -> (Stage, ResistanceTasks) {
    let mut stage = stage_of(map, dawn, day, label);
    let old = asked(dawn);
    let mut siting = Siting::that_allows(StartRule::OpenToIt);
    siting.answers.clone_from(&old.siting);
    // A dawn that asked nothing leaves the list empty, and nothing may then be asked.
    stage.siting = Some(siting);
    stage.reach.shut.clone_from(&old.unreached);
    let mut ways = Ways {
        answers: old.ways.clone(),
        asked: Vec::new(),
    };
    let mut tasks = ResistanceTasks::new().with_mark_guards_within(f64::INFINITY);
    stage.lend(|around, _| tasks.begin_day(day, around, &mut ways));

    let siting = stage.siting.as_ref().expect("set above");
    let now: Vec<(Vec<StartRule>, [u64; 2])> = siting
        .asked
        .borrow()
        .iter()
        .map(|(rules, _, at)| (rules.clone(), bits_of(*at)))
        .collect();
    let before: Vec<(Vec<StartRule>, [u64; 2])> = old
        .siting
        .iter()
        .map(|(rules, at, _)| (rules.clone(), bits_of(*at)))
        .collect();
    let first_apart = now
        .iter()
        .zip(&before)
        .position(|(one, other)| one != other);
    assert_eq!(first_apart, None, "{label}: what the siting was asked");
    assert_eq!(
        now.len(),
        before.len(),
        "{label}: how often the siting was asked"
    );
    let old_ways: Vec<Cell> = old.ways.iter().map(|&(tile, _)| tile).collect();
    assert_eq!(ways.asked, old_ways, "{label}: the ways asked about");

    let offer = tasks.on_offer();
    let step = of(dawn, "step");
    assert_eq!(
        offer.map(|offer| offer.step.index),
        (*step != Json::Null).then(|| whole(step)),
        "{label}: the step"
    );
    assert_eq!(
        offer.map(|offer| bits_of(offer.at)),
        maybe(of(dawn, "at")),
        "{label}: where it stands"
    );
    if let Some(offer) = offer {
        assert_eq!(offer.ground, tile(of(dawn, "ground")), "{label}: the tile");
        let reach = bits(of(dawn, "reach"));
        assert_eq!(offer.reach.to_bits(), reach.to_bits(), "{label}: the reach");
    }
    assert_eq!(
        tasks.mark_on_offer().map(bits_of),
        maybe(of(dawn, "mark")),
        "{label}: the mark"
    );
    assert_eq!(
        tasks.arrow_points_at(&stage.events).map(bits_of),
        maybe(of(dawn, "arrow")),
        "{label}: the arrow"
    );

    let guard = of(dawn, "guard");
    let spawned: Vec<(&str, [u64; 2], [u64; 2])> = stage
        .events
        .spawned
        .iter()
        .map(|(_, spawn)| (spawn.row.id(), bits_of(spawn.at), bits_of(spawn.facing)))
        .collect();
    let old_guard: Vec<(&str, [u64; 2], [u64; 2])> = match guard {
        Json::Null => Vec::new(),
        one => vec![(
            of(one, "row").as_str().expect("a row"),
            bits_of(place(of(one, "at"))),
            bits_of(place(of(one, "facing"))),
        )],
    };
    assert_eq!(spawned, old_guard, "{label}: the guard");
    assert_eq!(
        tasks.guard_of_the_mark().is_some(),
        !old_guard.is_empty(),
        "{label}: the guard kept"
    );

    let told: Vec<i64> = stage
        .told
        .iter()
        .map(|told| match told {
            Told::ResistanceContactAvailable(step) => i64::from(*step),
            other => panic!("{label}: told {other:?}"),
        })
        .collect();
    let old_told: Vec<i64> = list(dawn, "told").iter().map(whole).collect();
    assert_eq!(told, old_told, "{label}: what was told");
    let notes: Vec<(String, String)> = stage
        .trace
        .take()
        .into_iter()
        .map(|note| (note.kind.to_owned(), note.text))
        .collect();
    let old_notes: Vec<(String, String)> = list(dawn, "notes")
        .iter()
        .map(|note| {
            let pair = note.as_list().expect("a kind and a line");
            let word = |part: &Json| part.as_str().expect("a word").to_owned();
            (word(&pair[0]), word(&pair[1]))
        })
        .collect();
    assert_eq!(notes, old_notes, "{label}: the log");
    let draws: i64 = of(dawn, "draws")
        .as_str()
        .expect("a state")
        .parse()
        .expect("a number");
    let now = tasks.chance.as_ref().expect("a day has begun").state();
    assert_eq!(now, draws, "{label}: the draws");
    (stage, tasks)
}

#[test]
fn a_dawn_offers_what_the_old_game_offered() {
    let (mut dawns, mut offered) = (0, 0);
    for line in DAWNS.text("dawns.list").lines() {
        let words: Vec<&str> = line.split(' ').collect();
        let [seed, answers, sizes] = words[..] else {
            panic!("a seed, a run and its sizes: {line:?}");
        };
        let seed: i64 = seed.parse().expect("a seed");
        let map = DAWNS.city(seed, sizes);
        let all = DAWNS.json(&format!("dawns-{seed}-{answers}.json"));
        for dawn in all.as_list().expect("dawns") {
            let day = whole(of(dawn, "day"));
            let label = format!("{seed} {answers} day {day}");
            let (_, tasks) = begun(&map, dawn, day, &label);
            offered += u32::from(tasks.on_offer().is_some());
            dawns += 1;
        }
    }
    assert!(offered > 0, "some dawn offered something");
    println!("{dawns} dawns, {offered} with a step");
}
