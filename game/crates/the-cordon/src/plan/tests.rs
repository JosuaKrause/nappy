//! Which stretch the last gap is.

use super::*;
use crate::rig::{Closing, PARK};
use base::Rect;
use facts::{CityNow, EventPlan, WorldMap};
use ports::SeenGround;
use std::rc::Rc;

/// The gap of a cordon set out with her at the park's middle, after `lay` has put down what it puts.
fn gap(lay: impl FnOnce(&mut Closing)) -> Vec2 {
    let mut park = Closing::new();
    park.her.place = park.area().center() + Vec2::new(0.0, -100.0);
    lay(&mut park);
    park.step();
    park.cordon.last_gap
}

/// A barricade a tile out from `gap`, across the line from the park's middle.
fn barricade_beyond(park: &mut Closing, gap: Vec2) -> facts::PlanId {
    let lattice = Rc::new(park.city.map.lattice().clone());
    let rows = rows::EventCatalogue::new(&rows::EventCatalogue::shipped_charger_timing(), &lattice);
    let row = rows.by_id("barricade").expect("a row");
    park.plans
        .add(EventPlan::new(&row, gap - Vec2::new(0.0, 44.0), &[]))
}

#[test]
fn the_gap_is_never_one_with_a_body_outside_it_until_that_body_is_spent() {
    let open = gap(|_| {});
    let moved = gap(|park| {
        barricade_beyond(park, open);
    });
    assert!(moved.distance_to(open) > 32.0, "{open:?} {moved:?}");
    let spent = gap(|park| {
        let id = barricade_beyond(park, open);
        park.plans.today_mut(id).spend();
    });
    assert_eq!(spent, open);
}

/// The same body a step inside the park is one the cordon walks out or takes away.
#[test]
fn a_body_inside_the_park_beside_the_gap_does_not_move_it() {
    let open = gap(|_| {});
    let beside = gap(|park| {
        let inside = open + Vec2::new(0.0, 4.0);
        assert!(park.area().has_point(inside), "{inside:?}");
        barricade_beyond(park, inside + Vec2::new(0.0, 44.0));
    });
    assert_eq!(beside, open);
}

#[test]
fn the_gap_opens_onto_ground_that_reaches_home_under_what_the_day_has_shut() {
    let open = gap(|_| {});
    // The sidewalk the whole way along outside that side is shut by the day.
    let moved = gap(|park| {
        let area = park.city.map.calm_area_rect(park.block);
        let shut: Vec<base::Cell> = (-3..area.size.x + 3)
            .flat_map(|x| [-1, -2, -3].map(|y| area.position + base::Cell::new(x, y)))
            .collect();
        park.go_up_on_a_day_that_shuts(&shut);
    });
    assert!(open.y() < moved.y(), "{open:?} {moved:?}");
}

/// Where the officers' walk in starts in these cases.
const START: Vec2 = Vec2::new(10000.0, 10000.0);

/// A taper who walks `walk_in` px east, then tapes `stretches` on a round that goes `round` px south.
fn taper(walk_in: f64, stretches: usize, round: f64) -> Officer {
    let mut officer = Officer::new(Job::Tape, START, true);
    let edge = START + Vec2::new(walk_in, 0.0);
    officer.path = vec![edge];
    officer.stretches = vec![0; stretches];
    officer.legs = vec![vec![edge + Vec2::new(0.0, round)]];
    officer
}

/// A picture that shows the ground from `from` to `to` of [`START`].
fn view(from: (f64, f64), to: (f64, f64)) -> Rect {
    let corner = START + Vec2::new(from.0, from.1);
    Rect::at(corner, START + Vec2::new(to.0, to.1) - corner)
}

/// The deadline of `officers`, with the picture `seen` and her `from_gap` px from the last gap.
fn deadline(officers: Vec<Officer>, seen: Rect, from_gap: f64) -> (f64, bool) {
    let mut park = Closing::new();
    park.starts.view.set(seen);
    let nothing = SeenGround {
        picture: Rect::default(),
        margin: 0.0,
        covered: None,
    };
    let read = Read {
        world: &park.city,
        city: CityNow {
            map: &park.city.map,
            today: &park.city.today,
        },
        ways: &park.ways,
        starts: &park.starts,
        view: &nothing,
        drawing: Rect::default(),
        block: PARK,
    };
    park.cordon.officers = officers;
    park.cordon.last_gap = START;
    park.cordon
        .time_the_close(&read, START + Vec2::new(0.0, from_gap));
    let plain = park
        .cordon
        .notes
        .iter()
        .any(|line| line.contains("plain clock"));
    (park.cordon.deadline, plain)
}

/// Her walk to the gap of this many px takes 20 s, so she wants 22 s from her first sight of an officer.
const FAR: f64 = 20.0 * tuning::WALK_SPEED;

fn close_to(found: f64, wanted: f64) {
    assert!((found - wanted).abs() < 0.02, "{found} {wanted}");
}

#[test]
fn unseen_it_closes_on_the_plain_clock_or_no_faster_than_the_stretches_take() {
    let none = Rect::default();
    let (short, plain) = deadline(vec![taper(160.0, 10, 0.0)], none, 0.0);
    close_to(short, CLOSING_SECONDS);
    assert!(plain);
    // 20 s of walking in and ten stretches of 0.3 s.
    close_to(deadline(vec![taper(1600.0, 10, 0.0)], none, 0.0).0, 23.0);
    close_to(deadline(vec![taper(1600.0, 100, 0.0)], none, FAR).0, 50.0);
}

#[test]
fn it_waits_until_she_could_walk_to_the_gap_from_the_first_sight_of_the_first_officer() {
    let seen = view((800.0, -10.0), (2000.0, 110.0));
    let (found, plain) = deadline(vec![taper(1600.0, 10, 0.0)], seen, FAR);
    close_to(found, 10.0 + 22.0);
    assert!(!plain);
    // With the gap at her feet the taping's own time is the longer.
    close_to(deadline(vec![taper(1600.0, 10, 0.0)], seen, 0.0).0, 23.0);
    // The officer who is seen first counts, whichever he is: one walks 800 px to the picture, one 400.
    for first_is_early in [false, true] {
        let late = taper(1600.0, 10, 0.0);
        let mut early = taper(1600.0, 10, 0.0);
        early.at += Vec2::new(400.0, 0.0);
        early.path[0] += Vec2::new(400.0, 0.0);
        let officers = if first_is_early {
            vec![early, late]
        } else {
            vec![late, early]
        };
        close_to(deadline(officers, seen, FAR).0, 5.0 + 22.0);
    }
    // Sight is asked every few px: a picture 8 px wide is not stepped over.
    let slit = view((101.0, -10.0), (109.0, 10.0));
    close_to(
        deadline(vec![taper(1600.0, 1, 0.0)], slit, FAR).0,
        1.3 + 22.0,
    );
}

#[test]
fn seen_only_on_his_round_the_rest_of_it_holds_her_walk_and_seen_only_at_its_end_it_counts_for_nothing()
 {
    let half = view((1590.0, 800.0), (1610.0, 1700.0));
    let (found, plain) = deadline(vec![taper(1600.0, 10, 1600.0)], half, FAR);
    close_to(found, 20.0 + 22.0 * 2.0);
    assert!(!plain);
    let end = view((1599.0, 1599.0), (1601.0, 1601.0));
    let (found, plain) = deadline(vec![taper(1600.0, 10, 1600.0)], end, FAR);
    close_to(found, 23.0);
    assert!(plain);
}

#[test]
fn an_escort_does_not_move_the_close() {
    let mut escort = taper(1600.0, 10, 0.0);
    escort.job = Job::Escort;
    let (found, _) = deadline(vec![escort], view((0.0, -10.0), (2000.0, 10.0)), FAR);
    close_to(found, CLOSING_SECONDS);
}

#[test]
fn an_officer_comes_from_the_nearer_way_out_of_sight_and_from_far_along_where_neither_is() {
    let park = Closing::new();
    let area = park.area();
    let door = Vec2::new(area.center().x(), area.position.y() + 8.0);
    let kerb =
        door + Cell::UP.to_vec2() * park.city.grid().size_beyond(area_tiles(&park), Cell::UP);
    let nothing = SeenGround {
        picture: Rect::default(),
        margin: 0.0,
        covered: None,
    };
    let spawn = |from: f64, to: f64| {
        let shown = Rect::at(kerb + Vec2::new(from, -10.0), Vec2::new(to - from, 20.0));
        park.starts.view.set(shown);
        let read = Read {
            world: &park.city,
            city: CityNow {
                map: &park.city.map,
                today: &park.city.today,
            },
            ways: &park.ways,
            starts: &park.starts,
            view: &nothing,
            drawing: Rect::default(),
            block: PARK,
        };
        let mut cordon = park.cordon.clone();
        cordon.park = area_tiles(&park);
        cordon.spawn_out_of_sight(&read, door, Cell::UP).0 - kerb
    };
    assert_eq!(spawn(-40.0, 200.0), Vec2::new(-48.0, 0.0));
    assert_eq!(spawn(-200.0, 40.0), Vec2::new(48.0, 0.0));
    assert_eq!(spawn(-5000.0, 5000.0), Vec2::new(16.0 * 80.0, 0.0));
}

fn area_tiles(park: &Closing) -> base::CellRect {
    park.city.map.calm_area_rect(PARK)
}

/// The day shuts these rows of tiles outside the park, counted out from its edge, on every side but the north one.
fn shut_but_the_north(park: &Closing) -> Vec<Cell> {
    let area = area_tiles(park);
    let around = area.grow(3).cells();
    around
        .filter(|tile| !area.has_cell(*tile) && tile.y >= area.position.y)
        .collect()
}

#[test]
fn a_gap_that_leads_home_past_a_body_comes_before_a_clear_one_that_leads_nowhere() {
    let mut park = Closing::new();
    let area = park.area();
    // She stands nearest the south side, whose ground is clear and shut in.
    park.her.place = area.center() + Vec2::new(0.0, 100.0);
    let mut x = area.position.x() + 16.0;
    while x < area.end().x() {
        barricade_beyond(&mut park, Vec2::new(x, area.position.y()));
        x += 32.0;
    }
    let shut = shut_but_the_north(&park);
    park.go_up_on_a_day_that_shuts(&shut);
    park.step();
    let gap = park.cordon.last_gap;
    assert!(
        gap.y() < area.position.y() + 16.0,
        "{gap:?} is on the north side"
    );
    let said = park.notes.join("\n");
    assert!(
        said.contains("reaches home: true, clear of bodies and fields: false"),
        "{said}"
    );
}

#[test]
fn the_very_tile_the_way_out_steps_onto_leads_home() {
    let open = gap(|_| {});
    let mut stepped_onto = Cell::ZERO;
    let moved = gap(|park| {
        let tile = park.city.world_to_tile(open);
        // Beside it the sidewalk stays open on both sides.
        stepped_onto = Cell::new(tile.x, area_tiles(park).position.y - 1);
        park.go_up_on_a_day_that_shuts(&[stepped_onto]);
    });
    assert_ne!(open, moved);
    let park = Closing::new();
    assert_ne!(
        park.city.world_to_tile(moved).x,
        stepped_onto.x,
        "{moved:?}"
    );
}

#[test]
fn the_round_ends_off_the_park_where_a_taper_had_only_its_own_edge_to_walk() {
    let mut park = Closing::new();
    park.her.place = park.area().center() + Vec2::new(0.0, -100.0);
    let area = area_tiles(&park);
    // The whole street before the north side is shut: he walks on the park's own edge row there.
    for x in -5..area.size.x + 5 {
        for y in 1..=5 {
            park.shut(area.position + Cell::new(x, -y));
        }
    }
    park.step();
    let mut walks_on_the_park = false;
    for officer in &park.cordon.officers {
        let round = ParkCordon::round_path(officer);
        let end = park.city.world_to_tile(*round.last().expect("a round"));
        assert!(!area.has_cell(end), "{end:?} is in the park");
        walks_on_the_park |= round
            .iter()
            .any(|&p| area.has_cell(park.city.world_to_tile(p)));
    }
    assert!(walks_on_the_park, "else the case is another");
}
