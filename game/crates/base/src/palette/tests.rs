use super::*;

#[test]
fn a_variant_past_either_end_comes_round() {
    let six = 6;
    assert_eq!(building_roof(-1), building_roof(six - 1));
    assert_eq!(building_wall(six), building_wall(0));
    assert_eq!(act_tint(0), act_tint(1));
    assert_eq!(act_tint(9), act_tint(4));
}
