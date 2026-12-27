//! Held to the legs the old game laid from many places of its streets, by row, way and where she is
//! (`game/recordings/an-event/drives.gd`, its `leg` and `turn` lines). How a turn lies is given from the recording.

use super::drives::{MAIN, places, recorded};
use super::*;
use crate::WayOn;
use facts::{CityNow, Mover, ThroughRoads};
use ports::{GoesOnBy, LaneKey, LaysLegs, LegAsk, TurnAsk, TurnNow, Turns, WhatStands};
use std::cell::RefCell;

/// A turn as the recording has it: how long it is, and its places from where it begins, a quarter of it between two, or
/// all those of a long vehicle's.
struct Laid {
    row: String,
    at: Vec2,
    heading: Vec2,
    junction: base::Cell,
    out: base::Cell,
    length: f64,
    places: Vec<Vec2>,
}

struct Lays {
    laid: Vec<Laid>,
    row: RefCell<String>,
}

impl Lays {
    fn of(&self, turn: &TurnNow) -> &Laid {
        &self.laid[turn.covered as usize]
    }
}

impl Turns for Lays {
    fn turn_into_an_arm(&self, asked: &TurnAsk) -> Option<TurnNow> {
        let at = self.laid.iter().position(|laid| {
            laid.row == *self.row.borrow()
                && laid.at == asked.at
                && laid.heading == asked.heading
                && laid.junction == asked.junction
                && laid.out == asked.out
        });
        let at = at.unwrap_or_else(|| panic!("{} was not asked {asked:?}", self.row.borrow()));
        let laid = &self.laid[at];
        Some(TurnNow {
            junction: laid.junction,
            entry: laid.places[0],
            entry_heading: laid.heading,
            exit: *laid.places.last().expect("a turn has places"),
            exit_heading: laid.heading,
            exit_lane: LaneKey(0),
            exit_corridor: 0,
            length: laid.length,
            // Which of the recorded ones it is: nobody who lays a leg reads it.
            covered: at as f64,
            radius: 0.0,
            room_behind: 0.0,
        })
    }
    fn along(&self, turn: &TurnNow, covered: f64) -> (Vec2, Vec2) {
        let laid = self.of(turn);
        let at = roundi(covered / laid.length * 4.0);
        (laid.places[at as usize], laid.heading)
    }
    fn places_of_a_long_turn(&self, turn: &TurnNow) -> Vec<Vec2> {
        self.of(turn).places.clone()
    }
}

fn cell(word: &str) -> base::Cell {
    let (x, y) = word.split_once(',').expect("two parts");
    base::Cell::new(
        x.parse().expect("a whole number"),
        y.parse().expect("a whole number"),
    )
}

#[test]
fn every_leg_is_laid_as_the_old_game_laid_it() {
    let text = recorded();
    let street = Street::drawn_and(&streets(&text), |draft| draft.lay_main_road(MAIN));
    let mut laid = Vec::new();
    for line in text.lines().filter(|line| line.starts_with("turn ")) {
        let words: Vec<&str> = line.split(' ').collect();
        laid.push(Laid {
            row: words[1].to_owned(),
            at: place(words[2]),
            heading: place(words[3]),
            junction: cell(words[4]),
            out: cell(words[5]),
            length: number(words[6]),
            places: places(&words[7..]),
        });
    }
    let lays = Rc::new(Lays {
        laid,
        row: RefCell::default(),
    });
    let roads = ThroughRoads::over(
        CityNow {
            map: &street.ground.map,
            today: &street.ground.today,
        },
        Mover::vehicle(0.0),
    );
    let ways = Rc::new(ports::FakeWays::default());
    let legs = WayOn::new(roads, ways, Rc::clone(&lays) as Rc<dyn Turns>);
    let (mut asked, mut laid_some) = (0, 0);
    let mut differ = Vec::new();
    for line in text.lines().filter(|line| line.starts_with("leg ")) {
        let words: Vec<&str> = line.split(' ').collect();
        words[1].clone_into(&mut lays.row.borrow_mut());
        let ask = LegAsk {
            row: street.row(|row| row.id() == words[1]),
            rule: GoesOnBy::AnyWay,
            at: place(words[2]),
            heading: place(words[3]),
            her: place(words[4]),
        };
        let stands = WhatStands {
            world: &street.ground,
            plans: &street.plans,
        };
        let out = cell(words[5]);
        let new = if out == base::Cell::new(0, 0) {
            legs.next_leg(stands, &street.may_go_on, &ask)
        } else {
            let out = Vec2::new(f64::from(out.x), f64::from(out.y));
            legs.leg_out_by(stands, &street.may_go_on, &ask, out)
        };
        asked += 1;
        laid_some += usize::from(!new.is_empty());
        let old = places(&words[6..]);
        if new != old {
            differ.push(format!("{line}\n  is {new:?}\n was {old:?}"));
        }
    }
    assert!(asked > 100 && laid_some > 60, "{laid_some} of {asked}");
    let count = differ.len();
    differ.truncate(3);
    assert!(
        count == 0,
        "{count} of {asked} differ\n{}",
        differ.join("\n")
    );
}
