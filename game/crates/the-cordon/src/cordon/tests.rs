//! What a step of the whole cordon hands on and waits for, on the drawn park with everything round it a fake.

use super::*;
use crate::rig::Closing;
use crate::strung::{End, Pole, Ribbon};
use ports::{CordonCarries, CordonHandSeen, FakeUnit};

/// The cordon set out with everything needed taped, the second taper gone: it closes as soon as nothing holds it.
fn all_taped() -> Closing {
    let mut park = Closing::new();
    park.step();
    for stretch in &mut park.cordon.line.stretches {
        stretch.taped = stretch.needed;
    }
    park.cordon.officers[1].phase = Phase::Gone;
    let officer = &mut park.cordon.officers[0];
    officer.phase = Phase::Leaving;
    officer.path.clear();
    park
}

#[test]
fn the_last_gap_does_not_close_on_a_taper_inside_the_park_but_on_an_escort_or_one_gone() {
    let mut park = all_taped();
    let inside = park.area().center() + Vec2::new(50.0, 0.0);
    park.cordon.officers[0].at = inside;
    park.step();
    assert!(!park.cordon.is_closed());
    park.cordon.officers[0].at = park.area().position - Vec2::new(40.0, 40.0);
    park.step();
    assert!(park.cordon.is_closed());

    for escorts in [false, true] {
        let mut park = all_taped();
        park.cordon.officers[0].at = inside;
        if escorts {
            park.cordon.officers[0].job = Job::Escort;
        } else {
            park.cordon.officers[0].phase = Phase::Gone;
        }
        park.step();
        assert!(park.cordon.is_closed(), "{escorts}");
    }
}

fn ribbon(to: End, out: f64, sunk: f64, lies: bool, is_across: bool) -> Ribbon {
    Ribbon {
        from: Some(1),
        to,
        out,
        sunk,
        lies,
        is_across,
        ..Ribbon::default()
    }
}

#[test]
fn what_is_seen_of_the_loose_tape_and_a_falling_pole_is_as_the_officers_hold_it() {
    let mut park = Closing::new();
    park.step();
    // Each of the two holds his own tape.
    park.cordon.officers[1].ribbons.loose = ribbon(End::Hand, 0.25, 0.75, false, false);
    park.cordon.keep_what_is_seen();
    assert_eq!(park.cordon.seen().ribbons[0].to, CordonRibbonEnd::Hand(1));
    // The first taper is gone: the second is the first seen, and his tape's hand is number 0.
    park.cordon.officers[0].phase = Phase::Gone;
    let officer = &mut park.cordon.officers[1];
    officer.ribbons.loose = ribbon(End::Hand, 0.25, 0.75, false, false);
    officer.ribbons.pulled = ribbon(End::Pole(1), 0.5, 0.125, true, true);
    let from = CordonHandSeen {
        place: Vec2::new(1.0, 2.0),
        carries: CordonCarries {
            is_right: true,
            arm: 6,
        },
        way: 2,
        walked: None,
    };
    let pole = |fallen: f64, from: Option<CordonHandSeen>| Pole {
        place: Vec2::new(3.0, 4.0),
        falls_for: 0.2,
        fallen,
        from,
    };
    park.cordon.poles.0 = vec![
        pole(0.05, Some(from)),
        pole(1.0, Some(from)),
        pole(0.05, None),
    ];
    park.cordon.keep_what_is_seen();
    let seen = park.cordon.seen();
    let found: Vec<_> = seen
        .ribbons
        .iter()
        .map(|r| (r.from, r.to, r.out, r.sunk, r.lies, r.is_across))
        .collect();
    assert_eq!(
        found,
        [
            (1, CordonRibbonEnd::Hand(0), 0.25, 0.75, false, false),
            (1, CordonRibbonEnd::Pole(1), 0.5, 0.125, true, true),
        ]
    );
    let falls = seen.poles[0].falls.expect("still in the air");
    assert_eq!((falls.lasts, falls.since, falls.from), (0.2, 0.05, from));
    assert!(seen.poles[1].falls.is_none() && seen.poles[2].falls.is_none());
}

#[test]
fn the_loose_tape_runs_on_with_the_step_whichever_of_the_two_it_is() {
    let mut park = Closing::new();
    park.events.stand("busker", park.area().center());
    park.step();
    let escort = park
        .cordon
        .officers
        .iter()
        .position(|o| o.job == Job::Escort)
        .expect("an escort");
    let officer = &mut park.cordon.officers[escort];
    officer.phase = Phase::Waiting;
    officer.wait = 100.0;
    for ribbon in [&mut officer.ribbons.loose, &mut officer.ribbons.pulled] {
        ribbon.runs = true;
        ribbon.from = Some(0);
        ribbon.to = End::Hand;
    }
    park.step();
    let ribbons = &park.cordon.officers[escort].ribbons;
    assert!(ribbons.loose.out > 0.0 && ribbons.pulled.out > 0.0);
}

#[test]
fn nobody_is_left_to_come_out_of_a_park_with_nobody_in_it_and_somebody_is_while_an_escort_waits() {
    let mut park = Closing::new();
    park.step();
    assert!(park.cordon.is_empty_of_people());
    let mut park = Closing::new();
    park.events.stand("busker", park.area().center());
    park.step();
    assert!(!park.cordon.is_empty_of_people());
}

#[test]
fn what_is_drawn_over_the_park_is_shut_on_the_days_ground_and_what_waits_for_her_walk_is_handed_on_once()
 {
    let mut park = Closing::new();
    let lattice = std::rc::Rc::new(park.city.map.lattice().clone());
    let rows = rows::EventCatalogue::new(&rows::EventCatalogue::shipped_charger_timing(), &lattice);
    let handed = rows
        .all()
        .iter()
        .find(|row| row.is_handed_to_her_walk())
        .expect("such a row")
        .clone();
    let busker = rows.by_id("busker").expect("a row");
    let plan = |row, at| (ports::LocationId(0), facts::EventPlan::new(row, at, &[]));
    let area = park.area();
    let far = Rect::at(Vec2::new(0.0, 0.0), Vec2::new(32.0, 32.0));
    let unit = |ground, plans| FakeUnit {
        ground,
        work: 0,
        done: 0,
        plans,
        is_drawn: false,
    };
    // A book with the one place the units' plans are recorded on.
    park.lent.book.places = vec![(
        facts::Location::new(
            None,
            0,
            base::CellRect::new(0, 0, 1, 1),
            Vec2::ZERO,
            rows::PlacementView::OffTheRoute,
            true,
            facts::LocationKind::Alley,
            base::CellRect::new(0, 0, 1, 1),
        ),
        None,
    )];
    park.lent.draw.units = vec![
        unit(
            area,
            vec![
                plan(&handed, Vec2::INF),
                plan(&busker, area.center()),
                plan(&busker, Vec2::INF),
            ],
        ),
        unit(far, vec![plan(&busker, far.center())]),
    ];
    park.step();
    assert!(park.lent.draw.units[0].is_drawn && !park.lent.draw.units[1].is_drawn);
    assert_eq!(
        park.lent.reach.laid.len(),
        3,
        "the day's ground hears of all"
    );
    let owed = park.cordon.take_what_her_walk_is_owed();
    assert_eq!(owed.len(), 1);
    assert!(park.cordon.take_what_her_walk_is_owed().is_empty());
}

#[test]
fn each_officer_out_is_a_body_on_the_days_moves_that_stands_where_he_stands() {
    let mut park = Closing::new();
    park.steps(1.0);
    for officer in &park.cordon.officers {
        let id = officer.on_the_list.expect("out");
        let the_move = park.moves.proposed.the_move(id).expect("on the list");
        assert_eq!(the_move.stands_at(), officer.trail.stands_at());
        let radius = the_move.body_radius();
        assert!(radius > 8.0 && radius < 20.0, "as wide as a man: {radius}");
    }
    assert_eq!(park.moves.proposed.size(), 2);
}

#[test]
fn an_officer_is_hidden_only_where_the_whole_of_his_figure_is_out_of_sight() {
    let mut park = Closing::new();
    park.step();
    let drawn = park.starts.drawn.get();
    assert!(drawn.has_point(Vec2::new(0.0, -20.0)), "{drawn:?}");
    assert!(drawn.size.x() > 8.0);
}
