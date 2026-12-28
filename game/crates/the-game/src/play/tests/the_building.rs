//! **What lives in the escape's building, in the joined game**: the masked man who runs the stairs she comes out on, the
//! walls that stop what he puts on her, the basement's vents and its rat. Her own step, the doors and the events are the
//! game's.
//!
//! Carried from the old `tests/test_interior.gd` and `test_interior_masked_man.gd`; what a row does of itself is
//! `an-event`'s.

use super::escape::{at, building, continue_on, escape, go, section, walk_out, walk_the_legs};
use super::*;
use escape_building::Building;
use facts::{EventId, WorldMap};
use ports::{ExcitementSources, SourceId};
use rows::day_spec::Section;

/// She has walked from her door to the door of his stairs and through it: she stands on their landing, the black over her,
/// and he has set off.
fn on_his_landing() -> Play {
    let mut play = escape("start-escape=1");
    continue_on(&mut play);
    walk_the_legs(&mut play, false, 3).expect("nobody has caught her yet");
    assert!(man(&play).is_some(), "he has set off");
    play
}

/// Back through the door she has just come out of, where he cannot reach her.
fn back_in_through_his_door(play: &mut Play) {
    stands(play, 0.0);
    let landing = at(play);
    for _ in 0..30 {
        if at(play).distance_to(landing) > 64.0 {
            break;
        }
        go(play, Vec2::UP, true);
    }
    assert!(
        at(play).distance_to(landing) > 64.0,
        "the door took her back"
    );
}

/// The first live event of a row.
fn live(play: &Play, row: &str) -> Option<EventId> {
    let living = play.events().living();
    living
        .ids()
        .iter()
        .copied()
        .find(|id| living.now(*id).is_some_and(|event| event.row.id() == row))
}

fn man(play: &Play) -> Option<EventId> {
    live(play, "masked_pursuer")
}

/// She stands with no key held until the door's black has gone, and `seconds` more.
fn stands(play: &mut Play, seconds: f64) {
    while play.day.her.now().hold.detained_for > 0.0 {
        go(play, Vec2::ZERO, false);
    }
    let mut left = seconds;
    while left > 0.0 && play.end().is_none() {
        go(play, Vec2::ZERO, false);
        left -= STEP;
    }
}

/// **Nobody waits him out where the door puts her down**: he runs past it within his catch, and the section is lost to him.
#[test]
fn he_catches_her_who_stands_where_the_door_put_her() {
    let mut play = on_his_landing();
    stands(&mut play, 8.0);
    let end = play.end().expect("she stood and waited");
    assert_eq!(end.cause, "masked_pursuer");
    assert_eq!(play.flow().mode(), Mode::SectionLost);
}

/// **He is passed by running**, even by one who first stands a moment with him coming; one who only walks and sets off as
/// late is caught.
#[test]
fn he_is_passed_by_running_and_not_by_a_late_walk() {
    for (late, runs) in [(0.0, true), (0.3, true), (0.6, false)] {
        let mut play = on_his_landing();
        stands(&mut play, late);
        let out = walk_out(&mut play, runs);
        if runs {
            out.unwrap_or_else(|how| panic!("running {late} s late: {how}"));
            assert_eq!(section(&play), Section::City, "{late}");
        } else {
            assert!(out.is_err(), "walking {late} s late got out");
            assert_eq!(play.end().expect("lost").cause, "masked_pursuer");
        }
    }
}

/// **He comes anew each time she takes the door**: going back through it does not wait him out, a fresh one comes from the
/// top of the stairs.
#[test]
fn he_comes_from_the_top_again_each_time_she_takes_his_door() {
    let mut play = on_his_landing();
    let place = |play: &Play| {
        let id = man(play).expect("he is there");
        let living = play.events().living();
        (id, living.now(id).expect("he is there").place)
    };
    let (first, top) = place(&play);
    back_in_through_his_door(&mut play);
    let hallway = at(&play);
    stands(&mut play, 0.5);
    // Off the door and along the hallway, and the way from there is through it again.
    for _ in 0..15 {
        go(&mut play, Vec2::LEFT, false);
    }
    walk_the_legs(&mut play, false, 1).expect("nobody is in the hallway");
    assert!(
        at(&play).distance_to(hallway) > 64.0,
        "she is through again"
    );
    let (second, again) = place(&play);
    assert!(first != second, "the one before is gone");
    assert!(
        again.distance_to(top) < 16.0,
        "{again:?}, the first from {top:?}"
    );
}

/// **His run stays inside the building**: down the stairs and away he never stands where nobody can stand.
#[test]
fn his_run_stops_at_the_buildings_walls() {
    let mut play = on_his_landing();
    let mut steps = 0;
    back_in_through_his_door(&mut play);
    while let Some(id) = man(&play) {
        let living = play.events().living();
        let Some(event) = living.now(id) else { break };
        let here = building(&play);
        let tile = here.world_to_tile(event.place);
        assert!(here.is_walkable(tile), "he stands at {tile:?}");
        steps += 1;
        assert!(steps < 600, "he never goes");
        go(&mut play, Vec2::ZERO, false);
    }
    assert!(steps > 30, "{steps} steps of his run seen");
}

/// A place behind a wall from `from` and one in the open, both inside `heard` of it where she may stand, asked over places
/// a quarter of a tile apart.
fn behind_and_open(here: &Building, from: Vec2, heard: f64) -> Option<(Vec2, Vec2)> {
    let steps = (heard / 8.0) as i32;
    let places = (-steps..=steps)
        .flat_map(|y| (-steps..=steps).map(move |x| Vec2::new(f64::from(x), f64::from(y)) * 8.0));
    let (mut behind, mut open) = (None, None);
    for at in places.map(|off| from + off) {
        let off = at.distance_to(from);
        if !here.is_walkable(here.world_to_tile(at)) || off > heard * 0.8 || off < 40.0 {
            continue;
        }
        let is_walled = WorldMap::wall_between(
            here,
            from,
            at,
            tuning::WALL_SHIELD_DEPTH,
            tuning::THIN_WALL_SHIELD_DEPTH,
        );
        let found = if is_walled { &mut behind } else { &mut open };
        found.get_or_insert(at);
    }
    behind.zip(open)
}

/// **The building's walls stop his field**: behind one, inside his reach, a step of the game puts nothing of him on her
/// meter, and in the open it does. Asked at the first point of his run that has a wall within his reach.
#[test]
fn the_walls_of_the_building_stand_between_her_and_the_man() {
    let mut play = on_his_landing();
    back_in_through_his_door(&mut play);
    let (id, from, (behind, open)) = (0..300)
        .find_map(|_| {
            go(&mut play, Vec2::ZERO, false);
            let id = man(&play)?;
            let met = play.events().living().now(id)?;
            let places = behind_and_open(building(&play), met.place, met.row.heard_within())?;
            Some((id, met.place, places))
        })
        .expect("a wall of his stairs stands between him and somewhere she may stand");
    let landed = |play: &Play| {
        let living = play.events().living();
        ExcitementSources::landed(living, SourceId::Event(id)).ever
    };
    for (at, is_walled) in [(behind, true), (open, false)] {
        let before = landed(&play);
        put(&mut play, at);
        go(&mut play, Vec2::ZERO, false);
        assert_eq!(landed(&play) == before, is_walled, "{at:?} from {from:?}");
    }
}

/// The vents of the basement, by where they stand.
fn vents(play: &Play) -> Vec<Vec2> {
    let plans = play.events().plans().plans().iter();
    let steam = plans.filter(|plan| plan.row_id() == "basement_steam");
    steam.map(facts::EventPlan::placed_at).collect()
}

/// The blow that stands at a vent now.
fn blow_at(play: &Play, vent: Vec2) -> Option<EventId> {
    let living = play.events().living();
    living.ids().iter().copied().find(|id| {
        living.now(*id).is_some_and(|event| {
            event.row.id() == "basement_steam" && event.place.distance_to(vent) < 1.0
        })
    })
}

/// **A vent gives notice, and never closes round her**: no blow is solid while its warning runs, one she stands in stays
/// open for as long as she stands in it, costing her, and closes once she is out.
#[test]
fn a_vent_gives_notice_and_never_closes_round_her() {
    let mut play = escape("start-escape=basement");
    continue_on(&mut play);
    let vent = vents(&play)[0];
    put(&mut play, vent);
    let mut warned = 0;
    let blow = (0..300).find_map(|_| {
        go(&mut play, Vec2::ZERO, false);
        let id = blow_at(&play, vent)?;
        let event = play.events().living().now(id)?;
        assert!(event.solid.is_none(), "it closed round her");
        warned += usize::from(event.is.telegraphing);
        event.is.past_its_warning.then_some(id)
    });
    let blow = blow.expect("it blows");
    assert!(warned > 0, "it warned first");
    let living = play.events().living();
    assert!(ExcitementSources::landed(living, SourceId::Event(blow)).ever > 0.0);
    put(&mut play, vent + Vec2::new(200.0, 0.0));
    go(&mut play, Vec2::ZERO, false);
    let event = play.events().living().now(blow);
    assert!(
        event.is_some_and(|event| event.solid.is_some()),
        "it closes behind her"
    );
    // Elsewhere in the corridor a blow is open while it warns.
    let other = vents(&play)[1];
    let mut checked = 0;
    for _ in 0..300 {
        go(&mut play, Vec2::ZERO, false);
        let living = play.events().living();
        if let Some(event) = blow_at(&play, other).and_then(|id| living.now(id))
            && event.is.telegraphing
        {
            assert!(event.solid.is_none(), "solid before its notice is over");
            checked += 1;
        }
    }
    assert!(checked > 0, "the other vent warned");
}

/// **One blow of steam, stood in at the gate, costs her 22 to 28 points with the baby asleep, as it is down here**, which is
/// the 40 to 50 awake the player asked for (inbox #747), taken at a sleeper's share: 30 px from the vent, where it holds her
/// once it is closed.
#[test]
fn one_blow_of_steam_costs_a_sleeper_twenty_two_to_twenty_eight() {
    let mut play = escape("start-escape=basement");
    continue_on(&mut play);
    let vent = vents(&play)[0];
    put(&mut play, vent + Vec2::new(-30.0, 0.0));
    let blow = (0..300).find_map(|_| {
        go(&mut play, Vec2::ZERO, false);
        blow_at(&play, vent)
    });
    let blow = blow.expect("it blows");
    let mut cost = 0.0;
    for _ in 0..300 {
        let living = play.events().living();
        if living.now(blow).is_none() {
            break;
        }
        cost = ExcitementSources::landed(living, SourceId::Event(blow)).ever;
        go(&mut play, Vec2::ZERO, false);
    }
    assert_eq!(play.day.baby.now().state, base::BabyState::Asleep);
    assert!((22.0..=28.0).contains(&cost), "{cost}");
}

/// **The rat dashes across its passage and never leaves the floor**: the building's walls stop it as an alley's stop the
/// city's mouse.
#[test]
fn the_rat_dashes_across_its_passage_on_the_floor() {
    let mut play = escape("start-escape=basement");
    continue_on(&mut play);
    let row = play.city().rows.building_rat().id().to_string();
    let plans = play.events().plans().plans();
    let rat = plans.iter().find(|plan| plan.row_id() == row);
    let rat = rat.expect("a rat").placed_at();
    put(&mut play, rat);
    let mut seen = Vec::new();
    for _ in 0..300 {
        go(&mut play, Vec2::ZERO, false);
        let here = building(&play);
        let living = play.events().living();
        if let Some(event) = live(&play, &row).and_then(|id| living.now(id)) {
            let tile = here.world_to_tile(event.place);
            assert!(here.is_walkable(tile), "the rat stands at {tile:?}");
            seen.push(event.place);
        }
    }
    let first = *seen.first().expect("it was live");
    let far = seen.iter().map(|at| at.distance_to(first));
    let far = far.fold(0.0, f64::max);
    assert!(far >= tuning::TILE_SIZE as f64, "it dashed only {far}");
}

/// **The building shows what the city shows**: a blow of steam that puts its points on her wears its rim.
#[test]
fn what_reaches_her_in_the_building_wears_its_rim() {
    let mut play = escape("start-escape=basement");
    continue_on(&mut play);
    let vent = vents(&play)[0];
    put(&mut play, vent + Vec2::new(-30.0, 0.0));
    let is_rimmed = (0..300).any(|_| {
        go(&mut play, Vec2::ZERO, false);
        play.light_the_rims(STEP);
        let Some(blow) = blow_at(&play, vent) else {
            return false;
        };
        let mut rims = play.rims_now().into_iter();
        rims.any(|(source, _)| source == SourceId::Event(blow))
    });
    assert!(is_rimmed);
}

/// **A bang outside reaches her through the building's walls**: it stands for one that has already come through them, so
/// a wall between where it went off and her keeps none of it from her.
#[test]
fn a_bang_outside_reaches_her_behind_the_walls() {
    let mut play = escape("start-escape=1");
    continue_on(&mut play);
    let bang = (0..1800).find_map(|_| {
        go(&mut play, Vec2::ZERO, false);
        let id = live(&play, "finale_explosion")?;
        let event = play.events().living().now(id)?;
        event.is.past_its_warning.then_some(id)
    });
    let bang = bang.expect("a bang in a minute");
    let met = play.events().living().now(bang).expect("it is going off");
    let (behind, _) = behind_and_open(building(&play), met.place, met.row.heard_within())
        .expect("a wall stands between it and somewhere she may stand");
    let landed = |play: &Play| {
        let living = play.events().living();
        ExcitementSources::landed(living, SourceId::Event(bang)).ever
    };
    let before = landed(&play);
    put(&mut play, behind);
    go(&mut play, Vec2::ZERO, false);
    assert!(landed(&play) > before, "{behind:?}");
}
