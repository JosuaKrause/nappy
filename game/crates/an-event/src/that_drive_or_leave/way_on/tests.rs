use super::*;
use crate::that_drive_or_leave::testing::{Town, car, vehicle, walker};
use ports::{Answers, FakeMayGoOn, FakeWays, GoesOnBy, LaneKey};

/// Every turn begins where the box does and ends on the line of the lane it goes into, half a box past its middle.
struct Corners(Rc<base::StreetLattice>, std::cell::RefCell<Vec<TurnAsk>>);

impl Turns for Corners {
    fn turn_into_an_arm(&self, asked: &TurnAsk) -> Option<TurnNow> {
        self.1.borrow_mut().push(*asked);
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
        let turns = Rc::new(Corners(Rc::clone(&self.town.lattice), Default::default()));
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

#[test]
fn where_the_street_on_and_the_turn_away_from_her_are_shut_it_takes_the_other() {
    let lane = Town::new().lane();
    let behind = Town::new().past(2, 150.0);
    let up = Town::new().lattice.streets(true).clone();
    let across = Town::new().lattice.streets(false).clone();
    // Shut straight on, and below the box the street that turns down, which leads away from her above.
    let below = Vec2::new(
        CrowdLanes::lane_center(&up, 2, CrowdLanes::road_lane(&up, 1.0)),
        across.end_px(1) + 80.0,
    );
    let lays = Lays::in_a(Town::with(|draft| {
        for off in [-2.0, -1.0, 0.0, 1.0, 2.0] {
            shut(draft, behind + Vec2::new(0.0, off * 32.0));
            shut(draft, below + Vec2::new(off * 32.0, 0.0));
        }
    }));
    let at = lays.town.past(1, 60.0);
    let her = at + Vec2::new(300.0, -300.0);
    let leg = lays.leg(&of_the_road(), at, Vec2::RIGHT, her);
    assert_eq!(leg.last().map(|end| end.y()), Some(across.start_px(1)));
    assert_eq!(leg[1], Vec2::new(up.start_px(2), lane));
}

#[test]
fn a_turn_is_asked_of_the_vehicle_where_it_stands_and_the_way_it_faces() {
    let lays = Lays::in_a(Town::new());
    let at = lays.town.past(1, 60.0);
    let row = vehicle("fire_truck", |d| d.placement = vec![base::TileType::Road]);
    let ask = lays.ask(&row, at, Vec2::RIGHT, nowhere());
    let turns = Rc::new(Corners(Rc::clone(&lays.town.lattice), Default::default()));
    let now = facts::CityNow {
        map: &lays.town.street.ground.map,
        today: &lays.town.street.ground.today,
    };
    let roads = ThroughRoads::over(now, Mover::vehicle(0.0));
    let shared: Rc<dyn Turns> = Rc::clone(&turns) as Rc<dyn Turns>;
    let legs = WayOn::new(roads, Rc::new(FakeWays::default()), shared);
    legs.leg_out_by(lays.stands(), &lays.may, &ask, Vec2::DOWN);
    let asked = turns.1.borrow()[0];
    assert_eq!(asked.vehicle, row.turns_on());
    assert_eq!((asked.at, asked.heading), (at, Vec2::RIGHT));
    assert_eq!((asked.junction, asked.out), (Cell::new(2, 1), Cell::DOWN));
}

#[test]
fn a_car_drives_over_no_precincts_paving() {
    for runs_up in [false, true] {
        let lays = Lays::in_a(Town::with(|draft| {
            draft.add_precinct(facts::PrecinctSpan {
                runs_up,
                corridor: if runs_up { 2 } else { 1 },
                from_block: 0,
                to_block: 3,
            });
        }));
        let at = lays.town.past(1, 60.0);
        let up = lays.town.lattice.streets(true);
        let end = if runs_up {
            Vec2::new(up.end_px(2), at.y())
        } else {
            at + Vec2::new(100.0, 0.0)
        };
        let row = of_the_road();
        let driven = lays.legs().driven(lays.stands(), &row, &[at, end]);
        assert!(driven.is_empty(), "up {runs_up}: {driven:?}");
    }
}

/// The hole in its lane and the other lane's line beside it.
fn hole_and_other() -> (Vec2, f64) {
    let town = Town::new();
    let street = town.lattice.streets(false);
    let other = CrowdLanes::lane_center(street, 1, CrowdLanes::road_lane(street, -1.0));
    (town.past(1, 170.0), other)
}

#[test]
fn it_swerves_only_where_the_other_lane_is_free_where_it_crosses_into_it_too() {
    let (hole, other) = hole_and_other();
    let lays = Lays::in_a(Town::with(|draft| {
        shut(draft, hole);
        shut(draft, Vec2::new(hole.x() - SWERVE, other));
    }));
    let at = lays.town.past(1, 60.0);
    let end = Vec2::new(hole.x() + 140.0, at.y());
    let row = of_the_road();
    assert!(
        lays.legs()
            .driven(lays.stands(), &row, &[at, end])
            .is_empty()
    );
}

#[test]
fn a_lane_a_body_shuts_is_a_hole_and_is_no_way_round_one() {
    let (hole, other) = hole_and_other();
    let at = Town::new().past(1, 60.0);
    let end = Vec2::new(hole.x() + 140.0, at.y());
    let row = of_the_road();
    let shuts = |places: &[Vec2]| {
        let mut lays = Lays::in_a(Town::with(|_| {}));
        for (index, &place) in places.iter().enumerate() {
            let tile = lays.town.street.ground.world_to_tile(place);
            let lanes = base::ShutLanes::under(&lays.town.lattice, &[tile]);
            (lays.town.street.ground.today).obstruct_body(
                facts::BodyOwner::Garbage(index as u32),
                // Its body itself stands far off: only the lane it names is shut here.
                &[base::Cell::new(0, 0)],
                &lanes,
            );
        }
        lays.legs().driven(lays.stands(), &row, &[at, end])
    };
    assert_eq!(shuts(&[hole]).len(), 6, "round the lane the body shuts");
    let beside = Vec2::new(hole.x() - SWERVE, other);
    assert!(shuts(&[hole, beside]).is_empty());
}

#[test]
fn a_body_or_paving_beside_where_it_crosses_over_keeps_it_from_swerving() {
    let (hole, other) = hole_and_other();
    let beside = Vec2::new(hole.x() - SWERVE, other);
    let at = Town::new().past(1, 60.0);
    let end = Vec2::new(hole.x() + 140.0, at.y());
    let row = of_the_road();
    let mut lays = Lays::in_a(Town::with(|draft| shut(draft, hole)));
    assert_eq!(lays.legs().driven(lays.stands(), &row, &[at, end]).len(), 6);
    // A body stands there and names no lane.
    let tile = lays.town.street.ground.world_to_tile(beside);
    let none = base::ShutLanes::new(&lays.town.lattice);
    (lays.town.street.ground.today).obstruct_body(facts::BodyOwner::Garbage(1), &[tile], &none);
    assert!(
        lays.legs()
            .driven(lays.stands(), &row, &[at, end])
            .is_empty()
    );
    let paved = Lays::in_a(Town::with(|draft| {
        shut(draft, hole);
        let tile = draft.so_far().map.grid().tile_at(beside);
        draft.set_tile(tile, base::TileType::Sidewalk);
    }));
    assert!(
        paved
            .legs()
            .driven(paved.stands(), &row, &[at, end])
            .is_empty()
    );
}

#[test]
fn a_swerve_is_a_tile_long_two_holes_a_tile_apart_are_one_and_none_runs_past_the_leg() {
    let (hole, other) = hole_and_other();
    let at = Town::new().past(1, 60.0);
    let row = of_the_road();
    let two = |apart: f64| {
        Lays::in_a(Town::with(|draft| {
            shut(draft, hole);
            shut(draft, hole + Vec2::new(apart, 0.0));
        }))
    };
    let end = Vec2::new(hole.x() + 300.0, at.y());
    let lays = two(64.0);
    let driven = lays.legs().driven(lays.stands(), &row, &[at, end]);
    assert_eq!(driven.len(), 6, "one swerve round both: {driven:?}");
    assert!((driven[2].x() - driven[1].x() - 32.0).abs() < 0.01);
    assert!((driven[3].y() - other).abs() < 0.01);
    // A leg that ends before the swerve back has no way round.
    let lays = Lays::in_a(Town::with(|draft| shut(draft, hole)));
    let short = Vec2::new(hole.x() + 30.0, at.y());
    assert!(
        lays.legs()
            .driven(lays.stands(), &row, &[at, short])
            .is_empty()
    );
}

/// The turns of [`Corners`], but each begins where the car has already been.
struct Behind(Corners);

impl Turns for Behind {
    fn turn_into_an_arm(&self, asked: &TurnAsk) -> Option<TurnNow> {
        let mut turn = self.0.turn_into_an_arm(asked)?;
        turn.entry = asked.at - asked.heading * 10.0;
        Some(turn)
    }
    fn along(&self, turn: &TurnNow, covered: f64) -> (Vec2, Vec2) {
        self.0.along(turn, covered)
    }
    fn places_of_a_long_turn(&self, turn: &TurnNow) -> Vec<Vec2> {
        self.0.places_of_a_long_turn(turn)
    }
}

#[test]
fn somebody_on_foot_walks_no_further_than_the_street_goes() {
    let row = walker(|_| {});
    let at = Town::new().past(1, 60.0);
    // Eight tiles on the street gives out into open ground he could walk over.
    let lays = Lays::in_a(Town::with(|draft| {
        for off in 8..40 {
            let ahead = at + Vec2::new(f64::from(off) * 32.0, 0.0);
            let tile = draft.so_far().map.grid().tile_at(ahead);
            draft.set_tile(tile, base::TileType::Park);
        }
    }));
    let leg = lays.leg(&row, at, Vec2::RIGHT, nowhere());
    assert!(!leg.is_empty());
    assert!(leg[1].x() - at.x() < 9.0 * 32.0, "{leg:?}");
}

#[test]
fn a_leg_after_which_none_may_go_on_is_taken_only_where_there_is_no_other() {
    let mut lays = Lays::in_a(Town::new());
    let at = lays.town.past(1, 60.0);
    let row = of_the_road();
    let by_day = |lays: &Lays, at: Vec2| LegAsk {
        rule: GoesOnBy::TheDaysRule,
        ..lays.ask(&of_the_road(), at, Vec2::RIGHT, nowhere())
    };
    let straight = lays.leg(&row, at, Vec2::RIGHT, nowhere());
    let end = straight[1];
    for out in [Vec2::RIGHT, Vec2::UP, Vec2::DOWN] {
        let further = lays
            .legs()
            .leg_out_by(lays.stands(), &lays.may, &by_day(&lays, end), out);
        if !further.is_empty() {
            lays.may.0.say((row.id(), further), false);
        }
    }
    let leg = lays
        .legs()
        .next_leg(lays.stands(), &lays.may, &by_day(&lays, at));
    assert!(!leg.is_empty() && leg != straight, "{leg:?}");
}

#[test]
fn a_turn_said_to_begin_behind_it_is_no_way_through() {
    let lays = Lays::in_a(Town::new());
    let at = lays.town.past(1, 60.0);
    let now = facts::CityNow {
        map: &lays.town.street.ground.map,
        today: &lays.town.street.ground.today,
    };
    let roads = ThroughRoads::over(now, Mover::vehicle(0.0));
    let behind = Rc::new(Behind(Corners(
        Rc::clone(&lays.town.lattice),
        Default::default(),
    )));
    let legs = WayOn::new(roads, Rc::new(FakeWays::default()), behind);
    let (way, junction) = (Cell::new(1, 0), Cell::new(2, 1));
    for name in ["police_car", "fire_truck"] {
        let ground = VehicleFootprint::of(name);
        let on = legs.through(&lays.town.street.ground, at, way, junction, way, ground);
        assert_eq!(on.len(), 2);
        let out = Cell::new(0, 1);
        let turned = legs.through(&lays.town.street.ground, at, way, junction, out, ground);
        assert!(turned.is_empty(), "{name}: {turned:?}");
    }
}

#[test]
fn a_body_across_both_lanes_straight_on_takes_the_turn_and_a_shut_street_has_no_leg() {
    let at = Town::new().past(1, 60.0);
    let up = Town::new().lattice.streets(true).clone();
    let lanes = |lays: &Lays, x: f64| {
        let across = lays.town.lattice.streets(false);
        [-1.0, 1.0].map(|way| {
            let line = CrowdLanes::lane_center(across, 1, CrowdLanes::road_lane(across, way));
            lays.town.street.ground.world_to_tile(Vec2::new(x, line))
        })
    };
    // In the box ahead, and past it.
    for x in [up.end_px(2) - 16.0, up.end_px(2) + 96.0] {
        let mut lays = Lays::in_a(Town::new());
        let tiles = lanes(&lays, x);
        (lays.town.street.ground.today).obstruct_tiles(facts::BodyOwner::Garbage(1), &tiles, false);
        let leg = lays.leg(&of_the_road(), at, Vec2::RIGHT, nowhere());
        assert!(
            leg.len() > 2 && leg.last().is_some_and(|end| end.y() != at.y()),
            "{x}: {leg:?}"
        );
        // Short of the body on that street there is no leg at all.
        let near = Vec2::new(x - 48.0, at.y());
        assert!(
            lays.leg(&of_the_road(), near, Vec2::RIGHT, nowhere())
                .is_empty()
        );
    }
}

#[test]
fn it_drives_over_no_park_no_building_and_nothing_off_the_map() {
    let at = Town::new().past(1, 60.0);
    let end = at + Vec2::new(160.0, 0.0);
    let row = of_the_road();
    let lays = Lays::in_a(Town::new());
    let driven = |lays: &Lays, path: &[Vec2]| lays.legs().driven(lays.stands(), &row, path);
    assert_eq!(driven(&lays, &[at, end]), [at, end]);
    let off = [at, at + Vec2::new(-9000.0, 0.0)];
    assert!(driven(&lays, &off).is_empty());
    let park = Lays::in_a(Town::with(|draft| {
        for off in [-1.0, 0.0] {
            let place = at + Vec2::new(96.0, off * 32.0);
            let tile = draft.so_far().map.grid().tile_at(place);
            draft.set_tile(tile, base::TileType::Park);
        }
    }));
    assert!(driven(&park, &[at, end]).is_empty());
}

#[test]
fn a_body_in_the_corner_of_a_turn_keeps_it_from_turning() {
    let lays = Lays::in_a(Town::new());
    let at = lays.town.past(1, 60.0);
    let row = of_the_road();
    let ask = lays.ask(&row, at, Vec2::RIGHT, nowhere());
    let turn = lays
        .legs()
        .leg_out_by(lays.stands(), &lays.may, &ask, Vec2::DOWN);
    assert!(turn.len() > 4);
    // A body that shuts the way over a place of the arc, and no lane.
    let mut ways = FakeWays::default();
    let tile = turn[3] / ways.tile;
    ways.shut = vec![Cell::new(tile.x() as i32, tile.y() as i32)];
    let now = facts::CityNow {
        map: &lays.town.street.ground.map,
        today: &lays.town.street.ground.today,
    };
    let roads = ThroughRoads::over(now, Mover::vehicle(0.0));
    let turns = Rc::new(Corners(Rc::clone(&lays.town.lattice), Default::default()));
    let legs = WayOn::new(roads, Rc::new(ways), turns);
    assert!(
        legs.leg_out_by(lays.stands(), &lays.may, &ask, Vec2::DOWN)
            .is_empty()
    );
}

/// The turns of [`Corners`], a long one's places ending so far past where it leaves them.
struct Wide(Corners, f64);

impl Turns for Wide {
    fn turn_into_an_arm(&self, asked: &TurnAsk) -> Option<TurnNow> {
        self.0.turn_into_an_arm(asked)
    }
    fn along(&self, turn: &TurnNow, covered: f64) -> (Vec2, Vec2) {
        self.0.along(turn, covered)
    }
    fn places_of_a_long_turn(&self, turn: &TurnNow) -> Vec<Vec2> {
        vec![turn.entry, turn.exit + turn.exit_heading * self.1]
    }
}

#[test]
fn a_long_turn_leads_on_to_the_edge_of_its_box_and_never_back_to_it() {
    let lays = Lays::in_a(Town::new());
    let at = lays.town.past(1, 60.0);
    let (way, junction, out) = (Cell::new(1, 0), Cell::new(2, 1), Cell::new(0, 1));
    let edge = lays.town.lattice.streets(false).end_px(1);
    let middle = lays.town.lattice.streets(false).middle_px(1);
    let ground = VehicleFootprint::of("fire_truck");
    for past in [0.0, 100.0] {
        let now = facts::CityNow {
            map: &lays.town.street.ground.map,
            today: &lays.town.street.ground.today,
        };
        let roads = ThroughRoads::over(now, Mover::vehicle(0.0));
        let corners = Corners(Rc::clone(&lays.town.lattice), Default::default());
        let legs = WayOn::new(
            roads,
            Rc::new(FakeWays::default()),
            Rc::new(Wide(corners, past)),
        );
        let turned = legs.through(&lays.town.street.ground, at, way, junction, out, ground);
        let last = turned.last().expect("a way through").y();
        // The turn ends 60 px past the middle, short of the edge, or past it by the rest.
        assert_eq!(last, edge.max(middle + 60.0 + past), "{past}");
        assert!(turned.windows(2).all(|two| two[1].y() >= two[0].y()));
    }
}

/// The day lets a leg be taken that begins at this place, and no other.
struct FromHere(Vec2);

impl MayGoOn for FromHere {
    fn may_take(&self, _: WhatStands<'_>, _: GoesOnBy, _: &Rc<EventDef>, leg: &[Vec2]) -> bool {
        leg.first() == Some(&self.0)
    }
}

#[test]
fn where_no_leg_after_it_may_be_taken_it_still_takes_the_first_that_drives_clear() {
    let lays = Lays::in_a(Town::new());
    let at = lays.town.past(1, 60.0);
    let row = of_the_road();
    let ask = lays.ask(&row, at, Vec2::RIGHT, nowhere());
    let leg = lays.legs().next_leg(lays.stands(), &FromHere(at), &ask);
    assert_eq!(leg, lays.leg(&row, at, Vec2::RIGHT, nowhere()));
}

#[test]
fn a_leg_out_by_an_arm_the_day_forbids_is_none() {
    let mut lays = Lays::in_a(Town::new());
    let at = lays.town.past(1, 60.0);
    let row = of_the_road();
    lays.may.0.otherwise(false);
    let ask = LegAsk {
        rule: GoesOnBy::TheDaysRule,
        ..lays.ask(&row, at, Vec2::RIGHT, nowhere())
    };
    let leg = lays
        .legs()
        .leg_out_by(lays.stands(), &lays.may, &ask, Vec2::DOWN);
    assert!(leg.is_empty());
}

#[test]
fn a_piece_that_runs_along_neither_axis_is_taken_round_nothing() {
    let lays = Lays::in_a(Town::new());
    let at = lays.town.past(1, 60.0);
    // A body in the lane under its middle that names that lane alone.
    let mut today = Lays::in_a(Town::new());
    let tile = today
        .town
        .street
        .ground
        .world_to_tile(at + Vec2::new(150.0, 0.0));
    let lanes = base::ShutLanes::under(&today.town.lattice, &[tile]);
    (today.town.street.ground.today).obstruct_body(
        facts::BodyOwner::Garbage(1),
        &[base::Cell::new(0, 0)],
        &lanes,
    );
    let slant = [at, at + Vec2::new(300.0, 4.0)];
    let row = of_the_road();
    assert_eq!(today.legs().driven(today.stands(), &row, &slant), slant);
}

#[test]
fn the_places_of_a_way_round_a_hole_come_in_their_order_and_none_of_its_own_within_it() {
    let hole = Town::new().past(1, 170.0);
    let lays = Lays::in_a(Town::with(|draft| shut(draft, hole)));
    let at = lays.town.past(1, 60.0);
    let end = Vec2::new(hole.x() + 200.0, at.y());
    let row = of_the_road();
    let within = Vec2::new(hole.x() - 10.0, at.y());
    let past = Vec2::new(hole.x() + 120.0, at.y());
    let driven = lays
        .legs()
        .driven(lays.stands(), &row, &[at, within, past, end]);
    assert_eq!(driven.len(), 7, "{driven:?}");
    assert!(driven.windows(2).all(|two| two[1].x() >= two[0].x()));
    assert!(!driven.contains(&within) && driven.contains(&past));
}

#[test]
fn somebody_on_foot_stops_short_of_a_body_and_of_ground_the_way_finder_shuts() {
    let row = walker(|_| {});
    let at = Town::new().past(1, 60.0);
    let ahead = at + Vec2::new(6.0 * 32.0, 0.0);
    let mut lays = Lays::in_a(Town::new());
    let tile = lays.town.street.ground.world_to_tile(ahead);
    (lays.town.street.ground.today).obstruct_tiles(facts::BodyOwner::Garbage(1), &[tile], false);
    let leg = lays.leg(&row, at, Vec2::RIGHT, nowhere());
    assert!(leg[1].x() < ahead.x(), "{leg:?}");
    // And what the way-finder alone stops at leaves no leg where it cuts the whole of it.
    let lays = Lays::in_a(Town::new());
    let mut ways = FakeWays::default();
    ways.shut = vec![Cell::new(
        (ahead.x() / ways.tile) as i32,
        (ahead.y() / ways.tile) as i32,
    )];
    let now = facts::CityNow {
        map: &lays.town.street.ground.map,
        today: &lays.town.street.ground.today,
    };
    let roads = ThroughRoads::over(now, Mover::vehicle(0.0));
    let turns = Rc::new(Corners(Rc::clone(&lays.town.lattice), Default::default()));
    let ask = lays.ask(&row, at, Vec2::RIGHT, nowhere());
    let cut = WayOn::new(roads.clone(), Rc::new(ways), turns.clone());
    assert!(cut.next_leg(lays.stands(), &lays.may, &ask).is_empty());
    // Cut to under two tiles it is none either.
    let ways = FakeWays {
        trims_to: Some(at + Vec2::new(40.0, 0.0)),
        ..FakeWays::default()
    };
    let cut = WayOn::new(roads, Rc::new(ways), turns);
    assert!(cut.next_leg(lays.stands(), &lays.may, &ask).is_empty());
}

#[test]
fn a_slanted_piece_of_a_turn_is_not_taken_by_the_other_lane() {
    let start = Town::new();
    let up = start.lattice.streets(true);
    // It begins in a lane up the map, inside the box, with a body under the slant.
    let from = Vec2::new(
        CrowdLanes::lane_center(up, 2, CrowdLanes::road_lane(up, 1.0)),
        start.lane(),
    );
    let slant = [from, from + Vec2::new(4.0, 150.0)];
    let mut lays = Lays::in_a(Town::new());
    let tile = lays
        .town
        .street
        .ground
        .world_to_tile(from + Vec2::new(2.0, 75.0));
    let none = base::ShutLanes::new(&lays.town.lattice);
    (lays.town.street.ground.today).obstruct_body(facts::BodyOwner::Garbage(1), &[tile], &none);
    let row = of_the_road();
    assert_eq!(lays.legs().driven(lays.stands(), &row, &slant), slant);
}

/// What `ports::LaysLegs` lets an asker keep: an answer holds wherever she is on one side of the middle of the street.
#[test]
fn where_she_is_decides_only_the_turn_tried_first_by_her_side_of_the_street() {
    let behind = Town::new().past(2, 150.0);
    let lays = Lays::in_a(Town::with(|draft| {
        for off in [-2.0, -1.0, 0.0, 1.0, 2.0] {
            shut(draft, behind + Vec2::new(0.0, off * 32.0));
        }
    }));
    let at = lays.town.past(1, 60.0);
    let row = of_the_road();
    let middle = lays.town.lattice.streets(false).middle_px(1);
    let her = |along: f64, across: f64| Vec2::new(at.x() + along, middle + across);
    let leg = |her| lays.leg(&row, at, Vec2::RIGHT, her);
    let by = |her| {
        let ask = lays.ask(&row, at, Vec2::RIGHT, her);
        lays.legs()
            .leg_out_by(lays.stands(), &lays.may, &ask, Vec2::UP)
    };
    for side in [-1.0, 1.0] {
        let first = leg(her(0.0, side));
        assert!(first.len() > 2, "it turns: {first:?}");
        for along in [-2000.0, -90.0, 300.0, 2000.0] {
            for across in [1.0, 40.0, 1500.0] {
                let elsewhere = her(along, side * across);
                assert_eq!(leg(elsewhere), first, "{along} {across} {side}");
                assert_eq!(by(elsewhere), by(her(0.0, side)));
            }
        }
    }
    assert_ne!(leg(her(0.0, -1.0)), leg(her(0.0, 1.0)));
    assert_eq!(by(her(0.0, -1.0)), by(her(0.0, 1.0)));
}
