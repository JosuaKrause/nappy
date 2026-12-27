//! A run across her path, on open ground all round her: the fake way-finder cuts it at a shut tile.

use super::*;
use crate::sent_to_her::testing::{Starts, StraightOn, Street, at, crossroads, open_ground};
use facts::EventPlan;
use ports::DaysPlans;

/// Sends a cat across her path as she walks right, with a tile shut so many tiles above (below, where negative) the
/// place the run crosses her line. Returns the way, where it crosses and how near it may start.
fn run(street: &mut Street, shut: &[i32]) -> (Option<Sited>, Vec2, f64) {
    let row = street.row("cat_dash");
    let her = street.her.place;
    let crosses = her + Vec2::RIGHT * row.ahead_of_player_lead();
    let column = (crosses.x() / TILE).floor() as i32;
    street.ways.shut = shut.iter().map(|k| Cell::new(column, 30 - k)).collect();
    let (queue, ways) = (&mut Queue::default(), ClearWays::of_the_day(&street.plans));
    let found = find(&row, her, Vec2::RIGHT, queue, &ways, &street.around());
    (found, crosses, row.nearest_crouch())
}

#[test]
fn a_run_starts_no_nearer_her_line_than_its_row_crouches() {
    let mut street = open_ground();
    // Two tiles away on both sides leaves a run of 40 px or so each way, which is under its crouch.
    let (found, _, nearest) = run(&mut street, &[2, -2]);
    assert!(nearest > 3.0 * TILE);
    assert_eq!(found, None);
    for (shut, side) in [(2, 1.0), (-2, -1.0)] {
        let (found, crosses, nearest) = run(&mut street, &[shut]);
        let way = found.expect("the other side has room");
        let start = way.path[0];
        assert!((start.y() - crosses.y()) * side >= nearest, "{start:?}");
        assert_eq!(way.crosses_at, Some(crosses));
    }
}

#[test]
fn a_way_past_a_door_of_the_day_is_not_taken() {
    let mut street = open_ground();
    let (open, crosses, _) = run(&mut street, &[]);
    assert!(open.is_some());
    let hut = street.row("checkpoint_hut");
    let id = street.plans.add(EventPlan::new(&hut, crosses, &[]));
    street.plans.plan_mut(id).stand_as_a_door();
    assert_eq!(run(&mut street, &[]).0, None);
    assert_eq!(at(Cell::new(10, 30)), street.her.place);
}

/// The one who charges at her stands there at once, and is never made inside something.
#[test]
fn a_dog_is_not_sited_in_something_solid() {
    let mut street = open_ground();
    let dog = street.row("charging_dog");
    let her = street.her.place;
    let place = |street: &mut Street| {
        let (queue, ways) = (&mut Queue::default(), ClearWays::default());
        find(&dog, her, Vec2::RIGHT, queue, &ways, &street.around()).map(|sited| sited.path[0])
    };
    let there = place(&mut street).expect("open ground");
    assert!(there.x() > her.x() + tuning::VIEW_HALF_EXTENT.x());
    street.ways.shut = vec![(there / TILE).floor().to_cell()];
    assert_eq!(place(&mut street), None);
}

#[test]
fn a_run_that_would_leave_the_map_is_not_made() {
    let mut street = open_ground();
    let bottom = facts::WorldMap::world_size(&street.ground).y();
    for (down, comes) in [(140.0, false), (1000.0, true), (bottom - 140.0, false)] {
        street.her.place = Vec2::new(336.0, down);
        let row_def = street.row("cat_dash");
        let her = street.her.place;
        let (queue, ways) = (&mut Queue::default(), ClearWays::default());
        let found = find(&row_def, her, Vec2::RIGHT, queue, &ways, &street.around());
        assert_eq!(found.is_some(), comes, "{down} px down");
    }
}

#[test]
fn a_run_comes_from_either_side_of_her() {
    let mut street = open_ground();
    let cat = street.row("cat_dash");
    let her = street.her.place;
    let (queue, ways) = (&mut Queue::default(), ClearWays::default());
    let from_above = (0..40).filter(|_| {
        let found = find(&cat, her, Vec2::RIGHT, queue, &ways, &street.around());
        found.expect("open ground").path[0].y() < her.y()
    });
    let count = from_above.count();
    assert!((8..=32).contains(&count), "{count} of 40 from above");
}

// What comes at her on foot.

/// The rider's way with her walking `heading` down the crossroads' sidewalk, with a door of the day so far ahead of her.
fn rides(street: &mut Street, heading: Vec2, door: Option<f64>) -> Option<Vec<Vec2>> {
    let rider = street.row("cyclist");
    let her = street.her.place;
    if let Some(ahead) = door {
        let id = street.plan("checkpoint_hut", her + Vec2::RIGHT * ahead);
        street.plans.plan_mut(id).stand_as_a_door();
    }
    let ways = ClearWays::of_the_day(&street.plans);
    // The hut's own field is left out of it, so that the doors alone are asked.
    street.plans = ports::FakePlans::default();
    let starts = Starts::but_where(|_, _| false);
    let mut around = street.around();
    around.starts = &starts;
    let queue = &mut Queue::default();
    find(&rider, her, heading, queue, &ways, &around).map(|sited| sited.path)
}

#[test]
fn he_comes_straight_down_her_street_though_she_walks_it_aslant() {
    let mut street = crossroads(false);
    let her = street.her.place;
    let path = rides(&mut street, Vec2::new(0.9, 0.3).normalized(), None).expect("open");
    assert_eq!((path[0].y(), path[1].y()), (her.y(), her.y()));
    assert!(path[0].x() > her.x() && path[1].x() < her.x());
}

/// He keeps off a door wherever she has walked by the time his badge is over, and not only from here.
#[test]
fn a_rider_she_would_walk_into_a_doors_ground_is_not_sent() {
    let mut street = crossroads(false);
    let her = street.her.place;
    let start = rides(&mut street, Vec2::RIGHT, None).expect("open")[0].x() - her.x();
    // Just clear of the way he has now, and not of the ones a little farther on.
    let clear = start + tuning::CHECKPOINT_EVENT_GAP + street.row("cyclist").field_reach() + 10.0;
    for (door, comes) in [(clear, false), (3000.0, true)] {
        let mut street = crossroads(false);
        let path = rides(&mut street, Vec2::RIGHT, Some(door));
        assert_eq!(path.is_some(), comes, "a door {door} px ahead");
    }
}

#[test]
fn he_rides_no_farther_than_the_first_thing_in_his_way() {
    let mut street = crossroads(false);
    let her = street.her.place;
    let shut = her - Vec2::RIGHT * 200.0;
    street.ways.trims_to = Some(shut);
    let path = rides(&mut street, Vec2::RIGHT, None).expect("up to there");
    assert_eq!(path[1], shut);
}

/// A run that something cuts short still meets her in the middle: it waits the longer, and goes as far on the other side.
/// One that cannot wait is not sent on a run that was cut.
#[test]
fn a_run_cut_short_waits_for_as_long_as_it_would_have_run() {
    let mut street = open_ground();
    let whole = street.ground.map.lattice().widest_street_px();
    let (_, crosses, _) = run(&mut street, &[]);
    street.ways.trims_to = Some(crosses + Vec2::UP * 240.0);
    let (cut, ..) = run(&mut street, &[]);
    let cut = cut.expect("room enough to crouch");
    let ran = cut.path[0].distance_to(crosses);
    assert!(ran < whole - TILE);
    let speed = street.row("cat_dash").speed();
    assert!((cut.holds_longer - (whole - ran) / speed).abs() < 1e-6);
    let to = cut.path[1];
    assert!(
        (to - crosses).dot(cut.path[0] - crosses) < 0.0,
        "over her line"
    );
    assert!((to.distance_to(crosses) - ran).abs() < 1e-3);
    street.ways.trims_to = None;
    let (open, ..) = run(&mut street, &[]);
    assert_eq!(open.expect("open ground").holds_longer, 0.0);
}

/// One that does not crouch before it runs cannot wait the longer, so it is not sent on a run that something cut.
#[test]
fn a_run_that_cannot_wait_is_made_whole_or_not_at_all() {
    let mut street = open_ground();
    let runs = |row: &&Rc<EventDef>| {
        row.ahead_of_player_lead() > 0.0
            && row.moves()
            && !row.holds_still()
            && !row.pursues()
            && !row.comes_toward_her()
            && !row.is_warned_in_its_lane()
    };
    let row = street
        .rows
        .all()
        .iter()
        .find(runs)
        .expect("one that runs at once")
        .clone();
    let her = street.her.place;
    let crosses = her + Vec2::RIGHT * row.ahead_of_player_lead();
    for (cut_at, comes) in [(None, true), (Some(crosses + Vec2::UP * 240.0), false)] {
        street.ways.trims_to = cut_at;
        let (queue, ways) = (&mut Queue::default(), ClearWays::default());
        let found = find(&row, her, Vec2::RIGHT, queue, &ways, &street.around());
        assert_eq!(found.is_some(), comes, "{}", row.id());
    }
}

/// What stands where a patrol would come from keeps it from being sent, whatever way was found for it.
#[test]
fn nothing_is_sent_from_beside_what_stands_there() {
    let mut street = crossroads(false);
    let row = street.row("police_patrol").as_sent_ahead();
    let legs = StraightOn::but_where(|_, _| false);
    let her = street.her.place;
    let comes_from = |street: &mut Street| {
        let mut around = street.around();
        around.legs = &legs;
        let (queue, ways) = (&mut Queue::default(), ClearWays::default());
        find(&row, her, Vec2::RIGHT, queue, &ways, &around).map(|sited| sited.path[0])
    };
    let start = comes_from(&mut street).expect("the road is open");
    street.plan("dog_walker", start);
    assert_eq!(comes_from(&mut street), None);
}

/// Where he would come from once she has run on is out of the picture as it is there, which goes with her, and not out of
/// the one her camera shows now.
#[test]
fn a_door_is_kept_off_where_her_picture_will_be_by_then() {
    let rider = crossroads(false).row("cyclist");
    let she_comes = down_her_line::reach_during_the_badge(&rider)
        + down_her_line::growth_during_the_badge(Vec2::RIGHT);
    let out_of_it = she_comes + tuning::VIEW_HALF_EXTENT.x();
    let keeps_off = tuning::CHECKPOINT_EVENT_GAP + rider.field_reach();
    let mut street = crossroads(false);
    let door = out_of_it + keeps_off - 20.0;
    assert_eq!(rides(&mut street, Vec2::RIGHT, Some(door)), None);
}
