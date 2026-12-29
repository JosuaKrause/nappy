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

#[test]
fn a_turn_goes_a_quarter_round_from_the_way_she_comes() {
    let turn = Way::turn(Cell::LEFT, Cell::UP);
    assert_eq!(
        (turn.manner(), turn.came(), turn.direction()),
        (Manner::Turn, Cell::LEFT, Cell::UP)
    );
    for no_turn in [
        Way::turn(Cell::LEFT, Cell::LEFT),
        Way::turn(Cell::LEFT, Cell::RIGHT),
        Way::turn(Cell::ZERO, Cell::UP),
        Way::turn(Cell::LEFT, Cell::ZERO),
    ] {
        assert_eq!(no_turn, Way::NONE);
    }
}
