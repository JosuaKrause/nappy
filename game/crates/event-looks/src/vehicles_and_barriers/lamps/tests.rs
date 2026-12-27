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

/// The lamps that take turns on `look`'s first row, each lit at its turn, `turn` turns into the call.
fn first_row(look: Look, seconds_a_turn: f64, turn: usize, names: &[&str]) -> Vec<(usize, f64)> {
    let all = at(look, seconds_a_turn * turn as f64);
    let mut shining: Vec<(usize, f64)> = all
        .iter()
        .filter_map(|(name, how)| names.iter().position(|one| one == name).map(|i| (i, *how)))
        .collect();
    shining.sort_by(|a, b| b.1.total_cmp(&a.1));
    shining
}

#[test]
fn what_fades_behind_the_lit_lamp_is_what_was_lit_just_before_it_the_latest_brightest() {
    // The fire truck's first row: eight lamps that take turns, one a tenth of a second.
    let turns = [
        "lamp_5", "lamp_7", "lamp_4", "lamp_2", "lamp_6", "lamp_8", "lamp_3", "lamp_1",
    ];
    for turn in 8..24 {
        let shining = first_row(Look::FireEngine, 0.1, turn, &turns);
        let order: Vec<usize> = shining.iter().map(|lamp| lamp.0).collect();
        let before: Vec<usize> = (0..order.len()).map(|back| (turn - back) % 8).collect();
        assert_eq!(order, before, "turn {turn}");
        assert!(order.len() > 4 && shining[0].1 == 1.0);
        assert!(shining.windows(2).all(|two| two[1].1 < two[0].1));
        assert!(shining.iter().all(|lamp| lamp.1 > 0.0));
    }
}

#[test]
fn every_lamp_of_a_vehicle_comes_to_shine_fully_and_goes_out() {
    let police = [
        "bar_1_blue",
        "bar_1_white",
        "bar_2_red",
        "bar_2_white",
        "bar_3_red",
        "bar_4_red",
        "bar_4_white",
        "bar_5_blue",
        "bar_5_white",
        "grille_left",
        "grille_right",
    ];
    let fire = [
        "lamp_1",
        "lamp_2",
        "lamp_3",
        "lamp_4",
        "lamp_5",
        "lamp_6",
        "lamp_7",
        "lamp_8",
        "lamp_m_left",
        "lamp_m_right",
        "lamp_front_left",
        "lamp_front_right",
        "lamp_rear_red",
        "lamp_rear_blue",
    ];
    for (look, lamps) in [
        (Look::PoliceCar, &police[..]),
        (Look::FireEngine, &fire[..]),
    ] {
        let moments: Vec<_> = (0..200).map(|i| at(look, f64::from(i) * 0.05)).collect();
        for name in lamps {
            let how: Vec<f64> = moments
                .iter()
                .map(|all| all.iter().find(|l| l.0 == *name).map_or(0.0, |l| l.1))
                .collect();
            assert!(how.contains(&1.0), "{name} never shines");
            assert!(how.contains(&0.0), "{name} never goes out");
        }
        for all in &moments {
            assert!(all.iter().all(|lamp| lamps.contains(&lamp.0)), "{all:?}");
        }
    }
}
