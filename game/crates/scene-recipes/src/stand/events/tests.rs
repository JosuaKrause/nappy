//! The way an event takes, held to what the scene shows.

use super::*;
use crate::city::tests::{built, recipe_of, with};
use crate::stand::tests::with_day;

#[test]
fn a_way_that_leaves_the_scene_is_refused() {
    let hall = with(&recipe_of("power-station-hall.json"), "setup.day", "1");
    let city = built(&hall).expect("the station's hall");
    let at = *city.anchors().get(&"start".to_owned()).expect("a start");
    let far = Vec2::new(16.0, 16.0);
    let row = crate::tests::catalogue()
        .by_id("homeless_yeller")
        .expect("a row");
    let entry = Json::parse(r#"{"name": "walker"}"#).expect("JSON");
    let goes = |to: Vec2| {
        with_day(&hall, &city, (&[], &[]), |day, _, with| {
            let asked = Asked {
                setup: object(&hall, "setup"),
                city: &city,
                with,
                day,
            };
            let mut errors = Vec::new();
            its_way(
                &asked,
                &entry,
                &EventPlan::new(&row, at, &[at, to]),
                &mut errors,
            );
            errors
        })
        .0
    };
    assert_eq!(goes(at), Vec::<String>::new());
    assert_eq!(goes(far), ["event walker route leaves the authored extent"]);
}
