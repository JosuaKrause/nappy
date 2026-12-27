//! The way of a thing down the lane, on the drawn street: what its vehicle cannot drive is laid from farther back.

use super::*;
use crate::sent_to_her::testing::{Street, at};
use ports::{LaysLegs, MayGoOn};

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
        by_road.leg(place, her, Vec2::RIGHT, her).first().copied()
    };
    for back in 0..=2 {
        let room = Vec2::new(f64::from(back) * TILE, 0.0);
        let found = laid(place.x() - room.x(), &mut street);
        assert_eq!(found, Some(place - room), "{back}");
    }
    assert_eq!(laid(place.x() - 3.0 * TILE, &mut street), None);
}
