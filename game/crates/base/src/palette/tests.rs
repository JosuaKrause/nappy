use super::*;

#[test]
fn a_variant_past_either_end_comes_round() {
    let six = 6;
    assert_eq!(building_roof(-1), building_roof(six - 1));
    assert_eq!(building_wall(six), building_wall(0));
    assert_eq!(act_tint(0), act_tint(1));
    assert_eq!(act_tint(9), act_tint(4));
}

/// What lies in the street in the color of a house's bricks is named by this number, so a house past the last color has to
/// come to the number its wall is painted by.
#[test]
fn a_house_and_what_fell_off_it_count_the_colors_of_brick_alike() {
    for variant in -9..=9 {
        let color = color_of_brick(variant);
        assert!((0..colors_of_brick()).contains(&color), "{variant}");
        assert_eq!(building_wall(color), building_wall(variant), "{variant}");
    }
    let mut seen: Vec<_> = (0..colors_of_brick()).map(building_wall).collect();
    seen.dedup();
    assert_eq!(seen.len() as i64, colors_of_brick());
}
