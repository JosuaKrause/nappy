use super::*;

#[test]
fn the_robbers_gap_is_138_px() {
    assert_eq!(least_gap_beside_her(38.0), 138.0);
    assert!(leaves_her_room_to_answer(138.0, 38.0));
    assert!(!leaves_her_room_to_answer(137.9, 38.0));
    assert!(lasts_until_she_can_run(time_to_run_from_a_walk()));
    assert!(!lasts_until_she_can_run(PURSUIT_REACTION));
}
