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

#[test]
fn a_second_of_the_police_bar_goes_from_the_tip_outward() {
    let mut came_on: Vec<&str> = Vec::new();
    let mut was: Vec<&str> = Vec::new();
    for tick in 0..100 {
        let now: Vec<&str> = at(Look::PoliceCar, 1.0 + f64::from(tick) * 0.01)
            .into_iter()
            .filter(|lamp| lamp.0.starts_with("bar_") && lamp.1 == 1.0)
            .map(|lamp| lamp.0)
            .collect();
        came_on.extend(now.iter().filter(|name| !was.contains(name)));
        was = now;
    }
    // The order the player gave (inbox #2681): the middle, then the pairs outward, red and white in turn.
    let order = [
        "bar_3_red",
        "bar_2_white",
        "bar_4_white",
        "bar_1_blue",
        "bar_5_blue",
        "bar_3_red",
        "bar_2_red",
        "bar_4_red",
        "bar_1_white",
        "bar_5_white",
    ];
    assert_eq!(came_on, order);
}

/// How bright the police bar's place `number` is, and in how many colors at once.
fn place(number: u8, seconds: f64) -> (f64, usize) {
    let of_it = format!("bar_{number}");
    at(Look::PoliceCar, seconds)
        .iter()
        .filter(|lamp| lamp.0.starts_with(&of_it))
        .fold((0.0, 0), |(most, count), lamp| {
            (f64::max(most, lamp.1), count + 1)
        })
}

#[test]
fn each_lamp_of_the_bar_fades_until_it_comes_on_again_from_dark() {
    for number in 1..=5 {
        let mut was = 0.0;
        for tick in 0..200 {
            let (now, colors) = place(number, 1.05 + f64::from(tick) * 0.01);
            assert!(colors <= 1, "{number} shows {colors} colors");
            if tick > 0 && now > was {
                assert!(now == 1.0 && was == 0.0, "{number}: from {was} to {now}");
            } else if tick > 0 {
                assert!(was - now <= 0.34, "{number}: from {was} to {now}");
            }
            was = now;
            let lit = (1..=5).filter(|&n| place(n, 1.05 + f64::from(tick) * 0.01).0 > 0.0);
            assert!(lit.count() >= 4);
        }
    }
}

#[test]
fn one_lamp_on_the_fire_engines_roof_is_full_at_a_time_and_of_each_pair_one_shines() {
    for tick in 0..200 {
        let now = 1.6 + f64::from(tick) * 0.01;
        let all = at(Look::FireEngine, now);
        let roof = all.iter().filter(|l| {
            l.0.strip_prefix("lamp_")
                .is_some_and(|rest| rest.parse::<u8>().is_ok())
        });
        assert!(roof.clone().count() >= 6, "{all:?}");
        assert_eq!(roof.filter(|lamp| lamp.1 == 1.0).count(), 1, "{all:?}");
    }
    let pairs = [
        (Look::PoliceCar, "grille_left", "grille_right"),
        (Look::FireEngine, "lamp_m_left", "lamp_m_right"),
        (Look::FireEngine, "lamp_front_left", "lamp_front_right"),
        (Look::FireEngine, "lamp_rear_red", "lamp_rear_blue"),
    ];
    for (look, one, other) in pairs {
        for tick in 0..200 {
            let all = at(look, 1.0 + f64::from(tick) * 0.01);
            let of = |name: &str| all.iter().find(|l| l.0 == name).map_or(0.0, |l| l.1);
            assert!(of(one) > 0.0 || of(other) > 0.0, "{one}: {all:?}");
            assert!(of(one) < 1.0 || of(other) < 1.0, "{one} and {other}");
        }
    }
}

#[test]
fn no_lamp_comes_on_more_than_three_times_in_any_second() {
    // Flashing faster than three times a second can harm (the guidance WCAG 2.3.1).
    for look in [Look::PoliceCar, Look::FireEngine] {
        // Where a lamp is: the police bar has one lamp in a place, whatever its color.
        let place = |name: &str| {
            let end = if name.starts_with("bar_") {
                5
            } else {
                name.len()
            };
            name[..end].to_owned()
        };
        let lit = |seconds: f64| -> std::collections::BTreeMap<String, f64> {
            let mut all = std::collections::BTreeMap::new();
            for (name, how) in at(look, seconds) {
                let there = all.entry(place(name)).or_insert(0.0);
                *there = f64::max(*there, how);
            }
            all
        };
        let mut came_on: std::collections::BTreeMap<String, Vec<i32>> = Default::default();
        let mut was = lit(-0.005);
        for tick in 0..1000 {
            let now = lit(f64::from(tick) * 0.01);
            for (name, how) in &now {
                if *how > was.get(name).copied().unwrap_or(0.0) {
                    came_on.entry(name.clone()).or_default().push(tick);
                }
            }
            was = now;
        }
        assert!(!came_on.is_empty());
        for (name, ticks) in came_on {
            for &from in &ticks {
                let in_it = ticks.iter().filter(|&&t| t >= from && t < from + 100);
                assert!(in_it.count() <= 3, "{name}");
            }
        }
    }
}
