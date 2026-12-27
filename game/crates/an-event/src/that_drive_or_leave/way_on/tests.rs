use super::*;
use crate::that_drive_or_leave::testing::{Town, car, vehicle, walker};
use ports::{Answers, FakeMayGoOn, FakeWays, GoesOnBy, LaneKey};

/// Every turn begins where the box does and ends on the line of the lane it goes into, half a box past its middle.
struct Corners(Rc<base::StreetLattice>);

impl Turns for Corners {
    fn turn_into_an_arm(&self, asked: &TurnAsk) -> Option<TurnNow> {
        let (up, across) = (self.0.streets(true), self.0.streets(false));
        let middle = Vec2::new(
            up.middle_px(asked.junction.x.into()),
            across.middle_px(asked.junction.y.into()),
        );
        let half = up.width_px() * 0.5;
        let is_up = asked.out.y != 0;
        let street = if is_up { up } else { across };
        let lane = CrowdLanes::lane_center(
            street,
            (if is_up {
                asked.junction.x
            } else {
                asked.junction.y
            })
            .into(),
            CrowdLanes::road_lane(street, f64::from(asked.out.x + asked.out.y)),
        );
        let entry = if is_up {
            Vec2::new(middle.x() - half * asked.heading.x(), asked.at.y())
        } else {
            Vec2::new(asked.at.x(), middle.y() - half * asked.heading.y())
        };
        let exit = if is_up {
            Vec2::new(lane, middle.y() + 60.0 * f64::from(asked.out.y))
        } else {
            Vec2::new(middle.x() + 60.0 * f64::from(asked.out.x), lane)
        };
        Some(TurnNow {
            junction: asked.junction,
            entry,
            entry_heading: asked.heading,
            exit,
            exit_heading: as_place(asked.out),
            exit_lane: LaneKey(0),
            exit_corridor: 0,
            length: entry.distance_to(exit),
            covered: 0.0,
            radius: 0.0,
            room_behind: 0.0,
        })
    }
    fn along(&self, turn: &TurnNow, covered: f64) -> (Vec2, Vec2) {
        let part = covered / turn.length;
        (
            turn.entry + (turn.exit - turn.entry) * part,
            turn.exit_heading,
        )
    }
    fn places_of_a_long_turn(&self, turn: &TurnNow) -> Vec<Vec2> {
        vec![turn.entry, turn.exit]
    }
}

struct Lays {
    town: Town,
    may: FakeMayGoOn,
}

impl Lays {
    fn in_a(town: Town) -> Self {
        let mut may = Answers::default();
        may.otherwise(true);
        Self {
            town,
            may: FakeMayGoOn(may),
        }
    }
    fn legs(&self) -> WayOn {
        let now = facts::CityNow {
            map: &self.town.street.ground.map,
            today: &self.town.street.ground.today,
        };
        let roads = ThroughRoads::over(now, Mover::vehicle(0.0));
        let turns = Rc::new(Corners(Rc::clone(&self.town.lattice)));
        WayOn::new(roads, Rc::new(FakeWays::default()), turns)
    }
    fn leg(&self, row: &Rc<EventDef>, at: Vec2, heading: Vec2, her: Vec2) -> Vec<Vec2> {
        let ask = self.ask(row, at, heading, her);
        self.legs().next_leg(self.stands(), &self.may, &ask)
    }
    fn ask(&self, row: &Rc<EventDef>, at: Vec2, heading: Vec2, her: Vec2) -> LegAsk {
        LegAsk {
            row: Rc::clone(row),
            rule: GoesOnBy::AnyWay,
            at,
            heading,
            her,
        }
    }
    fn stands(&self) -> WhatStands<'_> {
        WhatStands {
            world: &self.town.street.ground,
            plans: &self.town.street.plans,
        }
    }
}

/// A car that keeps to the carriageway.
fn of_the_road() -> Rc<EventDef> {
    let row = car(|d| d.placement = vec![base::TileType::Road]);
    assert!(row.keeps_to_the_carriageway());
    row
}
fn nowhere() -> Vec2 {
    Vec2::new(f64::INFINITY, f64::INFINITY)
}
/// Lays a solid tile where a place lies.
fn shut(draft: &mut facts::CityDraft, at: Vec2) {
    let tile = draft.so_far().map.grid().tile_at(at);
    draft.set_tile(tile, base::TileType::Building);
}

#[test]
fn a_car_drives_straight_on_through_the_next_box_and_a_long_one_too() {
    let lays = Lays::in_a(Town::new());
    let at = lays.town.past(1, 60.0);
    let edge = Vec2::new(lays.town.lattice.streets(true).end_px(2), at.y());
    let long = vehicle("fire_truck", |d| d.placement = vec![base::TileType::Road]);
    for row in [of_the_road(), long] {
        assert_eq!(lays.leg(&row, at, Vec2::RIGHT, nowhere()), [at, edge]);
    }
    let down = lays.leg(
        &of_the_road(),
        at + Vec2::new(0.0, 100.0),
        Vec2::RIGHT,
        nowhere(),
    );
    assert!(down.is_empty(), "off every street");
}

#[test]
fn it_turns_in_the_box_where_the_street_on_is_shut_and_away_from_her_first() {
    let lane = Town::new().lane();
    let behind = Town::new().past(2, 150.0);
    let lays = Lays::in_a(Town::with(|draft| {
        for off in [-2.0, -1.0, 0.0, 1.0, 2.0] {
            shut(draft, behind + Vec2::new(0.0, off * 32.0));
        }
    }));
    let at = lays.town.past(1, 60.0);
    let (up, across) = (
        lays.town.lattice.streets(true),
        lays.town.lattice.streets(false),
    );
    for (her, down) in [(-300.0, true), (300.0, false)] {
        let leg = lays.leg(&of_the_road(), at, Vec2::RIGHT, at + Vec2::new(300.0, her));
        let way = if down { 1.0 } else { -1.0 };
        let line = CrowdLanes::lane_center(up, 2, CrowdLanes::road_lane(up, way));
        let edge = if down {
            across.end_px(1)
        } else {
            across.start_px(1)
        };
        assert_eq!(leg.len(), 7);
        assert_eq!((leg[0], leg[1]), (at, Vec2::new(up.start_px(2), lane)));
        assert_eq!(leg[6], Vec2::new(line, edge));
        assert_eq!(leg[5].x(), line);
        let quarter = leg[1] + (leg[5] - leg[1]) * 0.25;
        assert!((leg[2] - quarter).length() < 0.01, "in four pieces");
    }
    // Asked for one arm alone, it is that one or none.
    let row = of_the_road();
    let ask = lays.ask(&row, at, Vec2::RIGHT, nowhere());
    let by = |out| lays.legs().leg_out_by(lays.stands(), &lays.may, &ask, out);
    assert!(by(Vec2::RIGHT).is_empty());
    assert!(
        by(Vec2::UP)
            .last()
            .is_some_and(|end| end.y() == across.start_px(1))
    );
}

#[test]
fn what_the_day_forbids_is_no_leg() {
    let mut lays = Lays::in_a(Town::new());
    let at = lays.town.past(1, 60.0);
    for forbids in [false, true] {
        lays.may.0.otherwise(!forbids);
        for row in [of_the_road(), walker(|_| {})] {
            let ask = LegAsk {
                rule: GoesOnBy::TheDaysRule,
                ..lays.ask(&row, at, Vec2::RIGHT, nowhere())
            };
            let leg = lays.legs().next_leg(lays.stands(), &lays.may, &ask);
            assert_eq!(leg.is_empty(), forbids);
        }
    }
}

#[test]
fn it_goes_round_what_stands_in_its_lane_by_the_other_where_that_is_free() {
    let hole = Town::new().past(1, 170.0);
    let lays = Lays::in_a(Town::with(|draft| shut(draft, hole)));
    let at = lays.town.past(1, 60.0);
    let street = lays.town.lattice.streets(false);
    let other = CrowdLanes::lane_center(street, 1, CrowdLanes::road_lane(street, -1.0));
    let end = Vec2::new(hole.x() + 140.0, at.y());
    let row = of_the_road();
    let driven = lays.legs().driven(lays.stands(), &row, &[at, end]);
    assert_eq!(driven.len(), 6, "{driven:?}");
    let ys: Vec<f64> = driven.iter().map(|at| at.y()).collect();
    let (own, over) = (at.y(), other);
    assert!((ys[2] - over).abs() < 0.01 && (ys[3] - over).abs() < 0.01);
    assert!([ys[0], ys[1], ys[4], ys[5]].iter().all(|y| *y == own));
    assert!((driven[2].x() - driven[1].x() - SWERVE).abs() < 0.01);
    assert!((driven[4].x() - driven[3].x() - SWERVE).abs() < 0.01);
    assert!(driven[2].x() <= hole.x() && driven[3].x() >= hole.x());
    // No room before the hole, or the other lane shut beside it: it may not drive there.
    let near = Vec2::new(hole.x() - 20.0, at.y());
    assert!(
        lays.legs()
            .driven(lays.stands(), &row, &[near, end])
            .is_empty()
    );
    let both = Lays::in_a(Town::with(|draft| {
        shut(draft, hole);
        shut(draft, Vec2::new(hole.x(), other));
    }));
    assert!(
        both.legs()
            .driven(both.stands(), &row, &[at, end])
            .is_empty()
    );
    assert!(lays.legs().driven(lays.stands(), &row, &[at]).is_empty());
}

#[test]
fn it_keeps_to_the_carriageway_and_somebody_on_foot_to_the_street() {
    let lays = Lays::in_a(Town::new());
    let row = of_the_road();
    let curb = lays.town.lattice.streets(false).start_px(1) + 20.0;
    let on = |x: f64| Vec2::new(lays.town.past(1, x).x(), curb);
    assert!(
        lays.legs()
            .driven(lays.stands(), &row, &[on(60.0), on(200.0)])
            .is_empty()
    );
    let slant = [lays.town.past(1, 60.0), on(120.0)];
    assert!(lays.legs().driven(lays.stands(), &row, &slant).is_empty());
    let leg = lays.leg(&walker(|_| {}), on(60.0), Vec2::RIGHT, nowhere());
    let period = lays.town.lattice.streets(true).period_px();
    assert_eq!(leg[0], on(60.0));
    assert!((leg[1].x() - leg[0].x() - period).abs() < 40.0 && leg[1].y() == curb);
    // Two tiles are the least it sets out for.
    for (tiles, goes) in [(2.0, false), (3.0, true)] {
        let lays = Lays::in_a(Town::with(|draft| {
            shut(draft, on(60.0) + Vec2::new(tiles * 32.0, 0.0))
        }));
        let leg = lays.leg(&walker(|_| {}), on(60.0), Vec2::RIGHT, nowhere());
        assert_eq!(!leg.is_empty(), goes, "{tiles}");
    }
}
