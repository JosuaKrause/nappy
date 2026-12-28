use super::*;
use base::palette;

#[test]
fn each_part_has_its_gloom_the_stairs_the_emergency_red() {
    let dark = |part| light_over(Some(part), false);
    assert_eq!(dark(Part::HallwaySecond), palette::ESCAPE_HALLWAY_GLOOM);
    assert_eq!(dark(Part::HallwayFirst), palette::ESCAPE_HALLWAY_GLOOM);
    assert_eq!(dark(Part::Lobby), palette::ESCAPE_GLOOM);
    assert_eq!(dark(Part::Basement), palette::ESCAPE_BASEMENT_GLOOM);
    assert_eq!(dark(Part::StairwellLeft), palette::ESCAPE_EMERGENCY_RED);
    assert_eq!(dark(Part::StairwellRight), palette::ESCAPE_EMERGENCY_RED);
    assert_eq!(light_over(None, false), palette::ESCAPE_GLOOM);
}

/// The stairs and the basement have no windows, so a flash lights the hallways and the lobby alone.
#[test]
fn a_flash_behind_the_windows_lights_the_hallways_and_the_lobby() {
    for part in Part::ALL {
        let has_windows = matches!(part, Part::HallwaySecond | Part::HallwayFirst | Part::Lobby);
        let flashed = light_over(Some(part), true);
        if has_windows {
            assert_eq!(flashed, palette::ESCAPE_FLASH_LIGHT);
        } else {
            assert_eq!(flashed, light_over(Some(part), false), "{part:?}");
        }
    }
    assert_eq!(light_over(None, true), palette::ESCAPE_GLOOM);
}

#[test]
fn the_basement_gives_nothing_back_and_the_lobby_before_it_the_most() {
    let of = |part| ground_for_the_baby(part).quiets;
    assert_eq!(of(Some(Part::Basement)), 0.0);
    assert!(of(Some(Part::Lobby)) > 1.0);
    for part in [
        Part::HallwaySecond,
        Part::HallwayFirst,
        Part::StairwellLeft,
        Part::StairwellRight,
    ] {
        assert_eq!(ground_for_the_baby(Some(part)), GroundForTheBaby::ORDINARY);
    }
    assert_eq!(ground_for_the_baby(None), GroundForTheBaby::ORDINARY);
    assert_eq!(of(None), 1.0);
}
