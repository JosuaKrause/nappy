//! A child walking: the step it is at, the way it is turned, and its pictures by the places the render wrote.

use super::*;
use crate::tests::{json, pictures};
use base::Json;

const PLACE: Vec2 = Vec2::new(200.0, 100.0);
const COAT: Color = base::palette::COATS[1];

fn pair(value: &Json) -> Vec2 {
    let pair = value.as_list().expect("a pair");
    let at = |i: usize| pair[i].as_f64().expect("a number");
    Vec2::new(at(0), at(1))
}

#[test]
fn a_step_both_feet_together_the_other_step_and_together_again_over_26_px() {
    let steps = |ground: f64| POSES[WALK[walking_frame(ground)]];
    for (from, pose) in [
        (0.0, "steps_1"),
        (6.5, "stands"),
        (13.0, "steps_2"),
        (19.5, "stands"),
    ] {
        for cycles in [0.0, 26.0, 2600.0] {
            assert_eq!(steps(cycles + from), pose);
            assert_eq!(steps(cycles + from + 6.4), pose);
        }
    }
    assert_eq!(steps(-0.1), "stands");
    assert_eq!(POSES[WALK[STANDING_FRAME]], "stands");
}

#[test]
fn a_child_on_foot_faces_its_way_and_is_laid_where_the_render_says() {
    let places = json("art/illustrated/park-people/places.json");
    let ground = |among: &str, group: &str| {
        let group = places.get(among).and_then(|among| among.get(group));
        pair(
            group
                .and_then(|group| group.get("ground"))
                .expect("a ground"),
        )
    };
    let table = pictures();
    let mut missing = Vec::new();
    let on_foot = OnFoot::new(&mut Finder {
        pictures: &table,
        missing: &mut missing,
    });
    assert!(missing.is_empty());
    let drawn = |child: Walking<'_>| {
        let mut list = DrawList::default();
        on_foot.draw(child, &table, &mut list);
        list.drawn().to_vec()
    };
    let ways = [
        "east", "east", "south", "west", "west", "west", "north", "east",
    ];
    for (sector, way) in ways.into_iter().enumerate() {
        for (walked, pose) in [
            (Some(0.0), "steps_1"),
            (Some(13.0), "steps_2"),
            (None, "stands"),
        ] {
            for who in CHILDREN {
                let child = Walking {
                    who,
                    place: PLACE,
                    facing: eight_direction::way(sector as i64),
                    walked,
                    coat: COAT,
                };
                let head = places
                    .get("heads")
                    .and_then(|heads| heads.get(&format!("child_{way}_{pose}")));
                let head = pair(head.expect("a head")) - ground("pictures", "head");
                let foot = ground("pictures", "foot");
                let shadow = ground("shadows", "foot");
                let old = [
                    (format!("long-shadows/park_child_{way}_{pose}"), -shadow),
                    (format!("park-people/child_{way}_{pose}_coat"), -foot),
                    (format!("park-people/child_{way}_{pose}_trim_{who}"), -foot),
                    (format!("park-people/head_{way}_{who}_open"), head),
                ];
                let lines = drawn(child);
                assert_eq!(lines.len(), 4);
                for (line, (name, off)) in lines.iter().zip(old) {
                    let Shape::Picture { picture, on, .. } = &line.what else {
                        panic!("a picture");
                    };
                    assert_eq!(table.name(*picture), format!("illustrated/{name}"));
                    assert_eq!(on.position, PLACE + off);
                    assert_eq!(line.feet, PLACE.y());
                }
                assert_eq!(lines[1].tint, COAT);
                assert_eq!(lines[2].tint, Color::WHITE);
                assert_eq!(lines[3].tint, Color::WHITE);
            }
        }
    }
    let nobody = Walking {
        who: "brown",
        place: PLACE,
        facing: Vec2::DOWN,
        walked: None,
        coat: COAT,
    };
    assert!(drawn(nobody).is_empty());
}
