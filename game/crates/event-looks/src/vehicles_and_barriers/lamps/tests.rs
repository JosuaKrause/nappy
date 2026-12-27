//! The rules of the lamps of a vehicle on a call.

use super::*;

fn at(look: Look, seconds: f64) -> Vec<(&'static str, f64)> {
    shining(look, seconds).expect("lamps").lamps().to_vec()
}

#[test]
fn only_the_police_car_and_the_fire_engine_have_lamps() {
    assert!(shining(Look::DeliveryVan, 1.0).is_none());
    assert!(shining(Look::PoliceCar, 1.0).is_some());
    assert!(shining(Look::FireEngine, 1.0).is_some());
}

#[test]
fn the_bar_takes_turns_and_the_one_before_fades() {
    let first = at(Look::PoliceCar, 0.0);
    assert!(first.contains(&("bar_3_red", 1.0)));
    assert!(first.contains(&("grille_left", 1.0)));
    let next = at(Look::PoliceCar, 0.1);
    assert!(next.contains(&("bar_2_white", 1.0)));
    let fading = next.iter().find(|lamp| lamp.0 == "bar_3_red");
    assert!(fading.is_some_and(|lamp| lamp.1 > 0.0 && lamp.1 < 1.0));
    assert!(at(Look::PoliceCar, 0.36).contains(&("grille_right", 1.0)));
}

#[test]
fn no_lamp_is_named_twice() {
    for tenth in 0..100 {
        let lamps = at(Look::FireEngine, f64::from(tenth) * 0.07);
        for (place, lamp) in lamps.iter().enumerate() {
            assert!(lamps[place + 1..].iter().all(|other| other.0 != lamp.0));
        }
    }
}
