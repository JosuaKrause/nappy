//! What the old game held of a live event that only a whole one answers: the rows are the catalogue's, and each life
//! needs the core with whatever of the crate's modules its row asks for, which is why they stand together.
//!
//! Carries over cases of `tests/test_event_grab.gd`, `test_events_scenery.gd`, `test_events_scheduler.gd`,
//! `test_event_phase.gd`, `test_seals.gd` and `tests/finale_rig.gd`.

use super::*;
use base::{Cell, CellRect};
use ports::WalkerId;
use rows::day_spec::DaySpec;

fn named(street: &Street, id: &str) -> Rc<EventDef> {
    street.rows.by_id(id).expect("a row of the game")
}

/// The man a cold van lets out runs at a passer-by at his own pace, and walks back with the one he holds no faster
/// than the pace a man on foot leaves at.
#[test]
fn the_man_who_takes_a_passer_by_walks_back_at_his_leaving_pace() {
    let mut street = Street::new();
    let van = named(&street, "abduction");
    let man = street
        .rows
        .man_out_of(&van, &DaySpec::for_day(1, tuning::DAY_LENGTH_SECONDS));
    let chase = man.pursuit().expect("he runs");
    let take = chase.take().expect("he takes a passer-by").clone();
    let walker = here() + Vec2::new(take.grabs_within() * 0.9, 0.0);
    street.crowd.walkers = vec![(WalkerId(0), walker, base::Color::new(1.0, 1.0, 1.0))];
    street.view = SeenGround::around(here());
    street.put_her(here() + Vec2::new(0.0, 400.0));
    let mut event = street.make_with(&asked(&man), &crate::EveryAbility);
    let at = here() - Vec2::new(40.0, 0.0);
    let vehicle = street.others.stand(ports::EventNow::standing(&van, at));
    street.tell(&mut event, &EventWord::GotOutOf { vehicle, at });
    street.step(&mut event, man.telegraphs_for() + 0.1);
    let from = event.now().place;
    street.step(&mut event, 0.2);
    let ran = event.now().place.distance_to(from) / 0.2;
    assert!((ran - take.runs_at()).abs() < 4.0, "runs at {ran}");
    let mut steps = 0;
    while !event.now().is.holding_somebody && steps < 600 {
        street.step(&mut event, STEP);
        steps += 1;
    }
    assert!(event.now().is.holding_somebody);
    let from = event.now().place;
    street.step(&mut event, 0.2);
    let walked = event.now().place.distance_to(from) / 0.2;
    assert!(
        (walked - man.departure_speed()).abs() < 4.0,
        "walks {walked}"
    );
    assert!(man.departure_speed() < take.runs_at());
}

/// What walking a straight line at her walk puts on the meter while she is near enough to hear it: what it gives her less
/// what walking takes off.
fn net_of_a_pass(
    street: &mut Street,
    event: &mut Event,
    from: Vec2,
    way: Vec2,
    seconds: f64,
) -> f64 {
    let mut her = from;
    let mut net = 0.0;
    for _ in 0..(seconds / STEP).ceil() as u32 {
        street.put_her(her);
        street.step(event, STEP);
        if her.distance_to(event.now().place) <= event.now().row.heard_within() {
            let gives = event.gives_at(&street.ground, her, 0.0);
            net += (gives - tuning::EXCITEMENT_DECAY_WALKING) * STEP;
        }
        her += way * (tuning::WALK_SPEED * STEP);
    }
    net
}

fn through_a_flock(offset: f64) -> f64 {
    let mut street = Street::new();
    let row = named(&street, "pigeon_flock");
    let from = here() + Vec2::new(-row.heard_within() - 120.0, offset);
    street.put_her(from);
    let mut event = street.make_with(&asked(&row), &crate::EveryAbility);
    let seconds = (row.heard_within() + 240.0) * 2.0 / tuning::WALK_SPEED;
    net_of_a_pass(&mut street, &mut event, from, Vec2::RIGHT, seconds)
}

/// A loose dog met as it is sent: made just out of her sight with its warning behind it, running down her line, her
/// line `off` px to the side of its own.
fn past_a_loose_dog(off: f64) -> f64 {
    let mut street = Street::new();
    let row = named(&street, "loose_dog");
    let lead = base::offscreen::min_boundary();
    let from = here() + Vec2::new(-lead, off);
    street.put_her(from);
    let spawn = Spawn {
        route: vec![here(), here() - Vec2::new(4000.0, 0.0)],
        was_warned: true,
        aged: row.age_when_warned(),
        ..Spawn::at(&row, here(), Vec2::LEFT)
    };
    let mut event = street.make_with(&spawn, &crate::EveryAbility);
    let seconds = (lead + row.field_reach()) / (row.speed() + tuning::WALK_SPEED) + 2.0;
    let net = net_of_a_pass(&mut street, &mut event, from, Vec2::RIGHT, seconds);
    assert!(
        event.now().place.x() < street.her.place.x(),
        "it went by her"
    );
    net
}

/// A row she walks up to, placed at dawn and walking its way, met from 500 px ahead of it with her line `off` px to
/// the side, its warning long over. Averaged over the beat of its noise, since she may come on it at any moment of it.
fn past_one_walked_up_to(id: &str, off: f64) -> f64 {
    const BEATS: u32 = 8;
    let row = named(&Street::new(), id);
    let beat = if row.pulses_every() > 0.0 {
        row.pulses_every()
    } else {
        1.0
    };
    let mut total = 0.0;
    for phase in 0..BEATS {
        let mut street = Street::new();
        let start = here() - Vec2::new(500.0, 0.0);
        let spawn = Spawn {
            route: vec![start, start + Vec2::new(2000.0, 0.0)],
            ..Spawn::at(&row, start, Vec2::RIGHT)
        };
        street.put_her(here() + Vec2::new(0.0, 3000.0));
        let mut event = street.make_with(&spawn, &crate::EveryAbility);
        let warm = row.telegraphs_for() + 0.05 + beat * f64::from(phase) / f64::from(BEATS);
        street.step(&mut event, warm);
        let from = event.now().place + Vec2::new(500.0, off);
        total += net_of_a_pass(&mut street, &mut event, from, Vec2::LEFT, 10.0);
    }
    total / f64::from(BEATS)
}

/// Walking past somebody she walks up to is never free on a sidewalk, and the dog off its lead stays dearer than the
/// dog on one (the player: what matters is walking past them, and the loose one needs to be more intense).
#[test]
fn a_whole_pass_costs_something_and_a_loose_dog_costs_more_than_a_dog_walker() {
    for off in [0.0, 20.0, 40.0] {
        let walker = past_one_walked_up_to("dog_walker", off);
        let yeller = past_one_walked_up_to("homeless_yeller", off);
        let loose = past_a_loose_dog(off);
        assert!(walker > 0.0 && yeller > 0.0, "{off} px: {walker}, {yeller}");
        assert!(loose > walker, "{off} px: loose {loose}, walked {walker}");
    }
}

/// A flock going up in the pram's face is the louder of the two meetings, and walking round its birds costs far less
/// than walking through them.
#[test]
fn walking_through_a_flock_costs_more_than_passing_a_loose_dog() {
    let through = through_a_flock(0.0);
    let dog = past_a_loose_dog(0.0);
    assert!(through > dog, "through {through}, the dog {dog}");
    let row = Street::new().rows.by_id("pigeon_flock").expect("a row");
    let spread = row.flock().spread();
    let skirted = through_a_flock(spread + tuning::PLAYER_BODY_RADIUS + 30.0);
    assert!(
        skirted < through * 0.5,
        "skirted {skirted}, through {through}"
    );
}

/// The alley mouse, in an alley up the screen and in one across it: it waits until she is near, and its one dash is
/// across the alley's short side, from the wall it waits at to the other.
#[test]
fn the_alley_mouse_waits_and_then_crosses_the_alleys_short_side() {
    for alley in [CellRect::new(20, 10, 2, 8), CellRect::new(10, 20, 8, 2)] {
        let lines: Vec<String> = (0..40)
            .map(|y| {
                (0..40)
                    .map(|x| {
                        if alley.has_cell(Cell::new(x, y)) {
                            'a'
                        } else {
                            '#'
                        }
                    })
                    .collect()
            })
            .collect();
        let lines: Vec<&str> = lines.iter().map(String::as_str).collect();
        let mut street = Street::drawn_and(&lines, |draft| draft.add_alley(alley));
        let row = named(&street, "alley_mouse");
        let grid = street.ground.map.grid();
        let first = Vec2::new(
            grid.start_of(alley.position).x(),
            grid.start_of(alley.position).y(),
        );
        let end = grid.start_of(alley.end());
        let at = (first + end) * 0.5;
        let is_up = alley.size.y > alley.size.x;
        let along = if is_up { Vec2::DOWN } else { Vec2::RIGHT };
        street.put_her(at + along * 900.0);
        let spawn = Spawn::at(&row, at, Vec2::RIGHT);
        let mut event = street.make_with(&spawn, &crate::EveryAbility);
        let ways = event.now().ways.clone();
        let expected = if is_up {
            [Vec2::new(first.x(), at.y()), Vec2::new(end.x(), at.y())]
        } else {
            [Vec2::new(at.x(), first.y()), Vec2::new(at.x(), end.y())]
        };
        assert_eq!(ways, expected, "{alley:?}");
        let [start, other_wall] = expected;
        street.step(&mut event, 3.0);
        assert!(
            event.now().is.waiting && event.now().place == start,
            "at the wall its dash begins at, not until she is near"
        );
        street.put_her(at + along * (row.notice_within() - 10.0));
        let mut steps = 0;
        while event.now().phase < EventPhase::Leaving && steps < 600 {
            let was = event.now().place;
            street.step(&mut event, STEP);
            let place = event.now().place;
            let most = row.speed() * STEP + 0.01;
            assert!(was.distance_to(place) <= most, "{alley:?}: no jump");
            let off = (place - at).dot(along);
            assert_eq!(off, 0.0, "{alley:?} at {place:?}");
            steps += 1;
        }
        let short_of_it = event.now().place.distance_to(other_wall);
        assert!(
            short_of_it <= row.speed() * STEP,
            "{alley:?}: {short_of_it}"
        );
    }
}

/// A street up the screen and one across it as the game's lattice lays them, road and both sidewalks, with blocks
/// round them: a body lies across the street whose ground it stands on.
fn two_streets() -> Street {
    let open = Street::new();
    let lattice = open.rows.lattice();
    let letter = |x, y| {
        let into = lattice.offsets_at(Cell::new(x, y));
        let is_road = |street: &base::StreetSection, offset: i32| street.is_road(offset.into());
        match (into.x >= 0, into.y >= 0) {
            (false, false) => '#',
            (true, true) => '=',
            (true, false) if is_road(lattice.up(), into.x) => '=',
            (false, true) if is_road(lattice.across(), into.y) => '=',
            _ => '.',
        }
    };
    let lines: Vec<String> = (0..60)
        .map(|y| (0..60).map(|x| letter(x, y)).collect())
        .collect();
    let lines: Vec<&str> = lines.iter().map(String::as_str).collect();
    Street::drawn(&lines)
}

/// The cheapest way past the crash, over every line through it that no car is in the way of.
fn cheapest_way_past_the_crash(at: Vec2) -> f64 {
    let mut street = two_streets();
    let row = named(&street, "car_accident").on_the_street_at(at);
    let spawn = Spawn {
        aged: 10.0,
        ..Spawn::at(&row, at, Vec2::RIGHT)
    };
    let event = street.make_with(&spawn, &crate::EveryAbility);
    let stance = event.seen().stance.clone().expect("a crash stands");
    let pieces = stance.pieces();
    let band = stance.spine_along(Vec2::RIGHT);
    let way = Vec2::new(band.y(), band.x());
    let blocked = |offset: f64| {
        pieces.iter().any(|piece| {
            let shape = piece.ground_shape();
            let half = if shape.is_rect() {
                shape.rect_half_extents().dot(band)
            } else {
                shape.reach()
            };
            let from_middle = (piece.center() - at).dot(band);
            (offset - from_middle).abs() < half + tuning::PLAYER_BODY_RADIUS
        })
    };
    let reach = row.heard_within() + 8.0;
    let mut cheapest = f64::INFINITY;
    let mut offset = -row.obstructs_within() + tuning::PLAYER_BODY_RADIUS;
    while offset <= row.obstructs_within() - tuning::PLAYER_BODY_RADIUS {
        if !blocked(offset) {
            let mut her = at + band * offset - way * reach;
            let (mut travelled, mut paid) = (0.0, 0.0);
            while travelled < reach * 2.0 {
                her += way * (tuning::WALK_SPEED * STEP);
                travelled += tuning::WALK_SPEED * STEP;
                let gives = event.gives_at(&street.ground, her, 0.0);
                paid += (gives - tuning::EXCITEMENT_DECAY_WALKING) * STEP;
            }
            cheapest = base::floats::minf(cheapest, paid);
        }
        offset += 2.0;
    }
    assert!(cheapest.is_finite(), "there is a gap to squeeze through");
    cheapest
}

/// The gap in a crash is a price and no way through: more than half the meter, the same on a street up the screen and
/// on one across it.
#[test]
fn squeezing_past_a_crash_costs_more_than_half_the_meter() {
    let lattice = Rc::clone(Street::new().rows.lattice());
    let (up, across) = (lattice.up(), lattice.across());
    // In the middle of a block on each, where it is one street and no crossing.
    let on_each = [
        Vec2::new(
            up.middle_px(1),
            across.start_px(1) + across.width_px() + 200.0,
        ),
        Vec2::new(up.start_px(1) + up.width_px() + 200.0, across.middle_px(1)),
    ]
    .map(cheapest_way_past_the_crash);
    for cheapest in on_each {
        assert!(cheapest > tuning::METER_MAX / 2.0, "{cheapest}");
    }
    assert!((on_each[0] - on_each[1]).abs() < 0.01, "{on_each:?}");
}

/// The roadblock gives her nothing through its whole life: posted, warning, charging, leaving, gone and brought back.
#[test]
fn a_roadblocks_band_costs_nothing_from_its_post_to_the_barrier_left_standing() {
    let mut street = Street::new();
    let row = street.rows.escape_roadblock();
    let beside = here() + Vec2::new(0.0, 70.0);
    street.put_her(here() + Vec2::new(0.0, row.notice_within() - 10.0));
    let mut event = street.make_with(&asked(&row), &crate::EveryAbility);
    let silent = |street: &Street, event: &Event| {
        for at in [beside, street.her.place, event.now().place] {
            assert_eq!(event.gives_at(&street.ground, at, 0.0), 0.0);
        }
    };
    silent(&street, &event);
    street.step(&mut event, 0.2);
    assert!(event.now().is.telegraphing);
    silent(&street, &event);
    let mut steps = 0;
    while !event.now().is.chasing && steps < 600 {
        street.step(&mut event, STEP);
        steps += 1;
    }
    assert!(event.now().is.chasing);
    silent(&street, &event);
    street.tell(&mut event, &EventWord::GiveUpTheChase);
    assert_eq!(event.now().phase, EventPhase::Leaving);
    silent(&street, &event);
    let saved = event.save();
    street.put_her(event.now().place + Vec2::new(0.0, row.out_of_sight_beyond() + 9.0));
    street.step(&mut event, 1.0);
    assert_eq!(event.now().phase, EventPhase::BarrierAlone);
    let mut again = street.make_with(&asked(&row), &crate::EveryAbility);
    street.around(|around| again.restore(&saved, &mut around.on));
    street.step(&mut again, STEP);
    for event in [event, again] {
        assert!(event.now().solid_box.is_some(), "the barrier stands");
        silent(&street, &event);
    }
}
