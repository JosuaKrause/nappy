use super::*;
use base::Cell;

const STEPS: [Cell; 4] = [Cell::RIGHT, Cell::DOWN, Cell::LEFT, Cell::UP];

#[test]
fn the_arrow_is_that_of_how_she_goes_the_way() {
    for step in STEPS {
        assert_eq!(
            action_of(HintKind::WayToPark, Way::walk(step)),
            Some(ActionSign::GoOn(step))
        );
        assert_eq!(
            action_of(HintKind::BackToRoute, Way::back(step)),
            Some(ActionSign::TurnBack(step))
        );
    }
    assert_eq!(
        action_of(HintKind::TurnHere, Way::turn(Cell::LEFT, Cell::UP)),
        Some(ActionSign::TakeTheTurn {
            came: Cell::LEFT,
            way_on: Cell::UP
        })
    );
}

/// Nothing stands beside a thing to keep away from: its red rim says so.
#[test]
fn with_no_way_the_chalk_mark_alone_says_what_to_do() {
    for kind in [
        HintKind::BackToRoute,
        HintKind::UseZebra,
        HintKind::TurnBack,
        HintKind::CrossStreet,
        HintKind::WalkWide,
        HintKind::WayToPark,
        HintKind::WalkThroughHut,
        HintKind::TurnHere,
        HintKind::HeadHome,
    ] {
        assert_eq!(action_of(kind, Way::NONE), None, "{kind:?}");
    }
    assert_eq!(
        action_of(HintKind::ChalkMark, Way::NONE),
        Some(ActionSign::Look)
    );
}
