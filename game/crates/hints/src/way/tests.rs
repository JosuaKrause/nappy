use super::*;

#[test]
fn a_way_holds_one_of_four_screen_steps_or_nothing() {
    for step in [Cell::UP, Cell::DOWN, Cell::LEFT, Cell::RIGHT] {
        assert_eq!(Way::walk(step).direction(), step);
        assert_eq!(Way::walk(step).manner(), Manner::Walk);
        assert_eq!(Way::back(step).manner(), Manner::Back);
        assert!(!Way::back(step).is_none());
    }
    for not_a_step in [Cell::ZERO, Cell::new(1, 1), Cell::new(2, 0)] {
        assert_eq!(Way::walk(not_a_step), Way::NONE);
        assert_eq!(Way::back(not_a_step), Way::NONE);
    }
}
