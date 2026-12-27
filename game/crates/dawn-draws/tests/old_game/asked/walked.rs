//! The units of a day drawn on a walk: worked out a few steps ahead of their turn, begun again where her walk laid
//! something beside them, and taken in their turn.

use super::{Drawing, parsed};
use crate::book::{place_at, words_of};
use crate::files::{self, City, Day, list, place, role_of, said, same_word, whole, wholes, yes};
use base::Json;
use facts::record::from_bits;
use facts::{CityNow, EventPlan, PlanId};
use ports::{DaysPlans, DrawnStreet, UnitId};

/// How far ahead of her units are worked on, as the asking script has it.
const AHEAD: f64 = 900.0;

struct Walk {
    on: Drawing,
    at: base::Vec2,
    /// What her walk laid last at each place: the place and the plan.
    laid: Vec<(i64, PlanId)>,
    /// Every plan a unit drew so far, since a unit may have drawn as another's turn waited for it.
    drawn: Vec<PlanId>,
}

impl Walk {
    fn state_of(&self, unit: UnitId) -> String {
        if !self
            .on
            .draw
            .undrawn_within(self.at, f64::INFINITY)
            .contains(&unit)
        {
            return "Drawn".to_owned();
        }
        format!("{:?}", self.on.draw.readiness(unit, self.street()))
    }

    fn street(&self) -> DrawnStreet<'_> {
        DrawnStreet {
            city: self.on.day.now(),
            plans: &self.on.plans,
            book: self.on.book.as_ref(),
        }
    }

    fn works(&mut self, steps: i64) -> i64 {
        let mut left = steps;
        let on = &mut self.on;
        for unit in on.draw.undrawn_within(self.at, AHEAD) {
            let street = DrawnStreet {
                city: CityNow {
                    map: &on.day.ground.map,
                    today: &on.day.ground.today,
                },
                plans: &on.plans,
                book: on.book.as_ref(),
            };
            on.draw.work_towards(unit, street, &mut || {
                left -= 1;
                left <= 0
            });
            if left <= 0 {
                break;
            }
        }
        left
    }

    fn does(&mut self, line: &[Json]) {
        let unit = |of: &Json| UnitId(whole(of) as u32);
        match said(&line[0]) {
            "look" => self.at = place(&line[1]),
            "again" => {
                let street = DrawnStreet {
                    city: self.on.day.now(),
                    plans: &self.on.plans,
                    book: self.on.book.as_ref(),
                };
                let dropped = self.on.draw.read_one_again(street);
                if dropped != yes(&line[1]) {
                    self.on
                        .differs(format!("a kept draw is dropped: {dropped}"));
                }
            }
            "near" => {
                let reach = from_bits(&line[1]).expect("a reach");
                let near = self.on.draw.undrawn_within(self.at, reach);
                let near: Vec<i64> = near.iter().map(|unit| i64::from(unit.0)).collect();
                if near != wholes(&line[2]) {
                    self.on
                        .differs(format!("near within {reach}: {near:?}, was {:?}", line[2]));
                }
            }
            "ready" => {
                let state = self.state_of(unit(&line[1]));
                if !same_word(&state, said(&line[2])) {
                    self.on
                        .differs(format!("{:?} is {state}, was {:?}", line[1], line[2]));
                }
            }
            "drew" => {
                let laid = self.on.draw(unit(&line[1]));
                self.drawn.extend(&laid);
                let plan = |id: &PlanId| {
                    let plan = self.on.plans.plan(*id);
                    words_of(plan, plan.role())
                };
                let sums: Vec<i64> = laid.iter().map(plan).collect();
                if sums != wholes(&line[2]) {
                    self.on
                        .differs(format!("{:?} drew {} plans otherwise", line[1], sums.len()));
                }
                let units = files::field(&self.on.day.draws, "units");
                let places = wholes(files::field(
                    &list(units)[whole(&line[1]) as usize],
                    "locations",
                ));
                for (at, told) in places.into_iter().zip(wholes(&line[3])) {
                    let held = self.on.book.held_by(place_at(at));
                    let is_laid = held.is_some_and(|plan| self.drawn.contains(&plan));
                    if is_laid != (told >= 0) {
                        self.on.differs(format!("place {at} holds {held:?}"));
                    }
                }
            }
            "beat" => self.lays(line),
            "back" => {
                let at = whole(&line[1]);
                let last = self.laid.iter().rev().find(|(place, _)| *place == at);
                let plan = last.expect("laid before").1;
                self.on.book.give_back(place_at(at), plan);
            }
            "worked" => {
                let left = self.works(whole(&line[1]));
                if left != whole(&line[2]) {
                    self.on.differs(format!(
                        "{left} of {:?} steps are left, was {:?}",
                        line[1], line[2]
                    ));
                }
                for told in list(&line[3]) {
                    let state = self.state_of(unit(&list(told)[0]));
                    if !same_word(&state, said(&list(told)[1])) {
                        self.on
                            .differs(format!("after {left}: {state}, was {told:?}"));
                    }
                }
            }
            _ => {}
        }
    }

    fn lays(&mut self, line: &[Json]) {
        let at = whole(&line[1]);
        if at < 0 {
            return;
        }
        let row = self.on.rows.iter().find(|row| row.id() == said(&line[2]));
        let mut plan = EventPlan::new(row.expect("a row of the day"), place(&line[3]), &[]);
        plan.give_role(role_of(whole(&line[4])));
        let id = self.on.plans.add(plan);
        self.on.book.take_for_her_walk(place_at(at), id);
        self.laid.push((at, id));
    }
}

fn a_walk(city: &City, day: Day, lines: &[Json]) -> Vec<String> {
    let mut walk = Walk {
        at: day.ground.map.stepping_out_position(),
        on: Drawing::new(city, day, lines),
        laid: Vec::new(),
        drawn: Vec::new(),
    };
    let mut looks = 0;
    for line in lines {
        walk.does(list(line));
        looks += i32::from(said(&list(line)[0]) == "look");
        if walk.on.has_faults() {
            break;
        }
    }
    println!("{looks} looks");
    walk.on.over()
}

#[test]
fn a_walk_draws_and_works_ahead_as_the_old_game_did() {
    let walked = files::answers("walked");
    assert!(!walked.is_empty(), "no walk was asked about");
    let mut faults = Vec::new();
    for (seed, day, lines) in walked {
        let city = files::city(seed);
        faults.extend(a_walk(&city, files::day(&city, day), &parsed(&lines)));
    }
    assert!(faults.is_empty(), "\n{}", faults.join("\n"));
}
