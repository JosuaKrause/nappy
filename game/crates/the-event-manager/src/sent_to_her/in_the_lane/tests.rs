//! The way of a thing down the lane, on the drawn street: what its vehicle cannot drive is laid from farther back.

use super::*;
use crate::sent_to_her::testing::{Street, at};
use ports::{LaysLegs, MayGoOn};
use std::cell::RefCell;

/// Legs whose vehicle can only drive a way that starts at or behind `limit`: the arc of its corner needs the room.
struct NeedsRoom {
    limit: f64,
}

impl LaysLegs for NeedsRoom {
    fn next_leg(&self, _: WhatStands<'_>, _: &dyn MayGoOn, asked: &LegAsk) -> Vec<Vec2> {
        vec![asked.at, asked.at + asked.heading * 200.0]
    }
    fn leg_out_by(
        &self,
        on: WhatStands<'_>,
        may: &dyn MayGoOn,
        asked: &LegAsk,
        _: Vec2,
    ) -> Vec<Vec2> {
        self.next_leg(on, may, asked)
    }
    fn driven(&self, _: WhatStands<'_>, _: &Rc<EventDef>, path: &[Vec2]) -> Vec<Vec2> {
        let fits = path.first().is_some_and(|first| first.x() <= self.limit);
        if fits { path.to_vec() } else { Vec::new() }
    }
}

#[test]
fn where_the_arc_does_not_fit_it_sets_off_up_to_two_tiles_farther_back() {
    let mut street = Street::new();
    let row = street.row("military_convoy").as_sent_ahead();
    assert!(row.is_warned_in_its_lane());
    let (place, her) = (at(Cell::new(20, 3)), at(Cell::new(30, 2)));
    let laid = |limit: f64, street: &mut Street| {
        let legs = NeedsRoom { limit };
        let ways = ClearWays::default();
        let mut around = street.around();
        around.legs = &legs;
        let by_road = ByRoad {
            row: &row,
            clear: ways.among_all(),
            around: &around,
        };
        let asked = &mut Asked::default();
        by_road
            .leg(place, her, Vec2::RIGHT, her, asked)
            .first()
            .copied()
    };
    for back in 0..=2 {
        let room = Vec2::new(f64::from(back) * TILE, 0.0);
        let found = laid(place.x() - room.x(), &mut street);
        assert_eq!(found, Some(place - room), "{back}");
    }
    assert_eq!(laid(place.x() - 3.0 * TILE, &mut street), None);
}

/// Legs that turn off toward her side of their street where the asker is by the top of the map, and go straight on
/// otherwise, written down as they are asked.
#[derive(Default)]
struct Written {
    next: RefCell<Vec<Vec2>>,
    out: RefCell<u32>,
    driven: RefCell<u32>,
}

impl LaysLegs for Written {
    fn next_leg(&self, _: WhatStands<'_>, _: &dyn MayGoOn, asked: &LegAsk) -> Vec<Vec2> {
        self.next.borrow_mut().push(asked.at);
        let on = asked.at + asked.heading * 200.0;
        if asked.at.y() < 100.0 {
            vec![asked.at, on + Vec2::new(0.0, asked.her.y())]
        } else {
            vec![asked.at, on]
        }
    }
    fn leg_out_by(
        &self,
        _: WhatStands<'_>,
        _: &dyn MayGoOn,
        asked: &LegAsk,
        out: Vec2,
    ) -> Vec<Vec2> {
        *self.out.borrow_mut() += 1;
        vec![asked.at, asked.at + out]
    }
    fn driven(&self, _: WhatStands<'_>, _: &Rc<EventDef>, path: &[Vec2]) -> Vec<Vec2> {
        *self.driven.borrow_mut() += 1;
        path.to_vec()
    }
}

#[test]
fn what_does_not_turn_on_where_she_stands_is_asked_of_the_legs_once() {
    let mut street = Street::new();
    let row = street.row("military_convoy").as_sent_ahead();
    let legs = Written::default();
    let ways = ClearWays::default();
    let mut around = street.around();
    around.legs = &legs;
    let by_road = ByRoad {
        row: &row,
        clear: ways.among_all(),
        around: &around,
    };
    let kept = &mut Asked::default();
    let (from, heading) = (Vec2::new(300.0, 300.0), Vec2::RIGHT);
    let straight = vec![from, from + heading * 200.0];
    for her in [1.0, 2.0] {
        let her = Vec2::new(her, 0.0);
        assert_eq!(by_road.next_leg(from, heading, her, kept), straight);
        assert_eq!(by_road.driven(&straight, kept), straight);
        assert_eq!(
            by_road.leg_out_by(from, heading, her, Vec2::UP, kept).len(),
            2
        );
    }
    let asked_once = (
        legs.next.borrow().len(),
        *legs.out.borrow(),
        *legs.driven.borrow(),
    );
    assert_eq!(asked_once, (1, 1, 1));
    // Another way out of the same place, another heading, is another ask.
    by_road.leg_out_by(from, heading, Vec2::ZERO, Vec2::DOWN, kept);
    by_road.next_leg(from, -heading, Vec2::ZERO, kept);
    assert_eq!((legs.next.borrow().len(), *legs.out.borrow()), (2, 2));
    // With her on the other side of the street's middle a corner may turn the other way: asked again, and answered for
    // where she is. On the same side it is the same answer.
    let corner = Vec2::new(300.0, 40.0);
    let ends_at = |her: f64, kept: &mut Asked| {
        let leg = by_road.next_leg(corner, heading, Vec2::new(0.0, her), kept);
        leg.last().map(|end| end.y())
    };
    assert_eq!(ends_at(1.0, kept), Some(41.0));
    assert_eq!(ends_at(2.0, kept), Some(41.0));
    assert_eq!(ends_at(1000.0, kept), Some(1040.0));
    assert_eq!(legs.next.borrow().len(), 4);
}
