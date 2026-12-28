//! Where the guard of a mark may stand: never so near that she reads it within his reach.

use super::*;
use crate::testing::{Stage, town};

#[test]
fn past_a_passage_he_stands_in_from_the_inner_end_and_where_that_is_too_near_nowhere() {
    let stage = Stage::on(town());
    let robber = stage.rows.mark_guard();
    let (core, notice) = (robber.core_within(), robber.notice_within());
    let at = Vec2::ZERO;
    let shallow = Vec2::new(core + REACH - 1.0, 0.0);
    let mut chance = Random::new(3);
    assert!(near_the_inner_end(at, shallow, &robber, &mut chance).is_empty());
    let deep = Vec2::new(notice + REACH + 500.0, 0.0);
    let places = near_the_inner_end(at, deep, &robber, &mut chance);
    assert_eq!(places.len(), DRAWS + 1);
    assert_eq!(places.last(), Some(&deep), "the inner end last");
    let in_from_it = |place: &Vec2| deep.x() - place.x();
    assert!(
        places
            .iter()
            .all(|place| { (0.0..=IN_FROM_THE_INNER_END).contains(&in_from_it(place)) })
    );
    assert!(places.iter().any(|place| in_from_it(place) > 1.0));
    // With no room to come in without losing sight of the mark, the inner end alone and nothing drawn.
    let just = Vec2::new(notice + REACH, 0.0);
    let before = chance.clone().randf();
    assert_eq!(near_the_inner_end(at, just, &robber, &mut chance), [just]);
    assert_eq!(chance.randf(), before);
}

#[test]
fn in_an_alley_that_leads_through_he_stands_two_thirds_along_and_never_within_his_catch() {
    let stage = Stage::on(town());
    let city = CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    };
    let robber = stage.rows.mark_guard();
    let tile = f64::from(base::tuning::TILE_SIZE as i32);
    let near = Vec2::new(16.0, 320.0);
    let edges = Ends {
        near,
        far: near + Vec2::DOWN * (12.0 * tile),
    };
    let mark = near + Vec2::DOWN * (tile * 1.5);
    let places = two_thirds_through(city, mark, edges, &robber);
    let along = |place: Vec2| (place - near).dot(Vec2::DOWN);
    // Two thirds of the length, and as far again as the mark stands in from its mouth tile.
    assert_eq!(along(places[0]), 12.0 * tile * THROUGH_THE_ALLEY + tile);
    let catch = robber.core_within() + REACH;
    assert!(
        places
            .iter()
            .all(|&place| along(place) - along(mark) >= catch - 0.01)
    );
    assert!(
        places
            .iter()
            .all(|&place| along(place) <= along(edges.far) - tile * 0.5 + 0.01)
    );
    // Further on first, then back.
    assert!(along(places[1]) > along(places[0]));
}

/// Whoever waits by a mark stands clear of where she steps out of her door, by more than he keeps from the door.
#[test]
fn at_dawn_he_stands_clear_of_where_she_steps_out() {
    let mark = Vec2::new(1008.0, 912.0);
    let his = Vec2::new(1008.0, 1152.0);
    let stands = |home: Option<base::CellRect>| {
        let mut stage = crate::tasks::walk_tests::two_alleys_with(|draft| {
            if let Some(home) = home {
                draft.lay_home(home);
            }
        });
        let city = CityNow {
            map: &stage.city.map,
            today: &stage.city.today,
        };
        let marks = facts::ChalkMarks::of(city);
        let mut chance = Random::new(1);
        let guard = stage.lend(|around, _| {
            set_over_the_mark(&marks, mark, ClearOf::TheDoor, &mut chance, around)
        });
        guard.map(|id| stage.events.live.get(id).expect("he stands").place)
    };
    assert_eq!(stands(None), Some(his));
    // The notch of her door 240 px below him, within her clearance and beyond his notice of the doorstep.
    let notch = base::CellRect::new(27, 39, 1, 1);
    assert_ne!(stands(Some(notch)), Some(his));
}

/// What is handed on as he is put down: the way an unplanned one of his row faces there.
#[test]
fn he_is_put_down_facing_as_one_of_his_row_stands_there() {
    let mut stage = crate::tasks::walk_tests::two_alleys();
    let city = CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    };
    let marks = facts::ChalkMarks::of(city);
    let mark = facts::WorldMap::tile_to_world(&stage.city, marks.tiles()[0]);
    let mut chance = Random::new(1);
    stage.lend(|around, _| set_over_the_mark(&marks, mark, ClearOf::TheDoor, &mut chance, around));
    let (_, spawn) = &stage.events.spawned[0];
    let city = CityNow {
        map: &stage.city.map,
        today: &stage.city.today,
    };
    let faces = facts::unplanned_heading(&city, &spawn.row, spawn.at);
    assert_eq!(spawn.facing, faces);
    assert_ne!(faces, Vec2::ZERO);
}
