//! What of the ground is taken, on a recorded city with plans of its own. Carries `test_taken_ground.gd` and
//! `test_closed_street_garbage.gd` (ground kept free, which a closed street's barriers are).

use super::*;
use crate::fixtures::tests::recorded;
use base::{Cell, StreetLattice};
use facts::WorldMap;
use ports::FakePlans;
use rows::EventCatalogue;
use rows::fixture::Kind as FixtureKind;
use std::rc::Rc;

/// The ground asked on the city as it is laid, whose marks are the map's own.
pub(crate) fn on<'a>(city: CityNow<'a>, plans: &'a dyn PlansNow) -> Asked<'a> {
    Asked {
        city,
        plans,
        marks: city.map.chalk_marks(),
    }
}

/// Somewhere in the middle of the city where nothing stands, and the ground of a market stall there.
fn a_free_place(city: CityNow<'_>, taken: &TakenGround) -> (Vec2, Rect) {
    let size = city.map.size_in_tiles();
    let none = AtDawn(&[]);
    (size.y / 2..size.y)
        .flat_map(|y| (size.x / 2..size.x).map(move |x| Cell::new(x, y)))
        .map(|tile| {
            let at = city.tile_to_world(tile);
            (
                at,
                Rect::at(at - Vec2::new(8.0, 8.0), Vec2::new(16.0, 16.0)),
            )
        })
        .find(|&(_, ground)| {
            taken.is_free(on(city, &none), ground)
                && taken.lets_a_body_stand(on(city, &none), &[ground], ground)
        })
        .expect("a city has free ground")
}

fn a_stall(lattice: &StreetLattice, at: Vec2) -> EventPlan {
    let rows = EventCatalogue::new(
        &EventCatalogue::shipped_charger_timing(),
        &Rc::new(lattice.clone()),
    );
    let row = rows.by_id("market_stall").expect("a row of the catalogue");
    EventPlan::new(&row, at, &[])
}

#[test]
fn ground_is_taken_by_what_is_kept_and_by_a_plan_until_it_is_spent() {
    let (map, draft) = recorded(4242, false);
    let city = CityNow {
        map: &map,
        today: draft.so_far().today,
    };
    let bare = TakenGround::new(&[], &[], &[]);
    let (at, ground) = a_free_place(city, &bare);
    let none = AtDawn(&[]);
    let beside = Rect::at(
        at + Vec2::new(8.0 + CLEAR - 1.0, -8.0),
        Vec2::new(4.0, 16.0),
    );

    let kept = TakenGround::new(&[], &[beside], &[]);
    assert!(
        !kept.is_free(on(city, &none), ground),
        "kept free, with room round it"
    );

    let open = TakenGround::new(&[], &[], &[beside]);
    assert!(
        open.is_free(on(city, &none), ground),
        "kept open only for a body"
    );
    assert!(!open.lets_a_body_stand(on(city, &none), &[ground], ground));

    let plans = [a_stall(map.lattice(), at)];
    let dawn = TakenGround::new(&plans, &[], &[]);
    assert!(!dawn.is_free(on(city, &AtDawn(&plans)), ground));
    assert!(!dawn.lets_a_body_stand(on(city, &AtDawn(&plans)), &[ground], ground));

    let mut walked = FakePlans::default();
    let id = walked.add(plans[0].clone());
    let mut later = TakenGround::new(&[], &[], &[]);
    later.add(WhatComesToStand::Plan(id), &plans[0]);
    assert!(!later.is_free(on(city, &AsWalked(&walked)), ground));
    walked.today_mut(id).spend();
    assert!(later.is_free(on(city, &AsWalked(&walked)), ground), "spent");
    assert!(later.lets_a_body_stand(on(city, &AsWalked(&walked)), &[ground], ground));

    let mut no_plan = TakenGround::new(&[], &[], &[]);
    no_plan.add(WhatComesToStand::WithNoPlan(&plans[0]), &plans[0]);
    assert!(!no_plan.is_free(on(city, &none), ground));
}

#[test]
fn a_body_keeps_off_the_way_of_somebody_who_walks() {
    let (map, draft) = recorded(4242, false);
    let city = CityNow {
        map: &map,
        today: draft.so_far().today,
    };
    let (at, ground) = a_free_place(city, &TakenGround::new(&[], &[], &[]));
    let rows = EventCatalogue::new(
        &EventCatalogue::shipped_charger_timing(),
        &Rc::new(map.lattice().clone()),
    );
    let row = rows.by_id("dog_walker").expect("a row of the catalogue");
    let start = at - Vec2::new(200.0, 0.0);
    let plans = [EventPlan::new(
        &row,
        start,
        &[start, at + Vec2::new(200.0, 0.0)],
    )];
    let dawn = TakenGround::new(&plans, &[], &[]);
    assert!(
        dawn.is_free(on(city, &AtDawn(&plans)), ground),
        "he only passes"
    );
    assert!(!dawn.lets_a_body_stand(on(city, &AtDawn(&plans)), &[ground], ground));
}

/// The ground round a lamp's foot and in a tree's pit is taken, with room round it; a tree takes its pit and no more, so
/// that things stand under it.
#[test]
fn a_fixture_takes_its_foot_and_a_street_tree_its_pit() {
    let (map, draft) = recorded(4242, false);
    let city = CityNow {
        map: &map,
        today: draft.so_far().today,
    };
    let bare = TakenGround::new(&[], &[], &[]);
    let none = AtDawn(&[]);
    let small = |at: Vec2| Rect::at(at - Vec2::new(1.0, 1.0), Vec2::new(2.0, 2.0));
    let free = |at: Vec2| bare.is_free(on(city, &none), small(at));
    for lamp in map.fixtures().of_kind(FixtureKind::StreetLamp) {
        assert!(!free(lamp.place()), "{:?}", lamp.place());
    }
    let trees = map.fixtures().of_kind(FixtureKind::StreetTree);
    assert!(!trees.is_empty());
    let mut beside = 0;
    for tree in trees {
        assert!(!free(tree.place()));
        let ways = [Vec2::RIGHT, Vec2::LEFT, Vec2::UP, Vec2::DOWN];
        beside += ways
            .iter()
            .filter(|&&way| free(tree.place() + way * 26.0))
            .count();
    }
    assert!(beside > 0, "beside the pit and under the tree");
}
