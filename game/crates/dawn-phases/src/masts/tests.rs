use super::{hold_the_walls_places, stand_the_masts};
use crate::hand::{Day, her_street, location};
use crate::{Given, Made, SILENCED_MAST};
use base::{Cell, CellRect, Vec2};
use facts::{ClosureKind, EventPlan, HeldFor, LocationKind, MastSite, RoadClosure, Scar, WorldMap};
use rows::PlacementView;

const PHASE: [fn(&Given<'_>, &mut Made); 1] = [stand_the_masts];
/// The first street's two ends, where the two sites of these tests stand.
const WEST: Cell = Cell::new(40, 16);
const EAST: Cell = Cell::new(120, 16);

/// Day `number` with a mast's site at each of the two tiles.
fn with_two_sites(number: i64) -> Day {
    let mut day = Day::new(number);
    let site = |id: &str, tile| MastSite {
        id: id.to_owned(),
        foot: day.middle_of(tile),
    };
    day.sites = vec![site("mast_0", WEST), site("mast_1", EAST)];
    day
}

/// Each mast planned, by its id, with whether it is silent.
fn masts(day: &Day) -> Vec<(String, String, bool)> {
    let made = day.after(&PHASE);
    let plans = made.events().placements().iter();
    plans
        .map(|plan| {
            let id = plan.mast_id().to_owned();
            (plan.row_id(), id, plan.is_silent_from_dawn())
        })
        .collect()
}

fn mast_ids(day: &Day) -> Vec<String> {
    masts(day).into_iter().map(|(_, id, _)| id).collect()
}

#[test]
fn a_mast_stands_at_each_site_from_the_first_day_of_the_masts_and_none_before() {
    assert!(masts(&with_two_sites(4)).is_empty());
    let day = with_two_sites(5);
    assert_eq!(mast_ids(&day), ["mast_0", "mast_1"]);
    let planned = day.after(&PHASE);
    let mut plans = planned.events().placements().iter();
    assert!(
        plans.all(|plan| !plan.counts_against_the_line()),
        "a mast takes no line from her"
    );
    let made = day.after(&PHASE);
    let feet: Vec<Vec2> = made
        .events()
        .placements()
        .iter()
        .map(EventPlan::placed_at)
        .collect();
    assert_eq!(feet, [day.middle_of(WEST), day.middle_of(EAST)]);
}

#[test]
fn on_the_curfews_day_each_mast_announces_it_too() {
    let on_day_six = masts(&with_two_sites(6));
    let announced: Vec<&str> = on_day_six
        .iter()
        .filter(|(row, _, _)| row == "curfew_announce")
        .map(|(_, id, _)| id.as_str())
        .collect();
    assert_eq!(announced, ["mast_0", "mast_1"]);
    assert_eq!(on_day_six.len(), 4);
    assert_eq!(masts(&with_two_sites(7)).len(), 2);
}

#[test]
fn a_site_on_a_closed_street_gives_way_for_the_day() {
    let mut day = with_two_sites(5);
    let tile = day.now().world_to_tile(day.sites[1].foot);
    let shut = day.map.street_network().segment_containing(tile);
    let shut = *shut.expect("the site is on a street");
    let closure = RoadClosure::of_a_street(ClosureKind::Roadworks, shut);
    day.today.close_streets(&day.map, &[closure], &[]);
    assert_eq!(mast_ids(&day), ["mast_0"]);
}

#[test]
fn a_site_on_a_street_the_day_holds_gives_way() {
    let mut day = with_two_sites(5);
    let tile = day.now().world_to_tile(day.sites[0].foot);
    let held = day.map.street_network().segment_containing(tile);
    let held = held.expect("the site is on a street").key();
    day.today.hold_segment(held, HeldFor::Wall);
    assert_eq!(mast_ids(&day), ["mast_1"]);
}

#[test]
fn a_site_on_the_home_block_gives_way() {
    let mut day = with_two_sites(5);
    let home = day.map.lot_rect(Cell::ZERO);
    day.sites[0].foot = day.middle_of(home.position);
    assert_eq!(mast_ids(&day), ["mast_1"]);
}

#[test]
fn a_site_whose_field_would_reach_a_door_gives_way() {
    let mut day = with_two_sites(9);
    let mast = day.rows.mast().expect("the catalogue has the masts' row");
    let reach = day.rows.heated(&mast, 0).field_reach();
    let limit = base::tuning::CHECKPOINT_EVENT_GAP + reach;
    let beside = day.sites[0].foot + Vec2::new(0.0, limit - 2.0);
    day.doors = vec![beside];
    assert_eq!(mast_ids(&day), ["mast_1"]);
    day.doors = vec![day.sites[0].foot + Vec2::new(0.0, limit + 2.0)];
    assert_eq!(mast_ids(&day), ["mast_0", "mast_1"]);
}

#[test]
fn a_vehicle_parked_on_a_site_takes_it() {
    let mut day = with_two_sites(5);
    let mut truck = day.plan("moving_van", day.sites[1].foot);
    truck.stand_as_a_seal();
    day.standing = vec![truck];
    assert_eq!(mast_ids(&day), ["mast_0"]);
}

#[test]
fn a_mast_she_silenced_stands_silent_from_the_next_day_on() {
    let mut day = with_two_sites(8);
    let foot = day.sites[1].foot;
    let near = foot + Vec2::new(20.0, 0.0);
    let scar = |since_day| Scar {
        id: SILENCED_MAST.to_owned(),
        position: near,
        since_day,
    };
    day.scars = vec![scar(7)];
    let silent: Vec<bool> = masts(&day).into_iter().map(|mast| mast.2).collect();
    assert_eq!(silent, [false, true]);
    day.scars = vec![scar(8)];
    assert!(masts(&day).iter().all(|mast| !mast.2), "not the same day");
}

#[test]
fn a_mast_put_up_for_her_task_and_silenced_stands_on_with_no_site() {
    let mut day = with_two_sites(12);
    let foot = day.middle_of(Cell::new(80, 50));
    day.scars = vec![Scar {
        id: SILENCED_MAST.to_owned(),
        position: foot,
        since_day: 11,
    }];
    let found = masts(&day);
    assert_eq!(found.len(), 3);
    assert_eq!(found[0].1, rows::event_rules::added_mast_id(foot));
    assert!(found[0].2 && !found[1].2 && !found[2].2);
}

#[test]
fn a_mast_holds_its_place_so_nothing_is_drawn_on_it() {
    let mut day = with_two_sites(5);
    let at = |tile: Cell| CellRect::at(tile - Cell::new(2, 2), Cell::new(5, 5));
    let place = |tile| {
        location(
            Some(her_street()),
            LocationKind::Sidewalk,
            PlacementView::OnTheRoute,
            at(tile),
        )
    };
    day.book([place(WEST), place(Cell::new(80, 40))]);
    let made = day.after(&PHASE);
    let ids = made.book().all();
    assert!(made.book().held_by(ids[0]).is_some());
    assert!(made.book().held_by(ids[1]).is_none());
}

#[test]
fn the_walls_bodies_hold_their_places_and_a_seals_bodies_none() {
    let mut day = Day::new(9);
    let mut wall = day.plan("busker", day.middle_of(WEST));
    wall.stand_in_the_wall();
    let mut seal = day.plan("busker", day.middle_of(EAST));
    seal.stand_as_a_seal();
    day.standing = vec![wall, seal];
    let place = |tile: Cell| {
        location(
            None,
            LocationKind::Junction,
            PlacementView::OffTheRoute,
            CellRect::at(tile, Cell::new(1, 1)),
        )
    };
    day.book([place(WEST), place(EAST)]);
    let made = day.after(&[hold_the_walls_places]);
    let ids = made.book().all();
    let walls: Vec<bool> = ids
        .iter()
        .map(|id| made.book().get(*id).expect("a place").is_the_walls())
        .collect();
    assert_eq!(walls, [true, false]);
}

/// A mast put up for her task has no site to give way elsewhere: where a body stands on its foot it is not stood.
#[test]
fn an_added_mast_gives_way_to_what_stands_on_its_foot() {
    let mut day = with_two_sites(12);
    let foot = day.middle_of(Cell::new(80, 50));
    day.scars = vec![Scar {
        id: SILENCED_MAST.to_owned(),
        position: foot,
        since_day: 11,
    }];
    day.standing = vec![day.plan("delivery_van", foot)];
    assert_eq!(mast_ids(&day), ["mast_0", "mast_1"]);
}
