use super::{LAMPS_GLOW_AT_FIRST, LAMPS_LIT_BELOW, light_of_the_day, street_lamps_strength};

#[test]
#[ignore = "runs once the bodies of base are in"]
fn lamps_come_on_faint_past_the_middle_of_the_day_and_are_full_at_dusk() {
    assert_eq!(street_lamps_strength(LAMPS_LIT_BELOW, true), 0.0);
    let first = street_lamps_strength(LAMPS_LIT_BELOW - 0.001, true);
    assert!((first - LAMPS_GLOW_AT_FIRST).abs() < 0.02, "{first}");
    assert_eq!(street_lamps_strength(0.0, true), 1.0);
}

#[test]
fn a_city_without_power_has_its_lamps_out() {
    assert_eq!(street_lamps_strength(0.0, false), 0.0);
}

#[test]
#[ignore = "runs once the bodies of base are in"]
fn dusk_is_bluer_and_darker_than_the_morning() {
    let [morning, dusk] = [1.0, 0.0].map(|left| light_of_the_day(left, 0));
    assert!(dusk.r < morning.r && dusk.b < morning.b && dusk.b > dusk.r);
}
