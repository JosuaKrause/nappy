//! Walks through the crowd that the old game wrote down (`game/recordings/crowd/her.gd`), played through the root's own
//! step of the crowd: her place is given, and everybody on the street, what she is told and what she gets of each is held to the
//! bit. The crowd's own suite is handed the old answers about the way past her and where a pushed walker slides; here the
//! parts themselves answer, so this is what joins them.

use super::*;
use crate::tried::{read, table};
use crate::{City, Play, run_config, run_of};
use base::hash::hash_text;
use base::{HerGround, her_numbers};
use facts::Today;
use ports::{Alert, AlertSource, SourceId};

const ANSWERS: &str = "crowd/tests/old_game/answers/her.answers";

/// Within how far of her a body is asked what she gets of it, as the old script asks.
const REACH: f64 = 600.0;

fn from_bits(word: &str) -> f64 {
    let bits = u32::from_str_radix(word, 16).expect("four bytes in hex");
    f64::from(f32::from_bits(bits.swap_bytes()))
}

fn place(word: &str) -> Vec2 {
    Vec2::new(from_bits(&word[..8]), from_bits(&word[8..]))
}

fn bits(value: f64) -> String {
    format!("{:08x}", (value as f32).to_bits().swap_bytes())
}

fn all_bits(value: f64) -> String {
    format!("{:016x}", value.to_bits().swap_bytes())
}

/// A step of the file: she, and the sum over everything so far where it is written.
struct Step {
    place: Vec2,
    velocity: Vec2,
    facing: Vec2,
    sum: Option<i64>,
}

impl Step {
    /// The one after `last`, but for the words that say otherwise.
    fn after(last: &Self, words: &[&str]) -> Self {
        let told = |sign: char| words.iter().find_map(|word| word.strip_prefix(sign));
        let velocity = told('v').map_or(last.velocity, place);
        let goes_on = if velocity == Vec2::ZERO {
            last.facing
        } else {
            velocity.normalized()
        };
        Self {
            place: told('p').map_or(last.place + velocity * (1.0 / 60.0), place),
            velocity,
            facing: told('f').map_or(goes_on, place),
            sum: told('h').map(|sum| sum.parse().expect("a number")),
        }
    }

    fn her(&self) -> HerNow {
        let mut her = HerNow::standing(self.place, self.facing);
        her.velocity = self.velocity;
        let pram = self.place + self.facing * tuning::PLAYER_BODY_RADIUS;
        her.ground = HerGround::with_stroller(self.place, pram, her_numbers::PRAM_BODY_RADIUS);
        her
    }
}

struct Case {
    day: i64,
    draws_from: i64,
    start: Vec2,
    steps: Vec<Step>,
}

/// The case of city 4242 that goes by this name.
fn case(kind: &str) -> Case {
    let text = read(ANSWERS);
    let mut found: Option<Case> = None;
    for line in text.lines() {
        let words: Vec<&str> = line.split(' ').collect();
        if words[0] == "case" {
            if found.is_some() {
                break;
            }
            if words[3] == kind {
                assert_eq!(words[1], "4242");
                found = Some(Case {
                    day: words[2].parse().expect("a day"),
                    draws_from: words[4].parse().expect("a number"),
                    start: Vec2::new(from_bits(words[6]), from_bits(words[7])),
                    steps: Vec::new(),
                });
            }
        } else if let Some(case) = &mut found
            && words[0] == "s"
        {
            let first = Step {
                place: case.start,
                velocity: Vec2::ZERO,
                facing: Vec2::RIGHT,
                sum: None,
            };
            let step = Step::after(case.steps.last().unwrap_or(&first), &words[1..]);
            case.steps.push(step);
        }
    }
    found.expect("the old game has the case")
}

/// Everybody as the old script writes them.
fn written(keeper: &Keeper) -> impl Iterator<Item = String> {
    keeper
        .bodies()
        .into_iter()
        .zip(keeper.seen())
        .map(|(body, seen)| {
            let is_a_car = matches!(body.id, CrowdId::Car(_));
            let short = [body.place, body.heading, body.velocity];
            let mut parts = vec![if is_a_car { "C" } else { "W" }.to_owned()];
            parts.extend(short.iter().flat_map(|at| [bits(at.x()), bits(at.y())]));
            parts.extend([
                all_bits(body.speed),
                u8::from(body.runs_up).to_string(),
                all_bits(body.along),
            ]);
            if is_a_car {
                let or_none = |said: Option<String>| said.unwrap_or("-".to_owned());
                parts.push(all_bits(body.nose));
                let ahead = body.junction_ahead;
                parts.push(or_none(
                    ahead.map(|(at, far)| format!("{},{},{}", at.x, at.y, all_bits(far))),
                ));
                let held = body.box_held;
                parts.push(or_none(
                    held.map(|(at, arms)| format!("{},{},{arms}", at.x, at.y)),
                ));
            } else {
                let coat = [seen.coat.r, seen.coat.g, seen.coat.b, seen.coat.a];
                parts.push(coat.map(|part| bits(f64::from(part))).concat());
            }
            parts.join(" ")
        })
}

fn order_line(order: &HerOrder) -> String {
    match order {
        HerOrder::Shove(push) => format!("o shove {}{}", bits(push.x()), bits(push.y())),
        HerOrder::Warn(Alert::Soon, hold, AlertSource::Crowd) => {
            format!("o warn 1 {}", all_bits(*hold))
        }
        HerOrder::StandDown(AlertSource::Crowd) => "o down".to_owned(),
        other => format!("o {other:?}"),
    }
}

fn told_line(told: &Told) -> String {
    match told {
        Told::CrowdBumped(at, _) => format!("t bumped {} {}", bits(at.x()), bits(at.y())),
        Told::CarNearMiss(at, _) => format!("t nearmiss {} {}", bits(at.x()), bits(at.y())),
        Told::HardFail(why) => format!("t hardfail {why}"),
        other => format!("t {other:?}"),
    }
}

/// What she gets of everybody near her.
fn given(keeper: &Keeper, world: CityNow<'_>, her: &HerNow, step: usize) -> Vec<String> {
    let gives = keeper.sources_at(&world, her.place);
    let mut lines = Vec::new();
    for (index, body) in keeper.bodies().iter().enumerate() {
        if body.place.distance_squared_to(her.place) > REACH * REACH {
            continue;
        }
        let source = SourceId::Crowd(body.id);
        if let Some((_, gives)) = gives.iter().find(|given| given.0 == source) {
            lines.push(format!("{index} g {}", all_bits(*gives)));
        }
        if step.is_multiple_of(10) {
            let impact = keeper.expected_impact(source, &world, her.place, None);
            if impact != 0.0 {
                lines.push(format!("{index} e {}", all_bits(impact)));
            }
            if keeper.will_be_lethal(source, &world, her) {
                lines.push(format!("{index} l"));
            }
        }
    }
    lines
}

/// Plays the case and says how many steps are the old game's, of how many.
fn played(kind: &str) -> (usize, usize) {
    let case = case(kind);
    let made = Rc::new(Made::of(&table()).expect("the table is read"));
    let config = run_config(&format!("?day={}", case.day));
    let text = read("facts/tests/old_game/answers/city-4242.json");
    let city = || City::of_a_file(&text, &config, &made).expect("the city is read");
    let run = run_of(4242, &config);
    let day = Play::begin(
        crate::play::tests::plays(),
        config.clone(),
        Rc::clone(&made),
        run,
        city(),
        "",
    );
    // The old script's crowd walks a city in which nothing of a day stands.
    let City {
        map, mut signals, ..
    } = city();
    let today = Today::new(&map);
    let now = CityNow {
        map: &map,
        today: &today,
    };
    let mut people = People::of(&map, &made);
    let streets = Streets {
        city: now,
        lights: &mut signals,
    };
    let view = seen_from(case.start);
    let of_the_day = (&day.day().streets, &day.day().spec, false);
    let mut draws = Random::new(case.draws_from);
    people.begin_the_day(streets, of_the_day, (case.start, &view), &mut draws);
    let mut sum = 0_i64;
    let mut same = 0;
    for (before, step) in case.steps.iter().enumerate() {
        let her = step.her();
        let (mut orders, mut told) = (Vec::new(), Vec::new());
        let streets = Streets {
            city: now,
            lights: &mut signals,
        };
        let seen = (&seen_from(her.place), None);
        let says = (&mut orders, &mut told);
        people.step(
            streets,
            (Some(&her), her.place, None),
            seen,
            1.0 / 60.0,
            says,
        );
        let mut lines = vec![sum.to_string()];
        lines.extend(orders.iter().map(order_line));
        // A strike's figure is for the run log, and the old game told it by no signal.
        let signals = told
            .iter()
            .filter(|told| !matches!(told, Told::CarStruck(_)));
        lines.extend(signals.map(told_line));
        lines.extend(written(people.crowd()));
        lines.extend(given(people.crowd(), now, &her, before + 1));
        sum = hash_text(&lines.join("\n"));
        match step.sum {
            Some(old) if old != sum => break,
            Some(_) => same = before + 1,
            None => {}
        }
    }
    (same, case.steps.len())
}

#[test]
fn a_walk_through_the_people_and_cars_of_the_fifth_day_is_the_old_games() {
    assert_eq!(played("walk"), (880, 880));
}

#[test]
fn the_first_days_start_without_cars_is_the_old_games() {
    assert_eq!(played("free"), (330, 330));
}

#[test]
fn the_cars_that_come_by_at_the_second_crossing_are_the_old_games() {
    assert_eq!(played("second"), (1500, 1500));
}
