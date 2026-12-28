//! The rules of the cordon by what a player meets on day 12, on one drawn park with everything round the cordon a
//! fake ([`crate::rig`]). **A suite of the whole cordon, for a stated reason**: what she is never shut in by, what
//! is taped and what is walked out are properties of its pieces together, which no one module holds.

use crate::rig::{Closing, STEP};
use base::{Rect, Vec2, polygons, tuning};
use facts::WorldMap;
use ports::{Cordon, LiveEvents, SolidOf, SolidShape, SolidThings};

mod slow_ones;

/// How far her shape reaches from her middle: the pram's circle out along her facing, half the tape and a margin.
const HER_REACH: f64 = tuning::PLAYER_BODY_RADIUS + base::her_numbers::PRAM_BODY_RADIUS + 4.0 + 2.0;
/// The same for anybody else on foot.
const WALKER_REACH: f64 = tuning::PLAYER_BODY_RADIUS + 4.0 + 2.0;

fn away(at: Vec2, tape: (Vec2, Vec2)) -> f64 {
    polygons::closest_on_segment(at, tape.0, tape.1).distance_to(at)
}

/// The rectangle the tape stands on, half a barrier's depth in from the park's ground.
fn tape_line(park: &Closing) -> Rect {
    park.area().grow(-(tuning::CLOSURE_BARRIER_DEPTH * 0.5))
}

/// Points every 2 px round the tape's line, in order.
fn round_the_line(line: Rect) -> Vec<Vec2> {
    let (a, b) = (line.position, line.end());
    let corners = [a, Vec2::new(b.x(), a.y()), b, Vec2::new(a.x(), b.y())];
    (0..4)
        .flat_map(|side| {
            let (from, to) = (corners[side], corners[(side + 1) % 4]);
            let many = (from.distance_to(to) / 2.0).round() as usize;
            (0..many).map(move |i| from.lerp(to, i as f64 / many as f64))
        })
        .collect()
}

/// How many stretches of the line are open, as she would find walking round it.
fn open_ways(park: &Closing) -> usize {
    let open: Vec<bool> = round_the_line(tape_line(park))
        .into_iter()
        .map(|p| !park.cordon.shuts(p))
        .collect();
    let starts = (0..open.len()).filter(|&i| open[i] && !open[(i + open.len() - 1) % open.len()]);
    starts.count()
}

/// Where a walk out of the park through the last gap ends: a tile and a half beyond it.
fn beyond_the_gap(park: &Closing) -> Vec2 {
    let middle = park.area().center();
    let gap = park.cordon.last_gap;
    let out = gap - middle;
    let way = if out.x().abs() > out.y().abs() {
        Vec2::new(out.x().signum(), 0.0)
    } else {
        Vec2::new(0.0, out.y().signum())
    };
    gap + way * 48.0
}

fn walk_toward(park: &mut Closing, to: Vec2) {
    let at = park.her.place;
    let step = tuning::WALK_SPEED * STEP;
    park.her.place = if at.distance_to(to) <= step {
        to
    } else {
        at + (to - at).normalized() * step
    };
}

fn obstructed(park: &Closing) -> usize {
    park.city.obstructed_tiles().len()
}

#[test]
fn standing_still_she_is_shut_in_once_the_last_gap_is_taped_and_is_told_it_once() {
    let mut park = Closing::new();
    park.steps(11.9);
    assert!(!park.is_shut_in() && !park.cordon.is_closed());
    assert!(park.until_closed(60.0), "the cordon closes");
    assert!(park.is_shut_in());
    park.steps(10.0);
    assert_eq!(park.told.len(), 1, "{:?}", park.told);
    assert_eq!(open_ways(&park), 0, "nothing of the line is open");
}

#[test]
fn setting_out_a_second_after_the_swing_she_walks_out_and_no_tape_stands_in_her_way() {
    let mut park = Closing::new();
    park.steps(1.0);
    let (gap, out) = (park.cordon.last_gap, beyond_the_gap(&park));
    let line = tape_line(&park);
    let mut was_inside = true;
    let mut crossed_open = false;
    while !park.cordon.is_closed() {
        let to = if was_inside && park.her.place.distance_to(gap) > 1.0 {
            gap
        } else {
            out
        };
        walk_toward(&mut park, to);
        park.step();
        let inside = line.has_point(park.her.place);
        if was_inside && !inside {
            crossed_open = park
                .cordon
                .seen()
                .tapes
                .iter()
                .all(|&tape| away(park.her.place, tape) >= HER_REACH - 0.5);
        }
        was_inside = inside;
    }
    assert!(crossed_open && !was_inside);
    assert!(!park.is_shut_in());
}

#[test]
fn the_open_edge_is_one_way_the_whole_time_and_shrinks_to_the_gap_nearest_her() {
    let mut park = Closing::new();
    park.her.place = park.area().center() + Vec2::new(40.0, -20.0);
    let her_at_the_touch = park.her.place;
    park.step();
    let gap = park.cordon.last_gap;
    let nearest = round_the_line(tape_line(&park))
        .into_iter()
        .map(|p| her_at_the_touch.distance_to(p))
        .fold(f64::INFINITY, f64::min);
    assert!(her_at_the_touch.distance_to(gap) <= nearest + tuning::TILE_SIZE as f64 * 1.5);
    let mut last_taped = (Vec2::ZERO, Vec2::ZERO);
    let mut taped: Vec<(Vec2, Vec2)> = Vec::new();
    while !park.cordon.is_closed() {
        park.step();
        // The tapes are listed by stretch, not by when they went up.
        for &tape in &park.cordon.seen().tapes {
            if !taped.contains(&tape) {
                taped.push(tape);
                last_taped = tape;
            }
        }
        assert!(open_ways(&park) <= 1);
    }
    assert!(away(gap, last_taped) <= tuning::TILE_SIZE as f64 * 1.5);
}

#[test]
fn while_she_stands_in_the_gap_it_stays_open_with_a_taper_on_each_side_of_her_reach() {
    let mut park = Closing::new();
    park.step();
    let gap = park.cordon.last_gap;
    park.her.place = gap;
    park.steps(40.0);
    assert!(!park.cordon.is_closed() && !park.is_shut_in());
    let officers = &park.cordon.seen().officers;
    assert_eq!(officers.len(), 2);
    let out = beyond_the_gap(&park) - gap;
    let along = Vec2::new(out.y(), -out.x()).normalized();
    let sides: Vec<f64> = officers
        .iter()
        .map(|o| (o.place - gap).dot(along))
        .collect();
    assert!(
        sides.iter().any(|&s| s > HER_REACH) && sides.iter().any(|&s| s < -HER_REACH),
        "one at each side, clear of her: {sides:?}"
    );
    assert!(
        park.cordon
            .seen()
            .tapes
            .iter()
            .all(|&tape| away(park.her.place, tape) >= HER_REACH - 0.5)
    );
    park.her.place = park.area().center();
    assert!(
        park.until_closed(1.0),
        "it closes once she is out of the way"
    );
    park.steps(5.0);
    let middle_pole = park
        .cordon
        .seen()
        .poles
        .iter()
        .filter(|pole| pole.place.distance_to(gap) < 1.0)
        .count();
    assert_eq!(middle_pole, 1, "the pole at the gap goes down");
}

/// She keeps one half of the gap open from beside it, so the other half is taped alone and its taper has to come on to
/// put down the pole where the two halves meet.
#[test]
fn the_half_of_the_gap_that_is_taped_while_she_holds_the_other_open_gets_the_pole_in_its_middle() {
    for side in [-70.0, 70.0] {
        let mut park = Closing::new();
        park.step();
        let gap = park.cordon.last_gap;
        let out = (beyond_the_gap(&park) - gap).normalized();
        park.her.place = gap - out * 26.0 + Vec2::new(out.y(), -out.x()) * side;
        let has_pole = |park: &Closing, at: Vec2| {
            let poles = &park.cordon.seen().poles;
            poles.iter().any(|pole| pole.place.distance_to(at) < 1.0)
        };
        let mut taped: Vec<((Vec2, Vec2), u32)> = Vec::new();
        let mut middle_taped_for = 0;
        for _ in 0..2400 {
            park.step();
            for tape in &park.cordon.seen().tapes {
                if !taped.iter().any(|(one, _)| one == tape) {
                    taped.push((*tape, 0));
                }
            }
            for ((a, b), since) in &mut taped {
                *since += 1;
                if *since > 60 {
                    for end in [*a, *b] {
                        assert!(
                            has_pole(&park, end),
                            "{side}: a tape ends at {end:?} with no pole"
                        );
                    }
                    middle_taped_for +=
                        u32::from(a.distance_to(gap) < 1.0 || b.distance_to(gap) < 1.0);
                }
            }
        }
        assert!(!park.cordon.is_closed() && middle_taped_for > 60, "{side}");
    }
}

#[test]
fn no_tape_goes_up_through_her_wherever_she_stands_beside_the_line() {
    let line = tape_line(&Closing::new());
    let north = Vec2::new(line.center().x(), line.position.y());
    for offset in [-18.0, -9.0, 0.0, 9.0, 18.0] {
        let mut park = Closing::new();
        park.her.place = north + Vec2::new(0.0, offset);
        park.steps(30.0);
        assert!(
            park.cordon
                .seen()
                .tapes
                .iter()
                .all(|&tape| away(park.her.place, tape) >= HER_REACH - 0.5),
            "{offset} px from the line"
        );
    }
}

#[test]
fn no_tape_goes_up_through_one_of_the_events_people_who_cannot_leave() {
    let line = tape_line(&Closing::new());
    let mut park = Closing::new();
    park.her.place = Vec2::new(0.0, 0.0);
    let north = Vec2::new(line.center().x(), line.position.y() + 4.0);
    park.events.stand("busker", north);
    park.events.deaf = true;
    park.step();
    let officers = park.cordon.seen().officers.len();
    park.steps(2.0);
    assert!(officers >= 2);
    assert!(
        park.cordon
            .seen()
            .tapes
            .iter()
            .all(|&tape| away(north, tape) >= WALKER_REACH - 0.5)
    );
}

#[test]
fn a_tape_stands_between_two_poles_and_no_pole_stands_that_holds_no_tape() {
    let mut park = Closing::new();
    park.her.place = park.area().center() + Vec2::new(40.0, -20.0);
    park.step();
    let gap = park.cordon.last_gap;
    let tile = tuning::TILE_SIZE as f64;
    let has_pole = |park: &Closing, at: Vec2| {
        park.cordon
            .seen()
            .poles
            .iter()
            .filter(|pole| pole.place.distance_to(at) < 1.0)
            .count()
    };
    while !park.cordon.is_closed() {
        park.step();
        for &(a, b) in &park.cordon.seen().tapes {
            for end in [a, b] {
                assert!(
                    has_pole(&park, end) == 1 || end.distance_to(gap) <= tile * 1.5,
                    "a tape ends at {end:?} with no pole"
                );
            }
        }
    }
    park.steps(5.0);
    let seen = park.cordon.seen();
    assert!(!seen.tapes.is_empty());
    for &(a, b) in &seen.tapes {
        assert_eq!((has_pole(&park, a), has_pole(&park, b)), (1, 1));
    }
    for pole in &seen.poles {
        assert!(
            seen.tapes
                .iter()
                .any(|&(a, b)| pole.place.distance_to(a) < 1.0 || pole.place.distance_to(b) < 1.0),
            "a pole nobody's tape uses at {:?}",
            pole.place
        );
        assert!(pole.falls.is_none(), "every pole has come to stand");
    }
}

#[test]
fn the_officers_who_tape_come_from_out_of_sight_and_never_step_into_the_park_or_into_a_house() {
    let mut park = Closing::new();
    park.step();
    let view = park.starts.view.get();
    let first: Vec<Vec2> = park
        .cordon
        .seen()
        .officers
        .iter()
        .map(|o| o.place)
        .collect();
    assert_eq!(first.len(), 2);
    assert!(first.iter().all(|&at| !view.has_point(at)), "{first:?}");
    let mut seen_walking_in = 0;
    while !park.cordon.is_closed() {
        park.step();
        for officer in &park.cordon.seen().officers {
            if officer.carries.is_none() {
                continue;
            }
            assert!(!park.area().has_point(officer.place), "{:?}", officer.place);
            let tile = park.city.world_to_tile(officer.place);
            assert!(!park.starts.shut.has(&tile), "{tile:?}");
            if view.has_point(officer.place) {
                seen_walking_in += 1;
            }
        }
    }
    assert!(seen_walking_in > 0);
}

#[test]
fn what_is_taped_is_shut_to_her_and_on_the_ground_in_the_same_step_and_nothing_else_is() {
    let mut park = Closing::new();
    park.her.place = park.area().center() + Vec2::new(40.0, -20.0);
    let line = tape_line(&park);
    while !park.cordon.is_closed() {
        park.step();
        let tapes = park.cordon.seen().tapes.clone();
        for &(a, b) in &tapes {
            let middle = (a + b) * 0.5;
            let tile = park.city.world_to_tile(middle);
            assert!(
                park.cordon.shuts(middle) && park.city.is_obstructed(tile),
                "{tile:?}"
            );
        }
        for point in round_the_line(line) {
            let near = tapes
                .iter()
                .map(|&tape| away(point, tape))
                .fold(f64::INFINITY, f64::min);
            let at_an_end = tapes
                .iter()
                .any(|&(a, b)| point.distance_to(a) < 5.0 || point.distance_to(b) < 5.0);
            assert!(
                near >= 0.5 || at_an_end || park.cordon.shuts(point),
                "{point:?}"
            );
            assert!(near <= 4.5 || !park.cordon.shuts(point), "{point:?}");
        }
        for (&tile, _) in park.city.obstructed_tiles().iter() {
            let at = park.city.tile_to_world(tile);
            assert!(
                tapes
                    .iter()
                    .any(|&tape| away(at, tape) <= tuning::TILE_SIZE as f64),
                "{tile:?} is shut with no tape on it"
            );
        }
    }
}

#[test]
fn a_cordon_taken_down_leaves_nothing_and_goes_up_again() {
    let mut park = Closing::new();
    assert!(park.until_closed(60.0));
    assert!(obstructed(&park) > 0);
    // Whoever tapes walks off as the gap closes: he keeps his course on the list the crowd goes round.
    assert_eq!(park.moves.proposed.size(), 2, "two officers");
    park.cordon.come_down(&mut park.city.today, &mut park.moves);
    assert_eq!(obstructed(&park), 0);
    assert_eq!(park.moves.proposed.size(), 0, "nobody stands there unseen");
    assert!(park.cordon.seen().tapes.is_empty() && park.cordon.seen().poles.is_empty());
    assert!(park.cordon.seen().officers.is_empty());
    assert!(!park.cordon.is_closed() && !park.cordon.is_empty_of_people());
    let line = tape_line(&park);
    assert!(
        round_the_line(line)
            .into_iter()
            .all(|p| !park.cordon.shuts(p))
    );
    let told = park.told.len();
    park.steps(2.0);
    assert!(park.cordon.seen().officers.is_empty() && park.told.len() == told);
    park.go_up();
    park.step();
    assert_eq!(park.moves.proposed.size(), 2, "only the new day's");
    assert!(park.until_closed(60.0));
}

/// A day lost early ends so: the escorts are still out, and each of the four officers is on the list of who stands
/// where.
#[test]
fn a_cordon_taken_down_while_the_escorts_are_out_leaves_no_move_on_the_list() {
    let mut park = Closing::new();
    let middle = park.area().center();
    for x in [-60.0, 0.0, 60.0] {
        park.events.stand("busker", middle + Vec2::new(x, 60.0));
    }
    park.steps(0.5);
    assert_eq!(park.moves.proposed.size(), 4, "two who tape, two escorts");
    park.cordon.come_down(&mut park.city.today, &mut park.moves);
    assert_eq!(park.moves.proposed.size(), 0, "nobody stands there unseen");
}

/// Whether walking from `from` to `to` goes across tape.
fn across_tape(park: &Closing, from: Vec2, to: Vec2) -> bool {
    let many = (from.distance_to(to) / 2.0).ceil().max(1.0) as usize;
    (0..=many).any(|i| park.cordon.shuts(from.lerp(to, i as f64 / many as f64)))
}

#[test]
fn everybody_leaves_through_the_last_gap_across_no_tape_and_the_gap_closes_behind_them() {
    let mut park = Closing::new();
    let middle = park.area().center();
    let line = tape_line(&park);
    let seen: Vec<Vec2> = [(-60.0, -40.0), (20.0, 50.0), (-10.0, -90.0), (80.0, 0.0)]
        .map(|(x, y)| middle + Vec2::new(x, y))
        .to_vec();
    for &at in &seen {
        park.person(at);
    }
    // Out of her picture, which reaches 180 px up and down.
    park.person(middle + Vec2::new(0.0, 186.0));
    let busker = park
        .events
        .stand("busker", middle + Vec2::new(-90.0, -120.0));
    park.step();
    assert_eq!(
        park.folk.people.len(),
        3,
        "one out of her sight is gone, one is up"
    );
    assert!(!park.cordon.is_empty_of_people(), "some are still inside");
    let gap = park.cordon.last_gap;
    let mut was: Vec<(i64, Vec2)> = Vec::new();
    let mut busker_was = park.events.now(busker).map(|n| n.place);
    let mut crossings = 0;
    let mut crossed_out = |from: Vec2, to: Vec2| {
        if line.has_point(from) && !line.has_point(to) {
            assert!(
                to.distance_to(gap) <= tuning::TILE_SIZE as f64 * 1.5,
                "out of the park {to:?} away from the gap {gap:?}"
            );
            crossings += 1;
        }
    };
    let mut closed_at_step = false;
    for _ in 0..3600 {
        park.step();
        let now: Vec<(i64, Vec2)> = park
            .cordon
            .seen()
            .leavers
            .iter()
            .map(|l| (l.dress, l.who.place))
            .collect();
        for &(who, place) in &now {
            if let Some(&(_, before)) = was.iter().find(|(one, _)| *one == who) {
                assert!(!across_tape(&park, before, place));
                crossed_out(before, place);
            }
        }
        was = now;
        let busker_now = park.events.now(busker).map(|n| n.place);
        if let (Some(before), Some(place)) = (busker_was, busker_now) {
            assert!(!across_tape(&park, before, place));
            crossed_out(before, place);
        }
        busker_was = busker_now;
        if park.cordon.is_closed() && !closed_at_step {
            closed_at_step = true;
            assert!(was.iter().all(|&(_, at)| !line.has_point(at)));
            assert!(busker_now.is_none_or(|at| !line.has_point(at)));
            for officer in &park.cordon.seen().officers {
                assert!(!line.has_point(officer.place), "{:?}", officer.place);
            }
            assert!(park.cordon.is_empty_of_people());
        }
    }
    assert!(closed_at_step);
    assert_eq!(
        crossings,
        4 + 1,
        "each in the park walks out through the gap"
    );
    assert!(park.folk.people.is_empty(), "nobody stays in their place");
    assert!(park.cordon.seen().leavers.is_empty() && park.events.now(busker).is_none());
    assert!(
        park.cordon.seen().officers.is_empty(),
        "the police have gone"
    );
}

/// Carried from the seed sweeps `test_park_cordon_seeds_*`, over drawn parks: wherever the park is and wherever in
/// it she stands, standing shuts her in and setting out a second after the swing gets her out.
#[test]
fn on_every_park_and_from_every_spot_standing_shuts_her_in_and_setting_out_at_once_gets_her_out() {
    for block in [
        base::Cell::new(3, 3),
        base::Cell::new(6, 2),
        base::Cell::new(1, 5),
    ] {
        for spot in [(0.0, 0.0), (-90.0, -100.0), (100.0, 90.0)] {
            let what = format!("{block:?} {spot:?}");
            let mut park = Closing::on(block);
            let start = park.area().center() + Vec2::new(spot.0, spot.1);
            park.her.place = start;
            assert!(park.until_closed(60.0) && park.is_shut_in(), "{what}");

            let mut park = Closing::on(block);
            park.her.place = start;
            park.steps(1.0);
            let (gap, out) = (park.cordon.last_gap, beyond_the_gap(&park));
            let line = tape_line(&park);
            while !park.cordon.is_closed() {
                let inside = line.has_point(park.her.place);
                let to = if inside && park.her.place.distance_to(gap) > 1.0 {
                    gap
                } else {
                    out
                };
                walk_toward(&mut park, to);
                park.step();
            }
            assert!(!park.is_shut_in(), "{what}");
        }
    }
}

#[test]
fn what_is_seen_of_an_officer_follows_his_walk_and_his_poles_and_tape_come_down_over_time() {
    let mut park = Closing::new();
    park.her.place = park.area().center() + Vec2::new(40.0, -20.0);
    park.step();
    let mut before = park.cordon.seen().clone();
    let (mut walked, mut stood, mut fell, mut ran_out, mut to_a_hand) =
        (false, false, false, false, false);
    let mut across = [false, false];
    while !park.cordon.is_closed() {
        park.step();
        let now = park.cordon.seen().clone();
        for (was, officer) in before.officers.iter().zip(&now.officers) {
            assert_eq!(officer.place_before, was.place);
            let step = officer.place - officer.place_before;
            assert!((officer.covered_last_step - step.length()).abs() < 1e-3);
            assert!((officer.travelled - was.travelled - step.length()).abs() < 1e-3);
            if step.length() > 0.5 {
                walked = officer.stands.is_none();
                // Along the side he goes: within an eighth and a half of the way he is drawn in.
                let drawn = base::eight_direction::way(i64::from(officer.way));
                assert!(
                    drawn.dot(step.normalized()) > 0.3,
                    "{step:?} {}",
                    officer.way
                );
            } else if step.length() == 0.0 {
                stood |= officer.stands.is_some();
            }
        }
        for (was, pole) in before.poles.iter().zip(&now.poles) {
            if let (Some(was), Some(fall)) = (was.falls, pole.falls) {
                assert!((fall.since - was.since - STEP).abs() < 1e-9 && fall.lasts <= 0.3);
                fell = true;
            }
        }
        for ribbon in &now.ribbons {
            ran_out |= ribbon.out > 0.0 && ribbon.out < 1.0;
            to_a_hand |= matches!(ribbon.to, ports::CordonRibbonEnd::Hand(_));
            across[usize::from(ribbon.is_across)] = true;
        }
        before = now;
    }
    assert!(walked && stood && fell && ran_out && to_a_hand);
    assert_eq!(across, [true, true]);
}

#[test]
fn seen_late_from_far_off_the_police_give_her_the_time_to_walk_to_the_gap() {
    let mut park = Closing::new();
    park.her.place = park.area().center() + Vec2::new(400.0, 0.0);
    park.steps(14.0);
    assert!(!park.cordon.is_closed(), "the plain 12 s would be too soon");
    assert!(park.until_closed(30.0));
}

#[test]
fn the_log_says_who_set_out_whom_they_walk_out_and_how_it_ended() {
    let mut park = Closing::new();
    park.events.stand("busker", park.area().center());
    park.person(park.area().center() + Vec2::new(20.0, 0.0));
    park.person(park.area().center() + Vec2::new(0.0, 186.0));
    assert!(park.until_closed(60.0));
    let log = park.notes.join("\n");
    for said in [
        "the police set out to cordon the park at block (3, 3): 40 stretches, the last gap at (",
        ", closing 12.0s after the swing",
        "1 officers come to walk the park's people out, 0 more sent off",
        "1 of the park's people get up and walk out through the last gap, 1 out of her sight are gone",
        "with her inside: she is shut in",
    ] {
        assert!(log.contains(said), "{said}: {log}");
    }
    let mut park = Closing::new();
    park.her.place = Vec2::new(0.0, 0.0);
    assert!(park.until_closed(60.0));
    assert!(
        park.notes
            .iter()
            .any(|line| line.contains("is cordoned off") && line.contains("with her outside")),
        "{:?}",
        park.notes
    );
}

#[test]
fn the_two_who_tape_walk_in_one_behind_the_other() {
    let mut park = Closing::new();
    park.steps(0.5);
    let officers = &park.cordon.seen().officers;
    let apart = officers[0].place.distance_to(officers[1].place);
    assert!(apart > 12.0 && apart < 24.0, "{apart}");
}

/// What of the cordon stops her near `at`, each body's middle and its half sides.
fn bodies_at(park: &Closing, at: Vec2, reach: f64) -> Vec<(Vec2, Vec2)> {
    let half = Vec2::new(reach, reach);
    let mut found = ports::SolidNearHer::new();
    park.cordon
        .solid_within(Rect::at(at - half, half * 2.0), &mut found);
    found
        .into_iter()
        .map(|solid| {
            assert_eq!((solid.of, solid.axis), (SolidOf::Cordon, Vec2::RIGHT));
            let SolidShape::Rectangle(half) = solid.shape else {
                panic!("{:?}", solid.shape);
            };
            (solid.at, half)
        })
        .collect()
}

#[test]
fn the_tape_stops_her_on_all_four_sides_from_the_step_it_goes_up_until_the_cordon_is_down() {
    let mut park = Closing::new();
    park.her.place = park.area().center() + Vec2::new(40.0, -20.0);
    let (line, middle) = (tape_line(&park), park.area().center());
    let everywhere = |park: &Closing| bodies_at(park, middle, 2000.0);
    while !park.cordon.is_closed() {
        park.step();
        assert_eq!(everywhere(&park).len(), park.cordon.seen().tapes.len());
    }
    let sides = [
        Vec2::new(middle.x(), line.position.y()),
        Vec2::new(middle.x(), line.end().y()),
        Vec2::new(line.position.x(), middle.y()),
        Vec2::new(line.end().x(), middle.y()),
    ];
    for (n, side) in sides.into_iter().enumerate() {
        // A stretch meets the next one in the middle of a side: the two of them, end to end on the line.
        let found = bodies_at(&park, side, 1.0);
        let runs_across = n < 2;
        assert!(!found.is_empty(), "side {n}");
        for (at, half) in found {
            let (along, across) = if runs_across {
                (half.x(), half.y())
            } else {
                (half.y(), half.x())
            };
            assert_eq!(across, 4.0, "side {n}: 8 px deep");
            assert!((along - 16.0).abs() < 1.0, "side {n}: a tile long, {along}");
            let off = if runs_across {
                at.y() - side.y()
            } else {
                at.x() - side.x()
            };
            assert_eq!(off, 0.0, "side {n}: on the line");
        }
    }
    // Every point of the line is inside a body, and none a hair beyond the tape's depth.
    let out = |p: Vec2| (p - middle).normalized() * 8.0;
    for point in round_the_line(line) {
        assert!(!bodies_at(&park, point, 0.5).is_empty(), "{point:?}");
        assert!(
            bodies_at(&park, point + out(point), 0.5).is_empty(),
            "{point:?}"
        );
    }
    park.cordon.come_down(&mut park.city.today, &mut park.moves);
    assert!(everywhere(&park).is_empty());
}

#[test]
fn while_the_gap_is_open_nothing_stops_her_in_it() {
    let mut park = Closing::new();
    park.step();
    let gap = park.cordon.last_gap;
    park.her.place = gap;
    park.steps(40.0);
    assert!(!park.cordon.seen().tapes.is_empty());
    assert!(bodies_at(&park, gap, HER_REACH - 4.5).is_empty());
}
