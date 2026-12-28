//! A recorded walk played again.

use crate::lent::{Lent, cells, place};
use base::{Cell, DayResult, RunTrace, Vec2};

use rigs::{Planner, Rig, planner, planner::CellSet};
use std::collections::VecDeque;

fn said_place(at: Vec2) -> String {
    format!("{:08x}{:08x}", at.x.to_bits(), at.y.to_bits())
}

fn said_places(of: &[Vec2]) -> String {
    let said: Vec<String> = of.iter().map(|&at| said_place(at)).collect();
    said.join(" ")
}

fn said_cells(of: &[Cell]) -> String {
    let said: Vec<String> = of.iter().map(|at| format!("{} {}", at.x, at.y)).collect();
    said.join(" ")
}

/// How many tiles there are, and one number of them all that does not go by their order.
fn sum(of: &CellSet) -> String {
    let number = |tile: &Cell| i64::from(tile.y * 1000 + tile.x);
    let sum: i64 = of.iter().map(|tile| number(tile) * number(tile)).sum();
    format!("{} {sum}", of.iter().count())
}

/// The planner that is asked beside the walk, and what it still has to have answered.
#[derive(Default)]
struct Asked {
    planner: Planner,
    her: Vec2,
    answers: VecDeque<String>,
}

const WORDS: [&str; 7] = [
    "mark",
    "task",
    "calm",
    "calm:home",
    "home",
    "tunnel",
    "nowhere",
];

impl Asked {
    fn ask(&mut self, said: &[&str], lent: &Lent) {
        if said[0] == "at" {
            self.her = place(said[1]);
        }
        let seen = &lent.seen(self.her);
        let planner = &mut self.planner;
        let answers: Vec<String> = match said[0] {
            "at" => WORDS
                .iter()
                .map(|word| said_place(planner.resolve(seen, word)))
                .collect(),
            "unstick" => vec![said_places(&planner.unstick_order(
                seen,
                place(said[1]),
                48.0,
            ))],
            "latch" => {
                planner.latch_the_doors_round_her(seen);
                Vec::new()
            }
            "ground" => {
                let circles: Vec<String> = planner::hazard_circles(seen)
                    .iter()
                    .map(|&(at, reach)| format!("{} {:016x}", said_place(at), reach.to_bits()))
                    .collect();
                vec![
                    sum(&planner.body_clear_tiles(seen)),
                    sum(&planner.door_tiles(seen)),
                    circles.join(" "),
                ]
            }
            "way" => {
                let from = planner.standing_tile(seen);
                let avoid: CellSet = match said[2] {
                    "-" => Vec::new(),
                    point if point.len() == 16 => planner.ground_round_point(seen, place(point)),
                    event => planner
                        .ground_round_body(seen, lent.event(event.parse().expect("a number"))),
                }
                .into_iter()
                .collect();
                let path = planner.plan(seen, from, cells(said[1])[0], &avoid);
                vec![
                    said_cells(&[from]),
                    sum(&avoid),
                    said_cells(&path),
                    said_places(&planner.to_world(seen, &path)),
                    sum(planner.crossed()),
                ]
            }
            other => panic!("a question nobody knows: {other}"),
        };
        self.answers.extend(answers);
    }
}

/// What the rig is to do, as the recording has it so far.
#[derive(Default)]
struct Old {
    held: String,
    way: Vec<String>,
    said: Vec<String>,
}

fn differs(at: &str, what: &str, old: &str, new: &str) -> Result<(), String> {
    if old == new {
        return Ok(());
    }
    Err(format!("{at}, {what}:\n  old {old}\n  new {new}"))
}

fn compare(
    at: &str,
    rig: &Rig,
    trace: &mut RunTrace,
    lent: &Lent,
    old: &mut Old,
) -> Result<(), String> {
    let new: Vec<String> = trace.take().into_iter().map(|note| note.text).collect();
    let said = std::mem::take(&mut old.said);
    differs(at, "what it said", &said.join(" | "), &new.join(" | "))?;
    differs(at, "its way", &old.way.join(" "), &said_places(rig.ways()))?;
    let keys = rig.press().keys(lent.map.ground_rule().travel());
    let held = format!("{} {}", said_place(keys.way), u8::from(keys.runs));
    differs(at, "what is held", &old.held, &held)
}

/// Plays the walk in `text` again; says what it saw, or the first step that differs and in what.
pub fn replay(text: &str) -> Result<String, String> {
    let mut lines = text
        .lines()
        .map(|line| line.split('\t').collect::<Vec<_>>());
    let walk = lines.next().expect("the walk");
    let ground = lines.next().expect("its ground");
    let mut lent = Lent::begin(&walk[1..], ground[1]);
    let mut rig = Rig::new(lent.words.clone());
    let mut asked = Asked::default();
    let mut trace = RunTrace::new();
    let mut old = Old::default();
    let mut at = String::from("the start");
    let (mut steps, mut questions) = (0, 0);
    let mut is_due = false;
    for line in lines {
        let (kind, said) = (line[0], &line[1..]);
        // What the last step did is whole once the next thing is lent or asked.
        if is_due && !matches!(kind, "said" | "held" | "way" | "passed" | "done") {
            compare(&at, &rig, &mut trace, &lent, &mut old)?;
            is_due = false;
        }
        match kind {
            "start" => {
                let seen = &lent.seen(place(said[0]));
                rig.start_day(lent.day, seen);
                asked.planner.start_day(seen);
                is_due = true;
            }
            "step" => {
                at = format!("step {}", said[0]);
                steps += 1;
                let now = lent.moment(place(said[2]), said[3] == "1", said[4] == "1");
                rig.step(crate::lent::bits(said[1]), &now, &mut trace);
                is_due = true;
            }
            "over" => {
                rig.day_ended(result(said[0]), &mut trace);
                is_due = true;
            }
            "said" => old.said.push(said[0].to_owned()),
            "held" => old.held = said.join(" "),
            "way" => old.way = said[0].split_whitespace().map(str::to_owned).collect(),
            "passed" => {
                let left: usize = said[0].parse().expect("how many are left");
                old.way.drain(..old.way.len() - left);
            }
            "done" => differs(
                &at,
                "whether it is done",
                "true",
                &rig.is_done().to_string(),
            )?,
            "ask" => {
                differs(
                    &at,
                    "how much is answered",
                    "0",
                    &asked.answers.len().to_string(),
                )?;
                at = format!(
                    "{} asked {}",
                    at.split(" asked").next().unwrap_or(""),
                    said.join(" ")
                );
                asked.ask(said, &lent);
            }
            "answer" => {
                questions += 1;
                let new = asked.answers.pop_front().unwrap_or_default();
                differs(&at, "its answer", said[0], &new)?;
            }
            _ => assert!(lent.take(kind, said), "a line nobody knows: {kind}"),
        }
    }
    if is_due {
        compare(&at, &rig, &mut trace, &lent, &mut old)?;
    }
    Ok(format!("{steps} steps, {questions} answers"))
}

fn result(named: &str) -> DayResult {
    match named {
        "WON" => DayResult::Won,
        "LOST_CRYING" => DayResult::LostCrying,
        "LOST_TIMEOUT" => DayResult::LostTimeout,
        "LOST_HARD_FAIL" => DayResult::LostHardFail,
        other => panic!("no such end: {other}"),
    }
}
