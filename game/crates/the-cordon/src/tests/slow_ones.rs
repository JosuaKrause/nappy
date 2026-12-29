//! The closings that do not go smoothly: somebody slow to leave, a person who moves while his escort comes, steps of
//! another length, her just outside the tape. Each asks, at every step, what may never be.

use super::*;
use crate::officer::{Job, Phase};
use base::TileType;
use facts::EventId;
use ports::EventWord;

/// How long the plain clock runs before the last gap may close.
const PLAIN: f64 = 12.0;

/// Whoever is being walked out: the park's people, those of the events, their escorts.
fn on_their_way_out(park: &Closing) -> Vec<Vec2> {
    let cordon = &park.cordon;
    let people = cordon.people.iter().filter(|p| !p.gone).map(|p| p.at);
    let events = park.events.now.iter().flatten().map(|now| now.place);
    let escorts = cordon.officers.iter();
    let escorts = escorts.filter(|o| o.job == Job::Escort && o.phase != Phase::Gone);
    people.chain(events).chain(escorts.map(|o| o.at)).collect()
}

/// Steps until the gap is taped, `each` done before every step; how long it took. Nobody on their way out is ever in reach
/// of tape that goes up, nor inside or on the line as it closes.
fn closes_behind_everybody(park: &mut Closing, mut each: impl FnMut(&mut Closing)) -> f64 {
    let line = tape_line(park);
    let mut taped = 0;
    for step in 0..5400 {
        each(park);
        park.step();
        let tapes = park.cordon.seen().tapes.clone();
        if tapes.len() != taped {
            taped = tapes.len();
            for at in on_their_way_out(park) {
                for &tape in &tapes {
                    assert!(
                        away(at, tape) > 14.0,
                        "tape at {tape:?} through one at {at:?}"
                    );
                }
            }
        }
        if park.cordon.is_closed() {
            for at in on_their_way_out(park) {
                assert!(
                    !line.grow(18.0).has_point(at),
                    "shut in at {at:?}, {line:?}"
                );
            }
            return f64::from(step) * STEP;
        }
    }
    panic!("it never closes");
}

#[test]
fn the_gap_waits_for_one_of_the_parks_people_who_is_slow_to_get_up() {
    let mut park = Closing::new();
    park.person(park.area().center() + Vec2::new(30.0, 60.0));
    park.folk.sits_on = 16.0;
    let took = closes_behind_everybody(&mut park, |_| {});
    assert!(took > 18.0, "they are still up and walking then: {took}");
}

#[test]
fn the_gap_waits_for_one_who_leaves_alone_and_slowly_from_across_the_park() {
    let mut park = Closing::new();
    park.her.place = park.area().center() + Vec2::new(40.0, -20.0);
    let middle = park.area().center();
    for x in [-60.0, 0.0] {
        park.events.stand("busker", middle + Vec2::new(x, -60.0));
    }
    let slow = park.events.stand("busker", middle + Vec2::new(60.0, 60.0));
    let took = closes_behind_everybody(&mut park, |park| {
        park.events.speed[slow.seat as usize] = 5.0;
    });
    assert!(took > PLAIN + 8.0, "{took}");
}

/// Where the escort of `person` stands, and whether he has sent them off.
fn escort_of(park: &Closing, person: EventId) -> Option<(Vec2, bool)> {
    let mut officers = park.cordon.officers.iter();
    let one = officers.find(|o| o.person == Some(person) && o.phase != Phase::Gone)?;
    let is_sent = matches!(one.phase, Phase::Escorting | Phase::Leaving);
    Some((one.at, is_sent))
}

#[test]
fn the_gap_waits_for_an_escort_who_comes_back_out_alone() {
    let mut park = Closing::new();
    park.her.place = park.area().center() + Vec2::new(40.0, -20.0);
    let line = tape_line(&park);
    let person = park
        .events
        .stand("busker", park.area().center() + Vec2::new(0.0, 130.0));
    let mut was_alone_inside = false;
    // The person is gone as soon as he has been sent off: the officer walks the whole way back by himself.
    let took = closes_behind_everybody(&mut park, |park| {
        if let Some((at, true)) = escort_of(park, person) {
            park.events.remove(person);
            was_alone_inside |= line.has_point(at) && park.cordon.elapsed > PLAIN;
            if line.has_point(at) && park.cordon.elapsed > 1.0 {
                assert!(
                    !park.cordon.is_empty_of_people(),
                    "the officer is still in there"
                );
            }
        }
    });
    assert!(was_alone_inside && took > PLAIN, "{took}");
}

#[test]
fn an_escort_sends_his_person_off_from_beside_them_also_when_they_have_moved() {
    for moves_by in [0.0, 60.0] {
        let mut park = Closing::new();
        let there = park.area().center() + Vec2::new(-60.0, 60.0);
        let person = park.events.stand("busker", there);
        let mut moved = false;
        while park.events.told.is_empty() {
            park.step();
            let (at, _) = escort_of(&park, person).expect("he comes");
            // Half way up to them from the gap.
            if !moved && at.distance_to(there) < 70.0 {
                moved = true;
                let now = park.events.now[person.seat as usize].as_mut();
                now.expect("there").place = there + Vec2::new(moves_by, 0.0);
            }
        }
        assert!(moved);
        assert!(matches!(
            park.events.told[0].1,
            EventWord::LeaveAlong { .. }
        ));
        let (at, _) = escort_of(&park, person).expect("beside them");
        let person_at = there + Vec2::new(moves_by, 0.0);
        let near = at.distance_to(person_at);
        assert!((16.0..=20.0).contains(&near), "{moves_by}: {near}");
    }
}

#[test]
fn the_parks_people_get_up_half_a_second_apart_whoever_is_nearest_the_gap_first() {
    let mut park = Closing::new();
    park.her.place = park.area().center() + Vec2::new(0.0, -100.0);
    let middle = park.area().center();
    for y in [60.0, -60.0, 0.0, -30.0] {
        park.person(middle + Vec2::new(0.0, y));
    }
    let mut up: Vec<(f64, Vec2)> = Vec::new();
    let mut sat = Vec::new();
    for step in 0..180 {
        park.step();
        if step == 0 {
            sat = park.cordon.people.iter().map(|p| p.at.y()).collect();
        }
        for person in park.cordon.people.iter().filter(|p| p.up.is_some()) {
            if up.len() < park.cordon.people.len() && !up.iter().any(|(_, at)| *at == person.at) {
                let known = park.cordon.seen().leavers.len();
                if known > up.len() {
                    up.push((f64::from(step) * STEP, person.at));
                }
            }
        }
        if up.len() == 4 {
            break;
        }
    }
    let at: Vec<f64> = up.iter().map(|(at, _)| *at).collect();
    assert_eq!(at.len(), 4);
    for pair in at.windows(2) {
        assert!((pair[1] - pair[0] - 0.5).abs() < 0.04, "{at:?}");
    }
    assert!(sat.windows(2).all(|pair| pair[0] < pair[1]), "{sat:?}");
}

#[test]
fn the_way_out_goes_straight_through_the_gap_and_on_to_where_she_cannot_see_by_sidewalk_round_what_is_shut()
 {
    let way_out = |park: &mut Closing, by_sidewalk: bool| {
        park.step();
        let exit = park.cordon.exit.clone();
        let gap = park.cordon.last_gap;
        let through = exit[1] - exit[0];
        assert!(
            through.x() == 0.0 || through.y() == 0.0,
            "straight: {exit:?}"
        );
        assert!(away(gap, (exit[0], exit[1])) < 0.01, "through the gap");
        let inside = exit[0].distance_to(gap);
        assert!(
            (20.0..=28.0).contains(&inside),
            "a body's reach inside first: {inside}"
        );
        let end = exit[exit.len() - 1];
        assert!(
            end.distance_to(park.her.place) >= tuning::OUT_OF_SIGHT,
            "{end:?}"
        );
        park.lend(|cordon, around, _| {
            let read = cordon.read(around);
            let tiles = read.tiles_along(exit[1], &exit[2..]);
            for &tile in &tiles {
                let is_road = read.city.tile_at(tile) == TileType::Road;
                assert!(!(by_sidewalk && is_road), "{tile:?}");
            }
            tiles
        })
    };
    // With her a street to the east the sidewalk round the park's block gets out of her sight.
    let mut park = Closing::new();
    park.her.place = park.area().center() + Vec2::new(400.0, 0.0);
    way_out(&mut park, true);
    // With her in its middle only another street does.
    let mut park = Closing::new();
    let open = way_out(&mut park, false);
    // The day keeps a tile in the middle of that way shut: no escort and nobody else is sent over it.
    let shut = open[open.len() / 2];
    let mut park = Closing::new();
    park.go_up_on_a_day_that_shuts(&[shut]);
    let round = way_out(&mut park, false);
    assert!(!round.contains(&shut), "{shut:?} on {round:?}");
}

#[test]
fn one_who_stands_where_the_way_out_crosses_the_edge_goes_straight_out() {
    let mut park = Closing::new();
    park.step();
    let (gap, middle) = (park.cordon.last_gap, park.area().center());
    let exit = park.cordon.exit.clone();
    let person = park
        .events
        .stand("busker", gap + (middle - gap).normalized() * 6.0);
    park.cordon.officers.clear();
    park.lend(|cordon, around, _| cordon.send_escorts(around));
    let mut told = None;
    for _ in 0..1200 {
        park.step();
        if let Some((_, EventWord::LeaveAlong { way, .. })) = park.events.told.first() {
            told = Some(way.clone());
            break;
        }
    }
    let way = told.expect("he is sent off");
    assert_eq!(way, exit[1..], "not first back into the park");
    assert!(park.events.now(person).is_some());
}

#[test]
fn just_outside_the_tape_on_the_parks_own_edge_she_is_not_shut_in() {
    let mut park = Closing::new();
    park.her.place = park.area().center() + Vec2::new(0.0, -60.0);
    park.steps(11.0);
    // The side across from the gap has long been taped: between it and the park's edge.
    let (line, area) = (tape_line(&park), park.area());
    let y = (line.end().y() + area.end().y()) * 0.5;
    assert!(y > line.end().y() && y < area.end().y());
    park.her.place = Vec2::new(area.center().x(), y);
    assert!(
        park.cordon
            .shuts(Vec2::new(area.center().x(), line.end().y()))
    );
    assert!(park.until_closed(60.0));
    assert!(!park.is_shut_in());
}

#[test]
fn a_step_of_another_length_closes_the_park_at_the_same_time() {
    let closes_after = |delta: f64| {
        let mut park = Closing::new();
        park.her.place = park.area().center() + Vec2::new(40.0, -20.0);
        let mut passed = 0.0;
        while !park.cordon.is_closed() {
            park.step_by(delta);
            passed += delta;
            assert!(passed < 60.0);
        }
        passed
    };
    let plain = closes_after(STEP);
    for delta in [STEP * 0.5, STEP * 3.0] {
        let other = closes_after(delta);
        assert!((other - plain).abs() < 0.2, "{delta}: {other} {plain}");
    }
}

#[test]
fn the_two_who_taped_leave_one_behind_the_other_no_faster_than_they_may() {
    let mut park = Closing::new();
    park.her.place = park.area().center() + Vec2::new(0.0, -100.0);
    assert!(park.until_closed(60.0));
    let mut both_seen = 0;
    let mut fastest = 0.0_f64;
    for step in 0..900 {
        park.step();
        let officers = &park.cordon.seen().officers;
        for officer in officers {
            fastest = fastest.max(officer.covered_last_step);
            let went = officer.place - officer.place_before;
            if went.length() > 0.5 {
                let drawn = base::eight_direction::way(i64::from(officer.way));
                assert!(
                    drawn.dot(went.normalized()) > 0.6,
                    "he faces {drawn:?} going {went:?}"
                );
            }
            let carries = officer.carries.expect("the two who tape");
            // Whoever put the last pole down has none left; the other, whom it was spared, walks off with his.
            let has_one = carries.arm >= 4;
            assert!(
                step < 60 || has_one != carries.is_right,
                "{step}: {carries:?}"
            );
        }
        // Once both are on their way, a few steps after the last pole is down.
        if step > 90 && officers.len() == 2 {
            let apart = officers[0].place.distance_to(officers[1].place);
            assert!(apart > 12.0, "one in the other: {apart}");
            both_seen += 1;
        }
    }
    assert!(both_seen > 60, "{both_seen}");
    // One who has waited comes on at one and a half times his 80 px a second.
    assert!((1.9..=2.01).contains(&fastest), "{fastest}");
}

#[test]
fn every_pole_after_the_first_falls_from_a_hand() {
    let mut park = Closing::new();
    park.her.place = park.area().center() + Vec2::new(40.0, -20.0);
    let mut stood = 0;
    let mut appeared = Vec::new();
    for _ in 0..2400 {
        park.step();
        let poles = &park.cordon.seen().poles;
        for pole in &poles[stood..] {
            appeared.push((pole.place, pole.falls.is_some()));
        }
        stood = poles.len();
    }
    assert!(park.cordon.is_closed() && appeared.len() > 30);
    let out_of_the_air: Vec<_> = appeared.iter().filter(|(_, falls)| !falls).collect();
    assert!(out_of_the_air.is_empty(), "{out_of_the_air:?}");
}
